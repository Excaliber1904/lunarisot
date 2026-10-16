# Our engine's tests on SERVER 2 (engine chat K, 2026-10-07): the tests of our engine fixes that need a server and
# engine chat J's key-value tests (j02), with the exe server 2 runs. To test a new build, start server 2 on it first
# WITHOUT run.ps1's -Restart (that copies server 1's exe over it: memory quest-bot-testing, "Server 2 engine tests").
# Each test runs through run.ps1 (Start-Process, output to a file, never piped); a test passes when its log lines have
# no FAIL and every [error] line Canary logged meanwhile is one the test causes on purpose (listed below, from its
# header). A test's Helper (a PHP script: a second database connection) is started just before it and must end with
# exit 0. Every Bot Tester (1-10) is snapshotted before and compared after (R1, 2026-10-16: Bot Tester 1 only before),
# and the suite holds server 2's lease from its start to its end.
# First, with no server: k03's test (deploy\tests\k03_transaction_guard.ps1: Canary's database.cpp of the build stage
# against stand-ins; -SkipHarness leaves it out).
# Last, the scripts: those marked Always change nothing; the others stop, kill or restart server 2 and run only with
# -WithRestarts (announce them to the other chats first).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\engine-suite.ps1 [-Only k01_kv_key_limits,j02_crash]
#     [-WithRestarts]
# Never pipe this script (Canary would inherit the pipe if run.ps1 had to start it).
param([string]$Only = '', [switch]$SkipSnapshot, [switch]$SkipHarness, [switch]$WithRestarts)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$outDir = "$R\logs\server2\engine-suite-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $outDir | Out-Null
$wanted = @($Only -split ',' | Where-Object { $_ })
# server 2's lease for the whole suite (finding (12) of the quality gate chat: no other run between two of its tests;
# its run.ps1 calls run inside it; it frees itself when this process ends): R1, the beta readiness chat, 2026-10-16
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server 2 -Root $R
# every Bot Tester is snapshotted before and compared after (the tests below use Bot Testers 1, 2, 3, 4, 9 and 10)
$snapBots = 1..10 | ForEach-Object { "Bot Tester $_" }

