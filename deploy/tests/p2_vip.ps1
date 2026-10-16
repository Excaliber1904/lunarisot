# Runs deploy/tests/p2_vip.lua with Bot Tester 1 and 2 logged in, then takes the test VIP time and coins away from
# both bot accounts again (accounts.vip_until, created by data/libs/systems/vip.lua at server start).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip.ps1 [-Restart]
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
$reset = "UPDATE accounts a JOIN players p ON p.account_id = a.id SET a.vip_until = 0, a.vip_days_bought = 0, a.coins = 0, a.coins_transferable = 0 WHERE p.name IN ('Bot Tester 1', 'Bot Tester 2')"
if ($Restart) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Restart -Seconds 5
}
Invoke-Sql $reset | Out-Null
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 2 -Seconds 30 p2_vip
} finally {
	Start-Sleep 8 # the bots log out and save
	Invoke-Sql $reset | Out-Null
}
