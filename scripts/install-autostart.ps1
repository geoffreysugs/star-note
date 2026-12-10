<#
  （選用）把自動接力註冊成 Windows 工作排程：登入後自動啟動、當機後自動重啟。
  移除：Unregister-ScheduledTask -TaskName 'StargazersNotebook-Autopilot' -Confirm:$false
#>
$script = Join-Path $PSScriptRoot 'autopilot.ps1'
$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$script`"" `
    -WorkingDirectory (Split-Path -Parent $PSScriptRoot)
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$settings = New-ScheduledTaskSettingsSet -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 5) `
    -ExecutionTimeLimit ([TimeSpan]::Zero) -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName 'StargazersNotebook-Autopilot' -Action $action -Trigger $trigger `
    -Settings $settings -Description "Stargazer's Notebook 自動開發接力" -Force
Write-Host '已註冊。下次登入會自動啟動；現在要啟動可執行：Start-ScheduledTask -TaskName StargazersNotebook-Autopilot'
