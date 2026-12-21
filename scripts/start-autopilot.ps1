<#
.SYNOPSIS
  在背景（不開視窗）啟動自動接力（scripts/autopilot.ps1）。

.DESCRIPTION
  給使用者、agy 或 Claude 在對話中執行。視窗由 Windows 工作排程（StarNote-Autopilot-Run）開啟，
  所以呼叫它的 agy / Claude 對話結束、或 SSH 斷線，自動接力都會繼續跑。
  - 已經在跑就不會重複啟動。
  - 桌機必須有人登入 Windows（視窗要開在登入的桌面上）。
  - 不開視窗（使用者多半遠端，視窗只會佔資源）；進度看狀態網頁 http://127.0.0.1:8765/ 或 logs\autopilot\autopilot.log。
  停止：scripts\stop-autopilot.ps1；查看狀態：scripts\autopilot-status.ps1。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\start-autopilot.ps1
  powershell -ExecutionPolicy Bypass -File scripts\start-autopilot.ps1 -Once
#>
param(
    [ValidateSet('agy', 'claude')][string]$Dev = 'claude',
    [switch]$Once,
    [switch]$NoReview,
    [switch]$NoDebug
)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$LogDir = Join-Path $Root 'logs\autopilot'
New-Item -ItemType Directory -Force $LogDir | Out-Null
$PidFile = Join-Path $LogDir 'autopilot.pid'
$StopFile = Join-Path $PSScriptRoot 'STOP'
$TaskName = 'StarNote-Autopilot-Run'

function Get-RunningPid {
    if (-not (Test-Path $PidFile)) { return $null }
    $id = (Get-Content $PidFile -Raw).Trim()
    if ($id -notmatch '^\d+$') { return $null }
    $p = Get-CimInstance Win32_Process -Filter "ProcessId=$id" -ErrorAction SilentlyContinue
    if ($p -and $p.CommandLine -like '*autopilot.ps1*') { return [int]$id }
    return $null
}

$running = Get-RunningPid
if ($running) {
    if (Test-Path $StopFile) {
        Write-Host "自動接力正在執行（PID $running），但已排定停止（scripts\STOP 存在）。已取消停止，會繼續跑。"
        Remove-Item $StopFile
    } else {
        Write-Host "自動接力已經在執行（PID $running），不重複啟動。"
    }
    exit 0
}
if (Test-Path $StopFile) { Remove-Item $StopFile }   # 上次留下的停止檔，不清掉會一啟動就停

$argList = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot 'autopilot.ps1')`" -Dev $Dev"
if ($Once) { $argList += ' -Once' }
if ($NoReview) { $argList += ' -NoReview' }
if ($NoDebug) { $argList += ' -NoDebug' }

$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ("`"$(Join-Path $PSScriptRoot 'run-hidden.vbs')`" powershell.exe " + $argList) -WorkingDirectory $Root
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $TaskName -Action $action -Principal $principal -Settings $settings `
    -Description 'Star Note 自動接力（由 scripts\start-autopilot.ps1 手動啟動，沒有自動觸發條件）' -Force | Out-Null
Start-ScheduledTask -TaskName $TaskName

for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    $running = Get-RunningPid
    if ($running) { break }
}
if ($running) {
    $mode = if ($Once) { '只跑一輪' } else { '持續執行' }
    Write-Host "已啟動自動接力（$mode，開發：$Dev，PID $running）。在背景執行，進度看狀態網頁。"
    Write-Host '查看狀態：scripts\autopilot-status.ps1；停止：scripts\stop-autopilot.ps1'
    try { & (Join-Path $PSScriptRoot 'start-dashboard.ps1') } catch { Write-Host "狀態網頁沒有啟動：$_" }
} else {
    Write-Host '30 秒內沒有看到自動接力啟動。可能原因：桌機目前沒有人登入 Windows（視窗必須開在登入的桌面上），'
    Write-Host '或腳本啟動時出錯。請看 logs\autopilot\autopilot.log，或在桌機上直接執行 scripts\autopilot.ps1 查看錯誤。'
    exit 1
}
