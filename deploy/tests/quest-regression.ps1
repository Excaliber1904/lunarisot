# The quest regression (Q0 quest foundation chat, 2026-10-05; deploy/quest-chats/BATCH-RULES.md): every quest walkthrough
# test, one per run.ps1 call (the bot tests share "Bot Tester 1"), then a table: test, result, checks passed, time.
# Each test's run.ps1 arguments come from its own header ("run.ps1 -Bots 1 -Seconds 90 af1_start", also the setup +
# "@say ..." / "@use ..." + check form), so a new quest test only needs its header and a line in $Quests below.
# Never pipe or redirect this script or run.ps1 (Canary inherits the pipe and the caller hangs): run it in a console, or
# start it with Start-Process and output files. Results: logs\quest-regression-<stamp>\ (one file per call, summary.txt).
# From a script, wait with "Start-Process ... -PassThru | Wait-Process", never "Start-Process -Wait": that waits for the
# Canary a -Restart starts too, until the next stop (quest lane 2 lost a tool call to it twice, lesson L19).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\quest-regression.ps1 [-Only af,rm7_full,...] [-Full] [-Restart] [-List] [-NoSnapshot]
# -Only: quest keys (af, rm, iod, gm, vdt, cs, ciq, tombs, isoy, other) or test names; -Full: only the whole-quest tests; -List: print the
# plan and run nothing; -Restart: restart Canary first (announce it to the other chats before: BATCH-RULES "Sharing the
# server") and run the tests that need a fresh server (af9_spawn_events, cs7_startup), which are skipped otherwise.
# Before each call it waits while another chat's bot test runs on the same server (it counts setup\bot.php processes;
# command lines are never printed: they hold passwords). Bot Tester 1 is recorded before and compared after
# (bot_snapshot.php). -Server 2: the second test server (deploy\quest-chats\README.md "Servers").
param([switch]$Restart, [string[]]$Only = @(), [switch]$Full, [switch]$List, [switch]$NoSnapshot, [ValidateSet(1, 2)][int]$Server = 1)
# (powershell -File passes "a,b" as one word)
$Only = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$repo\tools\php\php.exe"

