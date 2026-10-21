# Tests of our own tools that need no server (client chat 3, 2026-10-07; CLAUDE.md 4: every test in a runner).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\tools-suite.ps1
# Each test is a PHP script (or a .ps1 check) that prints PASS and FAIL lines and exits 1 on a failure.
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$tests = @(
	# tools/quest-audit/harness.lua: a file that reads a table while it loads no longer hangs the audit (quest lane 1,
	# 1d63195f)
	'deploy\tests\tools_quest_audit_harness.php'
	# tools/item-gleam: the Phase Regalia's animation script and its GIF writer (S2, 2026-10-07)
	'deploy\tests\tools_item_gleam.php'
	# tools/git-stage-rows.php: a file's staged rows byte for byte, a CRLF file's every CR kept (client chat 3, 2026-10-07)
	'deploy\tests\tools_git_stage_rows.php'
	# tools/records-check.php reads a struck finding in every form the tracker uses: a strike it could not read made
	# clashes that were not there and let a struck number be taken again (engine chat M, 2026-10-15; lesson L25)
	'deploy\tests\tools_records_check.php'
	# deploy/assets/drafts/phase-regalia/make_items.php: the Phase Regalia's in-between tones and detail pass (S2, 2026-10-07)
	'deploy\tests\tools_make_items.php'
	# tools/npc-audit/n3-apply.php keeps an NPC's own trade flag (quest lane 1, P0-G, 2026-10-07)
	'deploy\tests\tools_n3_apply_flags.php'
	# deploy/tests/quest-regression.ps1 -List reads every test's header through (quest lane 2, P0-F, 2026-10-08)
	'deploy\tests\tools_quest_regression_list.php'
	# the shared test helpers' fallback timers outlast their tests: km_lib's KM.listen, qw_lib's walkthrough; a test's own
	# fallback fires within its run's -Seconds (lesson L62, seen again in K14)
	'deploy\tests\tools_test_fallbacks.php'
	# Canary's npclib never says a farewell or walk-away line set as a table: the quest audit's pitfall-npc-table-end
	# rests on it (quest lane 2, P0-F, 2026-10-08; lesson L64)
	'deploy\tests\tools_npc_end_lines.php'
	# the NPC library's pacing (playtest chat A, part A1; owner D107; chat G, D113): every part of an answer in one moment,
	# from one timer, the first with the NPC's place and the others as CipSoft's NPC_FROM; the callers' pauses; two players
	# at one NPC, "bye" or walking away before the parts, a player gone; the modes kept for a step back; Inigo's and the
	# Flickering Soul's real files (LuaJIT, the real npclib, a simulated clock; the live side: npc-regression.ps1's pa1_talk)
	'deploy\tests\pa1_npc_pacing.php'
	# the bots' talk recorder reads an answer's further parts, mode 11 with no place (chat G, D113; setup/bot.php)
	'deploy\tests\g1_bot_talk_parse.php'
	# OTServBR's NPC lines that joined several of CipSoft's messages, split as CipSoft sends them, and the quest audit's
	# pitfall-joined-parts that keeps new ones out (chat G, G2, D113; the real NPC files and npclib in LuaJIT)
	'deploy\tests\g2_joined_parts.php'
	# the NPC dialog window (chat G, G3): only a Lunaris Client that said so at its login gets packet 0x1C, never
	# CipSoft's client (data/modules/scripts/npc/npc_dialog.lua, lunaris_npc_dialog.lua); and when the real library opens
	# and closes it (a "no" with `reset` keeps it, a talk's end closes it once)
	'deploy\tests\g3_npc_dialog_gate.php'
	'deploy\tests\g3_npc_dialog_flow.php'
	# "Your questlog has been updated." after the NPC's answer that moved the quest, at once when that answer is cut short
	# or no NPC talks (playtest chat A, part A3; LuaJIT, the real npclib and quests.lua's updateStorage; the live side:
	# npc-regression.ps1's pa3_questlog)
	'deploy\tests\pa3_questlog_logic.php'
	# the N3 keyword highlights (playtest chat A, part A2; owner D108): tools/npc-audit/n3-marks-lib.php's rules, the
	# spec edited in place, n3-apply refusing a spec without its marks (a scratch repository; the live side: the N3
	# regression's word-for-word lines)
	'deploy\tests\pa2_marks.php'
	# The Curse Spreads' rules (playtest chat A, part A4): the symbol by the player's square and the tablet, Maeryn's,
	# Milos' and Yoem's answers, the Quest Log message only when its text changes (LuaJIT, the real curse_spreads.lua;
	# the live side: quest-regression.ps1's cs row)
	'deploy\tests\pa4_cs_logic.php'
	# chat N1's two traps in the NPC library (playtest chat A, part A5): a refused greeting starts no talk, a keyword's
	# open question ends at a word no keyword takes, a player gone from the game leaves nothing behind (LuaJIT, the real
	# npclib and npc_dialog.lua, NPCs made for the test)
	'deploy\tests\pa5_npc_traps.php'
	# ... and the real files of the NPCs they reach: the refusals, Captain Dreadnought's donation, Tom's paws, Carlos,
	# Menesto, Gamel (LuaJIT, the real npclib and NPC files, no gold on a bot; the live side: npc-regression.ps1's
	# pa5_greet_gates)
	'deploy\tests\pa5_npc_files.php'
	# the quest audit's checks from the owner's playtest (playtest chat A, part A6; lesson L80): pitfall-handin-kept,
	# pitfall-kv-progress-no-log, pitfall-npc-no-highlight, pitfall-npc-no-talk-check, pitfall-alias-before-answers and
	# the Lua block reading they rest on, on small sources
	'deploy\tests\pa6_audit_checks.php'
	# the quest audit's pitfall-login-unguarded: a quest's login event that uses its library straight (the quality
	# backlog chat, 2026-10-15; finding (121), lesson L70)
	'deploy\tests\qb_audit_login_guard.php'
	# whose kill it is by the damage map (Kilmaresh.mostDamagePlayer: Enusat, the Fafnar cultists), the cases one bot
	# cannot reach, with LuaJIT and stand-ins (quest lane 2, P0-F, 2026-10-08; lesson L61 seen again)
	'deploy\tests\km_most_damage.php'
	# the boss portals' rooms (Kilmaresh's outlaws, Grimvale's, An Ancient Feud's and Feaster of Souls' bosses): each visit's
	# timer sends out only its own visit's player, every square of a room's box counts; LuaJIT, Canary's Spectators library
	# and stand-ins (quest lane 2, P0-F, 2026-10-08; lesson L54 seen again)
	'deploy\tests\boss_portal_rooms.php'
	# km_lib's square searches never take a house's square: the engine refuses a forced teleport there to a player who is
	# not invited, silently (quest lane 2, K14, 2026-10-14; LuaJIT and stand-ins)
	'deploy\tests\km_lib_squares.php'
	# the GM's /i: its edge cases (capacity, no backpack, a quiver, a full square, "nan") with LuaJIT and stand-ins
	# (playtest chat C, part C2, 2026-10-14; the common cases run on server 2: engine-suite.ps1, gi_create_item)
	'deploy\tests\gi_create_item_logic.php'
	# tools/mapaudit/reach.php: a walk over a dumped box of the map, doors open or closed; is a scripted gate's area
	# really closed? (quest lane 2, P0-F GD3, 2026-10-14; findings (143), (145))
	'deploy\tests\tools_mapaudit_reach.php'
	# the respawn list (tools/spawn-blocking/make.php): which creatures wait while a player is near, against TibiaWiki's own
	# examples, no creature the release holds in it, and both datapack copies the generator's output (playtest chat C,
	# part C3, 2026-10-14; owner D106)
	'deploy\tests\rsp_spawn_list.php'
	# the test harness's own safety: /test fails a test that took an engine method off and puts it back, and puts back a
	# stub left in place after 10 minutes unless a later test of the run does; bb_lib's stubs are put back once, safely
	# (quest lane 1, P0-H1, 2026-10-14; LuaJIT and stand-ins; lesson L06 seen again: a test took Player.getLevel off server 1)
	'deploy\tests\tools_test_guard.php'
	# no datapack function calls type() while a parameter of its own is named `type` (an NPC callback's talk type: quest
	# lane 1, P0-H1, 2026-10-14; lesson L72: Gnomally's trades all failed)
	'deploy\tests\tools_lua_shadowed_type.php'
	# no two datapack files define the same global helper that a handler calls at run time (combat:setCallback binds its
	# function when the file loads, a global called inside is whichever file loaded last: quest lane 1, P0-H1, 2026-10-14;
	# lesson L74: the gnomes' rockfall hit like Soul War's waves)
	'deploy\tests\tools_lua_global_helpers.php'
	# the quality gate (scripts\quality-gate.ps1, tools\quality-gate\gate.php): every check fails on a failure seeded in a
	# scratch file it is pointed at and passes once the seed is out; the known list, the server tier's list (the quality
	# gate chat, 2026-10-15; lesson L31; tools\quality-gate\mutation-check.php breaks each check and sees this test fail)
	'deploy\tests\tools_quality_gate.php'
	# the quest chests' table as quest_reward_common.lua reads it: every chest with a reward has its storage (a nil one
	# gave the reward at every use: chest 6093's silver key), keyAction only with a container (the quality gate chat,
	# 2026-10-15; LuaJIT, the real storages.lua and chest.lua of both copies)
	'deploy\tests\qg_chest_rewards.php'
	# tools/copy-to-overrides.ps1 in a scratch repository: a new file copied, changed and copied again is copied (finding
	# (142) of P0-F); an override with a line the server copy lacks is still refused (the quality gate chat, 2026-10-15)
	'deploy\tests\tools_copy_to_overrides.php'
	# deploy/tests/bot_snapshot.php itself with no database (its PDO line swapped for a stand-in): a column added since
	# the snapshot is info, not a change; real changes still CHANGED; a snapshot saved before the rule still compares (the
	# reward wall chat's finding (14); the quality gate chat, 2026-10-15)
	'deploy\tests\tools_bot_snapshot.php'
	# scripts/start-all.ps1 keeps its logs: its Save-OldLog taken out by PowerShell's parser and run alone on scratch
	# files (never the script), and every fixed-name log kept before its service starts (lesson L13; the quality gate
	# chat, 2026-10-15)
	'deploy\tests\tools_start_all_logs.php'
	# /test leaves a FAIL and a DONE line for a test file that cannot load, stops at its top level or returns no function
	# (finding (125) of P0-G2; the real harness in LuaJIT with stand-ins; the quality gate chat, 2026-10-15)
	'deploy\tests\tools_test_result_line.php'
	# deploy/tests/run.ps1 in a scratch repository with stand-in programs (no real server): one run per server (a lease: a
	# second run waits, then refuses; a run its holder starts runs inside it; a lease whose process is gone is free),
	# server 2's start order (its login server stopped before the sync, a sync that refuses still starts server 2 again);
	# finding (169), the reward wall chat's (15); the quality gate chat, 2026-10-15; about 26 s
	'deploy\tests\tools_run_ps1.php'
	# tests that start listeners on fixed ports refuse a port another program holds before they send anything: the
	# payments schema test (8096), the health check's test (18083 and four more); R1, 2026-10-15, RUNNER-GROUPING.md
	# section 15; a few seconds
	'deploy\tests\tools_port_guards.php'
	# two quest tests that replace globals put them back on every path, a Lua error in the quest's code too (Q1-027's
	# addEvent and math.random, Q3-022's Tile, Creature, Game.createMonster; LuaJIT and stand-ins; R1, 2026-10-15)
	'deploy\tests\tools_test_putback.php'
	# the depot limit test (i05) fills 15,000 items in one game tick without recounting the depot at each step: a model
	# of the depot counts the item visits (LuaJIT; R1, 2026-10-15; it hung server 2 once)
	'deploy\tests\tools_depot_fill.php'
	# the daily boosts' writing tests stop before any read or write on a database other than server 2's (they write the
	# day's boosted pair and reset every boss cooldown; LuaJIT and stand-ins; R1, 2026-10-15)
	'deploy\tests\tools_server2_only.php'
	# deploy/SERVER-INFO.md states the rates and rules really configured (stages.lua, config-settings.lua, loyalty.lua);
	# the store catalog's mounts, outfits and items exist as sold (mounts.xml, outfits.xml, the 15.11 client); R1,
	# 2026-10-16: both were in no runner, and the first had gone stale since D78
	'deploy\tests\server-info-check.ps1'
	'deploy\tests\store-catalog-check.ps1'
	# tools/improvement/: the prompt lint, the records' views and dry-run split, the test map, each with a copy of the
	# tool broken on purpose (the improvement loop chat, 2026-10-16)
	'deploy\tests\tools_improvement.php'
	# the VPS scripts' failure paths, in Git bash with stand-ins (no database, service or network): restore.sh replaces
	# the database only when nothing else can write (Sol T3, the Sol steward chat for T3, 2026-10-16; about a minute)
	'deploy\tests\sol-t3-ops-check.ps1'
	# the website, from the cloud's T4 review (a Claude cloud session; brought in by the cloud steward for T4, 2026-10-20):
	# the real website code on a SQLite stand-in of the game's and the website's own tables (cloud_t4_lib.php; run with
	# pdo_sqlite, below). The Discord bridge's windows leave out what they already posted: the news after the 50th, the
	# deaths past 500 in an hour, the review flags past 200 (T4-02)
	'deploy\tests\cloud_t4_discord_news.php'
	'deploy\tests\cloud_t4_discord_windows.php'
	# a full outfit picture folder makes room and the new look is drawn (T4-03; on a copy with a cap of 5,000, about 2 s)
	'deploy\tests\cloud_t4_outfit_full.php'
	# the website's server day by the clock, as the game's AntiBot.dayOf, on the mornings the clocks change (T4-04)
	'deploy\tests\cloud_t4_server_day.php'
	# a highscores rebuild that fails keeps the last snapshot and waits its 10 minutes, never a blank page (T4-05)
	'deploy\tests\cloud_t4_highscores_failure.php'
	# the public Bans list answers any page number: "1.01" or a huge one made a float OFFSET, a blank 500 (T4-06)
	'deploy\tests\cloud_t4_bans_page.php'
	# Admin > Anti-Bot: a review counts only for the flag as the GM saw it (its level and status); a double click is
	# saved once; malformed fields and arrays are refused; a home mark leaves a flag another GM banned meanwhile (T4-01)
	'deploy\tests\cloud_t4_antibot_stale_review.php'
	# no query per row: the Houses list's owners and the right column's Top 5 box link from the names they have (T4-07)
	'deploy\tests\cloud_t4_houses_list.php'
	'deploy\tests\cloud_t4_box_links.php'
	# the guild pages' text fields sent as arrays never reach them: index.php's guard (T4-08)
	'deploy\tests\cloud_t4_guild_arrays.php'
	# the guild invite page answers a visitor who is not logged in with its error, not a blank 500 (T4-09)
	'deploy\tests\cloud_t4_guild_invite.php'
	# the guild cleanups run only from their button (a POST with the page's token); a link shows the button (T4-10)
	'deploy\tests\cloud_t4_guild_cleanup_get.php'
	# the Discord bridge posts a first boss kill it read before the game wrote its team; a team that never came is
	# named in the log (T4-11)
	'deploy\tests\cloud_t4_discord_hof_team.php'
	# the Downloads page hashes a new client file once, however many visitors open it at once (two PHP processes;
	# T4-13)
	'deploy\tests\cloud_t4_downloads_hash.php'
	# /outfit and /suggest-name answer only the addresses nginx's limits count (install.sh's own keys; T4-14)
	'deploy\tests\cloud_t4_endpoint_limits.php'
	# a guild whose bank holds gold, or with a member online, is not deleted, and the three pages that delete one say why
	# (owner D119; the website stability 2 chat, 2026-10-21; the race with the game's save: website-suite.ps1)
	'deploy\tests\ws2_guild_delete.php'
	'deploy\tests\ws2_guild_delete_pages.php'
	# a death leaves the character on players_online, which the guild deletion reads as "a member is online" (the owner's
	# choice, 2026-10-21; LuaJIT and stubs, the file before the change fails its [death] check)
	'deploy\tests\ws2_players_online_death.php'
	# a guild nick is never longer than Canary's column (guild_membership.nick, read from server/schema.sql): the
	# Validator and the theme's form (the website stability 2 chat, 2026-10-21; S-03)
	'deploy\tests\ws2_guild_nick.php'
	# the rankings leave out staff characters and every character on a staff account (Highscores, Moon Hunts' top; S-02)
	'deploy\tests\ws2_rankings_staff.php'
	# AntiBot.raise leaves a GM's review saved between its read and its write alone (S-01; LuaJIT and stubs)
	'deploy\tests\ws2_antibot_raise.php'
	# a guild's page and the guild list make no query per member or guild (the real page and template through the site's
	# own Twig; cloud T4-16)
	'deploy\tests\ws2_guild_page_queries.php'
	'deploy\tests\ws2_guild_list_queries.php'
	# the public Bans list makes no queries per row: the same names, links and "(error)" (cloud T4's improvement 5)
	'deploy\tests\ws2_bans_rows.php'
	# a payments key file with a syntax error never breaks every page's security header (cloud T4's improvement 8)
	'deploy\tests\ws2_csp_payments_file.php'
)
# the cloud T4 and website stability 2 tests' SQLite stand-in needs PHP's pdo_sqlite, which tools\php\php.ini leaves
# off: loaded for them only (the owner, 2026-10-20, D119; its DLL is in tools\php\ext)
$sqlite = @('-d', 'extension=pdo_sqlite')
$failed = 0
foreach ($t in $tests) {
	# (no 2>&1 on a native tool: Windows PowerShell would turn its stderr into a stopping error; a .ps1 check runs in its
	# own PowerShell, exit 1 on a failure like the PHP ones)
	if ($t -like '*.ps1') { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\$t" }
	else { $flags = @(); if ($t -like 'deploy\tests\cloud_t4_*' -or $t -like 'deploy\tests\ws2_*') { $flags = $sqlite }; & $php @flags "$R\$t" }
	if ($LASTEXITCODE -ne 0) { Write-Host "FAIL $t"; $failed++ } else { Write-Host "PASS $t" }
}
if ($failed) { Write-Host "tools-suite: $failed failed"; exit 1 }
Write-Host 'tools-suite: all passed'
