<#
.SYNOPSIS
  Stargazer's Notebook 自動接力開發（Claude Code 開發 + Gemini CLI 審查）。

.DESCRIPTION
  無限迴圈：
    1. 呼叫 Claude Code（無頭模式）完成 docs/TASKS.md 的下一個任務（每個任務一個新對話，狀態都存在檔案裡）。
    2. 遇到用量上限：解析「resets 3:45pm」之類的重置時間並等待；解析不到就每 30 分鐘重試。
    3. 每完成幾個任務，若有 Gemini CLI，就請它審查 docs/reviews/QUEUE.md 中未審的 commit。
    4. 沒有可做的任務（全部完成或都被阻擋）時，每小時檢查一次，等你處理 docs/BLOCKERS.md。
  停止：在 scripts 資料夾建立名為 STOP 的檔案（New-Item scripts\STOP），目前的任務完成後就會停止。

.PARAMETER MaxTurns
  每個任務 Claude 最多的回合數（安全上限）。
.PARAMETER ReviewEvery
  每完成幾個 Claude 任務做一次 Gemini 審查。
.PARAMETER NoReview
  不使用 Gemini 審查。
.PARAMETER Once
  只跑一個任務就結束（測試用）。
#>
[CmdletBinding()]
param(
    [int]$MaxTurns = 150,
    [int]$ReviewEvery = 2,
    [switch]$NoReview,
    [switch]$Once
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$LogDir = Join-Path $Root 'logs\autopilot'
New-Item -ItemType Directory -Force $LogDir | Out-Null
$StopFile = Join-Path $PSScriptRoot 'STOP'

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

# ---------- 前置檢查 ----------
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    throw '找不到 claude 指令。請先依 docs/COLLABORATION.md 安裝 Claude Code CLI 並登入。'
}
$claudeHelp = (& claude --help 2>&1) -join "`n"
$hasPromptsFlag = $claudeHelp -match '--permission-prompts'
$gemini = Get-Command gemini -ErrorAction SilentlyContinue
$useReview = (-not $NoReview) -and $gemini
if (-not $NoReview -and -not $gemini) { Write-Log '未安裝 Gemini CLI，略過自動審查。' }

# Claude 在無人值守時「允許」使用的工具（其餘一律拒絕，不會卡住等人按允許）。
# 刻意不包含：git push、刪除整個資料夾、修改權限設定。
$AllowedTools = @(
    'Read', 'Edit', 'Write', 'Glob', 'Grep', 'WebSearch', 'WebFetch',
    'Bash(flutter *)', 'Bash(dart *)',
    'Bash(git status*)', 'Bash(git diff*)', 'Bash(git log*)', 'Bash(git show*)',
    'Bash(git add *)', 'Bash(git commit *)', 'Bash(git mv *)', 'Bash(git rm *)',
    'Bash(git restore *)', 'Bash(git stash*)', 'Bash(git branch*)', 'Bash(git switch *)',
    'Bash(python *)', 'Bash(py *)', 'Bash(pip install *)', 'Bash(python -m pip install *)',
    'Bash(cmake *)', 'Bash(ls *)', 'Bash(cat *)', 'Bash(head *)', 'Bash(tail *)',
    'Bash(mkdir *)', 'Bash(cp *)', 'Bash(mv *)', 'Bash(wc *)', 'Bash(find *)', 'Bash(grep *)', 'Bash(sed *)',
    'Bash(curl *)',
    'PowerShell(flutter *)', 'PowerShell(dart *)', 'PowerShell(Get-ChildItem*)', 'PowerShell(Get-Content*)'
)
$DisallowedTools = @('Bash(git push*)', 'Bash(rm -rf*)', 'Bash(git reset --hard*)', 'Bash(git clean*)')

$TaskPrompt = @'
你是 Stargazer's Notebook（觀星手帖）的開發者，現在是無人值守的自動開發模式，沒有人會回覆你。
請嚴格依照 CLAUDE.md 的「自動開發規則」：
1. 先處理 docs/reviews/ 中 status: open 的審查意見（若有）。
2. 否則完成 docs/TASKS.md 中下一個 [ ] 任務。
3. 完成後更新 TASKS.md、DEVLOG.md、reviews/QUEUE.md，並 git commit。
4. 需要使用者本人處理的事（安裝、帳號、金鑰、授權同意、決策）寫進 docs/BLOCKERS.md，把任務標 [!]，然後結束。
只做一個任務，完成並 commit 後就結束這次執行。最後用一行回報：DONE <任務編號> 或 BLOCKED <任務編號> 或 NOTHING_TO_DO。
'@

$ReviewPrompt = @'
你是 Stargazer's Notebook 的程式碼審查者。請閱讀 docs/reviews/README.md 了解流程與格式，
以及 CLAUDE.md、docs/design/DESIGN.md 了解專案規範。
待審的變更已匯出在 docs/reviews/.pending/ 資料夾（每個 commit 一個 .diff 檔）。
請逐一審查，把意見寫成 docs/reviews/<今天日期>-<commit>.md（照 README 的格式，status: open, reviewer: gemini），
沒有問題也要寫一份並註明「無問題」且 status: resolved。
完成後在 docs/reviews/QUEUE.md 把對應行改成 [x] 並附上審查檔名。
只能修改 docs/reviews/ 底下的檔案，不要修改任何程式碼。
'@

