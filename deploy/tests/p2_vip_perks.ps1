# Runs deploy/tests/p2_vip_perks.lua (VIP and Loyalty v2 step 2, D78) with Bot Tester 1 logged in, then puts back what
# the test changes on the bot: its account's VIP time, its bank balance, its blessings and its Inquisition Quest storage;
# and (the second quality backlog chat, 2026-10-15; finding (10), L06) its account's VIP days bought and coins, its
# square and skills, and its own and its account's key-value rows, the exercise and Store cooldown keys among them, as
# they were (p2_vip_botstate.ps1, on every exit path; a stopped run's state put back by the next run).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip_perks.ps1 [-Restart]
param([switch]$Restart, [ValidateSet(1, 2)][int]$Server = 1) # (-Server 2: the quality backlog chat, 2026-10-15)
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
. "$PSScriptRoot\p2_vip_botstate.ps1"
if ($Restart) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Restart -Seconds 5
}
# (first, a stopped run's state back: what is read below is then the bot's own)
Restore-PendingVipBotState $Server
$QUESTLINE = 41691 # Storage.Quest.U8_2.TheInquisitionQuest.Questline
$saved = Invoke-Sql "SELECT p.id, p.account_id, a.vip_until, p.balance, p.blessings1, p.blessings2, p.blessings3, p.blessings4, p.blessings5, p.blessings6, p.blessings7, p.blessings8 FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = 'Bot Tester 1'"
if (-not $saved) { throw 'Bot Tester 1 not found (setup\bot-accounts.local.sql)' }
$v = $saved -split "`t"
$storage = Invoke-Sql "SELECT value FROM player_storage WHERE player_id = $($v[0]) AND ``key`` = $QUESTLINE"
$state = Save-VipBotState 'p2_vip_perks' $Server @('Bot Tester 1')
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 1 -Seconds 45 p2_vip_perks
} finally {
	Start-Sleep 8 # the bot logs out and saves
	Invoke-Sql "UPDATE accounts SET vip_until = $($v[2]) WHERE id = $($v[1])" | Out-Null
	Invoke-Sql "UPDATE players SET balance = $($v[3]), blessings1 = $($v[4]), blessings2 = $($v[5]), blessings3 = $($v[6]), blessings4 = $($v[7]), blessings5 = $($v[8]), blessings6 = $($v[9]), blessings7 = $($v[10]), blessings8 = $($v[11]) WHERE id = $($v[0])" | Out-Null
	if ($storage) {
		Invoke-Sql "UPDATE player_storage SET value = $storage WHERE player_id = $($v[0]) AND ``key`` = $QUESTLINE" | Out-Null
	} else {
		Invoke-Sql "DELETE FROM player_storage WHERE player_id = $($v[0]) AND ``key`` = $QUESTLINE" | Out-Null
	}
	Complete-VipBotState 'p2_vip_perks' $Server $state
}
