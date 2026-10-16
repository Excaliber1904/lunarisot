# Runs deploy/tests/p2_store.lua (buys every store offer) with "Bot Tester 10" logged in by the test bot.
# Before: puts the bot's name back, empties its prey wildcards, hirelings and coins (it is offline then).
# After: the test renames the bot to "Store Renamed" (name change purchase), so it is renamed back here.
# Per-offer results: logs\p2_store-results.csv.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_store.ps1 [-Restart] [-Server 2]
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
function Reset-Bot {
	$guid = Invoke-Sql "SELECT id FROM players WHERE name IN ('Bot Tester 10', 'Store Renamed')"
	if (-not $guid) { throw 'Bot Tester 10 not found (setup\bot-accounts.local.sql)' }
	Invoke-Sql @"
UPDATE players SET name = 'Bot Tester 10', prey_wildcard = 0 WHERE id = $guid;
DELETE FROM player_hirelings WHERE player_id = $guid;
UPDATE accounts a JOIN players p ON p.account_id = a.id SET a.coins = 0, a.coins_transferable = 0, a.vip_until = 0, a.vip_days_bought = 0 WHERE p.id = $guid;
"@ | Out-Null
	# the name change reserves the name it leaves (D77, data/libs/gamestore/name_check.lua; the game makes the table)
	if (Invoke-Sql "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'lunaris_old_names'" | Where-Object { $_ -eq '1' }) {
		Invoke-Sql "DELETE FROM lunaris_old_names WHERE player_id = $guid;" | Out-Null
	}
}
if ($Restart) {
	# restart first (without the test), so the store code on disk is loaded
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Restart -Seconds 5
}
Reset-Bot
$password = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
$env:TIBIAOT_BOT_STILL = '1'
$botArgs = @("`"$R\setup\bot.php`"", '@bot10', $password, '"Bot Tester 10"', 150)
if ($Server -eq 2) { $botArgs += ';', '127.0.0.1', '7272'; $env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login' }
$bot = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList $botArgs -WindowStyle Hidden -PassThru
Start-Sleep 4
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Seconds 140 p2_store
} finally {
	$bot | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
	if (-not $bot.HasExited) { $bot | Stop-Process -Force }
	Start-Sleep 3 # the name change saves the logged-out bot
	Reset-Bot
}
