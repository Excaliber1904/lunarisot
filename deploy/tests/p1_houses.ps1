# Runs deploy/tests/p1_houses.lua. The house rules run once when the server starts (tibiaot_house_upkeep.lua), so with
# Canary stopped this gives three throwaway characters a house each, then starts Canary with the test:
#   House Tester One: last login 8 days ago            -> must lose the house (houseLoseAfterInactivity = 7)
#   House Tester Two: last login 6 days ago             -> keeps it
#   House Tester Three: last login 1 day ago, 1,000,000 gold in the bank -> a new owner: a paid week, nothing taken
# The characters are made from Bot Tester 4, 5 and 6's rows (on their accounts; the bots themselves are only read) and
# removed at the end with their keys and rent rows (the quality backlog chat, 2026-10-15: no lane's bot is changed).
# It stops the server (with its save) and run.ps1 starts it again; announce it to the chats first. Server 1 by default,
# server 2 with -Server 2 (systems-suite.ps1 -WithRestarts runs it there).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_houses.ps1 [-Server 2]
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$serverDir = if ($Server -eq 2) { "$R\server2" } else { "$R\server" }
$config = [IO.File]::ReadAllText("$serverDir\config.lua")
$database = [regex]::Match($config, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match($config, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $database --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
$names = @{ 4 = 'House Tester One'; 5 = 'House Tester Two'; 6 = 'House Tester Three' }
function Remove-Testers {
	foreach ($n in 4, 5, 6) {
		$id = Invoke-Sql "SELECT id FROM players WHERE name = '$($names[$n])'"
		if ($id) {
			if (Invoke-Sql "SELECT 1 FROM players_online WHERE player_id = $id") { throw "$($names[$n]) is online: not removed" }
			# (the players table's trigger frees its houses; its keys have no foreign key)
			if ((Invoke-Sql "SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = '$database' AND TABLE_NAME = 'lunaris_house_rent'") -ne '0') {
				Invoke-Sql "DELETE FROM lunaris_house_rent WHERE owner = $id" | Out-Null
			}
			Invoke-Sql "DELETE FROM kv_store WHERE key_name LIKE 'player.$id.%'; DELETE FROM players WHERE id = $id" | Out-Null
		}
	}
}
$canary = Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$serverDir\canary.exe" } | Select-Object -First 1
if ($canary) { # stop first: the shutdown save writes the houses from memory and would undo the setup
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $canary.Id
	$canary | Wait-Process -Timeout 120
}
Remove-Testers # (a leftover of an earlier run)
# three unowned, non-guildhall houses (the test file reads their ids from the database)
$ids = @(Invoke-Sql "SELECT id FROM houses WHERE owner = 0 AND bidder = 0 AND name NOT LIKE '%Guildhall%' AND rent > 0 ORDER BY id LIMIT 3")
if ($ids.Count -ne 3) { throw 'need three free houses' }
$columns = @(Invoke-Sql "SELECT COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = '$database' AND TABLE_NAME = 'players' AND COLUMN_NAME <> 'id' ORDER BY ORDINAL_POSITION")
$guid = @{}
try {
	foreach ($n in 4, 5, 6) {
		$source = Invoke-Sql "SELECT id FROM players WHERE name = 'Bot Tester $n'"
		if (-not $source) { throw "Bot Tester $n is missing" }
		$q = [char]96 # (a backtick, written out: PowerShell's escape character)
		$quoted = $columns | ForEach-Object { "$q$_$q" }
		$exprs = $columns | ForEach-Object { switch ($_) { 'name' { "'$($names[$n])'" } 'balance' { '0' } 'deletion' { '0' } default { "$q$_$q" } } }
		Invoke-Sql "INSERT INTO players ($($quoted -join ', ')) SELECT $($exprs -join ', ') FROM players WHERE id = $source" | Out-Null
		$guid[$n] = Invoke-Sql "SELECT id FROM players WHERE name = '$($names[$n])'"
	}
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
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Seconds 20 p1_houses
} finally {
	Remove-Item "$PSScriptRoot\p1_houses.ids" -ErrorAction SilentlyContinue
	Remove-Testers
	$left = Invoke-Sql "SELECT COUNT(*) FROM players WHERE name IN ('House Tester One', 'House Tester Two', 'House Tester Three')"
	Write-Host "throwaway characters left: $left"
}
