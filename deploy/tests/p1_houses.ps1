# Runs deploy/tests/p1_houses.lua. The house rules run once when the server starts (Houses::payHouses), so with Canary
# stopped this gives three offline bots a house each, then starts Canary with the test:
#   Bot Tester 4: last login 8 days ago            -> must lose the house (houseLoseAfterInactivity = 7)
#   Bot Tester 5: last login 6 days ago, rent paid  -> keeps it
#   Bot Tester 6: last login 1 day ago, rent due, 1,000,000 gold in the bank -> pays one weekly rent
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_houses.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
$canary = Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server\canary.exe" } | Select-Object -First 1
if ($canary) { # stop first: the shutdown save writes the houses from memory and would undo the setup
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $canary.Id
	$canary | Wait-Process -Timeout 120
}
# three unowned, non-guildhall houses (the test file reads their ids from the database)
$ids = @(Invoke-Sql "SELECT id FROM houses WHERE owner = 0 AND bidder = 0 AND name NOT LIKE '%Guildhall%' AND rent > 0 ORDER BY id LIMIT 3")
if ($ids.Count -ne 3) { throw 'need three free houses' }
$guid = @{}
foreach ($n in 4, 5, 6) { $guid[$n] = Invoke-Sql "SELECT id FROM players WHERE name = 'Bot Tester $n'" }
Invoke-Sql @"
UPDATE players SET lastlogin = UNIX_TIMESTAMP() - 8 * 86400 WHERE id = $($guid[4]);
UPDATE players SET lastlogin = UNIX_TIMESTAMP() - 6 * 86400 WHERE id = $($guid[5]);
UPDATE players SET lastlogin = UNIX_TIMESTAMP() - 86400, balance = 1000000 WHERE id = $($guid[6]);
UPDATE houses SET owner = $($guid[4]), paid = UNIX_TIMESTAMP() + 86400 WHERE id = $($ids[0]);
UPDATE houses SET owner = $($guid[5]), paid = UNIX_TIMESTAMP() + 86400 WHERE id = $($ids[1]);
UPDATE houses SET owner = $($guid[6]), paid = 0, warnings = 0 WHERE id = $($ids[2]);
"@ | Out-Null
# hand the house ids to the test through a file in the test folder (read with io.open)
"$($ids[0]) $($ids[1]) $($ids[2]) $($guid[4]) $($guid[5]) $($guid[6])" | Set-Content -Encoding ascii "$PSScriptRoot\p1_houses.ids"
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Seconds 20 p1_houses
} finally {
	Remove-Item "$PSScriptRoot\p1_houses.ids" -ErrorAction SilentlyContinue
	Invoke-Sql "UPDATE players SET lastlogin = UNIX_TIMESTAMP(), balance = 0 WHERE id IN ($($guid[4]), $($guid[5]), $($guid[6]))" | Out-Null
}
