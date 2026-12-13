<#
.SYNOPSIS
  停止自動接力（主線與所有支線）。

.DESCRIPTION
  預設：建立 STOP 檔，讓自動接力在目前的步驟做完後停下（agy 正在做的任務可能還要幾十分鐘）。
  -Now：立刻結束自動接力和它開的 agy / claude / flutter 程序。工作區可能留下未提交的改動，
        下次開工的 agy 會看到並接著處理（不會被丟棄）。
  -LanesOnly：只停支線（.lanes\ 底下），主線繼續。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1
  powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1 -Now
  powershell -ExecutionPolicy Bypass -File scripts\stop-autopilot.ps1 -LanesOnly
#>
param([switch]$Now, [switch]$LanesOnly)
$Root = Split-Path -Parent $PSScriptRoot

function Get-LivePid([string]$pidFile) {
    if (-not (Test-Path $pidFile)) { return $null }
    $t = (Get-Content $pidFile -Raw).Trim()
    if ($t -notmatch '^\d+$') { return $null }
    $p = Get-CimInstance Win32_Process -Filter "ProcessId=$t" -ErrorAction SilentlyContinue
    if ($p -and $p.CommandLine -like '*autopilot.ps1*') { return [int]$t }
    return $null
}

# 停一條線。$dir 是那條線的專案根目錄（主線或 .lanes\<名稱>）
function Stop-Line([string]$dir, [string]$pidName, [string]$label) {
    $pidFile = Join-Path $dir "logs\autopilot\$pidName"
    $stopFile = Join-Path $dir 'scripts\STOP'
    $id = Get-LivePid $pidFile
    if (-not $id) {
        Write-Host "$label：沒有在執行。"
        Remove-Item $pidFile -ErrorAction SilentlyContinue
        return
    }
    if (-not $Now) {
        New-Item -ItemType File -Force $stopFile | Out-Null
        Write-Host "$label：已排定停止（PID $id），目前的步驟做完後停下。要立刻停止請加 -Now。"
        return
    }
    # 用 Windows 內建的 taskkill /T 結束整棵子程序樹（只動這棵樹；不自己走 ParentProcessId，PID 重複使用可能形成循環）
    $out = (& taskkill.exe /PID $id /T /F 2>&1) -join "`n"
    $n = ([regex]::Matches($out, '(?m)^SUCCESS')).Count
    Remove-Item $pidFile -ErrorAction SilentlyContinue
    Remove-Item $stopFile -ErrorAction SilentlyContinue
    $time = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -Path (Join-Path $dir 'logs\autopilot\autopilot.log') -Value "[$time] 已由 stop-autopilot.ps1 -Now 立刻停止（結束 $n 個程序）。" -Encoding utf8
    Write-Host "$label：已立刻停止（PID $id，共結束 $n 個程序）。工作區可能有未提交的改動，下次開工的 agy 會接著處理。"
}

if (-not $LanesOnly) { Stop-Line $Root 'autopilot.pid' '主線' }
$lanesDir = Join-Path $Root '.lanes'
if (Test-Path $lanesDir) {
    foreach ($lane in Get-ChildItem $lanesDir -Directory) {
        Stop-Line $lane.FullName "autopilot-$($lane.Name).pid" "支線 $($lane.Name)"
    }
}
