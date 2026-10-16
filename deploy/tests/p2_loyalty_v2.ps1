# Runs deploy/tests/p2_loyalty_v2.lua (VIP and Loyalty v2, D78) with Bot Tester 1 logged in. Before the bot logs in, its
# account is made 95 days old with 30 VIP days bought (4 loyalty points; under 100 days, so the bot doesn't unlock the
# engine's Tibia Loyalist badge at 100 points); afterwards the account's creation, VIP time, VIP days bought and coins
# are put back as they were, and the test's made-up Founder pack row is removed.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_loyalty_v2.ps1 [-Restart] [-Server 2]
# (-Server 2: R1, the beta readiness chat, 2026-10-16; systems-suite.ps1 runs it there: its database lunaris_test2,
# its bots through server 2's login server on 8188 and game port 7272)
param([switch]$Restart, [ValidateSet(1, 2)][int]$Server = 1)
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
if ($Restart) {
	# restart first (without a test): the game adds accounts.vip_days_bought at its start (data/libs/systems/vip.lua)
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Restart -Seconds 5
}
$saved = Invoke-Sql "SELECT a.id, a.creation, a.vip_until, a.vip_days_bought, a.coins, a.coins_transferable FROM accounts a JOIN players p ON p.account_id = a.id WHERE p.name = 'Bot Tester 1'"
if (-not $saved) { throw 'Bot Tester 1 not found (setup\bot-accounts.local.sql)' }
$id, $creation, $vipUntil, $vipDaysBought, $coins, $coinsTransferable = ($saved -split "`t")
$now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
Invoke-Sql "UPDATE accounts SET creation = $($now - 95 * 86400 - 2 * 3600), vip_days_bought = 30 WHERE id = $id" | Out-Null
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 1 -Seconds 90 p2_loyalty_v2
} finally {
	Start-Sleep 8 # the bot logs out and saves
	Invoke-Sql "UPDATE accounts SET creation = $creation, vip_until = $vipUntil, vip_days_bought = $vipDaysBought, coins = $coins, coins_transferable = $coinsTransferable WHERE id = $id" | Out-Null
	Invoke-Sql "DELETE FROM lunaris_founders WHERE payment_id = 999999001" | Out-Null # the test's made-up Founder pack
}
