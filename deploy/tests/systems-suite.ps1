# Our game systems' tests on SERVER 2 (the reward wall chat, 2026-10-07): the daily rewards (the claim, its second
# connection race and its crash test), and the parts B and C of that chat as they come (a player's corpse, summons).
# Built like deploy\tests\engine-suite.ps1: each test runs through run.ps1 (Start-Process, output to a file, never
# piped); a test passes when its log lines have no FAIL, its DONE is there, and every [error] line Canary logged meanwhile
# is one the test causes on purpose (none so far). A test's Helper (a PHP script: a second database connection) is
# started just before it and must end with exit 0. Every Bot Tester (1-10; R1, 2026-10-16: Bot Tester 3 only before) is
# snapshotted before and compared after, with a marker kept in Bot Tester 3's Store inbox (rw_inbox_guard): a test that
# removes items it never made fails; the suite holds server 2's lease from its start to its end.
# Last, the scripts: those marked Always restart nothing; the ones that stop, kill or restart server 2 run only with
# -WithRestarts (announce them to the other chats first).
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
# server 2's lease for the whole suite (finding (12) of the quality gate chat: no other run between two of its tests;
# its run.ps1 calls run inside it; it frees itself when this process ends), and every Bot Tester snapshotted (the tests
# below use Bot Testers 1-5 and 10): R1, the beta readiness chat, 2026-10-16
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server 2 -Root $R
$snapBots = 1..10 | ForEach-Object { "Bot Tester $_" }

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
	@{ Name = 'qb_field_decay_server'; Bots = 0; Seconds = 15 },
	# (the second quality backlog chat, 2026-10-15: the vial and the flower decay once started, and the resting werewolf
	# helmet worn on GOD's empty head slot becomes its timed form; no bot)
	@{ Name = 'qb2_decay_server'; Bots = 0; Seconds = 20 },
	# (R1, the beta readiness chat, 2026-10-16: RUNNER-GROUPING.md section 10, our systems' tests no runner called; D101
	# keeps these systems at launch. Phase 1: commands, the party bonus, quality of life, stages, the world type)
	@{ Name = 'p1_commands'; Bots = 1; Seconds = 30 },
	@{ Name = 'p1_party_bonus'; Bots = 0; Seconds = 20 },
	@{ Name = 'p1_stages'; Bots = 2; Seconds = 30 },
	@{ Name = 'p1_world_type'; Bots = 2; Seconds = 35; Env = @{ TIBIAOT_BOT_SECURE = '0' } },
	@{ Name = 'lib_party_participants'; Bots = 1; Seconds = 20 },
	# (Phase 2: the bank, Founder packs, skills, the Store, VIP bought on the website and in the game)
	@{ Name = 'p2_bank'; Bots = 1; Seconds = 30 },
	@{ Name = 'p2_founder_one_step'; Bots = 1; Seconds = 20 },
	@{ Name = 'p2_skills'; Bots = 1; Seconds = 30 },
	@{ Name = 'p2_store_balance_window'; Bots = 1; Seconds = 20 },
	# (r3 tests the Store's failure paths, which log on purpose: a give-back the database refused, a hireling's lamp that
	# can't be delivered; its header says so, and it checks the lines' words)
	# (the Lua fixes chat, 2026-10-16, finding (187): the Store saves the player right after a purchase; its S2 makes that
	# save fail on purpose with a test trigger on Bot Tester 1's row, so the save's failure lines are expected)
	@{ Name = 'lf_store_save'; Bots = 1; Seconds = 30; Allowed = @(
			'Query: UPDATE `players` SET `name` = ''Bot Tester 1''',
			'MySQL error \[1114\]: lunaris lf187 test: the table is full',
			'\[DBTransaction::executeWithinTransaction\] Error occurred during transaction, error: \[IOLoginData::savePlayerGuard\] - Failed to save player first: Bot Tester 1',
			'\[IOLoginData::savePlayer\] Error occurred saving player',
			'Failed to save player Bot Tester 1\.') },
	@{ Name = 'p2_store_r3'; Bots = 1; Seconds = 30; Allowed = @(
			'\[GameStore\] could not give back \d+ coins and \d+ transferable coins to account \d+ \(Bot Tester 1\): add them by hand',
			'\[GameStore\] a purchase of Bot Tester 1 \(account \d+\) took \d+ coins and could not give them back: add them by hand',
			"\[Player:addNewHireling\] error to add hireling lamp 'Mirabel' for player Bot Tester 1",
			'\[checkHouseAccess\] - the lamp of hireling Houselost could not reach the Store inbox of Bot Tester 1') },
	# (Phase 3: anti-bot, events, the economy, the full moon, the GM digest, the Hall of Fame, Moon Hunts)
	@{ Name = 'p3_antibot_hunting'; Bots = 1; Seconds = 30 },
	@{ Name = 'p3_antibot_report'; Bots = 2; Seconds = 30 },
	@{ Name = 'p3_double_xp'; Bots = 2; Seconds = 30 },
	@{ Name = 'p3_economy_command'; Bots = 0; Seconds = 20 },
	@{ Name = 'p3_economy_snapshot'; Bots = 0; Seconds = 30 },
	@{ Name = 'p3_economy_transfers'; Bots = 2; Seconds = 30 },
	@{ Name = 'p3_events_cmd'; Bots = 1; Seconds = 20 },
	@{ Name = 'p3_full_moon'; Bots = 0; Seconds = 20 },
	@{ Name = 'p3_gm_digest'; Bots = 1; Seconds = 20 },
	@{ Name = 'p3_moon_hunts_gm'; Bots = 1; Seconds = 20 },
	# (the command fixes, the level 8/9 guard (its death in two parts), the staff commands, a boss's own cooldown)
	@{ Name = 'cmd1_bless'; Bots = 1; Seconds = 20 },
	@{ Name = 'cmd2_bank_answers'; Bots = 2; Seconds = 30 },
	@{ Name = 'cmd3_command_texts'; Bots = 1; Seconds = 20 },
	@{ Name = 'lv1_level_stats'; Bots = 2; Seconds = 30 },
	@{ Name = 'lv2_death_setup'; Bots = 2; Seconds = 15 },
	@{ Name = 'lv2_death_check'; Bots = 2; Seconds = 20 },
	@{ Name = 'a5_broken_commands'; Bots = 1; Seconds = 50 },
	@{ Name = 'a5_staff_commands'; Bots = 1; Seconds = 40 },
	@{ Name = 'a6_transfer_names'; Bots = 1; Seconds = 30 },
	@{ Name = 'bs1_raceless_cooldown'; Bots = 0; Seconds = 20 },
	# (the forge's dust in a party, the wheel's datapack fixes: stand-ins, no bot)
	@{ Name = 'p4_forge_dust_party'; Bots = 0; Seconds = 20 },
	@{ Name = 'p4_wheel_datapack'; Bots = 0; Seconds = 20 },
	# (the Lunaris Client's own Lua run in the server's LuaJIT, GOD only: the Event Schedule's days, an NPC's words without
	# their braces, the wheel's build codes, the Helper module compiling, the Helper's and the wheel's data as the
	# server makes them: RUNNER-GROUPING.md sections 13 and 17)
	@{ Name = 'p4_client_calendar'; Bots = 0; Seconds = 20 },
	@{ Name = 'p4_npc_screen_text'; Bots = 0; Seconds = 20 },
	@{ Name = 'p4_wheel_codec'; Bots = 0; Seconds = 20 },
	@{ Name = 'p4_helper_syntax'; Bots = 0; Seconds = 20 },
	@{ Name = 'p4_helper_data'; Bots = 0; Seconds = 20 },
	@{ Name = 'p4_wheel_data'; Bots = 0; Seconds = 20 }
	# Held out until they put the bots back (found with the bots' snapshots on server 2, 2026-10-16: finding (5)
	# of "Findings (R1, the beta readiness chat, 2026-10-16)"): p1_qol, p3_antibot_botcheck, p3_hof_record (a real boss
	# kill), p3_moon_hunts, p3_moon_hunts_npc and p3_moon_hunts_shop change Bot Tester 1's experience, level, skills,
	# boss points, outfits or weapon proficiency (and Bot Tester 2's); p3_antibot_multiclient gives Bot Tester 3 a title;
	# p2_store_pay_first, p2_store_r2 and p2_vip_website_race leave Bot Tester 1's Store cooldown; the scripts p2_store and
	# p2_name_rules_store leave Bot Tester 10's purchases (blessings, summaries); the scripts p2_loyalty_v2 (Bot Tester 1's
	# Store cooldown set to 0) and pp2_spells (its put-back leaves Bot Tester 1's magic level, mana and capacity)
)
# Scripts (deploy\tests\<Name>.ps1): a pass is exit code 0, no FAIL line and this many DONE lines of its own run.ps1 tests
$scripts = @(
	@{ Name = 'rw_claim_crash'; Done = 3 },
	@{ Name = 'rw_grace_crash'; Done = 1 },
	# (house rent and inactivity at a start, on three throwaway characters)
	@{ Name = 'p1_houses'; Done = 1; Args = @('-Server', '2') },
	# (R1, the beta readiness chat, 2026-10-16: RUNNER-GROUPING.md sections 10 and 15. Those marked Always restart
	# nothing and run in every suite run: free premium with Web Tester, stamina with Bot Tester 3, free blessings with Bot
	# Testers 2-4, each putting back what it changes)
	@{ Name = 'p1_premium'; Always = $true; Done = 1; Args = @('-Server', '2') },
	@{ Name = 'p1_stamina'; Always = $true; Done = 1; Args = @('-Server', '2') },
	@{ Name = 'p1_blessings'; Always = $true; Done = 1; Args = @('-Server', '2') },
	# (the second quality backlog chat, 2026-10-15: VIP and its perks with Bot Testers 1 and 2, each putting back what it
	# changes by value, p2_vip_botstate.ps1; finding (10))
	@{ Name = 'p2_vip'; Always = $true; Done = 1; Args = @('-Server', '2') },
	@{ Name = 'p2_vip_perks'; Always = $true; Done = 1; Args = @('-Server', '2') },
	# (they stop and start server 2: the daily boosts' pick and a missed save, three starts; the event calendar's keys on
	# a copy of server 2's json folder, two starts)
	@{ Name = 'p3_daily_boosts'; Done = 5 },
	@{ Name = 'p3_events_active'; Done = 1 },
	# (the cloud steward for T2, 2026-10-21: cloud T2-04's crash test, two kills of server 2 and no bot: the boosted boss's daily
	# reset is not run again after a crash in its first hour; deploy/reviews/cloud/t2-verdicts-r1.md)
	@{ Name = 'cloud_t2_boosts_crash_server'; Done = 0 }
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
	# (items scripts make start their decay, the werewolf helmets as CipSoft's; every type with a duration has a decayTo)
	@{ Name = 'qb2_decay_starts'; File = 'qb2_decay_starts.php' },
	@{ Name = 'qb2_items_decay_to'; File = 'qb2_items_decay_to.php' },
	# (Soul War's pools keep their pending changes through a save; finding (8))
	@{ Name = 'qb2_soulwar_save'; File = 'qb2_soulwar_save.php' },
	# (the Lua fixes chat, 2026-10-16: the Lua copies of the daily-save time keep each day's own daylight saving; (205))
	@{ Name = 'lf_daily_clock'; File = 'lf_daily_clock.php' },
	# (removeMoneyBank pays with the engine's own payment, no absolute bank write; (172))
	@{ Name = 'lf_remove_money_bank'; File = 'lf_remove_money_bank.php' },
	# (the trade log's rows after the transfer, only for a trade that happened; (182))
	@{ Name = 'lf_trade_log'; File = 'lf_trade_log.php' },
	# (no creature drops a timed worn form; the hand-outs give the plain forms; (194))
	@{ Name = 'lf_active_items'; File = 'lf_active_items.php' },
	# (a report's target must be a character name before a file path is made; (213))
	@{ Name = 'lf_report_path'; File = 'lf_report_path.php' },
	# (a potion reads the "!flask" setting once per login, not the key-value store at every potion; K's (2))
	@{ Name = 'lf_potion_kv'; File = 'lf_potion_kv.php' },
	# (the pronoun helpers answer for every pronoun; the quality backlog chat's (5))
	@{ Name = 'lf_pronouns'; File = 'lf_pronouns.php' },
	# (the Store's name change asks the players table, no offline load: no [error] per free name; the quality backlog's (1))
	@{ Name = 'lf_store_name_check'; File = 'lf_store_name_check.php' },
	# (the buffs' sub-ids by the engine's AttrSubId_ names, one per skill; the quality gate chat's (4))
	@{ Name = 'lf_condition_subids'; File = 'lf_condition_subids.php' },
	# (the cloud T2 session's tests, brought in by the cloud steward for T2, 2026-10-21: deploy/reviews/cloud/t2-verdicts-r1.md)
	# (the guild leader's !outfit dresses only members in an outfit of their own, no disguise; cloud T2-05)
	@{ Name = 'cloud_t2_guild_outfit'; File = 'cloud_t2_guild_outfit.php' },
	# (the name check of !transfer and the bank NPCs loads no offline character; cloud T2-06)
	@{ Name = 'cloud_t2_existing_name'; File = 'cloud_t2_existing_name.php' },
	# (The Rookie Guard's Kraknaknork timer moves only a player still in the throne room; cloud T2-07)
	@{ Name = 'cloud_t2_rookie_boss_timer'; File = 'cloud_t2_rookie_boss_timer.php' },
	# (the login loads the tracked quest missions under its pcall; cloud T2-08)
	@{ Name = 'cloud_t2_login_tracker'; File = 'cloud_t2_login_tracker.php' },
	# (the magic gold converter runs one loop per player; cloud T2-09)
	@{ Name = 'cloud_t2_gold_converter'; File = 'cloud_t2_gold_converter.php' },
	# (keys our code left missing in the key-value store are kept: no query per read on hot paths; cloud T2-01)
	@{ Name = 'cloud_t2_kv_misses'; File = 'cloud_t2_kv_misses.php' },
	# (a Moon Hunts purchase or claim saves the player at once; Marks the database refused are written again; cloud T2-02)
	@{ Name = 'cloud_t2_moon_hunts_save'; File = 'cloud_t2_moon_hunts_save.php' },
	# (a hireling's row follows its lamp: written when placed, inactive only once its lamp is saved; cloud T2-03)
	@{ Name = 'cloud_t2_hireling_row'; File = 'cloud_t2_hireling_row.php' },
	# (the boosted boss's daily reset is recorded in global_storage too: a crash in the first hour does not reset it again; cloud T2-04)
	@{ Name = 'cloud_t2_boosts_crash'; File = 'cloud_t2_boosts_crash.php' },
	# (a hireling whose owner cannot be loaded no longer stops the others at the start; cloud T2-10)
	@{ Name = 'cloud_t2_hireling_owner'; File = 'cloud_t2_hireling_owner.php' },
	@{ Name = 'qb_rent_crash'; File = 'qb_rent_crash.ps1' }
)
if ($wanted) {
	$tests = @($tests | Where-Object { $wanted -contains $_.Name })
	$scripts = @($scripts | Where-Object { $wanted -contains $_.Name })
	$standalone = @($standalone | Where-Object { $wanted -contains $_.Name })
}
$scripts = @($scripts | Where-Object { $_.Always -or $WithRestarts })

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
	foreach ($b in $snapBots) {
		for ($try = 0; $try -lt 10; $try++) {
			Start-Sleep 2
			& $php "$PSScriptRoot\bot_snapshot.php" --server=2 save "$outDir\bot-before-$($b -replace ' ', '_').json" $b
			if ($LASTEXITCODE -eq 0) { break }
		}
		if ($LASTEXITCODE -ne 0) { throw "bot_snapshot save failed (is $b logged out?)" }
	}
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
	# (an entry's Env: variables its run needs, set for that run only; R1, 2026-10-16: p1_world_type's attacking bot
	# turns secure mode off with TIBIAOT_BOT_SECURE=0)
	foreach ($k in @($test.Env.Keys | Where-Object { $_ })) { [Environment]::SetEnvironmentVariable($k, $test.Env[$k], 'Process') }
	# (-PassThru | Wait-Process: -Wait would also wait for a canary.exe that run.ps1 had to start)
	Start-Process powershell.exe -ArgumentList $runArgs -RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru | Wait-Process
	foreach ($k in @($test.Env.Keys | Where-Object { $_ })) { [Environment]::SetEnvironmentVariable($k, $null, 'Process') }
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
	$done = @($testLines | Where-Object { $_ -cmatch ' DONE \d+ passed' }) # (case-sensitive: a test's own line may say "nothing done", R1, 2026-10-16)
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
	$done = @($lines | Where-Object { $_ -cmatch '\[test [^\]]+\] DONE \d+ passed' })
	$errorsOk = Test-Errors $lines $script
	$ok = $proc.ExitCode -eq 0 -and $fails.Count -eq 0 -and $errorsOk -and $done.Count -eq $script.Done
	if (-not $ok) { $failed++ }
	Write-Host ("{0} {1}: exit {2}, {3} of {4} parts done" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $script.Name, $proc.ExitCode, $done.Count, $script.Done)
	$fails | Select-Object -First 10 | ForEach-Object { Write-Host "   $_" }
}

