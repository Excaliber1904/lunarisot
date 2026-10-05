# g06's badge half (deploy/tests/p2_vip_engine_badges.lua): Bot Tester 2's account made 200 days old for one login, its
# Tibia Loyalist badges cleared before and after, then the account's age put back.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip_engine_badges.ps1
# Like every wrapper that runs run.ps1: start it with Start-Process and output files, never through a pipe.
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
$saved = Invoke-Sql "SELECT p.account_id, a.creation FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = 'Bot Tester 2'"
if (-not $saved) { throw 'Bot Tester 2 not found (setup\bot-accounts.local.sql)' }
$v = $saved -split "`t"
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Seconds 5 p2_vip_engine_badges_reset
	$creation = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 200 * 86400 - 3600
	Invoke-Sql "UPDATE accounts SET creation = $creation WHERE id = $($v[0])" | Out-Null
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Bots 2 -Seconds 8 p2_vip_engine_badges
	Start-Sleep 8 # the bots log out and save
} finally {
	Invoke-Sql "UPDATE accounts SET creation = $($v[1]) WHERE id = $($v[0])" | Out-Null
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Seconds 5 p2_vip_engine_badges_reset
}
