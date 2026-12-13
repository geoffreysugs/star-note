<#
.SYNOPSIS
  看門狗：不開發、不耗 AI 額度，只確認自動接力在使用者離開後能自己一直跑下去。

.DESCRIPTION
  由工作排程 StarNote-Watchdog 在每次 agy 額度重置後（5 小時與每週，Gemini 與 Claude）執行，登入 Windows 時也會跑一次；每次跑完自己排下一次。每次：
  1. 檢查主線與每條支線：程序是否還在、最後一次動作距今多久、目前階段。
  2. 意外結束（不是使用者停止、也不是到了預定結束時間）就自動重新啟動那條線。
     「使用者停止」的判斷：scripts\STOP 存在，或紀錄最後一行是「已停止 / 立刻停止 / 預定結束時間」。
  3. 狀態網頁沒回應就重新啟動網頁。
  4. 寫一行 JSON 到 logs\autopilot\watchdog.jsonl（狀態網頁的「自主運行檢查」讀這個）。
  長時間沒有動作（超過 -StaleMinutes 且不是在等額度／等重試）只記警告，不強制結束——agy 跑大任務本來就可能很久。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\watchdog.ps1 -Install     # 排程：每次額度重置後
  powershell -ExecutionPolicy Bypass -File scripts\watchdog.ps1              # 手動檢查一次
  powershell -ExecutionPolicy Bypass -File scripts\watchdog.ps1 -Uninstall
#>
param([switch]$Install, [switch]$Uninstall, [int]$StaleMinutes = 90)
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
$LogDir = Join-Path $Root 'logs\autopilot'
New-Item -ItemType Directory -Force $LogDir | Out-Null
$TaskName = 'StarNote-Watchdog'

