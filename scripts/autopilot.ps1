<#
.SYNOPSIS
  Star Note 自動接力開發：Antigravity CLI（agy）開發 + Claude Code 審查與除錯。

.DESCRIPTION
  無限迴圈，每一輪：
    1. 從 GitHub 拉最新進度（git pull，只做一般合併，絕不強制）。
    2. 開發者（預設 agy，無頭模式）完成 docs/TASKS.md 的下一個任務；每個任務一個新對話，狀態都存在檔案裡。
       - 執行前先查 agy 額度（agy usage --json），用完就等到重置時間。
       - agy 被拒絕的工具不會讓它失敗退出，所以用「有沒有新的 commit」判斷這輪是否完成。
    3. 有新 commit 就跑 flutter analyze / flutter test；失敗就改派 Claude 除錯。
       開發者連續失敗 DebugAfter 次也改派 Claude 除錯。
    4. 每完成 ReviewEvery 個任務，開一個全新的 Claude 對話當審查者，審查 docs/reviews/QUEUE.md 中未審的 commit。
    5. 上傳到 GitHub（一般 push）。
    沒有可做的任務時每小時檢查一次，等你處理 docs/BLOCKERS.md。
  停止：在 scripts 資料夾建立名為 STOP 的檔案（New-Item scripts\STOP），目前的步驟完成後就會停止。

.PARAMETER Dev
  開發者：agy（預設）或 claude（舊流程）。
.PARAMETER ReviewOnly
  只審查與除錯、不開發（給只負責審查的電腦用）。
.PARAMETER NoReview
  不做自動審查。
.PARAMETER NoDebug
  不讓 Claude 除錯。
.PARAMETER DebugAfter
  開發者連續失敗幾次後改派 Claude 除錯。
.PARAMETER MaxTurns
  每次 Claude 執行最多的回合數（安全上限）。
.PARAMETER ReviewEvery
  每完成幾個開發任務做一次審查。
.PARAMETER AgyTimeout
  agy 每個任務的時間上限（Go duration，例如 3h；0s 表示不限）。
.PARAMETER Once
  只跑一輪（一個開發任務 + 檢查 + 審查）就結束（測試用）。
.PARAMETER Lane
  支線名稱（用 scripts\start-lanes.ps1 開）。支線在自己的 git worktree（.lanes\<名稱>，分支 lane/<名稱>）執行。
#>
[CmdletBinding()]
param(
    [ValidateSet('agy', 'claude')][string]$Dev = 'claude',   # 使用者 2026-12-22 決定：Sonnet 5.6 寫程式，Opus 5.6 審查並同時修改
    [string]$ClaudeDevModel = 'claude-sonnet-5-6',   # Claude Code 開發用的模型（'' = 用 Claude Code 的預設）
    [string]$ClaudeModel = 'claude-opus-5-6',   # Claude Code 審查與除錯用的模型（'' = 用 Claude Code 的預設）
    [switch]$GeminiReview,   # -Dev claude 時另加 Gemini 跨模型審查（預設關）
    [switch]$ReviewOnly,
    [switch]$NoReview,
    [switch]$NoDebug,
    [int]$DebugAfter = 2,
    [int]$MaxTurns = 150,
    [int]$ReviewEvery = 2,
    [string]$AgyTimeout = '3h',
    [string]$AgyDevModel = 'gemini-4-neon-medium',   # agy 開發用的模型（'' = 用 agy 設定檔的預設）。使用者 2026-12-13 決定改用 Neon 中
    [string]$AgyReviewModel = '',   # 審查優先用 agy 的這個模型，例如 claude-opus-5-5-high（'' = 一律用 Claude Code 審查）
    [string]$AgySimpleModel = 'gemini-helium-medium',   # 標〔簡單〕的任務改用這個較輕快的模型（'' = 一律用 AgyDevModel）。使用者 2026-12-19 決定：簡單開發給 Helium，複雜的給 Neon，審查照舊
    [string]$AgyDevFallbackModel = '',   # Gemini 額度用完時改用這個開發（'' = 等 Gemini 重置）。使用者 2026-12-13 決定：agy 的 Claude 只做審查
    [double]$AgyClaudeReserve = 0.15,   # agy 的 Claude 額度低於這個比例就不拿來開發，留給審查
    [switch]$Once,
    [string]$Lane = '',
    [switch]$Canary,      # 不做事的測試線：只每 10 分鐘寫一行心跳，不呼叫 AI、不合併、不 push（驗證無人時能一直跑）
    [string]$Until = ''   # 到這個時間（例如 '2026-12-13 23:59'）後，做完目前這輪就結束
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$LogDir = Join-Path $Root 'logs\autopilot'
New-Item -ItemType Directory -Force $LogDir | Out-Null
$StopFile = Join-Path $PSScriptRoot 'STOP'


# ---------- 同一時間只允許一個自動接力（主線） ----------
$PidFile = Join-Path $LogDir $(if ($Lane) { "autopilot-$Lane.pid" } else { 'autopilot.pid' })
if (Test-Path $PidFile) {
    $old = (Get-Content $PidFile -Raw).Trim()
    $p = if ($old -match '^\d+$') { Get-CimInstance Win32_Process -Filter "ProcessId=$old" -ErrorAction SilentlyContinue } else { $null }
    if ($p -and $p.CommandLine -like '*autopilot.ps1*' -and [int]$old -ne $PID) {
        Write-Host "自動接力已經在執行（PID $old），不重複啟動。"
        exit 0
    }
}
Set-Content -Path $PidFile -Value $PID -Encoding ascii
# 腳本只在啟動時載入一次；之後若被修改（修權限規則、改模型分配…），在每輪開頭用同樣參數重新啟動自己，讓修正立刻生效
$ScriptStamp = (Get-Item $PSCommandPath).LastWriteTimeUtc
$ScriptArgs = @{} + $PSBoundParameters
function Restart-IfScriptChanged {
    if ($Once -or (Get-Item $PSCommandPath).LastWriteTimeUtc -eq $ScriptStamp) { return }
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f $PSCommandPath))
    foreach ($kv in $ScriptArgs.GetEnumerator()) {
        if ($kv.Value -is [switch]) { if ($kv.Value.IsPresent) { $argList += "-$($kv.Key)" } }
        else { $argList += "-$($kv.Key)"; $argList += ('"{0}"' -f $kv.Value) }
    }
    Write-Log '偵測到 autopilot.ps1 已更新，用同樣參數重新啟動以載入新版。'
    Remove-Item $PidFile -ErrorAction SilentlyContinue
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList ($argList -join ' ') | Out-Null
    exit 0
}
try { $Host.UI.RawUI.WindowTitle = 'Star Note 自動接力（關閉此視窗會立刻停止；正常停止請用 scripts\stop-autopilot.ps1）' } catch { }

# ---------- 讓電腦不要進入睡眠（只在本腳本執行期間有效） ----------
Add-Type -Namespace Win32 -Name Power -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);
'@
$ES_CONTINUOUS = [uint32]2147483648; $ES_SYSTEM_REQUIRED = [uint32]1
[void][Win32.Power]::SetThreadExecutionState($ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED)

function Write-Log([string]$msg) {
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Write-Host $line
    Add-Content -Path (Join-Path $LogDir 'autopilot.log') -Value $line -Encoding utf8
}

function Wait-Until([datetime]$when, [string]$why) {
    Write-Log ("等待到 {0}（{1}）" -f $when.ToString('MM-dd HH:mm'), $why)
    while ((Get-Date) -lt $when) {
        if (Test-Path $StopFile) { return }
        Start-Sleep -Seconds 60
    }
}

# ---------- 重新載入使用者環境變數（避免從舊視窗啟動時讀不到 Flutter / Android SDK） ----------
foreach ($v in 'ANDROID_HOME', 'JAVA_HOME', 'GEMINI_API_KEY') {
    $val = [Environment]::GetEnvironmentVariable($v, 'User'); if ($val) { Set-Item "env:$v" $val }
}
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
$env:GEMINI_DEFAULT_AUTH_TYPE = 'gemini-api-key'
[Console]::OutputEncoding = [Text.Encoding]::UTF8; $OutputEncoding = [Text.Encoding]::UTF8

# ---------- 角色與前置檢查 ----------
$useReview = (-not $NoReview) -and (-not $Lane)   # 審查只在主線做，避免兩邊同時改 docs/reviews
$useDebug = (-not $NoDebug) -and (-not $Lane)
$needClaude = $useReview -or $useDebug -or ($Dev -eq 'claude' -and -not $ReviewOnly)
$hasClaude = [bool](Get-Command claude -ErrorAction SilentlyContinue)
if ($needClaude -and -not $hasClaude) {
    throw '找不到 claude 指令。請先依 docs/COLLABORATION.md 安裝 Claude Code CLI 並登入；或加 -NoReview -NoDebug 只跑 agy 開發（不建議）。'
}
if ($Dev -eq 'agy' -and -not $ReviewOnly -and -not (Get-Command agy -ErrorAction SilentlyContinue)) {
    throw '找不到 agy 指令。請先安裝 Antigravity CLI，並手動執行一次 agy 用 Google 帳號登入。'
}
$hasPromptsFlag = $false
if ($hasClaude) { $hasPromptsFlag = ((& claude --help 2>&1) -join "`n") -match '--permission-prompts' }

# ---------- Claude 的工具白名單（其餘一律拒絕，不會卡住等人按允許） ----------
# 刻意不包含：git push、刪除整個資料夾、修改權限設定。
$AllowedTools = @(
    'Read', 'Edit', 'Write', 'Glob', 'Grep', 'WebSearch', 'WebFetch',
    'Bash(flutter *)', 'Bash(dart *)',
    'Bash(git status*)', 'Bash(git diff*)', 'Bash(git log*)', 'Bash(git show*)',
    'Bash(git add *)', 'Bash(git commit *)', 'Bash(git mv *)', 'Bash(git rm *)',
    'Bash(git restore *)', 'Bash(git stash*)', 'Bash(git branch*)', 'Bash(git switch *)',
    'Bash(python *)', 'Bash(py *)', 'Bash(pip install *)', 'Bash(python -m pip install *)',
    'Bash(tool/.venv/Scripts/python *)',
    'Bash(cmake *)', 'Bash(ls *)', 'Bash(cat *)', 'Bash(head *)', 'Bash(tail *)',
    'Bash(mkdir *)', 'Bash(cp *)', 'Bash(mv *)', 'Bash(wc *)', 'Bash(find *)', 'Bash(grep *)', 'Bash(sed *)',
    'Bash(curl *)',
    'PowerShell(flutter *)', 'PowerShell(dart *)', 'PowerShell(Get-ChildItem*)', 'PowerShell(Get-Content*)',
    # 與上面 Bash 相同的 git 指令：Windows 上 Claude Code 常用 PowerShell 工具
    'PowerShell(git status*)', 'PowerShell(git diff*)', 'PowerShell(git log*)', 'PowerShell(git show*)',
    'PowerShell(git add *)', 'PowerShell(git commit *)'
)
$DisallowedTools = @('Bash(git push*)', 'Bash(rm -rf*)', 'Bash(git reset --hard*)', 'Bash(git clean*)')

