<#
.SYNOPSIS
  查看自動接力與專案的狀態（只讀，不改任何東西）。適合遠端或在 agy / Claude 對話中執行。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\autopilot-status.ps1
  powershell -ExecutionPolicy Bypass -File scripts\autopilot-status.ps1 -Lines 40
#>
param([int]$Lines = 15)
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$LogDir = Join-Path $Root 'logs\autopilot'
$PidFile = Join-Path $LogDir 'autopilot.pid'

Write-Host '== 自動接力 =='
$id = $null
if (Test-Path $PidFile) {
    $t = (Get-Content $PidFile -Raw).Trim()
    if ($t -match '^\d+$') {
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$t" -ErrorAction SilentlyContinue
        if ($p -and $p.CommandLine -like '*autopilot.ps1*') { $id = $t; $since = $p.CreationDate }
    }
}
if ($id) {
    Write-Host "執行中（PID $id，啟動於 $($since.ToString('MM-dd HH:mm'))）"
    $kids = @(Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq [int]$id -and $_.Name -match 'agy|claude|node|flutter|dart' })
    if ($kids) { Write-Host ('目前子程序：' + (($kids | ForEach-Object { $_.Name }) -join '、')) }
} else { Write-Host '沒有在執行' }
if (Test-Path (Join-Path $PSScriptRoot 'STOP')) { Write-Host '已排定停止（scripts\STOP 存在）' }

Write-Host ''
Write-Host "== 最近紀錄（autopilot.log 最後 $Lines 行）=="
$log = Join-Path $LogDir 'autopilot.log'
if (Test-Path $log) { Get-Content $log -Tail $Lines -Encoding utf8 } else { Write-Host '（還沒有紀錄）' }

Write-Host ''
Write-Host '== 專案 =='
git fetch -q origin 2>$null | Out-Null
Write-Host ((git status -sb 2>$null | Select-Object -First 1) -join '')
$dirty = @(git status --porcelain 2>$null).Count
Write-Host "未提交的檔案：$dirty"
Write-Host '最近 commit：'
git log -n 5 --format='  %h %ad %s' --date=format:'%m-%d %H:%M' 2>$null
$tasks = Get-Content (Join-Path $Root 'docs\TASKS.md') -Encoding utf8
$doing = @($tasks | Where-Object { $_ -match '^\s*-\s\[~\]' })
$next = $tasks | Where-Object { $_ -match '^\s*-\s\[ \]' -and $_ -notmatch '〔支線:' } | Select-Object -First 1
if ($doing) { Write-Host ('進行中：' + ($doing[0].Trim() -replace '^-\s\[~\]\s*', '')) }
if ($next) { $n = $next.Trim() -replace '^-\s\[ \]\s*', ''; if ($n.Length -gt 80) { $n = $n.Substring(0, 80) + '…' }; Write-Host "下一個：$n" }
$open = @(Get-ChildItem (Join-Path $Root 'docs\reviews') -Filter '*.md' | Where-Object { $_.Name -notin 'README.md', 'QUEUE.md', 'REVIEWER.md' } |
    Where-Object { (Get-Content $_.FullName -Raw -Encoding utf8) -match '(?m)^status:\s*open' })
Write-Host "open 審查意見：$($open.Count)$(if ($open) { '（' + (($open | ForEach-Object { $_.BaseName }) -join '、') + '）' })"
$pending = ([regex]::Matches((Get-Content (Join-Path $Root 'docs\reviews\QUEUE.md') -Raw -Encoding utf8), '(?m)^- \[ \] [0-9a-f]{7,40}')).Count
Write-Host "待審 commit：$pending"
$blk = @(Get-Content (Join-Path $Root 'docs\BLOCKERS.md') -Encoding utf8 | Where-Object { $_ -match '^\s*-\s\[ \]' })
Write-Host "BLOCKERS 未處理：$($blk.Count)"

Write-Host ''
Write-Host '== agy 額度 =='
try {
    $u = ((& agy usage --json 2>$null) -join "`n") | ConvertFrom-Json
    foreach ($g in $u.command.data.groups) {
        foreach ($b in $g.buckets) {
            $pct = [math]::Round([double]$b.remaining_fraction * 100)
            $reset = if ($b.reset_time) { '，重置 ' + ([datetime]::Parse($b.reset_time).ToLocalTime().ToString('MM-dd HH:mm')) } else { '' }
            Write-Host "$($g.name) $($b.name)：剩 $pct%$reset"
        }
    }
} catch { Write-Host '（查不到，agy 可能未登入）' }