# The quests and their tests, in run order. Full = the whole-quest walkthrough; AfterRestart = only right after a restart.
$Quests = [ordered]@{
	'af'    = @{ Name = 'An Ancient Feud'; Tests = @('af1_start', 'af2_investigation', 'af3_rhargu', 'af4_ritual', 'af4_phrase_setup', 'af5_kills', 'af6_column', 'af6_heliodor', 'af7_end', 'af8_full', 'af10_boss_timer', 'af11_boss_kill', 'af12_skull_clock', 'af13_stump', 'af13_stump_setup', 'gv1_minis_timer', 'af9_spawn_events'); Full = @('af8_full'); AfterRestart = @('af9_spawn_events') }
	'rm'    = @{ Name = 'Ravenous Madness'; Tests = @('rm1_hector', 'rm2_kills', 'rm3_doors', 'rm4_rewards', 'rm5_benjamin', 'rm6_spawns', 'rm7_full'); Full = @('rm7_full'); AfterRestart = @() }
	'iod'   = @{ Name = 'Child of Destiny (Isle of Destiny)'; Tests = @('iod1_oracle', 'iod2_neill_tylius', 'iod3_shanoya_salbra', 'iod4_gate_seer', 'iod5_masters', 'iod6_cellars', 'iod7_kurt', 'iod8_level_ten', 'iod9_full'); Full = @('iod9_full'); AfterRestart = @() }
	'gm'    = @{ Name = 'Goblin Merchant'; Tests = @('gm1_rafzan', 'gm2_tools', 'gm3_perfume', 'gm4_guards', 'gm5_kills', 'gm6_daily'); Full = @(); AfterRestart = @() }
	'vdt'   = @{ Name = 'Venore Daily Tasks'; Tests = @('vdt1_norman', 'vdt2_maintenance', 'vdt3_pathfinder', 'vdt4_sabotage', 'vdt5_daily'); Full = @(); AfterRestart = @() }
	'cs'    = @{ Name = 'The Curse Spreads'; Tests = @('cs7_startup', 'cs1_start', 'cs2_notes', 'cs3_brew', 'cs4_cormaya', 'cs5_alphas', 'cs6_alpha_kill', 'cs8_full', 'cs9_symbol_setup'); Full = @('cs8_full'); AfterRestart = @('cs7_startup') }
	'ciq'   = @{ Name = 'Captain Iglues Treasure Quest'; Tests = @('ciq_full'); Full = @('ciq_full'); AfterRestart = @() }
	'tombs' = @{ Name = 'The Ancient Tombs'; Tests = @('tombs_full', 'p0e2_tombs'); Full = @('tombs_full'); AfterRestart = @() }
	'isoy'  = @{ Name = 'In Service of Yalahar'; Tests = @('p0e3_yalahar_room', 'p0e3_yalahar_use', 'isoy_palimuth', 'isoy_azerus', 'p0e2_isoy'); Full = @('isoy_palimuth', 'isoy_azerus'); AfterRestart = @() }
	'al'    = @{ Name = 'The Almanac of the Dark Orders'; Tests = @('al0b_lib', 'al0c_objects', 'al0d_creatures', 'al0_map', 'al3n_npcs', 'al1_ashes', 'al2_reading', 'al3_library', 'al4_hills', 'al4b_night_spawner', 'al_reveal', 'al5a_tracer', 'al5_seal', 'al5b_moon_road', 'al5c_inner_hall', 'al5d_road_load', 'al6_heliodor', 'al6b_altar', 'al6b_altar_setup', 'al7_lever', 'al7b_mechanics', 'al7c_reward_rule', 'al7d_end', 'al8_hunt', 'al_full'); Full = @('al_full'); AfterRestart = @() }
	'dp'    = @{ Name = 'Dawnport (the Dawnport Quest, leaving the island, the Sanctuary of the Lizard God)'; Tests = @('dp1_quest', 'dp2_leave', 'dp3_sanctuary', 'q1005_lizard_god', 'n3_dawnport'); Full = @('dp1_quest', 'dp2_leave'); AfterRestart = @() }
	'wotm'  = @{ Name = 'The Way of the Monk (the Blue Valley, its NPCs, the Wheel of Destiny points)'; Tests = @('wotm_lines', 'wotm_map', 'n3_blue_valley', 'p4_wheel_shrines', 'wotm_full'); Full = @('wotm_full'); AfterRestart = @() }
	'pr'    = @{ Name = 'The Phase Regalia (the moon armor and weapons: the 26 items, the wearer list, the perks, Attunement, the drop, Suhayla''s chance, the art rounds'' switches, the cost per hit)'; Tests = @('pr1_items', 'pr2_wearers', 'pr3_perks_offense', 'pr4_perks_defense', 'pr5_perks_support', 'pr6_full_moon', 'pr7_pvp', 'pr8_drop', 'pr8b_suhayla', 'pr8c_damage_count', 'pr11_rounds', 'pr10_load'); Full = @(); AfterRestart = @() }
	'dj'    = @{ Name = 'The Djinn War (both factions, Melchior, the djinns'' topics)'; Tests = @('n3_djinn_war_efreet', 'dj_efreet_lines', 'dj_efreet_full', 'dj_marid_lines', 'dj_marid_full', 'dj_talk_gates'); Full = @('dj_efreet_full', 'dj_marid_full'); AfterRestart = @() }
	'ft'    = @{ Name = 'Friends and Traders (the Sweaty Cyclops, Marina, the Blessed Stake)'; Tests = @('n3_friends_and_traders', 'ft_cyclops', 'ft_cyclops_trades', 'ft_marina', 'ft_marina_answers', 'ft_stake'); Full = @('ft_cyclops', 'ft_marina', 'ft_stake'); AfterRestart = @() }
	'es'    = @{ Name = 'The Explorer Society (the four ranks and their missions, Lurik''s three, the buy-backs, the society''s NPCs)'; Tests = @('n3_explorer_society', 'npc001_angus', 'q3007_explorer_findings', 'es_gates', 'es_full'); Full = @('es_full'); AfterRestart = @() }
	'si'    = @{ Name = 'The Shattered Isles (Sabrehaven''s town missions in any order, Ray''s missions, the counterspell, the hub, Ferumbras'' Citadel, the NPCs)'; Tests = @('n3_the_shattered_isles', 'q3011_goroma_sacrifice', 'map002_laguna_turtle', 'si_gates', 'si_full'); Full = @('si_full'); AfterRestart = @() }
	'bt'    = @{ Name = 'The Barbarian Test (the mead, the bear, the mammoth, Sven, Halvar''s arena)'; Tests = @('n3_barbarian_test', 'bt_gates', 'bt_full'); Full = @('bt_full'); AfterRestart = @() }
	'tt'    = @{ Name = 'The Travelling Trader (Rashid''s week, his places and day, the Outlaw Camp door, the cheese and the vase)'; Tests = @('tt_places', 'tt_door_setup', 'tt_full'); Full = @('tt_full'); AfterRestart = @() }
	'pm'    = @{ Name = 'The Postman Missions (Kevin, the ten missions, the passages, the ranks, the post office prices)'; Tests = @('p0e2_postman', 'pm_full', 'pm_hall_of_fame'); Full = @('pm_full'); AfterRestart = @() }
	'kn'    = @{ Name = 'Killing in the Name of... (the Quest Log, the boss rooms, Grizzly Adams'' bosses and ranks)'; Tests = @('kn_quest_log', 'p4_grizzly_data', 'kn_boss_rooms', 'kn_grizzly_boss', 'kn_djinn_reward', 'p4_grizzly_flow'); Full = @('kn_grizzly_boss'); AfterRestart = @() }
	'rs'    = @{ Name = 'The Roshamuul Quest (the cistern''s stairs walked, a maze without traps; the Giant Traverse''s mortar, troughs and cave ramps; the Walls'' horns, shrines, chambers and raid; the kills Sandomo pays for; Sandomo''s book and clusters, the camp''s lines; Eruaran''s Umbral creation and Dream Warden addons, his lines; Morax''s Not Afraid of the Dark and Ancient Dreams, the mines'' box, fog lanterns and nebuliser, the kills counted for each player who hit; Morax''s and the Dream Butterfly''s lines; A Cup of Tea: the pottery, the brew, Morax''s bed, his dream (its map), the dreaming Morax''s tea, trade and lines; Waters of Life: the levers, the pendulum, the spines, the Shiversleep chamber, its vortex and reward room, the timers and the login there; the Dream Butterfly''s A Retched Beginning and Face Your Fears: the kills counted, the hand-ins, the waits; Mend What''s Broken: the glimmering plants, the faces, the pond room, Dream Wright, the curse; Soothing Bad Dreams: the pan and the river, the humming blossoms and their books, the bad dreams soothed, the bookcase and the pile of bones rooms, the timers and the login there; the base Dream Warden outfit at Eruaran, its addons, Dream Warden; The First Mate: the eleven bottles, the dig spot, the cave, Han, the Lower Roshamuul Quest Log)'; Tests = @('rs1_cistern_stairs', 'rs2_giant_traverse', 'rs4_walls', 'mon010_roshamuul_kills', 'rs3_sandomo', 'q2025_sandomo_record', 'n3_roshamuul_camp', 'rs5_eruaran', 'n3_roshamuul_eruaran', 'rs6_morax', 'rs7_mines', 'n3_roshamuul_upper', 'rs8_tea', 'rs9_dream', 'rs10_waters', 'rs11_butterfly_kills', 'rs12_mend', 'rs13_soothe', 'rs14_dream_warden', 'rs15_first_mate'); Full = @(); AfterRestart = @() }
	'login' = @{ Name = 'The first login (the welcome first, then Customise Character)'; Tests = @('first_login_order', 'p1_welcome'); Full = @(); AfterRestart = @() }
	'hc'    = @{ Name = 'Damage handlers (Soul War, Cults of Tibia, shared life: damage arrives negative, lesson L32)'; Tests = @('hc1_damage_sign'); Full = @(); AfterRestart = @() }
	'pra'   = @{ Name = 'The Phase Regalia''s objects (S2: ids 64000-64025 in the server''s appearances: names, slots, Market rows, forge classification)'; Tests = @('s2_regalia_objects'); Full = @(); AfterRestart = @() }
	'km'    = @{ Name = 'The Kilmaresh Quest (The Revenge of the Ogres: Saideh, the cage key, the crypt''s six tests, its doors, the Scorpion Grave, the grave hall; Fafnar''s Wrath and Gifts for Moe: the Ambassador''s house, Urmahlullu''s ring, Moe, the Ambassador''s Mind, the Empress''s audience, the masks and statues; Midnight Rituals: Kallimae, the four members, the gathering, the omens, a player''s own items on the crates'' squares; The Boards that Mean the World: Alyxo, the demons, the favours, the lyre''s door, the net; A Shark in Need: Ninev, the salve; Aspiring Oracle: Taya, Narsai, the Eye of Suon, the sacrifices, Enusat, the wine through a real client, no quest gem in two demons'' loot; Wanted: Eshaya, Kallimae''s ritual, the mirror, the outlaws, the Citizen of Issavi outfit and addons; the Regalia of Suon: Yonan, the gryphon, a gryphon rider''s greetings, Sun and Sea; the Nykri River shortcuts: the bridges and the Salt Caves'' boat at startup, all seven missions, the four boats both ways, the boats through a real client)'; Tests = @('km1_ogres', 'km2_fafnar', 'km3_rituals', 'km3b_carried_setup', 'km4_boards', 'km5_shark', 'km6_oracle', 'km6b_wine_setup', 'km6c_demon_gems', 'km7_wanted', 'km8_regalia', 'km9_shortcuts', 'km9b_boats_setup'); Full = @('km1_ogres', 'km2_fafnar', 'km3_rituals', 'km4_boards', 'km5_shark', 'km6_oracle', 'km7_wanted', 'km8_regalia', 'km9_shortcuts'); AfterRestart = @() }
	'gd'    = @{ Name = 'The Grave Danger Quest (the bosses'' damage handlers: real hits, damage counted positive; the Ugly Monster; Scarlett and a hit by nobody; Jack Springer in CipSoft''s lines, the report at any time, the reward; the Quest Log''s graves and count; Lord Azaram''s and Sir Baeloc''s kill event; the Order of the Cobra; the dead ids on the map: the Cobra Bastion''s fire walls and door, Duke Krule''s way out; the twelve graves through their own handlers: the holy water, the lich knights'' deaths; the Hand of the Inquisition addons)'; Tests = @('gd1_damage_sign', 'gd2_jack', 'gd3_cobra_ids', 'gd4_graves', 'hi1_addons'); Full = @(); AfterRestart = @() }
	'bb'    = @{ Name = 'Bigfoot''s Burden (the recruitment in CipSoft''s lines; the tasks, ranks and Gnomally''s trades; the warzones 1-3: Gnomission, the teleporters, the boss rooms'' 20 hours, the wall, Versperoth, the chests; the gnomes'' topics)'; Tests = @('n3_bigfoots_burden', 'n3_roshamuul_gnomegate_percht', 'bb1_recruitment', 'bb2_tasks', 'bb3_warzones'); Full = @('bb1_recruitment'); AfterRestart = @() }
	'dd'    = @{ Name = 'Dangerous Depths and the Makeshift Warrior outfits (the three task leaders in CipSoft''s lines: every task, its 20 hours, the bonuses, the tools, the pesticide, the suspicious devices, the status; the warzones'' access: the portals, the pumps for the points, the 8 hours; the boss rooms'' 4 hours, the time-out, the lava pumps behind the bosses; the outfit and its addons)'; Tests = @('n3_dangerous_depths', 'dd1_tasks', 'dd2_access', 'dd3_bosses', 'mw1_makeshift'); Full = @('dd1_tasks'); AfterRestart = @() }
	'other' = @{ Name = 'Other quest checks'; Tests = @('npc025_inigo_rookgaard', 'seymour1_destiny', 'qp1_guide_keys', 'map007_duplicate_chests', 'p0e1_creatures', 'p0e2_quest_log', 'p0e4_elemental_exit', 'p0e5_chest_messages', 'p0e6_koshei_pages', 'p0e7_item_slots', 'p0e2_lionsrock', 'p0e2_zoltan', 'p0e2_pale_count', 'p0e2_omrafir', 'p0e2_pike', 'p0e2_shargon', 'startup_items_block'); Full = @(); AfterRestart = @() }
}
# arguments for tests whose header has no run.ps1 line
$Defaults = @{ 'npc025_inigo_rookgaard' = @('-Bots', '1', '-Seconds', '60'); 'qp1_guide_keys' = @('-Seconds', '30'); 'map007_duplicate_chests' = @('-Seconds', '20'); 'q1005_lizard_god' = @('-Seconds', '20'); 'n3_dawnport' = @('-Bots', '1', '-Seconds', '480') }
$Defaults['n3_blue_valley'] = @('-Bots', '1', '-Seconds', '90') # (P0-B) its generated header names no run.ps1 line; ~55 s
$Defaults['n3_djinn_war_efreet'] = @('-Bots', '1', '-Seconds', '90') # (P0-C1) Melchior's topics; ~55 s
$Defaults['n3_friends_and_traders'] = @('-Bots', '1', '-Seconds', '130') # (P0-C1) the Sweaty Cyclops' and Marina's topics; ~90 s
$Defaults['n3_explorer_society'] = @('-Bots', '1', '-Seconds', '240') # (P0-D) five NPCs, 111 lines
$Defaults['npc001_angus'] = @('-Seconds', '40') # (P0-D) the GOD character only
$Defaults['q3007_explorer_findings'] = @('-Seconds', '40') # (P0-D) the GOD character only
$Defaults['n3_the_shattered_isles'] = @('-Bots', '1', '-Seconds', '420') # (P0-D) eleven NPCs, 293 lines; ~5 min
$Defaults['q3011_goroma_sacrifice'] = @('-Seconds', '20') # (P0-D) the GOD character only
$Defaults['map002_laguna_turtle'] = @('-Seconds', '20') # (P0-D) the GOD character only
$Defaults['n3_barbarian_test'] = @('-Bots', '1', '-Seconds', '150') # (P0-D) Sven's 39 topics
$Defaults['p4_grizzly_data'] = @('-Seconds', '30') # (P0-C2) the task table against TibiaWiki; no bot
$Defaults['p4_grizzly_flow'] = @('-Bots', '1', '-Seconds', '240') # (P0-C2) join, a real kill, report, the five ranks
$Defaults['n3_roshamuul_camp'] = @('-Bots', '1', '-Seconds', '150') # (P0-G) Sandomo, Mortis, Maun, Gederas: 64 lines; ~90 s
$Defaults['mon010_roshamuul_kills'] = @('-Seconds', '20') # (P0-G) the GOD character only
$Defaults['q2025_sandomo_record'] = @('-Seconds', '30') # (P0-G) the GOD character beside Sandomo; ~8 s
$Defaults['n3_roshamuul_eruaran'] = @('-Bots', '1', '-Seconds', '90') # (P0-G) Eruaran: 34 lines; ~45 s
$Defaults['n3_roshamuul_upper'] = @('-Bots', '1', '-Seconds', '90') # (P0-G2) Morax, the Dream Butterfly: 31 lines; ~40 s
$Defaults['n3_bigfoots_burden'] = @('-Bots', '1', '-Seconds', '270') # (P0-H1) eleven gnomes and Xelvar's topics; ~3 min
$Defaults['n3_roshamuul_gnomegate_percht'] = @('-Bots', '1', '-Seconds', '40') # (P0-G; in a runner since P0-H1) Doctor Gnomedix, Gnomenursey, a Bigfoot Soldier; ~12 s
$Defaults['n3_dangerous_depths'] = @('-Bots', '1', '-Seconds', '100') # (P0-H1) Gnomus, Klom Stonecutter, Lardoc Bashsmite: 34 lines; ~1 min