# ---------- agy 的權限（只在本腳本的執行期間生效，經 --settings 傳入，不改 ~/.gemini 的全域設定） ----------
# Windows 上 agy 的指令規則是「整行」比對，而且 ; 串接不會拆開逐段比對（實測：git status( .*)? 會放行
# 「git status; Remove-Item x」）。所以規則逐一比對每個參數：整行只能由允許的指令組成，可用 ; && || | 串接，
# 不在引號內的 ( ) { } $ @ > ` 一律不允許（防止 $(...)、(...) 子運算式與重導向），雙引號內也不允許 $ 與 `。
# 專案內的檔案新增/修改由 --mode accept-edits 自動允許。未列入的指令在無頭模式會被自動拒絕（不會卡住，但該輪會結束）。
# 一個參數可由多段相連（例如 Select-String -Path "lib\*.dart","test\*.dart" 的陣列寫法）；
# 未加引號的部分逐字比對，避免巢狀量詞造成回溯爆炸。
$AgyArg = '(?:2>&1|(?:stash|HEAD)@\{\d+\}|(?:"[^"$`]*"|''(?:[^'']|'''')*''|[^\s;&|`$<>(){}"''@])+)'
$AgySafe = '[^\s;&|`$<>(){}"''@]+'
$AgyNames = @(
    'flutter', 'dart',
    'git (?:status|diff|log|show|add|commit|mv|rm|restore|stash|branch|switch|rev-parse|ls-files|grep|blame|merge-base)',
    ('(?:tool[/\\]\.venv[/\\]Scripts[/\\])?(?:python|py)(?:\.exe)? (?:tool[/\\]' + $AgySafe + '\.py|-m pip install|-m venv tool[/\\]\.venv|--version|-V)'),
    'Get-ChildItem|Get-Content|Get-Item|Get-Command|Select-String|Test-Path|Get-Location|Resolve-Path|Measure-Object|Select-Object|Sort-Object|Format-List|Format-Table|Out-String|ls|dir|cat|type|echo|Write-Output|findstr|where',
    'mkdir|New-Item -ItemType Directory', 'cd|Set-Location'
)
$AgyCmd = '(?:' + ($AgyNames -join '|') + ')(?: +' + $AgyArg + ')*'
$AgyLine = $AgyCmd + '(?: *(?:;|&&|\|\||\|) *' + $AgyCmd + ')*'
$AgySettings = @{
    permissions = @{
        allow = @(
            "command(regex:$AgyLine)",
            'read_file(*)',
            'read_url(*)'
        )
        deny = @(
            'command(regex:git (push|reset|clean|rebase|checkout|remote|config|filter-branch|gc|reflog|update-ref|worktree)( .*)?)',
            'command(regex:(rm|del|erase|rmdir|rd|Remove-Item|ri)( .*)?)',
            'command(regex:(powershell|pwsh|cmd|bash|sh|wsl|Start-Process|Invoke-Expression|iex)( .*)?)',
            'command(regex:(curl|wget|Invoke-WebRequest|iwr|Invoke-RestMethod|irm)( .*)?)',
            'command(regex:(setx|reg|Set-ItemProperty|Set-ExecutionPolicy|winget|choco|scoop)( .*)?)',
            'write_file(scripts)',
            'write_file(.git)',
            'write_file(.claude)',
            'write_file(.gemini)'
        )
    }
}
$AgySettingsPath = Join-Path $LogDir 'agy-settings.json'
[IO.File]::WriteAllText($AgySettingsPath, ($AgySettings | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))

# ---------- 提示詞（避免使用 ASCII 雙引號：PowerShell 5.1 傳給原生程式時會弄壞引號） ----------
$TaskPrompt = @'
你是 Star Note的開發者，現在是無人值守的自動開發模式，沒有人會回覆你。
請嚴格依照 AGENTS.md 的「自動開發規則」：
1. 先處理 docs/reviews/ 中 status: open 的審查意見（若有）。
2. 否則完成 docs/TASKS.md 中下一個 [ ] 任務。
3. 完成後更新 TASKS.md、DEVLOG.md、reviews/QUEUE.md，並 git commit。
4. 需要使用者本人處理的事（安裝、帳號、金鑰、授權同意、決策）寫進 docs/BLOCKERS.md，把任務標 [!]，commit 後結束。
環境提示：flutter、dart、git 都在 PATH，ANDROID_HOME、JAVA_HOME 已設定。
指令權限很嚴格，任何一行被拒絕，這次執行就會立刻中止、白做工。所以：
- 最好一次只執行一個指令（例如 flutter test）。若要串接（; 或 |），每一段都必須是允許的指令。
- 允許：flutter、dart、git status/diff/log/show/add/commit/mv/rm/restore/stash/branch/switch、tool 底下的 Python 腳本、Get-ChildItem/Get-Content/Select-String 等唯讀指令、mkdir。
- 不要用：$() 或 ( ) 子運算式、ForEach-Object、重導向 >、環境變數設定、cmd /c、powershell -c、Remove-Item（刪檔用 git rm）、git push/checkout/reset。
- 讀寫檔案請用你的檔案工具，不要用指令。
只做一個任務，完成並 commit 後就結束這次執行。最後用一行回報：DONE <任務編號> 或 BLOCKED <任務編號> 或 NOTHING_TO_DO。
額度策略：你的 Gemini 額度每 5 小時與每週會重置，重置前沒用完的就浪費了，越早用完越好。所以不要為了省額度而偷工：
仔細讀相關程式、測試寫完整、邊界情況都考慮、該跑的驗證都跑（含 flutter build windows --debug）。
做完這個任務就結束，腳本會立刻開下一輪接著做；額度用完時腳本會自動等到重置再繼續，你不用擔心。
'@

if ($Dev -eq 'claude') {
    # 用的是使用者自己的 Claude 額度：品質照標準，但不要做多餘的事
    $TaskPrompt = [regex]::Replace($TaskPrompt, '(?s)額度策略：.*$', @'
額度：你用的是使用者自己的 Claude 額度。品質與驗證照 AGENTS.md 的完成條件，不要重複跑一樣的檢查、不要讀無關的檔案、不要做任務以外的事。
做完這個任務就結束，腳本會開新的一輪接著做；之後會有另一個全新的對話審查你的 commit。
'@)
}

if ($Lane) {
    $TaskPrompt += @"

【你是支線「$Lane」】你在 git worktree（分支 lane/$Lane）中工作，主線與其他支線同時在開發別的任務。
- 只做 docs/TASKS.md 中標有〔支線:$Lane〕的任務（依序挑第一個未完成且未被阻擋的）；沒有就回報 NOTHING_TO_DO。
- 不要處理 docs/reviews/ 的審查意見（由主線處理），也不要改審查檔；只在 QUEUE.md 末尾追加待審行。
- 盡量只改你任務範圍內的檔案；避免修改 lib/features、lib/ui、lib/app.dart 等主線的畫面檔案。必須改共用檔（pubspec.yaml、ARB）時改動要小且集中。
- DEVLOG 段落標題加上「〔支線:$Lane〕」。
- 若 git status 顯示有未完成的合併（從 main 合併時衝突），這一輪先解決衝突：保留雙方的改動，pubspec.lock 衝突時執行 flutter pub get 重新產生，
  確認 flutter analyze 與 flutter test 通過後 git add 並 git commit（訊息：Merge main into lane/$Lane），然後回報 DONE merge。
- Python 工具：若需要 Python 套件，在本 worktree 用 python -m venv tool/.venv 建立自己的虛擬環境。
"@
} else {
    $TaskPrompt += @'

【你是主線】跳過 docs/TASKS.md 中所有標有〔支線:…〕的任務。
若下一個任務需要支線尚未完成的成果，先做其他不依賴它的任務；全都依賴時回報 NOTHING_TO_DO。
'@
}

# 審查者：另一個全新的 Claude 對話，只能讀程式、跑檢查、寫 docs/reviews/。
$ReviewAllowedTools = @(
    'Read', 'Glob', 'Grep', 'Edit(docs/reviews/**)', 'Write(docs/reviews/**)',
    'Bash(git show*)', 'Bash(git log*)', 'Bash(git diff*)', 'Bash(git status*)',
    'Bash(flutter analyze*)', 'Bash(flutter test*)', 'Bash(dart analyze*)', 'Bash(tail *)', 'Bash(head *)',
    'PowerShell(flutter analyze*)', 'PowerShell(flutter test*)',
    'Bash(git add docs/reviews*)', 'Bash(git commit *)',
    # Windows 上 Claude Code 常用 PowerShell 工具：沒列進來時 git add / commit 會被擋，審查檔就留在工作區沒 commit
    'PowerShell(git add docs/reviews*)', 'PowerShell(git commit *)',
    'PowerShell(git show*)', 'PowerShell(git log*)', 'PowerShell(git diff*)', 'PowerShell(git status*)'
)
$ReviewDisallowedTools = @('Bash(git push*)', 'Bash(git reset*)', 'Bash(git checkout*)', 'Bash(rm *)')

# 審查優先用 agy 的 Claude 模型：agy 的「Claude and GPT models」額度是 Google 給的，與 Gemini 額度分開，
# 也不佔使用者的 Claude Pro 額度。那組額度用完時才改用 Claude Code（Pro）審查。-AgyReviewModel '' 可關閉。
# 權限：deny 優先於 allow（實測），而 write_file(x) 是路徑前綴比對（實測 write_file(lib) 擋得住 lib/sub/b.txt），
# 所以把 docs/reviews 以外的每個頂層項目與 docs/ 底下項目都列進 deny；執行後 Assert-ReviewScope 再檢查一次。
$revDeny = @()
foreach ($item in Get-ChildItem $Root -Force) {
    if ($item.Name -eq 'docs') { continue }
    $revDeny += "write_file($($item.Name))"
}
foreach ($item in Get-ChildItem (Join-Path $Root 'docs') -Force) {
    if ($item.Name -eq 'reviews') { continue }
    $revDeny += "write_file(docs/$($item.Name))"
}
$revDeny += @('write_file(docs/reviews/REVIEWER.md)', 'write_file(docs/reviews/README.md)')
$RevNames = @(
    'flutter (?:analyze|test)', 'dart analyze',
    'git (?:status|diff|log|show|rev-parse|ls-files|grep|blame|merge-base|commit)',
    'Get-ChildItem|Get-Content|Get-Item|Select-String|Test-Path|Get-Location|Measure-Object|Select-Object|Sort-Object|Out-String|ls|dir|cat|type|findstr'
)
$RevCmd = '(?:(?:' + ($RevNames -join '|') + ')(?: +' + $AgyArg + ')*|git add(?: +docs[/\\]reviews[^\s;&|`$<>(){}"''@]*)+)'
$RevLine = $RevCmd + '(?: *(?:;|&&|\|\||\|) *' + $RevCmd + ')*'
$AgyReviewSettings = @{
    permissions = @{
        allow = @("command(regex:$RevLine)", 'read_file(*)')
        deny  = @($AgySettings.permissions.deny | Where-Object { $_ -like 'command*' }) + $revDeny
    }
}
$AgyReviewSettingsPath = Join-Path $LogDir 'agy-review-settings.json'
[IO.File]::WriteAllText($AgyReviewSettingsPath, ($AgyReviewSettings | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))

$devName = if ($Dev -eq 'agy') { 'Antigravity CLI（agy，Gemini 系列模型）' } else { 'Claude Code' }
$ReviewPrompt = @"
你是 Star Note的獨立程式碼審查者，不是開發者。開發者是 $devName。現在是無人值守模式，沒有人會回覆你。
請先閱讀 docs/reviews/REVIEWER.md（審查者規則）、docs/reviews/README.md（流程與格式）、AGENTS.md（開發規則）、docs/design/DESIGN.md。
審查 docs/reviews/QUEUE.md 中尚未勾選的 commit：用 git show 看變更，並執行 flutter analyze 與 flutter test。
flutter 已在 PATH：直接單獨執行 flutter analyze、flutter test，不要加管線、不要設定環境變數或串接指令（會被權限擋下）。
用挑剔的角度找真正的問題：正確性、太陽安全、隱私與金鑰、去 AI 味設計、多語系、測試、是否真的照 AGENTS.md 完成（DEVLOG、TASKS、測試）。不要為了挑而挑。
每個 commit 寫一份 docs/reviews/<今天日期>-<commit 前7碼>.md（照 README 格式，reviewer: claude-reviewer）；
有需要修正的問題 status: open（寫清楚改成什麼，讓開發者照著能改），沒有問題則註明「無問題」且 status: resolved。
完成後把 QUEUE.md 對應行改成 [x] 並附上審查檔名，然後 git add docs/reviews 並 git commit。
只能修改 docs/reviews/ 底下的檔案，絕不修改程式碼或其他文件。最後一行回報：REVIEWED <數量>。
"@
# -Dev claude 時審查者直接把問題改好（使用者 2026-12-22：「審查時opus5.6並同時修改」），不再退回開發者來回多審一輪
$ReviewFixPrompt = @'
你是 Star Note的審查者，審查時同時把問題改好。程式是另一個對話（Claude Sonnet）寫的。現在是無人值守模式，沒有人會回覆你。
先讀 docs/reviews/REVIEWER.md、docs/reviews/README.md、AGENTS.md；變更含介面時再讀 docs/design/DESIGN.md。
1. 處理 docs/reviews/ 中 status: open 的舊意見：把問題改好。
2. 審查 docs/reviews/QUEUE.md 中尚未勾選的 commit（git show），用挑剔的角度找真正的問題：正確性、太陽安全、隱私與金鑰、去 AI 味設計、多語系、測試、是否照 AGENTS.md 收尾。不要為了挑而挑。
3. 找到的問題直接改程式並補測試。只改審查到的問題，不做新任務、不順便重構；不可停用、刪除測試或改期望值來通過。
4. 改完跑 dart format lib test、flutter analyze、flutter test，都通過才 git commit（英文訊息說明 why）。沒有改程式就只跑 analyze 與 test。
5. 每個審查的 commit 寫一份 docs/reviews/<今天日期>-<commit 前7碼>.md（照 README 格式，reviewer: claude-reviewer），列出問題與怎麼改的，status: resolved 並註明修正 commit；沒有問題就寫「無問題」。
   只有真的改不了的（需要使用者決定、需要實機、範圍大到應該另開任務）才留 status: open，寫清楚原因。
6. QUEUE.md 對應行改成 [x] 並附審查檔名。你自己的修正 commit 不要再加進 QUEUE。有改程式時在 docs/DEVLOG.md 最上方加一段（標題加「〔審查修正:Claude〕」），最後 git add 並 git commit。
不可 git push、reset、checkout。用的是使用者自己的 Claude 額度，不要做多餘的事。最後一行回報：REVIEWED <數量>。
'@
$AgyReviewPrompt = $ReviewPrompt + @'

（你是在 Antigravity CLI 裡用 Claude 模型擔任審查者。讀寫檔案用檔案工具；指令一次一個，只能用 git status/diff/log/show、flutter analyze、flutter test、git add docs/reviews、git commit。
審查檔的 reviewer 欄寫 agy-claude-reviewer。額度用不完會浪費，請仔細審查，不要為了省額度而草率。）
'@

$DebugPromptBase = @'
你是 Star Note的除錯者（Claude Code）。開發由自動接力的另一個對話負責。現在是無人值守模式，沒有人會回覆你。
先讀 CLAUDE.md 的「除錯」一節與 AGENTS.md，照規則處理。
目標只有一個：讓 main 回到 flutter analyze 無警告、flutter test 全過，或讓卡住的任務能繼續。不要開始新任務，新任務留給開發的對話。
改動要小、找根本原因；不可停用或刪除測試讓它通過。工作區若有開發者留下的未提交改動，先判斷能否完成它，不行就保留，不要丟棄。
修好後：DEVLOG 最上方加一段（標題加〔除錯:Claude〕）、git commit（英文訊息說明 why）、docs/reviews/QUEUE.md 加一行並在行尾標 [debug]。
需要使用者處理的事寫進 docs/BLOCKERS.md。
Android APK 不能在本資料夾建（路徑含中文），由腳本在 C:\star 建：失敗時看 logs/autopilot/health-apk-*.log 找原因並在這裡修程式，修好後腳本下次檢查會重建。
flutter、dart、git 已在 PATH，指令一次一個直接執行。最後一行回報：FIXED 或 BLOCKED <原因> 或 NO_PROBLEM。
'@

# ---------- 共用函式 ----------
function Get-OpenTaskCount {
    $t = Get-Content (Join-Path $Root 'docs\TASKS.md') -Raw -Encoding utf8
    $lines = [regex]::Matches($t, '(?m)^\s*-\s\[( |~)\][^\r\n]*') | ForEach-Object { $_.Value }
    if ($Lane) {
        return @($lines | Where-Object { $_ -like "*〔支線:$Lane〕*" }).Count
    }
    $open = @($lines | Where-Object { $_ -notlike '*〔支線:*' }).Count
    $rev = 0
    Get-ChildItem (Join-Path $Root 'docs\reviews') -Filter '*.md' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notin 'README.md', 'QUEUE.md', 'REVIEWER.md', 'MILESTONES.md' } |
        ForEach-Object { if ((Get-Content $_.FullName -Raw -Encoding utf8) -match '(?m)^status:\s*open') { $rev++ } }
    return $open + $rev
}

function Get-LimitResetTime([string]$text) {
    # Claude 的格式，例：「You've hit your session limit · resets 3:45pm」「resets Mon 12:00am」
    $m = [regex]::Match($text, '(?i)resets\s+(?:(mon|tue|wed|thu|fri|sat|sun)\w*\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)')
    if (-not $m.Success) { return $null }
    $h = [int]$m.Groups[2].Value % 12; if ($m.Groups[4].Value -ieq 'pm') { $h += 12 }
    $min = if ($m.Groups[3].Success) { [int]$m.Groups[3].Value } else { 0 }
    $t = (Get-Date).Date.AddHours($h).AddMinutes($min)
    if ($m.Groups[1].Success) {
        $days = @{ mon = 1; tue = 2; wed = 3; thu = 4; fri = 5; sat = 6; sun = 0 }
        $target = $days[$m.Groups[1].Value.Substring(0, 3).ToLower()]
        $delta = ($target - [int](Get-Date).DayOfWeek + 7) % 7
        $t = $t.AddDays($delta)
    }
    if ($t -le (Get-Date)) { $t = $t.AddDays(1) }
    return $t.AddMinutes(3)   # 多等 3 分鐘緩衝
}

function Test-IsLimit([string]$text) {
    return $text -match '(?i)(hit your .{0,20}limit|usage limit|rate.?limit|\b429\b|limiting requests|overloaded|quota|RESOURCE_EXHAUSTED|limit remaining)'
}

# agy 額度：agy usage --json 列出各模型群組的每週 / 5 小時額度與重置時間。
# 回傳應等待到的時間；額度足夠時回傳 $null。$Force 表示已確定撞到上限，取最近的重置時間。
function Get-AgyQuotaWait([switch]$Force) {
    $ErrorActionPreference = 'Continue'
    try {
        $u = ((& agy usage --json 2>$null) -join "`n") | ConvertFrom-Json
    } catch { return $null }
    if (-not $u -or -not $u.command -or -not $u.command.data) { return $null }
    $resets = @()
    $all = @()
    foreach ($g in $u.command.data.groups) {
        if ($g.name -notmatch 'Gemini') { continue }   # agy 預設使用 Gemini 群組
        foreach ($b in $g.buckets) {
            if (-not $b.reset_time) { continue }
            $t = ([datetime]::Parse($b.reset_time, [Globalization.CultureInfo]::InvariantCulture,
                    [Globalization.DateTimeStyles]::AdjustToUniversal -bor [Globalization.DateTimeStyles]::AssumeUniversal)).ToLocalTime()
            $all += $t
            if ([double]$b.remaining_fraction -lt 0.03) { $resets += $t }
        }
    }
    if ($resets.Count -gt 0) { return ($resets | Sort-Object -Descending | Select-Object -First 1).AddMinutes(3) }
    if ($Force -and $all.Count -gt 0) { return ($all | Sort-Object | Select-Object -First 1).AddMinutes(3) }
    return $null
}

function Get-Head {
    $ErrorActionPreference = 'Continue'
    return ((git rev-parse HEAD 2>$null) -join '').Trim()
}

function Invoke-Claude([string]$Prompt, [string[]]$Allowed, [string[]]$Disallowed, [string]$Mode, [string]$Label) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $log = Join-Path $LogDir "$Label-$stamp.json"
    $cArgs = @('-p', $Prompt, '--output-format', 'json', '--max-turns', "$MaxTurns",
        '--permission-mode', $Mode,
        '--allowedTools') + $Allowed + @('--disallowedTools') + $Disallowed
    if ($hasPromptsFlag) { $cArgs += @('--permission-prompts', 'none') }
    $useModel = if ($Label -eq 'dev') { $ClaudeDevModel } else { $ClaudeModel }
    if ($useModel) { $cArgs += @('--model', $useModel) }
    Write-Log "Claude（$Label，$(if ($useModel) { $useModel } else { '預設模型' })）開始…"
    $labelZh = @{ review = '審查'; debug = '除錯'; dev = '開發' }[$Label]
    Write-Live 'claude' "Claude 開始$labelZh"
    $t0 = Get-Date
    $ErrorActionPreference = 'Continue'
    $out = (& claude @cArgs 2>&1) -join "`n"
    $code = $LASTEXITCODE
    Set-Content -Path $log -Value $out -Encoding utf8
    $result = $null
    # stderr 的警告（例如 CLI 還不認得新型號的 unrecognized_model）會混在前面，只取 JSON 那一行
    $json = @($out -split "`n" | Where-Object { $_.StartsWith('{') }) | Select-Object -Last 1
    try { $result = $json | ConvertFrom-Json } catch { }
    $text = if ($result -and $result.result) { [string]$result.result } else { $out }
    $isErr = ($code -ne 0) -or ($result -and $result.is_error)
    $tokens = 0; $model = 'claude'; $note = ''
    if ($result -and $result.usage) {
        $u = $result.usage
        $tokens = [long]$u.input_tokens + [long]$u.output_tokens + [long]$u.cache_creation_input_tokens + [long]$u.cache_read_input_tokens
        if ($result.modelUsage) { $model = (@($result.modelUsage.PSObject.Properties.Name) -join ',') }
        if ($result.total_cost_usd) { $note = ('API 價格約 US$ {0:N2}（Pro 方案不另收費）' -f [double]$result.total_cost_usd) }
    }
    $secs = ((Get-Date) - $t0).TotalSeconds
    Add-RunRecord 'claude' $Label $model (-not $isErr) $tokens $secs $false $note
    Write-Log ("Claude（{0}）用量：{1}，{2:N0} token，{3:N0} 秒" -f $Label, $model, $tokens, $secs)
    Write-Live 'claude' ("Claude {0}結束（{1:N0} token）" -f $labelZh, $tokens)
    return [pscustomobject]@{ Code = $code; IsError = $isErr; Text = $text; Raw = $out; Log = $log; Agent = 'claude' }
}

# 把 agy 的 stream-json 事件即時顯示在視窗上：灰字是 agy 說的話，青色是它用的工具，紅色是錯誤。
# 同時寫進 logs/autopilot/live.log（每輪開始時清空），給狀態網頁顯示「這一輪正在做什麼」。
$LiveLog = Join-Path $LogDir 'live.log'
$RunsLog = Join-Path $LogDir 'runs.jsonl'
$script:agyMidLine = $false
$script:agyText = ''
function Write-Live([string]$kind, [string]$text) {
    $line = '{0}	{1}	{2}' -f (Get-Date -Format 'HH:mm:ss'), $kind, ($text -replace '[\r\n\t]+', ' ').Trim()
    try { [IO.File]::AppendAllText($LiveLog, $line + "`n", (New-Object Text.UTF8Encoding $false)) } catch { }
}
function Clear-Live { try { [IO.File]::WriteAllText($LiveLog, '', (New-Object Text.UTF8Encoding $false)) } catch { } }
function Flush-AgyText {
    if ($script:agyText.Trim()) { Write-Live 'say' $script:agyText }
    $script:agyText = ''
}
# 每一輪的用量紀錄（一行一筆 JSON），狀態網頁用它算今日用量
function Add-RunRecord([string]$agent, [string]$label, [string]$model, [bool]$ok, [long]$tokens, [double]$seconds, [bool]$committed, [string]$note) {
    $rec = [ordered]@{ time = (Get-Date).ToString('s'); agent = $agent; label = $label; model = $model; ok = $ok
        tokens = $tokens; seconds = [math]::Round($seconds); committed = $committed; note = $note }
    try { [IO.File]::AppendAllText($RunsLog, ($rec | ConvertTo-Json -Compress) + "`n", (New-Object Text.UTF8Encoding $false)) } catch { }
}
function Get-AgyModel {
    try { return [string]((Get-Content "$env:USERPROFILE\.gemini\antigravity-cli\settings.json" -Raw -Encoding utf8 | ConvertFrom-Json).model) } catch { return '' }
}
function Show-AgyEvent([string]$line) {
    $ev = $null
    try { $ev = $line | ConvertFrom-Json } catch { return }
    $su = $ev.step_update
    if (-not $su) { return }
    if ($su.text_delta -and $su.step_type -eq 'agent_response') {
        Write-Host -NoNewline -ForegroundColor Gray $su.text_delta
        $script:agyMidLine = -not $su.text_delta.EndsWith("`n")
        $script:agyText += $su.text_delta
        if ($script:agyText.Contains("`n") -or $script:agyText.Length -gt 400) { Flush-AgyText }
        return
    }
    if ($su.step_type -ne 'tool' -or -not $su.tool_info) { return }
    if ($su.state -notin 'ACTIVE', 'ERROR') { return }
    Flush-AgyText
    if ($script:agyMidLine) { Write-Host ''; $script:agyMidLine = $false }
    $ti = $su.tool_info
    $prm = $ti.parameters
    $detail = ''
    foreach ($k in 'CommandLine', 'TargetFile', 'AbsolutePath', 'DirectoryPath', 'SearchPath', 'Query', 'Url') {
        if ($prm -and $prm.$k) { $detail = [string]$prm.$k; break }
    }
    if (-not $detail -and $prm) {   # 其他工具：顯示第一個字串參數
        $first = $prm.PSObject.Properties | Where-Object { $_.Value -is [string] -and $_.Value } | Select-Object -First 1
        if ($first) { $detail = "$($first.Name)=$($first.Value)" -replace '\s+', ' ' }
    }
    if ($detail.Length -gt 160) { $detail = $detail.Substring(0, 160) + '…' }
    $stamp = Get-Date -Format 'HH:mm:ss'
    if ($su.state -eq 'ERROR') {
        $msg = ([string]$ti.error.message -split "`n")[0]
        Write-Host -ForegroundColor Red "  [$stamp] ✗ $($ti.name) $detail — $msg"
        Write-Live 'error' "$($ti.name) $detail — $msg"
    } else {
        Write-Host -ForegroundColor Cyan "  [$stamp] → $($ti.name) $detail"
        Write-Live 'tool' "$($ti.name) $detail"
    }
}

function Invoke-Agy([string]$Prompt, [string]$Label, [string]$Model = '', [string]$SettingsPath = $AgySettingsPath) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $log = Join-Path $LogDir "$Label-$stamp.json"
    $errLog = Join-Path $LogDir "$Label-$stamp.stderr.txt"
    $before = Get-Head
    $model = if ($Model) { $Model } else { Get-AgyModel }
    $modelArgs = if ($Model) { @('--model', $Model) } else { @() }
    Write-Log "agy（$Label，$model）開始…"
    Clear-Live
    Write-Live 'start' "agy 開始（$model）"
    $t0 = Get-Date
    $ErrorActionPreference = 'Continue'
    # stream-json：每個步驟一行 JSON（含執行的指令原文與錯誤），最後一行 event=result 與 json 格式相同。
    $lines = @(& agy -p $Prompt --output-format stream-json --mode accept-edits --settings $SettingsPath --print-timeout $AgyTimeout @modelArgs 2>$errLog |
        ForEach-Object { Show-AgyEvent $_; $_ })
    Write-Host ''
    $code = $LASTEXITCODE
    $kept = @($lines | Where-Object { $_ -notmatch '"text_delta"' })   # 逐字輸出不存，日誌才不會太大
    Set-Content -Path $log -Value ($kept -join "`n") -Encoding utf8
    $out = $lines -join "`n"
    $stderr = if (Test-Path $errLog) { (Get-Content $errLog -Raw -Encoding utf8) } else { '' }
    $result = $null
    foreach ($l in $kept) {
        $ev = $null
        try { $ev = $l | ConvertFrom-Json } catch { continue }
        if ($ev.event -eq 'result') { $result = $ev.result }
        elseif ($ev.event -eq 'step_update' -and $ev.step_update.state -eq 'ERROR' -and $ev.step_update.tool_info) {
            $ti = $ev.step_update.tool_info
            $what = if ($ti.parameters.CommandLine) { $ti.parameters.CommandLine } else { $ti.name }
            if ([string]$ti.error.message -match 'denied') { Write-Log "agy 被拒絕：$what（若是正常需要，請調整 autopilot.ps1 的 AgySettings）" }
        }
    }
    $text = ''
    if ($result) {
        $text = [string]$result.response
        if ($result.error) { $text += "`n" + ($result.error | ConvertTo-Json -Compress -Depth 5) }
        if ($result.denied_actions) { Write-Log "agy 這輪因權限被拒而中止（詳見 $log）" }
    } else { $text = $out }
    $committed = ((Get-Head) -ne $before)
    $declared = $text -match '(NOTHING_TO_DO|BLOCKED)'
    $ok = ($code -eq 0) -and $result -and ($result.status -eq 'SUCCESS') -and ($committed -or $declared)
    if (-not $ok -and $result -and $result.status -eq 'SUCCESS' -and -not $committed) {
        Write-Log 'agy 回報完成但沒有產生新的 commit，視為失敗。'
    }
    $denied = [bool]($result -and $result.denied_actions)
    Flush-AgyText
    $tokens = 0
    if ($result -and $result.usage) { $tokens = [long]$result.usage.total_tokens + [long]$result.usage.cache_read_tokens }
    $secs = ((Get-Date) - $t0).TotalSeconds
    $note = if ($denied) { '權限被拒而中止' } elseif ($declared -and -not $committed) { ($text -split "`n" | Where-Object { $_ -match 'NOTHING_TO_DO|BLOCKED' } | Select-Object -Last 1) } else { '' }
    Add-RunRecord 'agy' $Label $model $ok $tokens $secs $committed $note
    Write-Log ("agy（{0}）用量：{1}，{2:N0} token，{3:N0} 秒{4}" -f $Label, $model, $tokens, $secs, $(if ($committed) { '，有新 commit' } else { '' }))
    Write-Live 'end' ("agy 結束：{0}（{1:N0} token，{2:N0} 秒）" -f $(if ($ok) { '完成' } else { '失敗' }), $tokens, $secs)
    return [pscustomobject]@{ Code = $code; IsError = (-not $ok); Text = $text; Raw = ($out + "`n" + $stderr); Log = $log; Agent = 'agy'; Committed = $committed; Denied = $denied; Model = $Model }
}

# 依下一個任務的難度選 agy 的開發模型：只有 TASKS.md 中標〔簡單〕、且沒有待處理審查意見時才用 $AgySimpleModel，
# 其餘（含 [important]、未標記、審查意見、合併衝突）都用 $AgyDevModel。回傳 @(模型, 提示詞)。
$script:forceDevModelOnce = $false
function Get-NextDevTask {
    $text = Get-Content (Join-Path $Root 'docs\TASKS.md') -Raw -Encoding utf8
    $lines = @($text -split "`n" | Where-Object { $_ -match '^\s*- \[[ ~]\]\s*T\d' })
    $lines = if ($Lane) { @($lines | Where-Object { $_ -match "〔支線:$([regex]::Escape($Lane))〕" }) } else { @($lines | Where-Object { $_ -notmatch '〔支線:' }) }
    $cur = @($lines | Where-Object { $_ -match '^\s*- \[~\]' } | Select-Object -First 1)
    $line = if ($cur) { $cur[0] } else { @($lines | Select-Object -First 1)[0] }
    if (-not $line) { return $null }
    return [regex]::Match($line, 'T\d+\.\d+[a-z]?').Value, $line
}
function Select-DevModel {
    $plain = @($AgyDevModel, $TaskPrompt)
    if (-not $AgySimpleModel) { return $plain }
    if ($script:forceDevModelOnce) { $script:forceDevModelOnce = $false; return $plain }
    if (-not $Lane) {
        $open = @(Get-ChildItem (Join-Path $Root 'docs\reviews') -Filter '*.md' -ErrorAction SilentlyContinue |
            Where-Object { (Get-Content $_.FullName -TotalCount 5 -Encoding utf8) -match '^status:\s*open' })
        if ($open) { return $plain }
    }
    if ((git -C $Root status --porcelain 2>$null) -match '^(UU|AA|DU|UD) ') { return $plain }
    $next = Get-NextDevTask
    if (-not $next -or $next[1] -notmatch '〔簡單〕' -or $next[1] -match '\[important\]') { return $plain }
    $id = $next[0]
    $prompt = $TaskPrompt + @"

【這一輪指定任務】這一輪只做 $id（標〔簡單〕的任務，用較輕快的模型）。
若 $id 目前不能做（依賴未完成的成果、需要使用者、或其實比預期複雜很多），不要改做別的任務：什麼都不改，最後一行回報 SKIP $id 並說明原因，腳本下一輪會改用主力模型。
"@
    Write-Log "下一個任務 $id 標〔簡單〕，這一輪用 $AgySimpleModel。"
    return @($AgySimpleModel, $prompt)
}

function Invoke-Developer {
    if ($Dev -eq 'agy') {
        $wait = Get-AgyQuotaWait
        if (-not $wait) {
            $pick = Select-DevModel
            $r = Invoke-Agy $pick[1] 'dev' $pick[0]
            if ($pick[0] -ne $AgyDevModel -and -not $r.Committed -and $r.Text -match 'SKIP\s+T\d') {
                Write-Log "$($pick[0]) 回報 SKIP，下一輪改用 $AgyDevModel。"
                $script:forceDevModelOnce = $true
            }
            return $r
        }
        # Gemini 用完：改用 agy 的 Claude 群組（獨立額度），但留 $AgyClaudeReserve 給審查
        if ($AgyDevFallbackModel -and (Test-AgyGroupAvailable 'Claude' $AgyClaudeReserve)) {
            Write-Log ("Gemini 額度用完（{0} 重置），改用 agy 的 {1} 開發。" -f $wait.ToString('MM-dd HH:mm'), $AgyDevFallbackModel)
            return Invoke-Agy $TaskPrompt 'dev' $AgyDevFallbackModel
        }
        # 最多等一小時就重查：額度可能提早回來（週額度是滾動的），不要一路睡到重置
        $until = @($wait, (Get-Date).AddHours(1)) | Sort-Object | Select-Object -First 1
        Wait-Until $until ("agy 額度用完（{0} 重置，每小時重查）" -f $wait.ToString('MM-dd HH:mm')); return $null
    }
    $before = Get-Head
    $r = Invoke-Claude $TaskPrompt $AllowedTools $DisallowedTools 'acceptEdits' 'dev'
    $r | Add-Member -NotePropertyName Committed -NotePropertyValue ((Get-Head) -ne $before)
    return $r
}

function Get-PendingReviewCount {
    $queue = Join-Path $Root 'docs\reviews\QUEUE.md'
    return ([regex]::Matches((Get-Content $queue -Raw -Encoding utf8), '(?m)^- \[ \] [0-9a-f]{7,40}')).Count
}

# 處理用量上限 / 失敗；回傳 $true 表示這次成功
$script:failStreak = 0
function Complete-Run($r, [string]$what) {
    # 權限被拒的輸出裡常出現 limit 之類的字，不能當成額度用完
    if ($r.IsError -and -not $r.Denied -and ((Test-IsLimit $r.Text) -or (Test-IsLimit $r.Raw))) {
        $reset = $null
        if ($r.Agent -eq 'agy') {
            if ($r.Model -match 'claude') {
                # agy 的 Claude 也撞到上限：一小時內不再用它（開發與審查都是）
                $script:agyReviewBlockedUntil = (Get-Date).AddHours(1)
            } elseif ($AgyDevFallbackModel -and (Test-AgyGroupAvailable 'Claude' $AgyClaudeReserve)) {
                Write-Log "agy 的 Gemini 額度用完（$what），下一輪改用 $AgyDevFallbackModel。"
                return $false
            }
            $reset = Get-AgyQuotaWait -Force
        }
        else { $reset = Get-LimitResetTime ($r.Text + "`n" + $r.Raw) }
        if (-not $reset) { $reset = (Get-Date).AddMinutes(30) }
        Wait-Until $reset "已達用量上限（$what）"
        return $false
    }
    if ($r.IsError) {
        $script:failStreak++
        Write-Log ("{0} 執行失敗（第 {1} 次連續），詳見 {2}" -f $what, $script:failStreak, $r.Log)
        $mins = if ($script:failStreak -ge 5) { 60 } else { 5 * $script:failStreak }
        Wait-Until (Get-Date).AddMinutes($mins) '失敗後重試'
        return $false
    }
    $script:failStreak = 0
    $last = ($r.Text -split "`n" | Where-Object { $_.Trim() } | Select-Object -Last 1)
    Write-Log "$what 完成：$last"
    return $true
}

# main 是否健康：flutter analyze 與 flutter test 都通過。回傳失敗說明，健康則回傳 $null。
function Test-Health {
    $ErrorActionPreference = 'Continue'
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    # GitHub CI 會檢查 dart format；開發者常漏跑，這裡直接排版並自動 commit，省一輪除錯
    if (-not (git status --porcelain -- lib test 2>$null)) {
        & dart format lib test 2>&1 | Out-Null
        $fmt = @(git status --porcelain -- lib test 2>$null)
        if ($fmt) {
            git add -- lib test 2>$null
            git commit -q -m 'Apply dart format so CI formatting check passes' -- lib test 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { Write-Log "dart format 改了 $($fmt.Count) 個檔案，已自動 commit。" }
        }
    }
    Write-Log '檢查 flutter analyze / flutter test…'
    $a = (& flutter analyze 2>&1) -join "`n"; $aCode = $LASTEXITCODE
    Set-Content -Path (Join-Path $LogDir "health-analyze-$stamp.log") -Value $a -Encoding utf8
    if ($aCode -ne 0) { return 'flutter analyze 有問題' }
    $t = (& flutter test 2>&1) -join "`n"; $tCode = $LASTEXITCODE
    Set-Content -Path (Join-Path $LogDir "health-test-$stamp.log") -Value $t -Encoding utf8
    if ($tCode -ne 0) { return 'flutter test 有測試失敗' }
    Write-Log 'analyze / test 都通過。'
    return (Test-AndroidBuild $stamp)
}

# Android APK 建置驗證（使用者 2026-12-14 恢復手機版開發，並授權 C:\star 給 Android 用）。
# 專案路徑含中文，Android Gradle 外掛拒絕建置（BLOCKERS B13），所以在純英文路徑的 worktree C:\star（detached）建：
# 把它切到目前 HEAD 再 flutter build apk --debug。只有 HEAD 從上次成功後動到 App 相關檔案才建。
$AndroidDir = 'C:\star'
function Test-AndroidBuild([string]$stamp) {
    if ($Lane -or -not (Test-Path (Join-Path $AndroidDir '.git'))) { return $null }
    $ErrorActionPreference = 'Continue'
    $head = (git rev-parse HEAD 2>$null | Out-String).Trim()
    $okFile = Join-Path $LogDir 'apk-ok.txt'
    $last = if (Test-Path $okFile) { (Get-Content $okFile -Raw).Trim() } else { '' }
    if ($last -eq $head) { return $null }
    if ($last) {
        $changed = @(git diff --name-only $last $head -- android lib assets hook native pubspec.yaml pubspec.lock 2>$null)
        if (-not $changed) { Set-Content -Path $okFile -Value $head -Encoding ascii; return $null }
    }
    Write-Log '在 C:\star 建置 Android APK（debug）…'
    git -C $AndroidDir checkout -q --detach --force $head 2>$null
    Push-Location $AndroidDir
    try { $o = (& flutter build apk --debug 2>&1) -join "`n"; $code = $LASTEXITCODE } finally { Pop-Location }
    Set-Content -Path (Join-Path $LogDir "health-apk-$stamp.log") -Value $o -Encoding utf8
    if ($code -ne 0) { return 'Android APK 建置失敗（C:\star，紀錄在 logs/autopilot/health-apk-*.log）' }
    Set-Content -Path $okFile -Value $head -Encoding ascii
    Write-Log 'Android APK 建置通過。'
    return $null
}

function Invoke-Debug([string]$why) {
    if (-not $useDebug) { return }
    Write-Log "改派 Claude 除錯：$why"
    $prompt = $DebugPromptBase + "`n本次原因：$why。相關紀錄在 logs/autopilot/（最新的 health-*.log 或 dev-*.json）。"
    $r = Invoke-Claude $prompt ($AllowedTools + @('Read(logs/**)')) $DisallowedTools 'acceptEdits' 'debug'
    if (Complete-Run $r 'Claude 除錯') { $script:failStreak = 0 }
}

# GitHub CI 在 Linux 跑，可能抓到本機 Windows 測不出的問題（例如把 C:/ 路徑當絕對路徑）。
# 每輪開頭看 main 最新一次 CI：已完成且失敗、而且這個 commit 還沒處理過，就把失敗紀錄存下來改派 Claude 除錯。
$CiCheckedFile = Join-Path $LogDir 'ci-checked.txt'
function Test-RemoteCI {
    if ($Lane -or $Once -or -not $useDebug -or -not (Get-Command gh -ErrorAction SilentlyContinue)) { return }
    $ErrorActionPreference = 'Continue'
    try { $runs = @(((& gh run list --branch main --workflow CI -L 1 --json databaseId,headSha,status,conclusion 2>$null) -join "`n") | ConvertFrom-Json) } catch { return }
    if (-not $runs -or $runs[0].status -ne 'completed' -or $runs[0].conclusion -ne 'failure') { return }
    $sha = [string]$runs[0].headSha
    $seen = if (Test-Path $CiCheckedFile) { (Get-Content $CiCheckedFile -Raw).Trim() } else { '' }
    if ($sha -eq $seen) { return }
    Set-Content -Path $CiCheckedFile -Value $sha -Encoding ascii
    $log = Join-Path $LogDir ('health-ci-{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $lines = @(& gh run view $runs[0].databaseId --log-failed 2>$null) | Where-Object { $_ -notmatch '✅' }
    Set-Content -Path $log -Value (@($lines | Select-Object -Last 400) -join "`n") -Encoding utf8
    Invoke-Debug ("GitHub CI（Linux）在 commit {0} 失敗，失敗紀錄在 {1}。本機 Windows 可能測不出來：找出平台差異並修好，讓 CI 在 Linux 也通過" -f $sha.Substring(0, 7), $log)
}

# agy 某個模型群組（例如 'Claude'）的每週與 5 小時額度是否都還有（≥ 3%）。查不到時當作沒有。
$script:agyReviewBlockedUntil = [datetime]::MinValue
function Test-AgyGroupAvailable([string]$match, [double]$reserve = 0.03) {
    if ($match -match 'Claude' -and (Get-Date) -lt $script:agyReviewBlockedUntil) { return $false }
    $ErrorActionPreference = 'Continue'
    try { $u = ((& agy usage --json 2>$null) -join "`n") | ConvertFrom-Json } catch { return $false }
    if (-not $u -or -not $u.command -or -not $u.command.data) { return $false }
    $g = $u.command.data.groups | Where-Object { $_.name -match $match } | Select-Object -First 1
    if (-not $g) { return $false }
    foreach ($b in $g.buckets) { if ([double]$b.remaining_fraction -lt $reserve) { return $false } }
    return $true
}

# agy 審查者只能改 docs/reviews/：檢查這一輪的 commit 與工作區，越界的改動一律還原（revert 是新 commit，不改寫歷史）。
function Get-DirtyLines { $ErrorActionPreference = 'Continue'; return @(git status --porcelain --untracked-files=all) }
function Assert-ReviewScope([string]$before, [string[]]$dirtyBefore) {
    $ErrorActionPreference = 'Continue'
    $ok = $true
    $head = Get-Head
    if ($head -ne $before) {
        $outside = @(git diff --name-only "$before..$head" | Where-Object { $_ -and $_ -notlike 'docs/reviews/*' })
        if ($outside.Count -gt 0) {
            Write-Log ("agy 審查者改到 docs/reviews 以外的檔案，撤銷這輪的 commit：{0}" -f ($outside -join ', '))
            git revert --no-edit "$before..$head" 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { git revert --abort 2>&1 | Out-Null; Write-Log '撤銷失敗，請人工檢查 git log。' }
            $ok = $false
        }
    }
    foreach ($line in (Get-DirtyLines)) {
        $path = $line.Substring(3).Trim('"')
        if ($path -like 'docs/reviews/*') { continue }
        if ($dirtyBefore -contains $line) { continue }   # 審查前就存在的改動（開發者留下的）不動
        Write-Log "agy 審查者留下 docs/reviews 以外的未提交改動，還原：$path"
        if ($line.StartsWith('??')) { Remove-Item -LiteralPath (Join-Path $Root $path) -Force -ErrorAction SilentlyContinue }
        else { git restore --staged --worktree -- $path 2>&1 | Out-Null }
        $ok = $false
    }
    return $ok
}

$script:openReviewTried = ''
function Get-OpenReviewNames {
    return @(Get-ChildItem (Join-Path $Root 'docs\reviews') -Filter '*.md' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notin 'README.md', 'QUEUE.md', 'REVIEWER.md', 'MILESTONES.md' } |
        Where-Object { (Get-Content $_.FullName -Raw -Encoding utf8) -match '(?m)^status:\s*open' } |
        ForEach-Object { $_.Name } | Sort-Object)
}
function Invoke-Review {
    if (-not $useReview) { return }
    $n = Get-PendingReviewCount
    if ($Dev -eq 'claude' -and -not $ReviewOnly) {
        # 審查並同時修改。改不了而留著 open 的意見只試一次，避免每輪重試空耗額度
        $open = (Get-OpenReviewNames) -join ','
        $newOpen = $open -and ($open -ne $script:openReviewTried)
        if ($n -eq 0 -and -not $newOpen) { return }
        $before = Get-Head
        Write-Log "審查者（$ClaudeModel，審查並同時修改）檢查 $n 個 commit…"
        $r = Invoke-Claude $ReviewFixPrompt $AllowedTools $DisallowedTools 'acceptEdits' 'review'
        if (Complete-Run $r '審查') { $script:openReviewTried = (Get-OpenReviewNames) -join ',' }
        Save-ReviewFiles
        if ((Get-Head) -ne $before -and (git diff --name-only $before HEAD -- . ':(exclude)docs' 2>$null)) {
            $bad = if ($useDebug) { Test-Health } else { $null }
            if ($bad) { Invoke-Debug "審查者修改後 $bad" }
        }
        return
    }
    if ($n -eq 0) { return }
    if ($AgyReviewModel -and (Get-Command agy -ErrorAction SilentlyContinue) -and (Test-AgyGroupAvailable 'Claude')) {
        Write-Log "審查者（agy $AgyReviewModel，不佔 Claude Pro 額度）檢查 $n 個 commit…"
        $before = Get-Head
        $dirty = Get-DirtyLines
        $r = Invoke-Agy $AgyReviewPrompt 'review' $AgyReviewModel $AgyReviewSettingsPath
        $inScope = Assert-ReviewScope $before $dirty
        if (-not $r.IsError -and $inScope) { return }
        if ((Test-IsLimit $r.Text) -or (Test-IsLimit $r.Raw)) {
            $script:agyReviewBlockedUntil = (Get-Date).AddHours(1)
            Write-Log 'agy 的 Claude 額度用完，這次改用 Claude Code 審查。'
        } else {
            Write-Log "agy 審查沒有完成（詳見 $($r.Log)），改用 Claude Code 審查。"
        }
        if ((Get-PendingReviewCount) -eq 0) { return }
    }
    Write-Log "審查者（Claude Code）檢查 $(Get-PendingReviewCount) 個 commit…"
    $r = Invoke-Claude $ReviewPrompt $ReviewAllowedTools $ReviewDisallowedTools 'default' 'review'
    [void](Complete-Run $r '審查')
    Save-ReviewFiles
}

# 審查者寫好的審查檔若因權限沒 commit，由腳本補 commit（只 commit docs/reviews，不動其他檔案）。
# 不補的話 QUEUE.md 一直是未提交的改動，主線合併支線會一直失敗。
function Save-ReviewFiles {
    $ErrorActionPreference = 'Continue'
    $dirty = @(git status --porcelain -- docs/reviews 2>$null)
    if (-not $dirty) { return }
    git add -- docs/reviews 2>$null
    git commit -q -m 'Record review results left uncommitted by the reviewer' -- docs/reviews 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Log "審查檔有 $($dirty.Count) 個沒 commit，已由腳本補 commit。" }
}

# ---------- 拆任務：主線沒有任務時，請 agy 把下一個「待…細拆」的階段拆成小任務 ----------
$PlanPrompt = @'
【拆任務】docs/TASKS.md 已經沒有主線可做的任務（只剩支線任務或被阻擋的任務）。
請依 docs/PROJECT_PLAN.md（§6 階段表、§4 各模組規格）與 docs/design/DESIGN.md，把 TASKS.md 中下一個標著「待…細拆」的階段
（目前是「P2 v1.0」）拆成小任務，寫回 TASKS.md 該段落：取代「（待 P1 完成後細拆）」字樣，保留原本的範圍說明。規則：
- 每個任務一次可做完（程式 + 測試 + 文件），編號 T2.1、T2.2…，依相依順序排；寫清楚範圍與完成條件。
- 挑 2～3 個彼此不相依、也不依賴其他未完成任務的任務，在編號後標〔支線:名稱〕（小寫英文，例如 solar、spectrum、weather），讓支線能同時開發。
- Android 專屬的任務（APK、簽章、Android 權限、上架）標 [!] 並註明「手機版暫緩」（AGENTS.md 規則 14）。
- 太陽觀測、帳號／雲端／隱私／API 金鑰、發布、資料庫結構相關的任務，行尾加 [important]。
- 範圍小、照既有模式就能做完、不碰演算法與資料結構的任務（例如單一畫面、文件與教學內容、字串、小幅調整），在編號後標〔簡單〕，腳本會改用較輕快、較省額度的模型開發。使用者希望能省就省：除了演算法核心、資料結構、跨多個模組的大改與 [important] 任務，其餘都標〔簡單〕。[important] 任務不可標〔簡單〕。
- 需要使用者的帳號、金鑰或決定才能做的，標 [!] 並寫進 docs/BLOCKERS.md。不要猜。
- 這次只改 docs/TASKS.md（必要時 docs/BLOCKERS.md），DEVLOG 最上方加一段說明拆了什麼；不要寫程式。
完成後 git add 這幾個檔案並 git commit（英文訊息說明 why）。最後一行回報：PLANNED <新任務數> 或 NOTHING_TO_PLAN。
'@
# 只剩被阻擋的任務時：把不需要使用者的部分拆出來先做（使用者 2026-12-14：需要我但我不在時，先做不衝突的其他部分直到沒有剩餘）
$UnblockPrompt = @'
【拆出可做的部分】docs/TASKS.md 主線已經沒有可直接做的任務，只剩標 [!] 的被阻擋任務（原因見 docs/BLOCKERS.md）。使用者不在，不要等。
請逐一看每個 [!] 任務：把不需要使用者就能完成的部分（介面與抽象層、假實作與測試、離線可做的邏輯、文件、設定檔範本、說明使用者要怎麼做的步驟）
拆成新的 [ ] 任務，放在原任務前面；原任務只留下真正需要使用者的那一步，維持 [!]。規則同 AGENTS.md 與 docs/ARCHITECTURE.md §5：
不要猜帳號、金鑰或個人資料；不要改產品範圍；Android 專屬任務照常（APK 由腳本在 C:\star 建）。
這次只改 docs/TASKS.md（必要時 docs/BLOCKERS.md），DEVLOG 最上方加一段標題含「〔調整〕」；不要寫程式。完成後 git commit（英文訊息）。
最後一行回報：PLANNED <新任務數> 或 NOTHING_TO_PLAN（全部都只能等使用者）。
'@
$script:planTriedAt = [datetime]::MinValue
function Invoke-Planner {
    # 回傳 $true 表示拆出了新任務；同一段時間內失敗過就 3 小時內不再試，避免空轉耗額度
    if ($Lane -or $Dev -ne 'agy') { return $false }
    if (((Get-Date) - $script:planTriedAt).TotalHours -lt 3) { return $false }
    $tasks = Get-Content (Join-Path $Root 'docs\TASKS.md') -Raw -Encoding utf8
    $prompt = if ($tasks -match '待[^\n]*細拆') { $PlanPrompt } elseif ($tasks -match '(?m)^\s*- \[!\]') { $UnblockPrompt } else { $null }
    if (-not $prompt) { return $false }
    if (Get-AgyQuotaWait) { return $false }
    $script:planTriedAt = Get-Date
    Write-Log $(if ($prompt -eq $PlanPrompt) { '主線沒有任務了：請 agy 把下一個階段拆成小任務。' } else { '主線只剩被阻擋的任務：請 agy 把不需要使用者的部分拆出來先做。' })
    $r = Invoke-Agy $prompt 'plan' $AgyDevModel
    $n = Get-OpenTaskCount
    Write-Log $(if ($n -gt 0) { "拆任務完成，主線有 $n 個可做的任務。" } else { '拆任務沒有產生主線任務。' })
    return ($n -gt 0)
}

# ---------- Gemini 跨模型審查（只在 -Dev claude 時；agy 開發時開發與審查本來就是不同模型） ----------
$gemini = Get-Command gemini -ErrorAction SilentlyContinue
$useGemini = $GeminiReview -and $useReview -and ($Dev -eq 'claude') -and $gemini -and $env:GEMINI_API_KEY
$QueuePath = Join-Path $Root 'docs\reviews\QUEUE.md'
$MilestonePath = Join-Path $Root 'docs\reviews\MILESTONES.md'
$GeminiInput = Join-Path $Root 'docs\reviews\_gemini_input'

function Get-ImportantPending {
    $q = Get-Content $QueuePath -Raw -Encoding utf8
    return [regex]::Matches($q, '(?m)^- \[.\] ([0-9a-f]{7,40})[^\r\n]*\[important\][^\r\n]*$') |
        Where-Object { $_.Value -notmatch 'gemini:' } | ForEach-Object { $_.Groups[1].Value }
}

function Get-UnreviewedMilestones {
    $t = Get-Content (Join-Path $Root 'docs\TASKS.md') -Raw -Encoding utf8
    $done = if (Test-Path $MilestonePath) { Get-Content $MilestonePath -Raw -Encoding utf8 } else { '' }
    $sections = [regex]::Split($t, '(?m)^(?=## )')
    foreach ($s in $sections) {
        $m = [regex]::Match($s, '^## (P\d+)')
        if (-not $m.Success) { continue }
        $all = [regex]::Matches($s, '(?m)^\s*-\s\[(.)\]')
        if ($all.Count -eq 0) { continue }
        if (@($all | Where-Object { $_.Groups[1].Value -ne 'x' }).Count -gt 0) { continue }
        if ($done -notmatch "(?m)^- $($m.Groups[1].Value)\b") { $m.Groups[1].Value }
    }
}

function Invoke-Gemini([string]$Prompt, [string]$Label) {
    # 回傳：ok / limit / error。執行後自動還原 Gemini 在 docs/reviews/ 以外的任何改動。
    $ErrorActionPreference = 'Continue'
    $before = @(git status --porcelain --untracked-files=all | ForEach-Object { $_.Substring(3) })
    $gArgs = @('-p', $Prompt)
    $gHelp = (& gemini --help 2>&1) -join "`n"
    if ($gHelp -match '--approval-mode') { $gArgs += @('--approval-mode', 'auto_edit') }
    Write-Log "Gemini（$Label）開始…"
    $out = (& gemini @gArgs 2>&1) -join "`n"
    $code = $LASTEXITCODE
    Set-Content -Path (Join-Path $LogDir ("gemini-$Label-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))) -Value $out -Encoding utf8

    foreach ($line in @(git status --porcelain --untracked-files=all)) {
        $p = $line.Substring(3)
        if ($p -like 'docs/reviews/*' -or $before -contains $p) { continue }
        Write-Log "警告：Gemini 改動了審查範圍外的檔案，已還原：$p"
        if ($line.StartsWith('??')) { Remove-Item -LiteralPath (Join-Path $Root $p) -Force -ErrorAction SilentlyContinue }
        else { git restore --source=HEAD --staged --worktree -- $p }
    }
    if ($out -match '(?i)(\b429\b|quota|RESOURCE_EXHAUSTED|rate.?limit)') { Write-Log 'Gemini 額度用完，下次再審。'; return 'limit' }
    if ($code -ne 0) { Write-Log "Gemini 執行失敗（exit $code）"; return 'error' }
    return 'ok'
}

function Save-GeminiReviews([string]$msg) {
    $ErrorActionPreference = 'Continue'
    Remove-Item -Recurse -Force $GeminiInput -ErrorAction SilentlyContinue
    git add docs/reviews 2>$null
    git commit -q -m $msg 2>$null | Out-Null
}

function Invoke-GeminiIfImportant {
    if (-not $useGemini) { return }
    $today = Get-Date -Format 'yyyy-MM-dd'

    $commits = @(Get-ImportantPending)
    if ($commits.Count -gt 0) {
        New-Item -ItemType Directory -Force $GeminiInput | Out-Null
        foreach ($c in $commits) { git show --stat --patch $c | Set-Content -Path (Join-Path $GeminiInput "$c.diff") -Encoding utf8 }
        $list = ($commits | ForEach-Object { "- $_ → docs/reviews/$today-$($_.Substring(0,7))-gemini.md" }) -join "`n"
        $prompt = @"
你是 Star Note的跨模型審查者（Gemini）。開發與第一輪審查都由 Claude 完成，你的價值是找出 Claude 可能共同忽略的盲點。
先讀 docs/reviews/REVIEWER.md、docs/reviews/README.md、AGENTS.md、docs/design/DESIGN.md。
以下 commit 被標為重要，變更內容在 docs/reviews/_gemini_input/<commit>.diff，也可以讀取專案中任何相關檔案了解上下文；
同一 commit 的 Claude 審查檔在 docs/reviews/ 中（檔名含 commit 前 7 碼），請避免重複，專注在它沒發現的問題。
每個 commit 寫一份審查檔，路徑如下（照 README 格式，reviewer: gemini；有需修正的問題 status: open，否則 status: resolved 並註明無問題）：
$list
只能在 docs/reviews/ 底下建立或修改檔案，不要修改任何其他檔案。
"@
        $r = Invoke-Gemini $prompt 'important'
        if ($r -eq 'ok') {
            $q = Get-Content $QueuePath -Raw -Encoding utf8
            foreach ($c in $commits) {
                $f = "$today-$($c.Substring(0,7))-gemini.md"
                if (Test-Path (Join-Path $Root "docs\reviews\$f")) {
                    $q = [regex]::Replace($q, "(?m)^(- \[.\] $c[^\r\n]*)$", "`$1 gemini: $f")
                }
            }
            [IO.File]::WriteAllText($QueuePath, $q, (New-Object Text.UTF8Encoding $false))
        }
        Save-GeminiReviews 'Add Gemini cross-model review notes'
        if ($r -eq 'limit') { return }
    }

    foreach ($phase in @(Get-UnreviewedMilestones)) {
        New-Item -ItemType Directory -Force $GeminiInput | Out-Null
        git log --stat -n 200 | Set-Content -Path (Join-Path $GeminiInput 'git-log.txt') -Encoding utf8
        $file = "docs/reviews/$today-$phase-milestone-gemini.md"
        $prompt = @"
你是 Star Note的跨模型審查者（Gemini）。專案的 $phase 階段剛全部完成，請做一次整體審查。
先讀 docs/reviews/REVIEWER.md、docs/reviews/README.md、AGENTS.md、docs/PROJECT_PLAN.md、docs/design/DESIGN.md、docs/TASKS.md，
再瀏覽 lib/、test/ 等程式碼；近期 commit 紀錄在 docs/reviews/_gemini_input/git-log.txt。
從資深工程師與產品設計師角度審查：架構、天文計算正確性與測試、太陽安全、隱私、介面是否有 AI 味、多語系、可維護性，
並確認 $phase 的完成標準（見 PROJECT_PLAN §6）是否真的達成。依嚴重度排序，每項附檔案位置與建議改法。
寫成 $file（照 README 格式，reviewer: gemini，status: open；若完全沒有問題則 resolved）。
只能在 docs/reviews/ 底下建立或修改檔案，不要修改任何其他檔案。
"@
        $r = Invoke-Gemini $prompt "milestone-$phase"
        if ($r -eq 'ok' -and (Test-Path (Join-Path $Root $file))) {
            if (-not (Test-Path $MilestonePath)) { Set-Content $MilestonePath "# 已完成 Gemini 整體審查的階段`n" -Encoding utf8 }
            Add-Content $MilestonePath "- $phase $file" -Encoding utf8
        }
        Save-GeminiReviews "Add Gemini milestone review for $phase"
        if ($r -ne 'ok') { return }
    }
}

# ---------- 與 GitHub 同步（由腳本執行，AI 本身不能 push；只做一般 pull/push，絕不強制覆蓋） ----------
function Sync-Remote {
    # git 會把一般進度訊息寫到 stderr；PS 5.1 在 Stop 模式下會把它當成致命錯誤而結束整個腳本
    $ErrorActionPreference = 'Continue'
    if ($Lane) { return }
    if (-not (git remote 2>$null | Select-String -SimpleMatch 'origin')) { return }
    if (Test-Path (Join-Path (git rev-parse --git-dir) 'MERGE_HEAD')) { return }
    $branch = ((git rev-parse --abbrev-ref HEAD 2>$null) -join '').Trim()
    git fetch -q origin $branch 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Log '從 GitHub 取得最新進度失敗（下一輪再試）。'; return }
    $behind = ((git rev-list --count "HEAD..origin/$branch" 2>$null) -join '').Trim()
    if (-not $behind -or $behind -eq '0') { return }
    $out = (git merge --ff-only "origin/$branch" 2>&1) -join "`n"
    if ($LASTEXITCODE -eq 0) { Write-Log "已從 GitHub 同步 $behind 個 commit。"; return }
    $out = (git merge --no-edit "origin/$branch" 2>&1) -join "`n"
    if ($LASTEXITCODE -eq 0) { Write-Log "已合併 GitHub 上的 $behind 個 commit。"; return }
    git merge --abort 2>$null | Out-Null
    Write-Log "從 GitHub 合併時有衝突或工作區有未提交改動，已取消（需要人工處理）：$out"
}

function Push-Remote {
    $ErrorActionPreference = 'Continue'
    if (-not (git remote 2>$null | Select-String -SimpleMatch 'origin')) { return }
    $out = (git push origin HEAD 2>&1) -join "`n"
    if ($LASTEXITCODE -eq 0) { Write-Log '已上傳到 GitHub。' }
    else { Write-Log "上傳 GitHub 失敗（下一輪先同步再試）：$out" }
}

# ---------- 多線合併（舊；一般 merge，絕不 reset / 強制） ----------
function Sync-Lanes {
    $ErrorActionPreference = 'Continue'
    if (Test-Path (Join-Path (git rev-parse --git-dir) 'MERGE_HEAD')) {
        return   # 上一輪留下未完成的合併，交給開發者處理
    }
    if ($Lane) {
        if ((git rev-list --count 'HEAD..main') -eq '0') { return }
        $out = (git merge --no-edit main 2>&1) -join "`n"
        if ($LASTEXITCODE -eq 0) { Write-Log '已合併 main 到支線。' }
        else { Write-Log '合併 main 時有衝突，這一輪由開發者解決。' }
        return
    }
    foreach ($b in @(git for-each-ref --format='%(refname:short)' 'refs/heads/lane/')) {
        if ((git rev-list --count "HEAD..$b") -eq '0') { continue }
        $out = (git merge --no-edit $b 2>&1) -join "`n"
        if ($LASTEXITCODE -eq 0) { Write-Log "已合併支線 $b。" }
        else {
            git merge --abort 2>$null
            Write-Log "合併支線 $b 有衝突，已取消；支線下一輪會先合併 main 解決。"
        }
    }
}

# ---------- 主迴圈 ----------
# 主線沒事做時，把還有未完成任務、但沒在跑的支線開起來（不然主線等支線、支線沒人開，整個停住）
function Start-PendingLanes {
    if ($Lane) { return }
    $text = Get-Content (Join-Path $Root 'docs\TASKS.md') -Raw -Encoding utf8
    # 只開「目前階段」（未完成任務中最小的 T<n>）的支線，v1.0 前不跨進 P3 以後
    $phase = @([regex]::Matches($text, '(?m)^\s*- \[[ ~!]\]\s*T(\d)\.') | ForEach-Object { [int]$_.Groups[1].Value } | Sort-Object | Select-Object -First 1)
    if (-not $phase) { return }
    $names = @([regex]::Matches($text, "(?m)^\s*- \[[ ~]\]\s*T$($phase[0])\.[^\n]*〔支線:([a-z0-9-]+)〕") | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
    $todo = @($names | Where-Object {
        $pf = Join-Path $Root ".lanes\$_\logs\autopilot\autopilot-$_.pid"
        $alive = $false
        if (Test-Path $pf) {
            $lanePid = (Get-Content $pf -Raw).Trim()
            if ($lanePid -match '^\d+$') { $alive = [bool](Get-Process -Id ([int]$lanePid) -ErrorAction SilentlyContinue) }
        }
        -not $alive
    })
    if (-not $todo) { return }
    $until = (Get-Date).AddHours(12).ToString('yyyy-MM-dd HH:mm')
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'start-lanes.ps1') -Names ($todo -join ',') -Until $until | Out-Null
    Write-Log "主線沒有可做的任務，開支線 $($todo -join '、')（到 $until）。"
}

$who = if ($Lane) { "支線 $Lane" } elseif ($ReviewOnly) { '只審查' } else { "主線（開發：$Dev）" }
$extras = @(); if ($useReview) { $extras += '審查' }; if ($useDebug) { $extras += '除錯' }
Write-Log ("自動接力啟動（{0}；Claude：{1}；專案：{2}）。建立 scripts\STOP 檔案即可停止。" -f $who, ($(if ($extras) { $extras -join '、' } else { '不使用' })), $Root)
$done = 0
$untilTime = if ($Until) { [datetime]::Parse($Until) } else { [datetime]::MaxValue }
if ($Canary) {
    $beats = 0
    while (-not (Test-Path $StopFile)) {
        if ((Get-Date) -ge $untilTime) { Write-Log "已到預定結束時間 $Until，結束。"; break }
        $beats++
        Write-Log ("心跳 #{0}（canary：不做事，只確認無人時仍在執行）" -f $beats)
        Wait-Until (Get-Date).AddMinutes(10) 'canary 心跳間隔'
    }
    Write-Log '自動接力已停止（canary）。'
    Remove-Item $PidFile -ErrorAction SilentlyContinue
    exit 0
}
while (-not (Test-Path $StopFile)) {
    if ((Get-Date) -ge $untilTime) { Write-Log "已到預定結束時間 $Until，結束。"; break }
    Restart-IfScriptChanged
  try {
    Sync-Remote
    Sync-Lanes
    Test-RemoteCI

    if ($ReviewOnly) {
        $before = Get-Head
        Invoke-Review
        $bad = if ($useDebug) { Test-Health } else { $null }
        if ($bad) { Invoke-Debug "main 上 $bad" }
        if ((Get-Head) -ne $before) { Push-Remote }
        if ($Once) { break }
        Wait-Until (Get-Date).AddMinutes(30) '等待下一批待審 commit'
        continue
    }

    if ((Get-OpenTaskCount) -eq 0) {
        Invoke-Review; Invoke-GeminiIfImportant
        if (Invoke-Planner) { Push-Remote; continue }
        Push-Remote
        if ($Once) { break }
        Wait-Until (Get-Date).AddHours(1) '沒有可做的任務，等待你處理 docs/BLOCKERS.md 或新增任務'
        continue
    }

    # Claude 開發時，還沒處理的審查意見先由審查者（Opus）改好，再讓開發者（Sonnet）做新任務
    if ($Dev -eq 'claude' -and -not $Lane -and (Get-OpenReviewNames)) { Invoke-Review }

    $r = Invoke-Developer
    if (-not $r) { if ($Once) { break } else { continue } }   # 在等額度
    if (-not (Complete-Run $r '開發')) {
        # 因權限被拒而中止不是程式問題，Claude 修不了，不改派除錯
        if ($useDebug -and $script:failStreak -ge $DebugAfter -and -not $r.Denied) {
            Invoke-Debug "開發者（$Dev）連續 $($script:failStreak) 次失敗或沒有產生 commit"
            Push-Remote
        }
        if ($Once) { break } else { continue }
    }
    $done++

    if ($r.Committed -and $useDebug) {
        $bad = Test-Health
        if ($bad) { Invoke-Debug "開發者 commit 後 $bad" }
    }
    if ($Once -or ($done % $ReviewEvery -eq 0)) { Invoke-Review; Invoke-GeminiIfImportant }
    Push-Remote
    if ($Once) { break }
    if ($r.Text -match 'NOTHING_TO_DO') {
        Start-PendingLanes
        Wait-Until (Get-Date).AddHours(1) '沒有可做的任務'
    }
  } catch {
    # 任何意外錯誤都記下來並稍後重試，不讓整條線默默停掉
    Write-Log "意外錯誤（5 分鐘後重試）：$($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)"
    if ($Once) { break }
    Start-Sleep -Seconds 300
  }
}
Write-Log '自動接力已停止。'
if (Test-Path $StopFile) { Remove-Item $StopFile }
Remove-Item $PidFile -ErrorAction SilentlyContinue
