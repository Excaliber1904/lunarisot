# g06's badge half (deploy/tests/p2_vip_engine_badges.lua): Bot Tester 2's account made 200 days old for one login, its
# Tibia Loyalist badges cleared before and after, then the account's age put back.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip_engine_badges.ps1 [-Server 2]
# (-Server 2: R1, the beta readiness chat, 2026-10-16; engine-suite.ps1 runs it there: its database lunaris_test2,
# its bots through server 2's login server on 8188 and game port 7272)
# Like every wrapper that runs run.ps1: start it with Start-Process and output files, never through a pipe.
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$config = [IO.File]::ReadAllText($(if ($Server -eq 2) { "$R\server2\config.lua" } else { "$R\server\config.lua" }))
$database = [regex]::Match($config, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match($config, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $database --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
$saved = Invoke-Sql "SELECT p.account_id, a.creation FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = 'Bot Tester 2'"
if (-not $saved) { throw 'Bot Tester 2 not found (setup\bot-accounts.local.sql)' }
$v = $saved -split "`t"
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Seconds 5 p2_vip_engine_badges_reset
	$creation = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 200 * 86400 - 3600
	Invoke-Sql "UPDATE accounts SET creation = $creation WHERE id = $($v[0])" | Out-Null
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 2 -Seconds 8 p2_vip_engine_badges
	Start-Sleep 8 # the bots log out and save
} finally {
	Invoke-Sql "UPDATE accounts SET creation = $($v[1]) WHERE id = $($v[0])" | Out-Null
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Seconds 5 p2_vip_engine_badges_reset
}
