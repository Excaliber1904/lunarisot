# Runs deploy/tests/p1_stamina.lua: sets Bot Tester 3 (offline) to 1000 minutes of stamina and a last logout
# 600 + 56 * 180 + 90 seconds ago, runs the test with 3 bots, then gives the bot full stamina again.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_stamina.ps1 [-Restart]
param([switch]$Restart)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
if ($Restart) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Restart -Seconds 5
}
Invoke-Sql "UPDATE players SET stamina = 1000, lastlogout = UNIX_TIMESTAMP() - (600 + 56 * 180 + 90) WHERE name = 'Bot Tester 3'"
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Bots 3 -Seconds 140 p1_stamina
Start-Sleep 3
Invoke-Sql "UPDATE players SET stamina = 2520 WHERE name = 'Bot Tester 3'"
