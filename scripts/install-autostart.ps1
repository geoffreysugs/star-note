<#
  （選用）把自動接力註冊成 Windows 工作排程：登入後自動啟動、當機後自動重啟。
  支線：在支線的 worktree 執行本腳本並加 -Lane <名稱>，例如 .lanes\data\scripts\install-autostart.ps1 -Lane data
  移除：Unregister-ScheduledTask -TaskName 'StarNote-Autopilot' -Confirm:$false（支線為 StarNote-Autopilot-<名稱>）
  -Dev agy|claude、-ReviewOnly 會原樣傳給 autopilot.ps1（預設 -Dev claude：Claude Sonnet 5.6 開發、Opus 5.6 審查並修改）。
#>
param([string]$Lane = '', [ValidateSet('agy', 'claude')][string]$Dev = 'claude', [switch]$ReviewOnly)
$script = Join-Path $PSScriptRoot 'autopilot.ps1'
$taskName = if ($Lane) { "StarNote-Autopilot-$Lane" } else { 'StarNote-Autopilot' }
$laneArg = if ($Lane) { " -Lane $Lane" } else { '' }
$laneArg += " -Dev $Dev"
if ($ReviewOnly) { $laneArg += ' -ReviewOnly' }
$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$script`"$laneArg" `
    -WorkingDirectory (Split-Path -Parent $PSScriptRoot)
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$settings = New-ScheduledTaskSettingsSet -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 5) `
    -ExecutionTimeLimit ([TimeSpan]::Zero) -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger `
    -Settings $settings -Description "Star Note 自動開發接力 $laneArg" -Force
Write-Host "已註冊。下次登入會自動啟動；現在要啟動可執行：Start-ScheduledTask -TaskName $taskName"
