# Our game systems' tests on SERVER 2 (the reward wall chat, 2026-10-07): the daily rewards (the claim, its second
# connection race and its crash test), and the parts B and C of that chat as they come (a player's corpse, summons).
# Built like deploy\tests\engine-suite.ps1: each test runs through run.ps1 (Start-Process, output to a file, never
# piped); a test passes when its log lines have no FAIL, its DONE is there, and every [error] line Canary logged meanwhile
# is one the test causes on purpose (none so far). A test's Helper (a PHP script: a second database connection) is
# started just before it and must end with exit 0. Bot Tester 3 (the daily reward tests' bot) is snapshotted before and
# compared after, with a marker kept in its Store inbox (rw_inbox_guard): a test that removes items it never made fails.
# Last, the scripts that stop, kill or restart server 2: only with -WithRestarts (announce them to the other chats first).
# First, the tests that need no running server (the quality backlog chat, 2026-10-15): standalone checks with LuaJIT and
# stubs, and scripts that run a throwaway copy of the server on a throwaway database (never server 1 or 2; about two
# minutes each).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\systems-suite.ps1 [-Only rw_claim,rw_claim_crash] [-WithRestarts]
# Never pipe this script (Canary would inherit the pipe if run.ps1 had to start it).
param([string]$Only = '', [switch]$SkipSnapshot, [switch]$WithRestarts)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$outDir = "$R\logs\server2\systems-suite-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $outDir | Out-Null
$wanted = @($Only -split ',' | Where-Object { $_ })
$bot = 'Bot Tester 3'

# Allowed: the [error] lines a test causes on purpose (none yet)
$tests = @(
	@{ Name = 'p2_daily_reward'; Bots = 3; Seconds = 20 },
	@{ Name = 'rw_claim'; Bots = 3; Seconds = 30 },
	@{ Name = 'rw_cycle'; Bots = 3; Seconds = 25 },
	@{ Name = 'rw_jokers'; Bots = 3; Seconds = 30 },
	@{ Name = 'rw_ira_store'; Bots = 3; Seconds = 20 },
	@{ Name = 'rw_lane'; Bots = 3; Seconds = 25 },
	@{ Name = 'rw_scroll_rules'; Bots = 3; Seconds = 20 },
	@{ Name = 'rw_expiry'; Bots = 3; Seconds = 30 },
	@{ Name = 'rw_expiry_hooks'; Bots = 3; Seconds = 20 },
	# (two halves: the bot logs out after the first, its save, and in again for the second)
	@{ Name = 'rw_expiry_relog_a'; Bots = 3; Seconds = 20 },
	@{ Name = 'rw_expiry_relog_b'; Bots = 3; Seconds = 20 },
	@{ Name = 'kt_corpse_text'; Bots = 0; Seconds = 15 },
	# (a real death: Bot Tester 3 dies in the first half and is put back after its new login in the second; the death
	# script as server 2 loaded it at its start)
	@{ Name = 'kt_corpse_death_a'; Bots = 3; Seconds = 20 },
	@{ Name = 'kt_corpse_death_b'; Bots = 3; Seconds = 20 },
	@{ Name = 'sz_familiar_advance'; Bots = 3; Seconds = 15 },
	# (the engine decides: the exe server 2 runs; to test a new build start server 2 on it without run.ps1's -Restart)
	@{ Name = 'sz_summon_floors'; Bots = 3; Seconds = 20 },
	@{ Name = 'sz_summon_rules'; Bots = 3; Seconds = 25 },
	@{ Name = 'sz_familiar_pause'; Bots = 3; Seconds = 40 },
	# (two halves: the bot logs out after the first and in again for the second)
	@{ Name = 'sz_familiar_offline_a'; Bots = 3; Seconds = 15 },
	@{ Name = 'sz_familiar_offline_b'; Bots = 3; Seconds = 15 },
	# (a real death in a boss room: Bot Tester 3 dies in the first half and is put back after its new login in the second)
	@{ Name = 'sz_familiar_room_death_a'; Bots = 3; Seconds = 20 },
	@{ Name = 'sz_familiar_room_death_b'; Bots = 3; Seconds = 20 },
	@{ Name = 'rw_claim_race'; Bots = 3; Seconds = 40; Helper = 'rw_claim_race_locker.php' },
	# (the quality backlog chat, 2026-10-15: the fields quest scripts make decay once started; no bot)
	@{ Name = 'qb_field_decay_server'; Bots = 0; Seconds = 15 }
)
# Scripts (deploy\tests\<Name>.ps1): a pass is exit code 0, no FAIL line and this many DONE lines of its own run.ps1 tests
$scripts = @(
	@{ Name = 'rw_claim_crash'; Done = 3 },
	@{ Name = 'rw_grace_crash'; Done = 1 },
	# (house rent and inactivity at a start, on three throwaway characters)
	@{ Name = 'p1_houses'; Done = 1; Args = @('-Server', '2') }
)
# Needing no running server: a .php check (exit 0 and VERDICT PASS) or a .ps1 script on a throwaway copy (the same)
$standalone = @(
	@{ Name = 'qb_house_rent'; File = 'qb_house_rent.php' },
	@{ Name = 'qb_login_guards'; File = 'qb_login_guards.php' },
	@{ Name = 'qb_economy_order'; File = 'qb_economy_order.php' },
	@{ Name = 'qb_players_online'; File = 'qb_players_online.php' },
	@{ Name = 'qb_vip_sync'; File = 'qb_vip_sync.php' },
	@{ Name = 'qb_antibot_tick'; File = 'qb_antibot_tick.php' },
	@{ Name = 'qb_login_recruiter'; File = 'qb_login_recruiter.php' },
	@{ Name = 'qb_guild_war_kill'; File = 'qb_guild_war_kill.php' },
	@{ Name = 'qb_icon_timers'; File = 'qb_icon_timers.php' },
	@{ Name = 'qb_field_decay'; File = 'qb_field_decay.php' },
	@{ Name = 'qb_bounded_tables'; File = 'qb_bounded_tables.php' },
	@{ Name = 'qb_decay_to_overlap'; File = 'qb_decay_to_overlap.php' },
	# (the second quality backlog chat, 2026-10-15: login and logout events outside the quests, finding (7))
	@{ Name = 'qb2_login_guards'; File = 'qb2_login_guards.php' },
	# (VIP values kept through failed reads: no more than was bought; finding (9))
	@{ Name = 'qb2_vip_stale'; File = 'qb2_vip_stale.php' },
	@{ Name = 'qb_rent_crash'; File = 'qb_rent_crash.ps1' }
)
if ($wanted) {
	$tests = @($tests | Where-Object { $wanted -contains $_.Name })
	$scripts = @($scripts | Where-Object { $wanted -contains $_.Name })
	$standalone = @($standalone | Where-Object { $wanted -contains $_.Name })
}
$scripts = @($scripts | Where-Object { $WithRestarts })