# the run.ps1 arguments a test's header names (comment lines joined; "-- " markers removed)
function Get-RunArgs([string]$test) {
	$file = "$PSScriptRoot\$test.lua"
	if (-not (Test-Path $file)) { throw "no test file $file" }
	$header = @()
	foreach ($line in (Get-Content $file -TotalCount 25)) {
		if ($line -notmatch '^\s*--') { break }
		$header += ($line -replace '^\s*--+\s?', '')
	}
	$text = $header -join ' '
	$at = $text.IndexOf('run.ps1')
	if ($at -lt 0) {
		if ($Defaults.ContainsKey($test)) { return , (@($Defaults[$test]) + @($test)) }
		throw "$test.lua: no run.ps1 line in its header and no default"
	}
	$rest = $text.Substring($at + 7)
	$runArgs = @()
	while ($true) {
		$rest = $rest.TrimStart()
		if ($rest -match '^-Restart\b') { $rest = $rest.Substring(8); continue } # quest-regression decides restarts
		if ($rest -match '^-Server\s+\d+') { $rest = $rest.Substring($Matches[0].Length); continue } # and the server (its own -Server)
		if ($rest -match '^(-Bots|-Seconds)\s+(\d+)') { $runArgs += $Matches[1], $Matches[2]; $rest = $rest.Substring($Matches[0].Length); continue }
		if ($rest -match '^--\s') { $rest = $rest.Substring(2); continue }
		if ($rest -match '^"([^"]*)"') { $runArgs += $Matches[1]; $rest = $rest.Substring($Matches[0].Length); continue }
		if ($rest -match '^([a-z][a-z0-9_]*)' -and (Test-Path "$PSScriptRoot\$($Matches[1]).lua")) { $runArgs += $Matches[1]; $rest = $rest.Substring($Matches[0].Length); continue }
		break
	}
	if (-not ($runArgs | Where-Object { $_ -eq $test })) { throw "$test.lua: its header's run.ps1 line does not name the test" }
	return , $runArgs
}

