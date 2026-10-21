# The crash test of cloud T2-04 on SERVER 2 (the cloud steward for T2, 2026-10-21; deploy/reviews/cloud/t2-verdicts-r1.md):
# the boosted boss's once-a-day reset (DailyBoosts.onStartup) must not run again after a crash in the hour after the
# day's first start. Its guard, the global key "daily-boosts.recorded", reaches the database only at the next server
# save; the fix also keeps the pair in global_storage ('lunaris_boosts_recorded'). SERVER 2 ONLY: it kills server 2's
# canary.exe twice (Stop-Process -Force by its full path, never another canary.exe) and starts it again with the exe
# and files it has (no sync). Announce it to the other chats first. No bot, no character: the "kill" is a cooldown
# row of a character id nobody has (999001).
#   1. kill; the guard taken out of the database (the key and the row), as before the day's first start; start: the
#      start resets the boss's cooldowns and records the pair (in memory and in global_storage);
#   2. a kill's cooldown saved with its player (the row 'player.999001.boss.cooldown.<race>'); kill (no save: the key
#      "recorded" never reaches the database); start;
#   3. the cooldown row must still be there (the old code deleted it again: the boss fought twice the same day); the
#      row is taken out again; the two starts' logs have no [error] line.
# Never pipe this script (Canary would inherit the pipe): start it with Start-Process and output files.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\cloud_t2_boosts_crash_server.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$logDir = "$R\logs\server2"
$fakeGuid = 999001
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

# server 2's database (its name and password from server2\config.lua; the password through MYSQL_PWD, never printed)
function Invoke-Sql2([string]$query) {
	$config = [IO.File]::ReadAllText("$s2\config.lua")
	$db = [regex]::Match($config, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
	if ($db -ne 'lunaris_test2') { throw "server 2's database is '$db', not lunaris_test2: refused" }
	$env:MYSQL_PWD = [regex]::Match($config, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $db --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	return $out
}

function Stop-Canary2Hard {
	$c = Get-Canary2
	if (-not $c) { throw 'server 2 is not running' }
	Stop-Process -Id $c.Id -Force
	if (-not $c.WaitForExit(30000)) { throw 'server 2 did not die' }
	Write-Host "server 2 killed (pid $($c.Id), no save) at $(Get-Date -Format HH:mm:ss)"
}

# starts server 2 as run.ps1 does, but without setup-server2.ps1 -Sync (as j02_crash.ps1). Its login server is started
# through Start-Process without redirection, so a login server it has to start holds no handle of this script (a pipe
# held by it would keep the caller waiting) and its words are not taken for this function's answer.
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\server2\setup-server2.ps1", '-StartLogin' -WindowStyle Hidden -PassThru | Wait-Process
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logDir\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logDir\canary-$stamp.err.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	Write-Host "server 2 online again ($log)"
	return $log
}

function Get-Recorded {
	@(Invoke-Sql2 "SELECT ``value`` FROM global_storage WHERE ``key`` = 'lunaris_boosts_recorded'") | Select-Object -First 1
}

# the server's lease for the whole run (it frees itself when this process ends)
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server 2 -Root $R
if (-not (Get-Canary2)) { throw 'server 2 must be running: run.ps1 -Server 2 starts it' }
$logs = @()
try {
	# 1. the guard out of the database, as before the day's first start; the start resets and records
	Stop-Canary2Hard
	$null = Invoke-Sql2 "DELETE FROM kv_store WHERE key_name = 'daily-boosts.recorded'; DELETE FROM global_storage WHERE ``key`` = 'lunaris_boosts_recorded'"
	$logs += Start-Canary2
	$race = [int](@(Invoke-Sql2 'SELECT raceid FROM boosted_boss') | Select-Object -First 1)
	$pair = Get-Recorded
	Check ($race -gt 0 -and $pair) "the day's first start reset the boosted boss (race $race) and recorded its pair in global_storage ($pair)"

	# 2. a kill's cooldown saved with its player, then a crash before the next server save
	$key = "player.$fakeGuid.boss.cooldown.$race"
	$null = Invoke-Sql2 "INSERT INTO kv_store (key_name, timestamp, value) VALUES ('$key', 0, 'x') ON DUPLICATE KEY UPDATE value = 'x'"
	$recordedKv = @(Invoke-Sql2 "SELECT COUNT(*) FROM kv_store WHERE key_name = 'daily-boosts.recorded'") | Select-Object -First 1
	Check ([int]$recordedKv -eq 0) 'the key "recorded" is not in the database yet (it waits for the next server save)'
	Stop-Canary2Hard
	$logs += Start-Canary2

	# 3. the kill's cooldown stays
	$left = @(Invoke-Sql2 "SELECT COUNT(*) FROM kv_store WHERE key_name = '$key'") | Select-Object -First 1
	Check ([int]$left -eq 1) "the start after the crash reset nothing again: the kill's cooldown stays (the boss is not fought twice the same day)"
	Check ((Get-Recorded) -eq $pair) "global_storage still holds the day's pair ($pair)"
} finally {
	try { $null = Invoke-Sql2 "DELETE FROM kv_store WHERE key_name LIKE 'player.$fakeGuid.boss.cooldown.%'" } catch { Write-Host "FAIL the test's cooldown row was not taken out: $_"; $failed++ }
	if (-not (Get-Canary2)) { try { $null = Start-Canary2 } catch { Write-Host "FAIL server 2 is down: $_"; $failed++ } }
	Exit-RunLease $lease
}
# (the words "error" and "critical" without their brackets: systems-suite.ps1 reads a line with them as Canary's own)
foreach ($log in $logs) {
	$errors = @(Select-String -Path $log -Pattern '\[(error|critical)\]' | ForEach-Object { $_.Line })
	Check ($errors.Count -eq 0) "no error or critical line in $(Split-Path $log -Leaf) ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "   $_" }
}
if ($failed) { Write-Host 'FAILED'; exit 1 }
Write-Host 'DONE (cloud T2-04 crash test: 0 failed)'
exit 0
