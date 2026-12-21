<#
.SYNOPSIS
  多開支線，同時用 agy 開發幾個互不相干的任務（額度多的時候用）。

.DESCRIPTION
  每條支線在自己的 git worktree（.lanes\<名稱>，分支 lane/<名稱>）跑 autopilot.ps1 -Lane <名稱>，
  只做 docs/TASKS.md 中標有〔支線:<名稱>〕的任務。主線每輪會把 lane/* 合併回 main，審查與除錯只在主線做。
  所有線共用同一份 agy 額度，所以會用得比較快。
  -Until：到這個時間後，各支線做完手上這輪就自己結束（預設今天 23:59）。
  停止：scripts\stop-autopilot.ps1 -LanesOnly（只停支線）或 stop-autopilot.ps1（全部停）。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\start-lanes.ps1 -Names timeline,icon
#>
param(
    [string[]]$Names = @(),
    [string]$Until = '',
    [switch]$Canary   # 開「不做事」的測試線 canary：只寫心跳，不呼叫 AI；預設跑到明天中午
)
if ($Canary) {
    $Names = @('canary')
    if (-not $Until) { $Until = (Get-Date).Date.AddDays(1).AddHours(12).ToString('yyyy-MM-dd HH:mm') }
}
if (-not $Until) { $Until = Get-Date -Format 'yyyy-MM-dd 23:59' }
if (-not $Names) { Write-Host '請用 -Names 指定支線名稱，或用 -Canary。'; exit 1 }
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$tasks = Get-Content (Join-Path $Root 'docs\TASKS.md') -Raw -Encoding utf8
$Names = @($Names | ForEach-Object { $_ -split '[,\s]+' } | Where-Object { $_ })   # powershell -File 傳進來的是一整串 a,b

foreach ($n in $Names) {
    if ($n -notmatch '^[a-z0-9-]+$') { Write-Host "支線名稱只能用小寫英文、數字與 -：$n"; continue }
    if (-not $Canary -and $tasks -notmatch "〔支線:$n〕") { Write-Host "TASKS.md 裡沒有標〔支線:$n〕的任務，略過 $n。"; continue }
    $wt = Join-Path $Root ".lanes\$n"
    if (-not (Test-Path $wt)) {
        $ErrorActionPreference = 'Continue'
        $exists = git -C $Root rev-parse --verify --quiet "refs/heads/lane/$n"
        if ($exists) { git -C $Root worktree add $wt "lane/$n" 2>&1 | Out-Null }
        else { git -C $Root worktree add -b "lane/$n" $wt main 2>&1 | Out-Null }
        $ErrorActionPreference = 'Stop'
        if (-not (Test-Path $wt)) { Write-Host "建立 worktree 失敗：$wt"; continue }
        Write-Host "已建立支線 worktree：.lanes\$n（分支 lane/$n）"
    }
    $pidFile = Join-Path $wt "logs\autopilot\autopilot-$n.pid"
    if (Test-Path $pidFile) {
        $id = (Get-Content $pidFile -Raw).Trim()
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$id" -ErrorAction SilentlyContinue
        if ($p -and $p.CommandLine -like '*autopilot.ps1*') { Write-Host "支線 $n 已經在執行（PID $id）。"; continue }
    }
    Remove-Item (Join-Path $wt 'scripts\STOP') -ErrorAction SilentlyContinue
    $taskName = "StarNote-Autopilot-Lane-$n"
    $argList = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $wt 'scripts\autopilot.ps1')`" -Dev claude -Lane $n -Until `"$Until`""
    if ($Canary) { $argList += ' -Canary' }
    $action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ("`"$(Join-Path $PSScriptRoot 'run-hidden.vbs')`" powershell.exe " + $argList) -WorkingDirectory $wt
    $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
    Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal -Settings $settings `
        -Description "Star Note 支線 $n（由 scripts\start-lanes.ps1 啟動）" -Force | Out-Null
    Start-ScheduledTask -TaskName $taskName
    Write-Host "已啟動支線 $n（到 $Until 為止）。"
}
