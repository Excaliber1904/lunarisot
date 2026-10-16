# Runs deploy/tests/p1_blessings.lua: with the bots offline, sets Bot Tester 2/3/4 to level 49/50/51 without
# blessings, logs bots 1-4 in (the blessings are given at login), then puts the three back as they were.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_blessings.ps1 [-Restart] [-Server 2]
# (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15: it wrote level 8 back, not the levels and
# blessings it found, and ran on server 1 only.) The three rows' level, experience and blessings are read first and
# written to logs\p1_blessings-server<N>.json before anything changes; once the bots have left the game (their logout
# saves them), the rows go back from that file and are read again. A run that was stopped half-way left the file: the
# next run puts those rows back first. Start it with Start-Process and output files, never through a pipe.
param([switch]$Restart, [ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
# the server's lease for the whole run (run.ps1's calls below run inside it; it frees itself when this process ends)
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server $Server -Root $R
$config = [IO.File]::ReadAllText($(if ($Server -eq 2) { "$R\server2\config.lua" } else { "$R\server\config.lua" }))
$database = [regex]::Match($config, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match($config, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $database --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
$names = @('Bot Tester 2', 'Bot Tester 3', 'Bot Tester 4')
$inList = ($names | ForEach-Object { "'$_'" }) -join ', '
$columns = @('level', 'experience', 'blessings1', 'blessings2', 'blessings3', 'blessings4', 'blessings5', 'blessings6', 'blessings7', 'blessings8')
$savedFile = "$R\logs\p1_blessings-server$Server.json"
function Read-Rows { @(Invoke-Sql "SELECT name, $($columns -join ', ') FROM players WHERE name IN ($inList) ORDER BY name") }
function Wait-Offline {
	for ($t = 0; $t -lt 60; $t++) {
		$online = [int](Invoke-Sql "SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id WHERE p.name IN ($inList)")
		if ($online -eq 0) { return }
		Start-Sleep 1
	}
	throw "Bot Testers 2-4 are still in the game after 60 s: their rows are not put back (they stay in $savedFile for the next run)"
}
function Restore-Rows {
	$saved = Get-Content $savedFile -Raw | ConvertFrom-Json
	foreach ($row in $saved) {
		$set = ($columns | ForEach-Object { "$_ = $([long]$row.$_)" }) -join ', '
		Invoke-Sql "UPDATE players SET $set WHERE name = '$($row.name)'" | Out-Null
	}
}
function Get-RowText { (Read-Rows) -join ' | ' }

if (Test-Path $savedFile) {
	Write-Host "a run stopped half-way left $savedFile`: its rows go back first"
	Wait-Offline
	Restore-Rows
	Remove-Item $savedFile
}
if ($Restart) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Restart -Seconds 5
}
Wait-Offline
$before = Get-RowText
$rows = foreach ($line in Read-Rows) {
	$v = $line -split "`t"
	$o = [ordered]@{ name = $v[0] }
	for ($i = 0; $i -lt $columns.Count; $i++) { $o[$columns[$i]] = [long]$v[$i + 1] }
	[pscustomobject]$o
}
if (@($rows).Count -ne 3) { throw 'Bot Testers 2-4 not found (setup\bot-accounts.local.sql)' }
[IO.File]::WriteAllText($savedFile, (ConvertTo-Json @($rows)), (New-Object Text.UTF8Encoding $false))
$noBless = 'blessings1 = 0, blessings2 = 0, blessings3 = 0, blessings4 = 0, blessings5 = 0, blessings6 = 0, blessings7 = 0, blessings8 = 0'
$back = $false
try {
	# experience for level L: (50 (L-1)^3 - 150 (L-1)^2 + 400 (L-1)) / 3
	Invoke-Sql @"
UPDATE players SET level = 49, experience = 1734400, $noBless WHERE name = 'Bot Tester 2';
UPDATE players SET level = 50, experience = 1847300, $noBless WHERE name = 'Bot Tester 3';
UPDATE players SET level = 51, experience = 1965000, $noBless WHERE name = 'Bot Tester 4';
"@ | Out-Null
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 4 -Seconds 20 p1_blessings
} finally {
	Wait-Offline
	Start-Sleep 2 # (the logout's save runs right after the list's row goes)
	Restore-Rows
	Start-Sleep 3 # (a later save would show here)
	$after = Get-RowText
	$back = $after -eq $before
	if ($back) { Remove-Item $savedFile }
}
if ($back) { Write-Host 'PASS Bot Testers 2-4 put back: level, experience and blessings as before the test' }
else { Write-Host "FAIL Bot Testers 2-4 not as before the test: before [$before], after [$after]"; exit 1 }
