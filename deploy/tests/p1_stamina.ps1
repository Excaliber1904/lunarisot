# Runs deploy/tests/p1_stamina.lua: sets Bot Tester 3 (offline) to 1000 minutes of stamina and a last logout
# 600 + 56 * 180 + 90 seconds ago, runs the test with 3 bots, then gives the bot full stamina again.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_stamina.ps1 [-Restart] [-Server 2]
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
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $database --batch -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
if ($Restart) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Restart -Seconds 5
}
Invoke-Sql "UPDATE players SET stamina = 1000, lastlogout = UNIX_TIMESTAMP() - (600 + 56 * 180 + 90) WHERE name = 'Bot Tester 3'"
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 3 -Seconds 140 p1_stamina
Start-Sleep 3
Invoke-Sql "UPDATE players SET stamina = 2520 WHERE name = 'Bot Tester 3'"
