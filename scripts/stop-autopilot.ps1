<#
.SYNOPSIS
  停止自動接力。

.DESCRIPTION
  預設：建立 scripts\STOP，讓自動接力在目前的步驟做完後停下（agy 正在做的任務可能還要幾十分鐘）。
  -Now：立刻結束自動接力和它開的 agy / claude / flutter 程序。工作區可能留下未提交的改動，
        下次開工的 agy 會看到並接著處理（不會被丟棄）。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1
  powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1 -Now
#>
param([switch]$Now)
$Root = Split-Path -Parent $PSScriptRoot
$PidFile = Join-Path $Root 'logs\autopilot\autopilot.pid'
$StopFile = Join-Path $PSScriptRoot 'STOP'

$id = $null
if (Test-Path $PidFile) {
    $t = (Get-Content $PidFile -Raw).Trim()
    if ($t -match '^\d+$') {
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$t" -ErrorAction SilentlyContinue
        if ($p -and $p.CommandLine -like '*autopilot.ps1*') { $id = [int]$t }
    }
}
if (-not $id) {
    Write-Host '自動接力目前沒有在執行。'
    Remove-Item $PidFile -ErrorAction SilentlyContinue
    exit 0
}

if (-not $Now) {
    New-Item -ItemType File -Force $StopFile | Out-Null
    Write-Host "已排定停止：自動接力（PID $id）會在目前的步驟做完後停下。要立刻停止請加 -Now。"
    exit 0
}

# 立刻停止：用 Windows 內建的 taskkill /T 結束自動接力和它的整棵子程序樹（只動這棵樹）。
# （不自己遞迴走 ParentProcessId：PID 會被重複使用，可能形成循環而卡住。）
$out = (& taskkill.exe /PID $id /T /F 2>&1) -join "`n"
$n = ([regex]::Matches($out, '(?m)^SUCCESS')).Count
Remove-Item $PidFile -ErrorAction SilentlyContinue
Remove-Item $StopFile -ErrorAction SilentlyContinue
$time = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
Add-Content -Path (Join-Path $Root 'logs\autopilot\autopilot.log') -Value "[$time] 已由 stop-autopilot.ps1 -Now 立刻停止（結束 $n 個程序）。" -Encoding utf8
Write-Host "已立刻停止自動接力（PID $id，共結束 $n 個程序）。"
Write-Host '工作區可能有未提交的改動，用 git status 查看；下次開工的 agy 會接著處理。'
