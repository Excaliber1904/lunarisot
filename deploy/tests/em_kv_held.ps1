# Engine chat M's key-value save test (2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part B2, m10: engine chat K's
# finding (1) with J's (48)): makes the throwaway level-25 knight "Gold Tester" on Bot Tester 3's account
# (em_tester.php), logs it in as a real game client (pr_client.php), runs em10_kv_held (a save that fails at the
# player's row, then the server save: the key never reaches the database without the balance; the next good save
# writes both; keys unchanged since their owner's save are not written again; a key the table refuses holds back no
# other at the server save), logs it out (that save fails too) and runs em10_kv_reload (loaded again, the failed save's
# key is the database's again; a later change is written as before), then removes the tester and its keys (also when a
# test fails). SERVER 2 ONLY: the tests add triggers to its database (on the tester's row and on its test keys only)
# and save the whole server.
# -LostConnection (m12, engine chat J's finding (46)): then another login and em12_lost_connection, with
# em12_kill_slow_save.php (a second database connection) cutting Canary's during the save's first statement: the save
# writes nothing, the next one writes it all.
# -Crash: then a second login, em10_kv_crash_a (a failed save and a server save), server 2 KILLED with the tester online
# (Stop-Process -Force by its full path, never another canary.exe) and started again with the exe it has (no sync), and
# em10_kv_crash_b (the database kept neither the key nor the balance). Announce -Crash to the other chats first.
# Canary must already run with /test enabled. Start it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em_kv_held.ps1 [-LostConnection] [-Crash]
param([switch]$LostConnection, [switch]$Crash)
$ErrorActionPreference = 'Stop'
$Server = 2
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$s2 = "$R\server2"
$logDir = "$R\logs\server2"
$out = "$R\logs\em-kv-held-$(Get-Date -Format 'yyyyMMdd-HHmmss')-server2"
New-Item -ItemType Directory -Force $out | Out-Null
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}
# the [error] lines the tests cause on purpose (em10_kv_held.lua's header): the triggers' refusals and the failed saves
$allowed = @(
	'MySQL error \[1114\]: lunaris m10 test: the table is full',
	'MySQL error \[1114\]: lunaris k02 test: the table is full',
	'\[error\] Query: UPDATE `players`',
	'\[error\] Query: INSERT INTO `kv_store`',
	'Error occurred during transaction',
	'Error occurred saving player',
	'Failed to save player Gold Tester\.',
	'Writing the keys failed \(MySQL error 1114\)',
	'Failed to save key-value store\.',
	# (em12_lost_connection: the cut connection; before m12 the refused reconnect and k02's savepoint)
	'MySQL error \[2013\]',
	'MySQL error \[2006\]',
	'MySQL error \[1305\]',
	'\[error\] Message: ',
	'\[error\] Query: (SAVEPOINT|RELEASE SAVEPOINT|ROLLBACK TO SAVEPOINT)',
	'The connection was lost inside a transaction',
	"The keys' savepoint (is gone|could not be set)",
	'Writing the keys failed \(MySQL error (2013|2006)\)'
)

$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and $_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s' }).Count
if ($busy -gt 0) { throw "another test's bots are running on server 2 ($busy process(es))" }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login'
$dir = "$R\logs\pr-client-$Server"
New-Item -ItemType Directory -Force $dir | Out-Null

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

# one server test through run.ps1 (never piped: Start-Process with output files); its lines printed, its verdict checked,
# and every [error] line it caused one the tests cause on purpose
function Invoke-ServerTest([string]$name, [int]$seconds) {
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"", '-Server', '2', '-Seconds', "$seconds", $name)
	$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err.txt" -WindowStyle Hidden -PassThru
	$test | Wait-Process -Timeout ($seconds + 120) -ErrorAction SilentlyContinue
	$lines = @(Get-Content "$out\$name.txt" -ErrorAction SilentlyContinue)
	$lines | Where-Object { $_ -match "\[test $name\]" } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	Check (@($lines | Where-Object { $_ -match "\[test $name\] DONE \d+ passed, 0 failed\s*$" }).Count -eq 1) "server test ${name}: DONE, 0 failed"
	$errors = @($lines | Where-Object { $_ -cmatch '\[error\]|\[critical\]|Lua Script Error' -and $_ -notmatch '\[test ' })
	$unexpected = @($errors | Where-Object { $line = $_; @($allowed | Where-Object { $line -match $_ }).Count -eq 0 })
	Check ($unexpected.Count -eq 0) "no error in the server log during $name but those it causes on purpose ($($errors.Count) on purpose, $($unexpected.Count) not)"
	$unexpected | Select-Object -First 5 | ForEach-Object { Write-Host "  unexpected: $($_.Substring(0, [Math]::Min(300, $_.Length)))" }
}

