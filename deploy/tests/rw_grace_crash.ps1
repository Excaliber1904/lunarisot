# The daily reward's crash grace across real stops of server 2 (the reward wall chat, 2026-10-07; owner D98 (2);
# TibiaWiki "Daily Reward System": in case of a server reset you do not lose your streak and have the chance to keep it
# even after the next server save). SERVER 2 ONLY: it stops server 2 cleanly once (Ctrl+C: the save and the shutdown
# events) and kills it once (Stop-Process -Force by its full path, never another canary.exe), and starts it again each
# time with the exe it has (no sync). Announce it to the other chats first.
#   1. a clean stop: the stop's own save writes the run's id into the global KV (daily-reward-grace.clean-stop); the
#      start forgives nothing (no log line; the grace keys 14112-14114 as before) and notes its cycle (14111) and its
#      run (14115, a new id);
#   2. a kill: the start finds the run before it not stopped cleanly, says so in the log and forgives that run's cycle
#      (this one); rw_grace_check (Bot Tester 3) checks the list and what it does to a claim in the next cycle;
#   3. the grace keys put back as they were (14111, 14115 and the KV stay as the running server wrote them).
# Run it after a test that loads the module from disk (systems-suite.ps1 runs the tests first): the running server's
# stop step is the module in its memory.
# Never pipe this script (Canary would inherit the pipe): start it with Start-Process and output files.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\rw_grace_crash.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$logDir = "$R\logs\server2"
$graceKeys = '14112', '14113', '14114'
$line = 'the last run ended without a clean stop'
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

# server 2's database (its name and password from server2\config.lua; the password through MYSQL_PWD, never printed)
function Invoke-Sql2([string]$query) {
	$config = [IO.File]::ReadAllText("$s2\config.lua")
	$db = [regex]::Match($config, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = [regex]::Match($config, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $db --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	return $out
}
# global storage key -> value (absent keys left out)
function Get-Keys([string[]]$keys) {
	$map = @{}
	foreach ($row in @(Invoke-Sql2 "SELECT ``key``, ``value`` FROM global_storage WHERE ``key`` IN ('$($keys -join "','")')")) {
		if ($row) { $k, $v = $row -split "`t"; $map[$k] = $v }
	}
	return $map
}

function Stop-Canary2Hard {
	$c = Get-Canary2
	if (-not $c) { throw 'server 2 is not running' }
	Stop-Process -Id $c.Id -Force
	if (-not $c.WaitForExit(30000)) { throw 'server 2 did not die' }
	Write-Host "server 2 killed (pid $($c.Id), no save) at $(Get-Date -Format HH:mm:ss)"
}
function Stop-Canary2Clean {
	$c = Get-Canary2
	if (-not $c) { throw 'server 2 is not running' }
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $c.Id
	if (-not $c.WaitForExit(120000)) { throw 'server 2 did not stop within 2 minutes' }
	Write-Host "server 2 stopped cleanly (pid $($c.Id)) at $(Get-Date -Format HH:mm:ss)"
}
# starts server 2 as run.ps1 does, but without setup-server2.ps1 -Sync (the exe it has stays)
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logDir\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logDir\canary-$stamp.err.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	$errors = @(Get-Content $log | Select-String '\[(error|critical)\]')
	Write-Host "server 2 online again ($log), startup errors: $($errors.Count)"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $($_.Line)" }
	return $log
}

if (-not (Get-Canary2)) { throw 'server 2 must be running (with /test): run.ps1 -Server 2 starts it' }
$before = Get-Keys $graceKeys
Write-Host ("the grace keys before: {0}" -f $(if ($before.Count) { ($before.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', ' } else { 'none' }))
try {
	# 1. a clean stop and a start: the stop's save leaves its mark; nothing forgiven; the new run noted
	$markBefore = [int64](@(Invoke-Sql2 "SELECT COALESCE(MAX(``timestamp``), 0) FROM kv_store WHERE key_name = 'daily-reward-grace.clean-stop'")[0])
	$runBefore = (Get-Keys @('14115'))['14115']
	Stop-Canary2Clean
	$markAfter = [int64](@(Invoke-Sql2 "SELECT COALESCE(MAX(``timestamp``), 0) FROM kv_store WHERE key_name = 'daily-reward-grace.clean-stop'")[0])
	Check ($markAfter -gt $markBefore) "a clean stop's save writes the run's mark (daily-reward-grace.clean-stop, at $markAfter)"
	$log = Start-Canary2
	$keys = Get-Keys @('14111', '14115')
	Check ([int64]$keys['14111'] -ge 20000 -and $keys['14115'] -and $keys['14115'] -ne $runBefore) "the start notes its cycle (14111 = $($keys['14111'])) and a new run (14115)"
	Check (-not (Select-String -Path $log -Pattern $line -Quiet)) 'after a clean stop the start forgives nothing (no log line)'
	$now = Get-Keys $graceKeys
	Check ((($now.GetEnumerator() | Sort-Object Key | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ',') -eq (($before.GetEnumerator() | Sort-Object Key | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ',')) 'the grace keys are as before'

	# 2. a kill and a start: the start says so and forgives this cycle
	Stop-Canary2Hard
	$log = Start-Canary2
	Check (Select-String -Path $log -Pattern $line -Quiet) "after a kill the start says the last run ended without a clean stop"
	$out = "$logDir\rw_grace_check-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
	Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"", '-Server', '2', '-Bots', '3', '-Seconds', '20', 'rw_grace_check' `
		-RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru | Wait-Process
	Get-Content $out | Where-Object { $_ -match '\[test |\[(error|critical)\]' }
} finally {
	# 3. the grace keys as they were
	foreach ($k in $graceKeys) {
		if ($before.ContainsKey($k)) {
			Invoke-Sql2 "INSERT INTO global_storage (``key``, ``value``) VALUES ('$k', '$($before[$k])') ON DUPLICATE KEY UPDATE ``value`` = '$($before[$k])'" | Out-Null
		} else {
			Invoke-Sql2 "DELETE FROM global_storage WHERE ``key`` = '$k'" | Out-Null
		}
	}
	$after = Get-Keys $graceKeys
	Check ((($after.GetEnumerator() | Sort-Object Key | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ',') -eq (($before.GetEnumerator() | Sort-Object Key | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ',')) 'the grace keys are put back'
}
Write-Host $(if ($failed) { "rw_grace_crash: $failed failed" } else { 'rw_grace_crash: all passed' })
exit $failed