$failed = 0
if (-not $SkipHarness -and (-not $wanted -or $wanted -contains 'k03_transaction_guard')) {
	$out = "$outDir\k03_transaction_guard.txt"
	Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\k03_transaction_guard.ps1" -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru | Wait-Process
	$verdict = @(Get-Content $out | Where-Object { $_ -match '^VERDICT ' })
	$ok = $verdict.Count -eq 1 -and $verdict[0] -like 'VERDICT PASS*'
	if (-not $ok) { $failed++ }
	Write-Host ("{0} k03_transaction_guard: {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $(if ($verdict) { $verdict[0] } else { "no verdict (see $out)" }))
}

# Allowed: the [error] lines a test causes on purpose; Exact / AtLeast: how many of them it must cause
$tests = @(
	@{ Name = 'k01_kv_key_limits'; Bots = 1; Seconds = 30; Allowed = @("\[KVStore::set\] - Key refused, the database can't hold it"); Exact = 10 },
	@{ Name = 'k02_kv_savepoint'; Bots = 1; Seconds = 90; AtLeast = 10; Allowed = @(
			'\[error\] Query: INSERT INTO `kv_store`',
			'MySQL error \[1406\]: lunaris k02 test: this key is refused',
			'MySQL error \[1114\]: lunaris k02 test: the table is full',
			'\[KVSQL\] - The database refused the key',
			"\[IOLoginData::savePlayer\] - Some of Bot Tester 1's keys were not saved",
			'Writing the keys failed \(MySQL error 1114\)',
			'Error occurred saving player',
			'Failed to save player Bot Tester 1\.',
			'Failed to save key-value store\.') },
	@{ Name = 'k02_lost_connection'; Bots = 1; Seconds = 90; Helper = 'k02_kill_slow_insert.php'; AtLeast = 4; Allowed = @(
			'\[error\] Query: INSERT INTO `kv_store`',
			'\[error\] Query: RELEASE SAVEPOINT',
			'MySQL error \[2013\]',
			'MySQL error \[2006\]',
			'MySQL error \[1305\]',
			"The keys' savepoint is gone",
			# (engine chat M, m12: no reconnect inside a transaction; the cut INSERT fails, and the rollback finds no
			# connection)
			'The connection was lost inside a transaction',
			'Writing the keys failed \(MySQL error 2013\)',
			'\[error\] Message: ',
			'Error occurred during transaction',
			'Error occurred saving player',
			'Failed to save player Bot Tester 1\.') },
	@{ Name = 'k04_kv_removed_keys'; Bots = 1; Seconds = 40 },
	# (engine chat M, m13: a scope's keys() from the database, its prefix matched as written: J's finding (47))
	@{ Name = 'em13_kv_prefix'; Bots = 0; Seconds = 15 },
	# (engine chat M, 2026-10-15: m21, a creature search answers its own range from the spectators' cache: C3's finding (5))
	@{ Name = 'em21_spectators_range'; Bots = 0; Seconds = 15 },
	# (engine chat M, 2026-10-15: m22, Item:getContainer() gives a Container with its methods: the reward wall chat's (10))
	@{ Name = 'em22_get_container'; Bots = 0; Seconds = 15 },
	# (engine chat M, 2026-10-15: m26, a creature placed beside its square goes only where the zones take it, the reward
	# wall chat's finding (23); two test zones made once per server start)
	@{ Name = 'em26_place_zones'; Bots = 0; Seconds = 20 },
	@{ Name = 'up4080_respawn'; Bots = 0; Seconds = 230 },
	# (rw01, the reward wall chat: a summon gone 2 floors from its master; Bot Tester 3, put back by the test)
	@{ Name = 'sz_summon_floors'; Bots = 3; Seconds = 20 },
	@{ Name = 'j02_kv_logout_a'; Bots = 1; Seconds = 20 },
	@{ Name = 'j02_kv_logout_b'; Bots = 0; Seconds = 20 },
	@{ Name = 'j02_parallel_save'; Bots = 3; Seconds = 30 },
	@{ Name = 'j02_save_timing'; Bots = 1; Seconds = 30 },
	# (R1, the beta readiness chat, 2026-10-16: RUNNER-GROUPING.md section 9, the engine fixes' tests no runner called.
	# Parts that follow each other run in this order, the bot logging out and in between; a Php entry is a PHP step
	# against server 2, run between two of them: a pass is exit 0 with no FAIL line)
	# j01: an async write while a transaction is open (its own table, made and dropped)
	@{ Name = 'j01_transaction_lock'; Bots = 0; Seconds = 60 },
	# j03: the Bestiary classes, then the Cyclopedia titles in five states and the f pair (the bot as part a found it)
	@{ Name = 'j03_bestiary_classes'; Bots = 0; Seconds = 20 },
	@{ Name = 'j03_titles_a'; Bots = 1; Seconds = 20 },
	@{ Name = 'j03_titles_b'; Bots = 1; Seconds = 20 },
	@{ Name = 'j03_titles_c'; Bots = 1; Seconds = 20 },
	@{ Name = 'j03_titles_d'; Bots = 1; Seconds = 20 },
	@{ Name = 'j03_titles_e'; Bots = 1; Seconds = 20 },
	@{ Name = 'j03_titles_f1'; Bots = 1; Seconds = 20 },
	@{ Name = 'j03_titles_f2'; Bots = 1; Seconds = 20 },
	# j04: the Resting Areas' bonuses and regeneration
	@{ Name = 'j04_resting_bonuses'; Bots = 1; Seconds = 30 },
	@{ Name = 'j04_resting_regen'; Bots = 1; Seconds = 75 },
	# P0-E2's engine fixes: i03 the clock, i05 the depot limit (live: the fill of 15,000 items timed in its output; the
	# client's own path in three parts; a save and a relog), i06 the house bid, i04 level 8, i02 the reward chest, i01
	# the titles at login
	@{ Name = 'p0e2_clock'; Bots = 0; Seconds = 40 },
	@{ Name = 'p0e2_depot_limits'; Bots = 1; Seconds = 40 },
	@{ Name = 'p0e2_depot_client_setup'; Bots = 1; Seconds = 20 },
	@{ Name = 'p0e2_depot_client'; Php = $true },
	@{ Name = 'p0e2_depot_client_check'; Bots = 1; Seconds = 20 },
	@{ Name = 'p0e2_depot_save_a'; Bots = 1; Seconds = 30 },
	@{ Name = 'p0e2_depot_save_b'; Bots = 1; Seconds = 30 },
	@{ Name = 'p0e2_house_bid'; Php = $true },
	@{ Name = 'p0e2_level_eight'; Bots = 2; Seconds = 20 },
	@{ Name = 'lv2_death_setup'; Bots = 2; Seconds = 15 },
	@{ Name = 'p0e2_level_death_check'; Bots = 2; Seconds = 20 },
	@{ Name = 'p0e2_rewards'; Bots = 1; Seconds = 20 },
	@{ Name = 'p0e2_titles_a'; Bots = 1; Seconds = 20 },
	@{ Name = 'p0e2_titles_b'; Bots = 1; Seconds = 20 },
	# e06 the zones' creature lists, D54/D55 the wheel's datapack half, D35 the stack hint (i08's area), the upstream ports
	@{ Name = 'p4_zone_cache'; Bots = 0; Seconds = 20 },
	@{ Name = 'p4_wheel_engine'; Bots = 0; Seconds = 20 },
	@{ Name = 'a1_stack_hint'; Bots = 2; Seconds = 40 },
	@{ Name = 'up1_item_ranges'; Bots = 0; Seconds = 20 },
	@{ Name = 'up2_eat_sounds'; Bots = 1; Seconds = 30 }
)
# (engine chat M's other em tests run in its scripts below: they need its tester and scripted client, or restarts)
# Scripts (deploy\tests\<Name>.ps1): a pass is exit code 0, no FAIL line, then "VERDICT PASS" (Verdict) or this
# many DONE lines of its own run.ps1 tests (Done); [error] lines as above. A "VERDICT UNDECIDED" (exit 2) is skipped
$scripts = @(
	# (it can't tell on a day equal to its month: UNDECIDED)
	@{ Name = 'k06_log_dates'; Always = $true; Verdict = $true; Args = @('-Server', '2') },
	@{ Name = 'k02_crash'; Done = 2; Allowed = @(
			'\[error\] Query: INSERT INTO `kv_store`',
			'MySQL error \[1406\]: lunaris k02 test: this key is refused',
			'\[KVSQL\] - The database refused the key',
			"\[IOLoginData::savePlayer\] - Some of Bot Tester 1's keys were not saved") },
	@{ Name = 'k05_status_record'; Verdict = $true },
	@{ Name = 'x01_password_log'; Verdict = $true },
	@{ Name = 'j02_crash'; Done = 3 },
	# (the livestream viewer chat, 2026-10-14: f05, no stream viewer gets a "known" creature its client never met; a Lunaris
	# Client test build watches Bot Tester 1's stream on server 2 in a window of its own, with Bot Tester 2 in the scene:
	# deploy\out\livestream2, built as the script's header says)
	@{ Name = 'livestream-run'; Path = 'deploy\ltc\feasibility\livestream-run.ps1'; Always = $true; Verdict = $true; Args = @('-Server', '2') },
	# (playtest chat C, 2026-10-14: l01 and player.lua's two-handed block, a failed equip moves nothing; a throwaway level-25
	# knight on Bot Tester 3's account, played by a scripted real client, made and removed by the script)
	@{ Name = 'eq_moves'; Always = $true; Done = 1; Args = @('-Server', '2') },
	# (playtest chat C, 2026-10-14: the GM's /i, a datapack script, here with the other server-2 tests of chat C's fixes:
	# GOD's own client says each case; his bags are arranged and put back by the test; its edge cases run without a
	# server in tools-suite.ps1, gi_create_item_logic.php)
	@{ Name = 'gi_create_item'; Always = $true; Verdict = $true; Args = @('-Server', '2') },
	# (playtest chat C, 2026-10-14: l02 and the respawn list, a respawn waits while a player is near as in real Tibia; it
	# restarts server 2 twice, rateSpawn = 2 in server2\config.lua between, its bytes put back; the list's own test needs
	# no server: tools-suite.ps1, rsp_spawn_list.php)
	@{ Name = 'rsp_respawn'; Verdict = $true },
	# (engine chat M, 2026-10-14: the tests of its gold and item fixes, listed in the script's header; a throwaway
	# level-25 knight, "Gold Tester", on Bot Tester 3's account, played by a scripted real client, made and removed by the
	# script)
	@{ Name = 'em_gold'; Always = $true; Verdict = $true; Args = @('-Server', '2') },
	# (engine chat M, 2026-10-14: m08, a trade moves both items or neither; two throwaway knights, "Gold Tester" and
	# "Trade Tester", on Bot Tester 3's and 4's accounts, played by one scripted client, made and removed by the script)
	@{ Name = 'em_trade'; Always = $true; Verdict = $true; Args = @('-Server', '2') },
	# (engine chat M, 2026-10-15: m10 and m12, a failed or cut save never leaves its keys or rows without the rest; a
	# throwaway knight, "Gold Tester", played by a scripted client; triggers on its own row and test keys only; -Crash
	# kills server 2 with the tester online and starts it again)
	@{ Name = 'em_kv_held'; Always = $true; Verdict = $true; Args = @('-LostConnection') },
	@{ Name = 'em_kv_held'; Verdict = $true; Args = @('-Crash') },
	# (engine chat M, 2026-10-15: the upstream fixes it ported, listed in the script's header; "Gold Tester" played by a
	# scripted client; on a build without 00-upstream-4149 its first part crashes server 2, which it starts again)
	@{ Name = 'upstream_ports'; Always = $true; Verdict = $true },
	# (engine chat M, 2026-10-15: m16, a refused game login logs a warning, not an [error]; a PHP game client against
	# server 2, one session row of its own; it fails on any [error] in the log meanwhile, so nothing else may run then)
	@{ Name = 'em16_login_logs'; Always = $true; Verdict = $true },
	# (engine chat M, 2026-10-15: m19, a start that fails before its world loaded saves nothing; a copy of server 2's exe
	# in a folder of its own under %TEMP% with a throwaway database, never server 1 or 2)
	@{ Name = 'em19_failed_start'; Always = $true; Verdict = $true },
	# (engine chat M, 2026-10-15: m20, the daily save at its local time on the days the clocks change; compiled alone
	# against the build stage's src\lua\global\daily_time.hpp, no server)
	@{ Name = 'em20_daily_time'; Always = $true; Verdict = $true },
	# (engine chat M, 2026-10-15: part E, build-canary.ps1 builds the committed diffs only and keeps the time of a file
	# whose text did not change; make-fix.ps1 still works; in a scratch repository of its own under %TEMP%, no server)
	@{ Name = 'em_build_script'; Always = $true; Verdict = $true },
	# (engine chat M, 2026-10-14: its spawn fixes' tests, listed in the script's header; it restarts server 2 once per
	# spawn rate and once at the end, on a copy of its data\json folder whose events.json holds one event of the rate,
	# the folder's link put back and checked)
	@{ Name = 'em03_spawn'; Verdict = $true },
	# (R1, the beta readiness chat, 2026-10-16: RUNNER-GROUPING.md sections 9 and 15; the wrappers that hard-coded
	# server 1 take -Server 2. a1: Bot Tester 2 casts on Bot Tester 1's square (i08); g01-g04/g06: Bot Tester 1 casts
	# Avatar of Steel, its VIP time and storage put back; g06's badges: Bot Tester 2's account aged for one login; h01:
	# a coin change the website makes while the game changes the same balance; j04: the Resting Area statuses Bot Tester
	# 1's client receives; the config reload on the running server 2, server2\config.lua put back byte for byte)
	@{ Name = 'a1_spell_stack'; Always = $true; Done = 1; Args = @('-Server', '2') },
	@{ Name = 'p2_vip_engine'; Always = $true; Done = 2; Args = @('-Server', '2') },
	@{ Name = 'p2_vip_engine_badges'; Always = $true; Done = 3; Args = @('-Server', '2') },
	@{ Name = 'p2_coins_one_step'; Always = $true; Done = 1; Args = @('-Server', '2') },
	@{ Name = 'j04_resting_status'; Always = $true; Done = 1; Args = @('-Server', '2') },
	@{ Name = 'p6_config_reload'; Always = $true; Done = 4 },
	# (it STOPS AND STARTS server 2 twice: maxPlayers = 1 in server2\config.lua, the bytes put back; g05, VIP first in
	# the login queue)
	@{ Name = 'p2_vip_engine_queue'; Done = 2 }
)
if ($wanted) {
	$tests = @($tests | Where-Object { $wanted -contains $_.Name })
	$scripts = @($scripts | Where-Object { $wanted -contains $_.Name })
}
$scripts = @($scripts | Where-Object { $_.Always -or $WithRestarts })

# the [error] lines of an output: those its entry allows, those it doesn't, and whether the count fits
function Test-Errors([string[]]$lines, [hashtable]$entry) {
	$errors = @($lines | Where-Object { $_ -match '\[(error|critical)\]' -and $_ -notmatch '\[test ' })
	$allowed = @($entry.Allowed | Where-Object { $_ })
	$expected = @($errors | Where-Object { $line = $_; @($allowed | Where-Object { $line -match $_ }).Count -gt 0 })
	$unexpected = @($errors | Where-Object { $line = $_; @($allowed | Where-Object { $line -match $_ }).Count -eq 0 })
	$countOk = $true
	if ($entry.ContainsKey('Exact') -and $expected.Count -ne $entry.Exact) { $countOk = $false }
	if ($entry.ContainsKey('AtLeast') -and $expected.Count -lt $entry.AtLeast) { $countOk = $false }
	if ($expected.Count -or $entry.ContainsKey('Exact') -or $entry.ContainsKey('AtLeast')) {
		Write-Host ("   [error] lines it causes on purpose: {0}{1}" -f $expected.Count, $(if ($countOk) { '' } else { " (wanted $(if ($entry.ContainsKey('Exact')) { "exactly $($entry.Exact)" } else { "at least $($entry.AtLeast)" }))" }))
	}
	$unexpected | Select-Object -First 10 | ForEach-Object { Write-Host "   unexpected: $_" }
	return $unexpected.Count -eq 0 -and $countOk
}

if (-not $SkipSnapshot -and ($tests -or $scripts)) {
	foreach ($b in $snapBots) {
		& $php "$PSScriptRoot\bot_snapshot.php" --server=2 save "$outDir\bot-before-$($b -replace ' ', '_').json" $b
		if ($LASTEXITCODE -ne 0) { throw "bot_snapshot save failed (is $b logged out?)" }
	}
}

foreach ($test in $tests) {
	$out = "$outDir\$($test.Name).txt"
	$started = Get-Date
	if ($test.Php) {
		# a PHP step against server 2 (its game client or its database), between two server tests
		$proc = Start-Process $php -ArgumentList "`"$PSScriptRoot\$($test.Name).php`"" -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
		$null = $proc.Handle # (keeps its exit code readable)
		$proc | Wait-Process
		$lines = @(Get-Content $out)
		$fails = @($lines | Where-Object { $_ -cmatch '^FAIL ' })
		$ok = $proc.ExitCode -eq 0 -and $fails.Count -eq 0
		if (-not $ok) { $failed++ }
		Write-Host ("{0} {1}: exit {2} ({3:N0} s)" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $test.Name, $proc.ExitCode, ((Get-Date) - $started).TotalSeconds)
		$fails | Select-Object -First 10 | ForEach-Object { Write-Host "   $_" }
		continue
	}
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', '2', '-Seconds', $test.Seconds)
	if ($test.Bots -gt 0) { $runArgs += @('-Bots', $test.Bots) }
	$runArgs += $test.Name
	$helper = $null
	if ($test.Helper) {
		$helper = Start-Process $php -ArgumentList "$PSScriptRoot\$($test.Helper)", ($test.Seconds + 30) -RedirectStandardOutput "$out.helper.txt" -RedirectStandardError "$out.helper.err" -WindowStyle Hidden -PassThru
		$null = $helper.Handle # (keeps its exit code readable)
	}
	# (-PassThru | Wait-Process: -Wait would also wait for a canary.exe that run.ps1 had to start)
	Start-Process powershell.exe -ArgumentList $runArgs -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru | Wait-Process
	$helperOk = $true
	if ($helper) {
		if (-not $helper.WaitForExit(5000)) {
			Stop-Process -Id $helper.Id -Force
			$helper.WaitForExit()
		}
		$helperOk = $helper.ExitCode -eq 0
		Write-Host ("   helper {0}: {1}" -f $test.Helper, ((@(Get-Content "$out.helper.txt") + @(Get-Content "$out.helper.err")) -join ' '))
	}
	$lines = @(Get-Content $out)
	$testLines = @($lines | Where-Object { $_ -match "\[test $($test.Name)\]" })
	$fails = @($testLines | Where-Object { $_ -cmatch ' FAIL ' })
	$done = @($testLines | Where-Object { $_ -cmatch ' DONE \d+ passed' }) # (case-sensitive: a test's own line may say "nothing done", R1, 2026-10-16)
	Write-Host ("   {0}" -f $test.Name)
	$errorsOk = Test-Errors $lines $test
	$ok = $done.Count -eq 1 -and $fails.Count -eq 0 -and $errorsOk -and $helperOk
	if (-not $ok) { $failed++ }
	Write-Host ("{0} {1}: {2} ({3:N0} s)" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $test.Name, $(if ($done) { ($done[0] -replace '^.*DONE ', '') } else { 'no DONE line' }), ((Get-Date) - $started).TotalSeconds)
	$fails | ForEach-Object { Write-Host "   $_" }
}

foreach ($script in $scripts) {
	$out = "$outDir\$($script.Name).txt"
	# (a script elsewhere in the repository names its Path; the others are deploy\tests\<Name>.ps1)
	$scriptFile = if ($script.Path) { "$R\$($script.Path)" } else { "$PSScriptRoot\$($script.Name).ps1" }
	$scriptArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $scriptFile) + @($script.Args | Where-Object { $_ })
	$proc = Start-Process powershell.exe -ArgumentList $scriptArgs -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
	$null = $proc.Handle # (keeps its exit code readable)
	$proc | Wait-Process
	$lines = @(Get-Content $out)
	$verdict = @($lines | Where-Object { $_ -match '^VERDICT ' } | Select-Object -Last 1)
	if ($script.Verdict -and $verdict -and $verdict[0] -like 'VERDICT UNDECIDED*') {
		Write-Host "SKIP $($script.Name): $($verdict[0])"
		continue
	}
	$fails = @($lines | Where-Object { $_ -cmatch ' FAIL |^FAIL ' })
	$done = @($lines | Where-Object { $_ -cmatch '\[test [^\]]+\] DONE \d+ passed' })
	Write-Host ("   {0}" -f $script.Name)
	$errorsOk = Test-Errors $lines $script
	$ok = $proc.ExitCode -eq 0 -and $fails.Count -eq 0 -and $errorsOk -and $(if ($script.Verdict) { $verdict -and $verdict[0] -eq 'VERDICT PASS' } else { $done.Count -eq $script.Done })
	if (-not $ok) { $failed++ }
	Write-Host ("{0} {1}: exit {2}, {3}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $script.Name, $proc.ExitCode, $(if ($script.Verdict) { $(if ($verdict) { $verdict[0] } else { 'no verdict' }) } else { "$($done.Count) of $($script.Done) parts done" }))
	$fails | Select-Object -First 10 | ForEach-Object { Write-Host "   $_" }
}

if (-not $SkipSnapshot -and ($tests -or $scripts)) {
	# (the bots log out at the end of each run; give the last logout its save)
	Start-Sleep 5
	foreach ($b in $snapBots) {
		& $php "$PSScriptRoot\bot_snapshot.php" --server=2 compare "$outDir\bot-before-$($b -replace ' ', '_').json" $b
		if ($LASTEXITCODE -ne 0) { $failed++; Write-Host "FAIL $b changed (see above)" } else { Write-Host "PASS $b as before the suite" }
	}
}
Exit-RunLease $lease
Write-Host "the runs' output: $outDir"
Write-Host $(if ($failed) { "VERDICT FAIL ($failed)" } else { 'VERDICT PASS' })
exit $failed