function Start-Client([string]$label, [int]$seconds) {
	foreach ($f in @('gold-tester.req', 'gold-tester.ack', 'gold-tester.req.tmp', 'gold-tester.ack.tmp')) {
		if (Test-Path "$dir\$f") { [IO.File]::Delete("$dir\$f") }
	}
	$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", "$Server", "$seconds", '"@bot3:Gold Tester"' `
		-WorkingDirectory $R -RedirectStandardOutput "$out\client-$label.txt" -RedirectStandardError "$out\client-$label.err.txt" -WindowStyle Hidden -PassThru
	for ($i = 0; $i -lt 30 -and -not (Select-String -Path "$out\client-$label.txt" -Pattern 'logged in' -Quiet -ErrorAction SilentlyContinue); $i++) {
		Start-Sleep -Seconds 1
	}
	Check (Select-String -Path "$out\client-$label.txt" -Pattern 'Gold Tester: logged in' -Quiet -ErrorAction SilentlyContinue) "the tester's client logged in ($label)"
	Start-Sleep -Seconds 3 # (the client waits 2 s after its login before it reads requests)
	return $client
}

function Stop-Client($client, [string]$label, [bool]$quit = $true) {
	if ($quit) { [IO.File]::WriteAllText("$dir\gold-tester.req", '{"n":1000000,"op":"quit"}') }
	$client | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
	if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }
	Write-Host "--- client ($label) ---"
	Get-Content "$out\client-$label.txt" -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  $_" }
}

# j02_crash.ps1's two halves of a crash: server 2 killed (no save), then started as run.ps1 does but without its -Sync
function Stop-Canary2Hard {
	$c = Get-Canary2
	if (-not $c) { throw 'server 2 is not running' }
	Stop-Process -Id $c.Id -Force
	if (-not $c.WaitForExit(30000)) { throw 'server 2 did not die' }
	Write-Host "server 2 killed (pid $($c.Id), no save) at $(Get-Date -Format HH:mm:ss)"
}
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logDir\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logDir\canary-$stamp.err.log" | Out-Null
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	Write-Host "server 2 online again ($log), startup errors: $(@(Get-Content $log | Select-String '\[(error|critical)\]').Count)"
}

if (-not (Get-Canary2)) { throw 'server 2 must be running (with /test)' }
Write-Host "server 2 exe sha256 $((Get-FileHash "$s2\canary.exe").Hash.Substring(0, 8))"
& $php "$PSScriptRoot\em_tester.php" "--server=$Server" make
if ($LASTEXITCODE -ne 0) { throw 'the tester could not be made' }
$client = $null
try {
	$client = Start-Client 'first' 200
	Invoke-ServerTest 'em10_kv_held' 60
	Stop-Client $client 'first'
	$client = $null
	Start-Sleep -Seconds 5 # the tester's logout save (it fails: em10_kv_held left the trigger for it)
	Invoke-ServerTest 'em10_kv_reload' 30
	if ($LostConnection) {
		Start-Sleep -Seconds 5 # the tester's logout save
		$client = Start-Client 'lost' 200
		$killer = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\em12_kill_slow_save.php`"", '120' -WorkingDirectory $R `
			-RedirectStandardOutput "$out\killer.txt" -RedirectStandardError "$out\killer.err.txt" -WindowStyle Hidden -PassThru
		$null = $killer.Handle # (PowerShell 5.1 reads a started process's exit code only if its handle was opened before it ended)
		Invoke-ServerTest 'em12_lost_connection' 60
		$killer | Wait-Process -Timeout 130 -ErrorAction SilentlyContinue
		if (-not $killer.HasExited) { Stop-Process -Id $killer.Id -Force }
		Check ($killer.ExitCode -eq 0) "the second connection cut Canary's during the save ($((Get-Content "$out\killer.txt" -ErrorAction SilentlyContinue) -join ' '))"
		Stop-Client $client 'lost'
		$client = $null
	}
	if ($Crash) {
		Start-Sleep -Seconds 5 # the tester's logout save
		$client = Start-Client 'crash' 200
		Invoke-ServerTest 'em10_kv_crash_a' 30
		Stop-Canary2Hard
		Stop-Client $client 'crash' $false
		$client = $null
		Start-Canary2
		Invoke-ServerTest 'em10_kv_crash_b' 20
	}
} finally {
	if ($client) { Stop-Client $client 'last' }
	Start-Sleep -Seconds 5 # the tester's logout save
	if (Get-Canary2) {
		Invoke-ServerTest 'em10_kv_cleanup' 15
		# its keys through the engine first (lesson L06), then the character
		Invoke-ServerTest 'em_tester_keys' 15
	} else {
		Check $false 'server 2 runs for the cleanup'
	}
	& $php "$PSScriptRoot\em_tester.php" "--server=$Server" remove
	Check ($LASTEXITCODE -eq 0) 'the tester and its keys removed'
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL ($failed)"
exit 1