function Get-OpenTaskCount {
    $t = Get-Content (Join-Path $Root 'docs\TASKS.md') -Raw -Encoding utf8
    $open = ([regex]::Matches($t, '(?m)^\s*-\s\[( |~)\]')).Count
    $rev = 0
    Get-ChildItem (Join-Path $Root 'docs\reviews') -Filter '*.md' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notin 'README.md', 'QUEUE.md' } |
        ForEach-Object { if ((Get-Content $_.FullName -Raw -Encoding utf8) -match '(?m)^status:\s*open') { $rev++ } }
    return $open + $rev
}

function Get-LimitResetTime([string]$text) {
    # 例：「You've hit your session limit · resets 3:45pm」「resets Mon 12:00am」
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
    return $text -match '(?i)(hit your .{0,20}limit|usage limit|rate.?limit|\b429\b|limiting requests|overloaded)'
}

function Invoke-ClaudeTask {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $log = Join-Path $LogDir "claude-$stamp.json"
    $cArgs = @('-p', $TaskPrompt, '--output-format', 'json', '--max-turns', "$MaxTurns",
        '--permission-mode', 'acceptEdits',
        '--allowedTools') + $AllowedTools + @('--disallowedTools') + $DisallowedTools
    if ($hasPromptsFlag) { $cArgs += @('--permission-prompts', 'none') }
    Write-Log 'Claude 開始一個任務…'
    $out = (& claude @cArgs 2>&1) -join "`n"
    $code = $LASTEXITCODE
    Set-Content -Path $log -Value $out -Encoding utf8
    $result = $null
    try { $result = $out | ConvertFrom-Json } catch { }
    $text = if ($result -and $result.result) { [string]$result.result } else { $out }
    $isErr = ($code -ne 0) -or ($result -and $result.is_error)
    return [pscustomobject]@{ Code = $code; IsError = $isErr; Text = $text; Raw = $out; Log = $log }
}

function Invoke-GeminiReview {
    $queue = Join-Path $Root 'docs\reviews\QUEUE.md'
    $pending = [regex]::Matches((Get-Content $queue -Raw -Encoding utf8), '(?m)^- \[ \] ([0-9a-f]{7,40})')
    if ($pending.Count -eq 0) { return }
    $dir = Join-Path $Root 'docs\reviews\.pending'
    New-Item -ItemType Directory -Force $dir | Out-Null
    foreach ($p in $pending) {
        $c = $p.Groups[1].Value
        git show --stat --patch $c | Set-Content -Path (Join-Path $dir "$c.diff") -Encoding utf8
    }
    Write-Log ("Gemini 審查 {0} 個 commit…" -f $pending.Count)
    $gHelp = (& gemini --help 2>&1) -join "`n"
    $gArgs = @('-p', $ReviewPrompt)
    if ($gHelp -match '--approval-mode') { $gArgs += @('--approval-mode', 'auto_edit') }
    $out = (& gemini @gArgs 2>&1) -join "`n"
    Set-Content -Path (Join-Path $LogDir ("gemini-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))) -Value $out -Encoding utf8
    Remove-Item -Recurse -Force $dir -ErrorAction SilentlyContinue
    git add docs/reviews 2>$null
    git commit -m "Add automated review notes (Gemini)" 2>$null | Out-Null
}

# ---------- 主迴圈 ----------
Write-Log "自動接力啟動（專案：$Root）。建立 scripts\STOP 檔案即可停止。"
$done = 0; $failStreak = 0
while (-not (Test-Path $StopFile)) {
    if ((Get-OpenTaskCount) -eq 0) {
        Wait-Until (Get-Date).AddHours(1) '沒有可做的任務，等待你處理 docs/BLOCKERS.md 或新增任務'
        continue
    }

    $r = Invoke-ClaudeTask
    if ($r.IsError -and ((Test-IsLimit $r.Text) -or (Test-IsLimit $r.Raw))) {
        $reset = Get-LimitResetTime ($r.Text + "`n" + $r.Raw)
        if (-not $reset) { $reset = (Get-Date).AddMinutes(30) }
        Wait-Until $reset '已達用量上限'
        continue
    }
    if ($r.IsError) {
        $failStreak++
        Write-Log ("Claude 執行失敗（第 {0} 次連續），詳見 {1}" -f $failStreak, $r.Log)
        $mins = if ($failStreak -ge 5) { 60 } else { 5 * $failStreak }
        Wait-Until (Get-Date).AddMinutes($mins) '失敗後重試'
        continue
    }

    $failStreak = 0; $done++
    $last = ($r.Text -split "`n" | Where-Object { $_.Trim() } | Select-Object -Last 1)
    Write-Log "Claude 完成：$last"
    if ($last -match 'NOTHING_TO_DO') { Wait-Until (Get-Date).AddHours(1) '沒有可做的任務' }

    if ($useReview -and ($done % $ReviewEvery -eq 0)) {
        try { Invoke-GeminiReview } catch { Write-Log "Gemini 審查失敗：$($_.Exception.Message)" }
    }
    if ($Once) { break }
}
Write-Log '自動接力已停止。'
if (Test-Path $StopFile) { Remove-Item $StopFile }
