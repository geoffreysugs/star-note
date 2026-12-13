<#
.SYNOPSIS
  啟動「開發狀態網頁」（tool/dashboard/server.py），開在 http://127.0.0.1:8765/ 。

.DESCRIPTION
  用 Windows 工作排程（StarNote-Dashboard）在背景執行，不開視窗；之後每次登入 Windows 也會自動啟動。
  網頁只讀：顯示自動接力在做什麼、agy 額度、任務進度、git、審查與紀錄，不能用它控制任何東西。
  預設只有這台電腦能開（遠端桌面連回來時在桌機的瀏覽器打開即可）。
  -Lan：讓同一個區域網路的其他裝置也能開（沒有登入保護，只在信任的家用網路使用；Windows 防火牆可能會詢問）。
  -Remove：移除排程並關掉網頁。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\start-dashboard.ps1
#>
param([int]$Port = 8765, [switch]$Lan, [switch]$Remove)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$TaskName = 'StarNote-Dashboard'
$Url = "http://127.0.0.1:$Port/"

function Test-Dashboard {
    try { return [bool](Invoke-RestMethod "${Url}api/ping" -TimeoutSec 3).ok } catch { return $false }
}
function Stop-Dashboard {
    Get-CimInstance Win32_Process -Filter "Name='pythonw.exe' OR Name='python.exe'" |
        Where-Object { $_.CommandLine -like '*dashboard*server.py*' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

if ($Remove) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    Stop-Dashboard
    Write-Host '已移除狀態網頁的排程並關閉網頁。'
    exit 0
}

$py = Join-Path $Root 'tool\.venv\Scripts\pythonw.exe'
if (-not (Test-Path $py)) { $py = Join-Path $Root 'tool\.venv\Scripts\python.exe' }
$argList = "`"$(Join-Path $Root 'tool\dashboard\server.py')`" --port $Port"
if ($Lan) { $argList += ' --lan' }

$action = New-ScheduledTaskAction -Execute $py -Argument $argList -WorkingDirectory $Root
$trigger = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings `
    -Description 'Star Note 開發狀態網頁（只讀，http://127.0.0.1:8765/）' -Force | Out-Null

if ($Lan -or -not (Test-Dashboard)) {
    Stop-Dashboard          # 換模式（例如加上 -Lan）時先關掉舊的
    Start-ScheduledTask -TaskName $TaskName
    for ($i = 0; $i -lt 15 -and -not (Test-Dashboard); $i++) { Start-Sleep -Seconds 1 }
}
if (Test-Dashboard) {
    Write-Host "狀態網頁已開：$Url （登入 Windows 時會自動啟動）"
    if ($Lan) { Write-Host "區域網路內其他裝置：http://<這台電腦的 IP>:$Port/" }
} else {
    Write-Host '狀態網頁沒有啟動成功。可以手動執行看錯誤：tool\.venv\Scripts\python tool\dashboard\server.py'
    exit 1
}
