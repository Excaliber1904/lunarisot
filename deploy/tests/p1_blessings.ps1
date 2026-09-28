# Runs deploy/tests/p1_blessings.lua: with the bots offline, sets Bot Tester 2/3/4 to level 49/50/51 without
# blessings, logs bots 1-4 in (the blessings are given at login), then puts them back to level 8.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_blessings.ps1 [-Restart]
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
$noBless = 'blessings1 = 0, blessings2 = 0, blessings3 = 0, blessings4 = 0, blessings5 = 0, blessings6 = 0, blessings7 = 0, blessings8 = 0'
# experience for level L: (50 (L-1)^3 - 150 (L-1)^2 + 400 (L-1)) / 3
Invoke-Sql @"
UPDATE players SET level = 49, experience = 1734400, $noBless WHERE name = 'Bot Tester 2';
UPDATE players SET level = 50, experience = 1847300, $noBless WHERE name = 'Bot Tester 3';
UPDATE players SET level = 51, experience = 1965000, $noBless WHERE name = 'Bot Tester 4';
"@
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Bots 4 -Seconds 20 p1_blessings
} finally {
	Start-Sleep 3
	Invoke-Sql "UPDATE players SET level = 8, experience = 4200 WHERE name IN ('Bot Tester 2', 'Bot Tester 3', 'Bot Tester 4')"
}