if (-not $SkipSnapshot -and ($tests -or $scripts)) {
	# (the bots log out at the end of each run; give the last logout its save)
	Start-Sleep 8
	# the bots' squares put back: p1_stages, p1_world_type and p3_antibot_report leave a bot on the square they moved it
	# to (R1, 2026-10-16; finding (5) of R1's findings); every moved bot is named here, and the compare below checks the rest
	$cfg2 = [IO.File]::ReadAllText("$R\server2\config.lua")
	$env:MYSQL_PWD = [regex]::Match($cfg2, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	try {
		foreach ($b in $snapBots) {
			$p = (Get-Content "$outDir\bot-before-$($b -replace ' ', '_').json" -Raw | ConvertFrom-Json).players
			$q = "UPDATE players SET posx = $([int]$p.posx), posy = $([int]$p.posy), posz = $([int]$p.posz) WHERE name = '$b' AND id NOT IN (SELECT player_id FROM players_online) AND (posx <> $([int]$p.posx) OR posy <> $([int]$p.posy) OR posz <> $([int]$p.posz)); SELECT ROW_COUNT();"
			$moved = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary lunaris_test2 --batch --skip-column-names -e $q
			if ($LASTEXITCODE -ne 0) { throw "putting $b's square back failed" }
			if ([int]$moved -gt 0) { Write-Host "   $b was left on another square: put back on $($p.posx),$($p.posy),$($p.posz)" }
		}
	} finally { $env:MYSQL_PWD = $null }
	foreach ($b in $snapBots) {
		& $php "$PSScriptRoot\bot_snapshot.php" --server=2 compare "$outDir\bot-before-$($b -replace ' ', '_').json" $b
		if ($LASTEXITCODE -ne 0) { $failed++; Write-Host "FAIL $b changed (see above)" } else { Write-Host "PASS $b as before the suite" }
	}
}
Exit-RunLease $lease
Write-Host "the runs' output: $outDir"
Write-Host $(if ($failed) { "VERDICT FAIL ($failed)" } else { 'VERDICT PASS' })
exit $failed