function Test-Wanted([string]$key, [string]$test) {
	if ($Full -and -not ($Quests[$key].Full -contains $test)) { return $false }
	return $Only.Count -eq 0 -or $Only -contains $key -or $Only -contains $test
}

# another chat's bot test running on this server? (count only; server 2's bots carry its port 7272)
function Get-BotProcessCount {
	return @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { $_.CommandLine -like '*setup\bot.php*' -and (($_.CommandLine -match '\s7272(\s|$)') -eq ($Server -eq 2)) }).Count
}
function Wait-ForQuietServer {
	for ($i = 0; ($n = Get-BotProcessCount) -gt 0; $i++) {
		if ($i -ge 120) { throw "another test run kept $n bot process(es) busy for 20 minutes" }
		if ($i % 6 -eq 0) { Write-Host "  waiting: another test run is going ($n bot process(es))" }
		Start-Sleep 10
	}
}

# the plan
$plan = @()
foreach ($key in $Quests.Keys) {
	foreach ($test in $Quests[$key].Tests) {
		if (-not (Test-Wanted $key $test)) { continue }
		$after = $Quests[$key].AfterRestart -contains $test
		$plan += [pscustomobject]@{ Key = $key; Test = $test; Args = (Get-RunArgs $test); AfterRestart = $after }
	}
}
if ($Restart) {
	# the fresh-server tests first, while the server is fresh
	$plan = @($plan | Where-Object { $_.AfterRestart }) + @($plan | Where-Object { -not $_.AfterRestart })
}
function Get-Seconds($runArgs) {
	$i = [array]::IndexOf(@($runArgs), '-Seconds')
	if ($i -lt 0) { return 20 } # run.ps1's default
	return [int]$runArgs[$i + 1]
}
$seconds = ($plan | Where-Object { $Restart -or -not $_.AfterRestart } | ForEach-Object { (Get-Seconds $_.Args) + 12 } | Measure-Object -Sum).Sum
Write-Host ("Quest regression: {0} test call(s), about {1} minutes{2}" -f @($plan).Count, [math]::Ceiling($seconds / 60), $(if ($Restart) { ', Canary restarted first' } else { '' }))
if ($List) {
	foreach ($p in $plan) { Write-Host ("  {0,-6} {1,-24} run.ps1 {2}{3}" -f $p.Key, $p.Test, (($p.Args | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '), $(if ($p.AfterRestart -and -not $Restart) { '   (skipped: needs -Restart)' } else { '' })) }
	return
}

$out = "$repo\logs\quest-regression-$(Get-Date -Format 'yyyyMMdd-HHmmss')$(if ($Server -eq 2) { '-server2' })"
New-Item -ItemType Directory -Force $out | Out-Null
$usesBot = @($plan | Where-Object { $_.Args -contains '-Bots' }).Count -gt 0 # @(): one [pscustomobject] has no .Count in PowerShell 5.1
$snapshotServer = "--server=$Server"
if ($usesBot -and -not $NoSnapshot) {
	Wait-ForQuietServer
	& $php "$PSScriptRoot\bot_snapshot.php" $snapshotServer save "$out\bot-before.json" 'Bot Tester 1' *> "$out\bot-snapshot-save.txt"
}

$rows = @()
$first = $true
foreach ($p in $plan) {
	if ($p.AfterRestart -and -not $Restart) {
		$rows += [pscustomobject]@{ Test = $p.Test; Result = 'SKIPPED'; Checks = '-'; Seconds = 0; Note = 'needs -Restart' }
		continue
	}
	Wait-ForQuietServer
	$runArgs = @($p.Args)
	if ($Restart -and $first) { $runArgs = @('-Restart') + $runArgs }
	if ($Server -eq 2) { $runArgs = @('-Server', '2') + $runArgs }
	$first = $false
	$started = Get-Date
	$proc = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"") + ($runArgs | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } })) `
		-RedirectStandardOutput "$out\$($p.Test).txt" -RedirectStandardError "$out\$($p.Test).err.txt" -WindowStyle Hidden -PassThru
	$proc | Wait-Process
	$took = [int]((Get-Date) - $started).TotalSeconds
	$text = @(Get-Content "$out\$($p.Test).txt" -ErrorAction SilentlyContinue)
	$names = @($runArgs | Where-Object { $_ -match '^[a-z][a-z0-9_]*$' -and (Test-Path "$PSScriptRoot\$_.lua") })
	$passed = 0; $failed = 0; $done = 0
	foreach ($n in $names) {
		$d = $text | Select-String -SimpleMatch "[test $n] DONE " | Select-Object -Last 1
		if ($d -and $d.Line -match 'DONE (\d+) passed, (\d+) failed') { $done++; $passed += [int]$Matches[1]; $failed += [int]$Matches[2] }
	}
	# Lua errors Canary logged meanwhile (a broken test fake can fail other scripts while the test passes)
	$errors = @($text | Where-Object { $_ -cmatch '\[error\]|Lua Script Error' }).Count
	$result = if ($done -lt $names.Count) { 'NO RESULT' } elseif ($failed -gt 0) { 'FAIL' } elseif ($errors -gt 0) { 'ERRORS' } else { 'PASS' }
	$note = if ($errors -gt 0) { "$errors error line(s) in the server log" } else { '' }
	$rows += [pscustomobject]@{ Test = $p.Test; Result = $result; Checks = "$passed/$($passed + $failed)"; Seconds = $took; Note = $note }
	Write-Host ("  {0,-24} {1,-9} {2,9} {3,5} s {4}" -f $p.Test, $result, "$passed/$($passed + $failed)", $took, $note)
	foreach ($f in ($text | Where-Object { $_ -cmatch '\] FAIL ' } | Select-Object -First 8)) { Write-Host ("      " + ($f -replace '^\[[^\]]+\] \[info\] ', '')) }
}

$summary = @(('Quest regression ' + (Get-Date -Format 'yyyy-MM-dd HH:mm')), '', ('{0,-24} {1,-9} {2,9} {3,7}  {4}' -f 'Test', 'Result', 'Checks', 'Time', 'Note'))
foreach ($r in $rows) { $summary += ('{0,-24} {1,-9} {2,9} {3,5} s  {4}' -f $r.Test, $r.Result, $r.Checks, $r.Seconds, $r.Note) }
$bad = @($rows | Where-Object { $_.Result -notin 'PASS', 'SKIPPED' })
$summary += ''
$summary += ('{0} passed, {1} not, {2} skipped' -f @($rows | Where-Object { $_.Result -eq 'PASS' }).Count, $bad.Count, @($rows | Where-Object { $_.Result -eq 'SKIPPED' }).Count)
if ($usesBot -and -not $NoSnapshot) {
	Start-Sleep 5 # the bot's last logout reaches the database
	Wait-ForQuietServer
	& $php "$PSScriptRoot\bot_snapshot.php" $snapshotServer compare "$out\bot-before.json" 'Bot Tester 1' *> "$out\bot-snapshot-compare.txt"
	$summary += ('Bot Tester 1 against its state before: {0} (bot-snapshot-compare.txt)' -f $(if ($LASTEXITCODE -eq 0) { 'unchanged' } else { 'CHANGED' }))
}
$summary | Set-Content "$out\summary.txt" -Encoding utf8
Write-Host ''
$summary | ForEach-Object { Write-Host $_ }
Write-Host "Results in $out"
if ($bad.Count -gt 0) { exit 1 }
