# 確認 Gemini CLI 能用 GEMINI_API_KEY 在無頭模式執行（不會印出金鑰）
$env:GEMINI_API_KEY = [Environment]::GetEnvironmentVariable('GEMINI_API_KEY', 'User')
$env:GEMINI_DEFAULT_AUTH_TYPE = 'gemini-api-key'
$env:Path =[Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $env:GEMINI_API_KEY) { Write-Host 'GEMINI_API_KEY 未設定'; exit 1 }
$out = (& gemini -p '只回覆這一行文字：GEMINI_OK，然後告訴我你能不能讀到專案根目錄的 GEMINI.md（回答 能 或 不能）。' 2>&1) -join "`n"
Write-Host "exit=$LASTEXITCODE"
Write-Host $out