$failed = 0
foreach ($check in $standalone) {
	$out = "$outDir\$($check.Name).txt"
	if ($check.File -like '*.php') {
		$proc = Start-Process $php -ArgumentList "`"$PSScriptRoot\$($check.File)`"" -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
	} else {
		$proc = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\$($check.File)" -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
	}
	$null = $proc.Handle # (keeps its exit code readable)
	$proc | Wait-Process
	$lines = @(Get-Content $out)
	$ok = $proc.ExitCode -eq 0 -and ($lines -contains 'VERDICT PASS')
	if (-not $ok) { $failed++ }
	Write-Host ("{0} {1}: exit {2}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $check.Name, $proc.ExitCode)
	$lines | Where-Object { $_ -cmatch '^FAIL ' } | Select-Object -First 10 | ForEach-Object { Write-Host "   $_" }
}

if (($tests -or $scripts) -and -not (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server2\canary.exe" })) {
	throw 'server 2 must be running (with /test): run.ps1 -Server 2 starts it'
}

function Test-Errors([string[]]$lines, [hashtable]$entry) {
	$errors = @($lines | Where-Object { $_ -match '\[(error|critical)\]' -and $_ -notmatch '\[test ' })
	$allowed = @($entry.Allowed | Where-Object { $_ })
	$unexpected = @($errors | Where-Object { $line = $_; @($allowed | Where-Object { $line -match $_ }).Count -eq 0 })
	$unexpected | Select-Object -First 10 | ForEach-Object { Write-Host "   unexpected: $_" }
	return $unexpected.Count -eq 0
}

if (-not $SkipSnapshot -and ($tests -or $scripts)) {
	# the marker in the bot's Store inbox (rw_inbox_guard, kept there for good): the snapshot holds an item the tests never
	# made, so a test that removes the inbox's other items fails the compare at the end
	$guardOut = "$outDir\rw_inbox_guard.txt"
	Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', '2', '-Bots', '3', '-Seconds', '10', 'rw_inbox_guard' `
		-RedirectStandardOutput $guardOut -RedirectStandardError "$guardOut.err" -WindowStyle Hidden -PassThru | Wait-Process
	if (-not (Select-String -Path $guardOut -Pattern '\[test rw_inbox_guard\] DONE \d+ passed, 0 failed' -Quiet)) { throw "the marker could not be put in $bot's Store inbox (rw_inbox_guard): $guardOut" }
	# (the bots' logout saves the marker; the snapshot needs the bot logged out)
	for ($try = 0; $try -lt 10; $try++) {
		Start-Sleep 2
		& $php "$PSScriptRoot\bot_snapshot.php" --server=2 save "$outDir\bot-before.json" $bot
		if ($LASTEXITCODE -eq 0) { break }
	}
	if ($LASTEXITCODE -ne 0) { throw "bot_snapshot save failed (is $bot logged out?)" }
}

foreach ($test in $tests) {
	$out = "$outDir\$($test.Name).txt"
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', '2', '-Seconds', $test.Seconds)
	if ($test.Bots -gt 0) { $runArgs += @('-Bots', $test.Bots) }
	$runArgs += $test.Name
	$helper = $null
	if ($test.Helper) {
		$helper = Start-Process $php -ArgumentList "$PSScriptRoot\$($test.Helper)" -RedirectStandardOutput "$out.helper.txt" -RedirectStandardError "$out.helper.err" -WindowStyle Hidden -PassThru
		$null = $helper.Handle # (keeps its exit code readable)
	}
	# (-PassThru | Wait-Process: -Wait would also wait for a canary.exe that run.ps1 had to start)
	Start-Process powershell.exe -ArgumentList $runArgs -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru | Wait-Process
	$helperOk = $true
	if ($helper) {
		if (-not $helper.WaitForExit(90000)) {
			Stop-Process -Id $helper.Id -Force
			$helper.WaitForExit()
		}
		$helperOk = $helper.ExitCode -eq 0
		Write-Host ("   helper {0}: {1}" -f $test.Helper, ((@(Get-Content "$out.helper.txt") + @(Get-Content "$out.helper.err")) -join ' '))
	}
	$lines = @(Get-Content $out)
	$testLines = @($lines | Where-Object { $_ -match "\[test $($test.Name)\]" })
	$fails = @($testLines | Where-Object { $_ -cmatch ' FAIL ' })
	$done = @($testLines | Where-Object { $_ -match ' DONE ' })
	$errorsOk = Test-Errors $lines $test
	$ok = $done.Count -eq 1 -and $fails.Count -eq 0 -and $errorsOk -and $helperOk
	if (-not $ok) { $failed++ }
	Write-Host ("{0} {1}: {2}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $test.Name, $(if ($done) { ($done[0] -replace '^.*DONE ', '') } else { 'no DONE line' }))
	$fails | ForEach-Object { Write-Host "   $_" }
}

foreach ($script in $scripts) {
	$out = "$outDir\$($script.Name).txt"
	$scriptArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\$($script.Name).ps1") + @($script.Args | Where-Object { $_ })
	$proc = Start-Process powershell.exe -ArgumentList $scriptArgs -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
	$null = $proc.Handle # (keeps its exit code readable)
	$proc | Wait-Process
	$lines = @(Get-Content $out)
	$fails = @($lines | Where-Object { $_ -cmatch ' FAIL |^FAIL ' })
	$done = @($lines | Where-Object { $_ -match '\[test [^\]]+\] .*DONE ' })
	$errorsOk = Test-Errors $lines $script
	$ok = $proc.ExitCode -eq 0 -and $fails.Count -eq 0 -and $errorsOk -and $done.Count -eq $script.Done
	if (-not $ok) { $failed++ }
	Write-Host ("{0} {1}: exit {2}, {3} of {4} parts done" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $script.Name, $proc.ExitCode, $done.Count, $script.Done)
	$fails | Select-Object -First 10 | ForEach-Object { Write-Host "   $_" }
}

if (-not $SkipSnapshot -and ($tests -or $scripts)) {
	# (the bots log out at the end of each run; give the last logout its save)
	Start-Sleep 8
	& $php "$PSScriptRoot\bot_snapshot.php" --server=2 compare "$outDir\bot-before.json" $bot
	if ($LASTEXITCODE -ne 0) { $failed++; Write-Host "FAIL $bot changed (see above)" } else { Write-Host "PASS $bot as before the suite" }
}
Write-Host "the runs' output: $outDir"
Write-Host $(if ($failed) { "VERDICT FAIL ($failed)" } else { 'VERDICT PASS' })
exit $failed
