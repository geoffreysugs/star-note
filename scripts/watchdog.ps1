<#
.SYNOPSIS
  看門狗：不開發、不耗 AI 額度，只確認自動接力在使用者離開後能自己一直跑下去。

.DESCRIPTION
  由工作排程 StarNote-Watchdog 每 10 分鐘執行一次（登入 Windows 時也會跑一次）。每次：
  1. 檢查主線與每條支線：程序是否還在、最後一次動作距今多久、目前階段。
  2. 意外結束（不是使用者停止、也不是到了預定結束時間）就自動重新啟動那條線。
     「使用者停止」的判斷：scripts\STOP 存在，或紀錄最後一行是「已停止 / 立刻停止 / 預定結束時間」。
  3. 狀態網頁沒回應就重新啟動網頁。
  4. 寫一行 JSON 到 logs\autopilot\watchdog.jsonl（狀態網頁的「自主運行檢查」讀這個）。
  長時間沒有動作（超過 -StaleMinutes 且不是在等額度／等重試）只記警告，不強制結束——agy 跑大任務本來就可能很久。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\watchdog.ps1 -Install     # 排程每 10 分鐘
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
if ($Install) {
    $arg = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg -WorkingDirectory $Root
    $every = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 10)
    $logon = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
    $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -StartWhenAvailable
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger @($every, $logon) -Principal $principal `
        -Settings $settings -Description 'Star Note 看門狗：每 10 分鐘確認自動接力還在跑，意外結束就重啟（不耗 AI 額度）' -Force | Out-Null
    Write-Host '已排程看門狗：每 10 分鐘檢查一次，登入時也會檢查。'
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

$rec = [ordered]@{
    time = (Get-Date).ToString('s'); lines = $lines; web = $web; web_action = $webAction
    unpushed = if ($ahead -match '^\d+$') { [int]$ahead } else { $null }
    head = ((git -C $Root rev-parse --short HEAD 2>$null) -join '').Trim()
}
[IO.File]::AppendAllText((Join-Path $LogDir 'watchdog.jsonl'), ($rec | ConvertTo-Json -Compress -Depth 4) + "`n", (New-Object Text.UTF8Encoding $false))