if ($Uninstall) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    Write-Host '已移除看門狗排程。'
    exit 0
}
# 下一次檢查時間：agy 各額度（Gemini / Claude，5 小時 / 每週）中最近的重置時間再加 3 分鐘；
# 查不到（額度沒用過就沒有重置時間）就 5 小時後。使用者要求只在額度重置時檢查，不要每 10 分鐘跑。
function Get-NextCheck {
    $next = (Get-Date).AddHours(5)
    try {
        $u = ((& agy usage --json 2>$null) -join "`n") | ConvertFrom-Json
        foreach ($g in $u.command.data.groups) {
            foreach ($b in $g.buckets) {
                if (-not $b.reset_time) { continue }
                $t = ([datetime]::Parse($b.reset_time, [Globalization.CultureInfo]::InvariantCulture,
                        [Globalization.DateTimeStyles]::AdjustToUniversal -bor [Globalization.DateTimeStyles]::AssumeUniversal)).ToLocalTime().AddMinutes(3)
                if ($t -gt (Get-Date).AddMinutes(5) -and $t -lt $next) { $next = $t }
            }
        }
    } catch { }
    # 使用者要求：兩次重置之間多檢查一次。上一次排的若已是「中間檢查」，這次就排到重置；
    # 否則距離重置超過 1 小時就先排在中間點。
    $prevKind = ''
    try {
        $last = Get-Content (Join-Path $LogDir 'watchdog.jsonl') -Tail 1 -ErrorAction Stop | ConvertFrom-Json
        $prevKind = [string]$last.next_kind
    } catch { }
    $gap = $next - (Get-Date)
    if ($prevKind -ne 'mid' -and $gap.TotalMinutes -gt 60) {
        return [pscustomobject]@{ At = (Get-Date).AddMinutes($gap.TotalMinutes / 2); Kind = 'mid' }
    }
    return [pscustomobject]@{ At = $next; Kind = 'reset' }
}
function Register-Watchdog([datetime]$at) {
    $arg = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ("`"$(Join-Path $PSScriptRoot 'run-hidden.vbs')`" powershell.exe " + $arg) -WorkingDirectory $Root
    $once = New-ScheduledTaskTrigger -Once -At $at
    $logon = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
    $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -StartWhenAvailable
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger @($once, $logon) -Principal $principal `
        -Settings $settings -Description 'Star Note 看門狗：每次 agy 額度重置後、兩次重置中間與登入時檢查自動接力，意外結束就重啟（不耗 AI 額度）' -Force | Out-Null
}
if ($Install) {
    $at = (Get-NextCheck).At
    Register-Watchdog $at
    Write-Host ("已排程看門狗：每次額度重置後與兩次重置的中間各檢查一次（下一次 {0}），登入時也會檢查。" -f $at.ToString('MM-dd HH:mm'))
    exit 0
}

function Get-LivePid([string]$pidFile) {
    if (-not (Test-Path $pidFile)) { return $null }
    $t = (Get-Content $pidFile -Raw).Trim()
    if ($t -notmatch '^\d+$') { return $null }
    $p = Get-CimInstance Win32_Process -Filter "ProcessId=$t" -ErrorAction SilentlyContinue
    if ($p -and $p.CommandLine -like '*autopilot.ps1*') { return [int]$t }
    return $null
}

# 一條線的狀態。$untilText：支線的預定結束時間（主線為空）
function Test-Line([string]$name, [string]$dir, [string]$pidName, [string]$untilText) {
    $ld = Join-Path $dir 'logs\autopilot'
    $log = Join-Path $ld 'autopilot.log'
    $last = if (Test-Path $log) { Get-Content $log -Tail 1 -Encoding utf8 } else { '' }
    $id = Get-LivePid (Join-Path $ld $pidName)
    # 最後一次動作：autopilot.log 或 live.log 最近一次寫入
    $times = @($log, (Join-Path $ld 'live.log')) | Where-Object { Test-Path $_ } | ForEach-Object { (Get-Item $_).LastWriteTime }
    $lastAct = if ($times) { ($times | Sort-Object -Descending | Select-Object -First 1) } else { $null }
    $idleMin = if ($lastAct) { [int]((Get-Date) - $lastAct).TotalMinutes } else { -1 }
    $waiting = $last -match '等待到'
    $r = [ordered]@{ name = $name; running = [bool]$id; pid = $id; idle_min = $idleMin; action = ''; note = '' }
    if ($id) {
        if (-not $waiting -and $idleMin -gt $StaleMinutes) { $r.note = "已經 $idleMin 分鐘沒有新動作（可能在跑很久的建置或測試）" }
        return $r
    }
    $stopped = (Test-Path (Join-Path $dir 'scripts\STOP')) -or ($last -match '已停止|立刻停止|預定結束時間|只跑一輪')
    $expired = $untilText -and ((Get-Date) -ge [datetime]::Parse($untilText))
    if ($stopped -or $expired) { $r.note = if ($expired) { '已過預定結束時間' } else { '使用者已停止' }; return $r }
    if (-not $last) { $r.note = '從未啟動'; return $r }
    # 意外結束 → 重啟
    $r.action = 'restart'
    $r.note = "意外結束（紀錄最後一行：$($last.Substring(0, [Math]::Min(80, $last.Length)))）"
    $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -Path $log -Value "[$stamp] 看門狗發現自動接力意外結束，重新啟動。" -Encoding utf8
    return $r
}

$lines = @()
$main = Test-Line 'main' $Root 'autopilot.pid' ''
if ($main.action -eq 'restart') {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'start-autopilot.ps1') | Out-Null
}
$lines += $main
foreach ($lane in @(Get-ChildItem (Join-Path $Root '.lanes') -Directory -ErrorAction SilentlyContinue)) {
    $task = Get-ScheduledTask -TaskName "StarNote-Autopilot-Lane-$($lane.Name)" -ErrorAction SilentlyContinue
    if (-not $task) { continue }
    $m = [regex]::Match([string]$task.Actions[0].Arguments, '-Until "([^"]+)"')
    $until = if ($m.Success) { $m.Groups[1].Value } else { '' }
    $r = Test-Line $lane.Name $lane.FullName "autopilot-$($lane.Name).pid" $until
    if ($r.action -eq 'restart') { Start-ScheduledTask -TaskName $task.TaskName }
    $lines += $r
}

# 狀態網頁
$web = $false
try { $web = [bool](Invoke-RestMethod 'http://127.0.0.1:8765/api/ping' -TimeoutSec 5).ok } catch { }
$webAction = ''
if (-not $web -and (Get-ScheduledTask -TaskName 'StarNote-Dashboard' -ErrorAction SilentlyContinue)) {
    Start-ScheduledTask -TaskName 'StarNote-Dashboard'; $webAction = 'restart'
}

# 上傳：本機比 GitHub 多幾個 commit
$ahead = ((git -C $Root rev-list --count '@{u}..HEAD' 2>$null) -join '').Trim()

$nextCheck = Get-NextCheck
if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) { Register-Watchdog $nextCheck.At }

$rec = [ordered]@{
    time = (Get-Date).ToString('s'); lines = $lines; web = $web; web_action = $webAction
    next_check = $nextCheck.At.ToString('s'); next_kind = $nextCheck.Kind
    unpushed = if ($ahead -match '^\d+$') { [int]$ahead } else { $null }
    head = ((git -C $Root rev-parse --short HEAD 2>$null) -join '').Trim()
}
[IO.File]::AppendAllText((Join-Path $LogDir 'watchdog.jsonl'), ($rec | ConvertTo-Json -Compress -Depth 4) + "`n", (New-Object Text.UTF8Encoding $false))
