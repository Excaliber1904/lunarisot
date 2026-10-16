# Runner grouping: a proposal for the tests no runner calls

**What this is.** A proposal for R1, the beta readiness chat. The quality gate chat wrote it on 2026-10-15, read only:
no test was run, no file in the repository was changed. The list is the 311 lines of
`tools/quality-gate/known-orphans.txt`, which `scripts\quality-gate.ps1`'s check "orphans" made (`tools/quality-gate/gate.php`
lines 457-472: a file in `deploy/tests` that no runner names; the runners it reads are listed at lines 459-461).

**Since this was written (the same evening):** the scan also reads the Lunaris Client's runners (`deploy\ltc\feasibility\*-run.ps1`, its `run.ps1` and `deep_test` scenes) and the Hall of Phases tour (`run-tour.ps1`), as section 13 proposed. Ten files left the list for that: `al0_tour.lua`, `al0_tour_web.lua`, `al_staged.lua`, `bots_logout.lua`, `ltc_deep_party.lua`, `ltc_minimap_moves.lua`, `p4_forge_suite.lua`, `p4_helper_suite.lua`, `p4_otc_helper.lua`, `p4_wheel_suite.lua`. Their rows below stay as they were read; `known-orphans.txt` holds 301 lines now.

**Status (R1, the beta readiness chat, 2026-10-16; each section has its own line).** Of the 301 orphans, the
offline, website, login, engine and systems groups are in runners (sections 2-10), the 23 of section 15 are fixed but
p2_vip, which the second quality backlog chat took over (its part C2), the tools are marked (section 14) and the client
runners were taught to the scan before (section 13). Left: the quest chats' 108 and the NPC regression's 8 (sections 11
and 12: sent and recorded, not R1's runners), fourteen systems tests held out because they leave the bots changed (section
10, finding (5) of "Findings (R1, the beta readiness chat, 2026-10-16)"), the obsolete eight (section 16: kept as a record, D114),
p2_vip and p2_vip_perks (the second quality backlog chat). `tools/quality-gate/known-orphans.txt` holds the rest.

**Who decides.** R1 decides every line here. Each grouping is a proposal, not a decision. When R1 adds a test to a
runner, it takes that test's line out of `tools/quality-gate/known-orphans.txt` in the same commit (the file's own
header says so: the list only shrinks).

**Two runners belong to other chats.** `quest-regression.ps1` and `npc-regression.ps1` belong to the quest chats and
playtest chat A (the quality gate chat prompt, Part C 2: "Don't add server tests to `quest-regression.ps1` or
`npc-regression.ps1`"). Their sections here are proposals to send to those chats, never edits for R1 to make alone.

**How to read the tables.**

- "Run line" is what the test's own header says (`-Server`, `-Bots`, `-Seconds`, `-Restart`). "no run line" means the
  header names none: `run.ps1` then runs it with no bot and `-Seconds 20` (`run.ps1` line 14).
- "Bots named" lists every "Bot Tester N" the file names (a regex search: a bot named only in a comment shows too; a bot
  the code names by a variable, such as `"Bot Tester " .. i` in `q1002`, does not).
- Times are the sum of the `-Seconds` the headers give. `-Seconds` is the cap of one `run.ps1` session, not a measured
  time; a restart, a bot login or a wrapper adds to it. Nothing here was timed.
- A cell that says "unsure" says why.

## 1. Summary

| Proposed runner | Tests | Time together (sum of -Seconds) | Server and bots |
|---|---|---|---|
| [tools-suite (offline)](#tools-suite) | 3 | unknown | none (no server, no database) |
| [New -ListServerTier line: install and ops checks](#install-ops) | 4 | unknown | Git bash, scratch folders; restore-drill: the live database, read only, and a scratch one |
| [New group: scratch-database checks](#scratch-db) | 4 | 180 s (3 min) for 1; unknown for 3 | MariaDB only (scratch test_ databases); ports 8097, 8098 |
| [website-suite (read only)](#website-suite) | 2 | unknown | the website on 8080 and the database; no bot |
| [website-suite -WithBots](#website-withbots) | 4 | unknown | the website, Bot Tester 3's account (p5_vip_loyalty_page: @player1) |
| [New: website-suite -WithWrites (one at a time)](#website-withwrites) | 10 | unknown | the website, the database (test rows), Bot Tester 2-6 and test accounts; p3_client_highscores also the game server |
| [login-suite](#login-suite) | 6 | unknown | the login server on 8088; the game (server 1) for the three that log a character in; Web Tester, Bot Testers 9 and 10 |
| [engine-suite (server 2)](#engine-suite) | 43 | 570 s (9.5 min) for 20; unknown for 23 | server 2, Bot Testers 1, 2 and 9 (a1: 1 and 2) |
| [systems-suite (server 2)](#systems-suite) | 57 | 445 s (7.4 min) for 11; unknown for 46 | server 2; Bot Testers 1-5 and 10, GOD; d3 also the login server and website |
| [quest-regression: rows proposed to the quest chats](#quest-regression) | 108 | 158 s (2.6 min) for 5; unknown for 103 | server 1 or 2, GOD; bots for some (q2003 -Bots 3; d1, pg_*, pg2_*, q0 -Bots 1; q1002 bots by number) |
| [npc-regression: parts proposed to its owner](#npc-regression) | 8 | 200 s (3.3 min) for 2; unknown for 6 | server 1 or 2, Bot Tester 1 (looks: GOD only) |
| [Lunaris Client runners: teach the scan](#client-runners) | 13 | 450 s (7.5 min) for 1; unknown for 12 | a client window and test builds; server 1 or 2 |
| [Not tests: tools and generated data](#tools-data) | 10 | not run by a runner | run by hand when needed |
| [Fix before any runner calls them](#fix-first) | 23 | 700 s (11.7 min) for 3; unknown for 20 | see each row |
| [Obsolete: retire or keep as a record](#obsolete) | 9 | not run | none |
| [Helpers](#helpers) | 7 | with their tests | with the tests that load them |
| **Total** | **311** | | |

The orphans fall into five kinds:

- **133** fit an existing runner, or a new line beside one (tools, install, scratch-database, website, login, engine and
  systems). Many of the server ones need a `-Server 2` option or a wider bot snapshot first (see below).
- **116** are proposals for the quest chats and playtest chat A (quest-regression 108, npc-regression 8).
- **13** are run already by the Lunaris Client's runners, which the scan does not read.
- **26** are not for a runner: tools and generated data (10), obsolete (9), helpers (7, one of them really a test).
- **23** must be fixed first: they can change the shared servers or hang them.

**A snapshot.** The files were read on 2026-10-15 as they were in the working tree. Some had other chats' uncommitted
changes then (`git status`): `gate.php`, `systems-suite.ps1`, `website-suite.ps1`, `p2_vip.ps1` and `p2_vip_perks.ps1`
among them. The quality backlog chat was adding a `-Server` option to `p2_vip.ps1` and `p2_vip_perks.ps1`. Line numbers
here are of that working tree; check them again before acting.

Owner decisions and lessons this rests on (quoted from the files, short):

- **D93** (`deploy/LAUNCH-PLAN.md` line 194, 2026-10-07): "Let's put a halt on all the custom items of the project"; the
  Phase Regalia's 26 pieces: "none of them is in the game at release".
- **D102** (`deploy/LAUNCH-PLAN.md` line 203, 2026-10-14): "the quest and custom creatures and custom items and custom
  bosses are scratched"; the Almanac too ("Almanac scratched too"). Only the custom map area (the Hall of Phases) goes on.
- **D66** (`deploy/LAUNCH-PLAN.md` line 165, 2026-10-04): the Android app is paused ("lets stop updating or doing anything
  with the android part").
- **D101** (`deploy/LAUNCH-PLAN.md` line 202) keeps our systems launching: "Moon Hunts, Hall of Fame, VIP and loyalty,
  Founder packs, daily rewards, boosts, Helper, Store, event calendar" (D102 later took the Almanac out of D101). So
  those systems' tests stay live.
- **L06** (`deploy/LESSONS.md` lines 211-250): tests replaced `math.random` and did not put it back; `p4_helper_suite.lua:136`
  ran an event file again with `dofile`; `n3_lib` parks the bot among monsters; three tests kept the skill tries they gave.
  Since then the `/test` harness puts back a class method a test took off, and puts back a test-made function left in
  place after 10 minutes, with an error in the log (`deploy/server-overrides/data/scripts/talkactions/god/tibiaot_test.lua`
  lines 18-29 and 220-236). It compares the fields of the engine's class tables and of `math` (lines 25-29, 45-58); it
  does not see a test rebind a global name itself (`addEvent`, or `Creature` and `Tile` set to a function), so such a
  stub stays. `p4_helper_suite.lua` no longer runs that `dofile` (its lines 133-134).
- **The hang.** `p0e2_depot_limits` hung server 2 once: "Server 2 hung once, on 5 Oct 15:34, on an endless loop in a test"
  (`deploy/QUALITY-REVIEW-CHAT-PROMPT.md` line 572). `deploy/LAUNCH-PLAN.md` names the test only in the findings row at line
  337, without the hang.

Things every server runner below must know:

- **Server 1 is hard-coded in many wrappers.** Most Phase 1 to 3 wrappers read `server\config.lua` and call `run.ps1`
  without `-Server` (for example `p1_blessings.ps1` line 8, `p2_store.ps1` line 10, `p2_vip_engine.ps1` line 11). Run as
  they are, they use server 1 and its database. The server 2 suites need a `-Server` option in each wrapper first; the
  quality backlog chat had started that in `p2_vip.ps1` and `p2_vip_perks.ps1` (uncommitted on 2026-10-15).
- **Bot snapshots.** `engine-suite.ps1` snapshots Bot Tester 1 (its line 7 and line 163); `systems-suite.ps1` snapshots
  only Bot Tester 3 (its lines 21 and 126). Many tests below use Bot Tester 1, 2, 9 or 10: the runner that takes them
  must snapshot those bots too (`bot_snapshot.php`).
- **The log check.** Both server 2 suites fail a test on any `[error]` it did not declare (`engine-suite.ps1` lines
  147-160). That is the L06 log rule; no test below has declared its expected errors yet.

<a id="tools-suite"></a>
## 2. tools-suite (offline) (3)

*Status 2026-10-16 (R1): done. server-info-check.ps1 (stale since D78, fixed) and store-catalog-check.ps1 in tools-suite.ps1, which runs .ps1 checks now (6c0cd82c); rw_streak_packet.lua was reached by the client runners already.*

`tools-suite.ps1` runs PHP scripts that need no server (its lines 3 and 98-102). These three need no server either,
but two are PowerShell and one is LuaJIT: tools-suite would need a line that runs a `.ps1` (or a small PHP wrapper).

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `server-info-check.ps1` | Checks that deploy/SERVER-INFO.md states the rates and rules that are really ... | own script | - | reads files only |
| `store-catalog-check.ps1` | Static checks of the store catalog (server/data/modules/scripts/gamestore/cata ... | own script | - | reads files only |
| `rw_streak_packet.lua` | The Reward Wall packet's streak state, outside the server (chat D, 2026-10-15 ... | no run line | - | LuaJIT with stand-ins, no server (header); also step 0 of `rewardwall-run.ps1` |

<a id="install-ops"></a>
## 3. New -ListServerTier line: install and ops checks (4)

*Status 2026-10-16 (R1): done. backup-restore-check, gamekey-startup-check, healthcheck-check (its busy-port guard: dad5a7b7) and the restore drill (the owner's OK each run) in the server tier's list (68c371b7); the first three run once, all passing.*

`tools/quality-gate/gate.php` already lists "installer checks" in the server tier (line 49: the six `install-*-check.ps1`).
These four are of the same kind: the Linux scripts tried in the portable Git bash, or our exe in a throwaway folder.
Proposal: one more line in `$SERVER_TIER` (or widen line 49), so `-ListServerTier` names them and the scan finds them.
`gate.php` is one of the runners the scan reads (line 461). The two `healthcheck-check` files are under "Fix first"
(fixed ports).

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `backup-restore-check.ps1` | Checks deploy/linux/backup.sh and restore.sh without a database ... | own script | - | Git bash with stand-ins, no database |
| `backup-restore-check.sh` | backup.sh and restore.sh with stand-ins (run by the .ps1) | Git bash (by the .ps1) | - | Git bash with stand-ins, no database |
| `gamekey-startup-check.ps1` | Canary stops at start-up when its game login key is missing or broken, instead ... | own script | - | our built exe in a throwaway folder, database on a closed port (header) |
| `restore-drill.ps1` | The restore drill on this PC (overnight chat, 2026-10-04; deploy/DEPLOY.md ... | own script | - | dumps the live database with the root login (header): ask the owner before each run |

<a id="scratch-db"></a>
## 4. New group: scratch-database checks (4)

*Status 2026-10-16 (R1): done, in website-suite.ps1 (0532cbb9): p5_bootstrap_indexes, p5_payments_logic with its holder, p5_discord_bridge; p5_payments_schema with -WithBots after its busy-port guard (dad5a7b7).*

These make a scratch `test_` database, use it and drop it; they need no game server and no website (their headers).
Proposal: `systems-suite.ps1`'s standalone lane (the $standalone list from line 65, run from line 88) or a line of their own in `-ListServerTier`.
Unsure: the standalone lane wants a `VERDICT PASS` line; whether these print one was not checked.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `p5_bootstrap_indexes.php` | The installer (setup/myaac-bootstrap.php, ensure_canary_myaac_columns) adds an ... | tools\php\php.exe | - | scratch database, made and dropped |
| `p5_discord_bridge.php` | the Discord bridge (website/plugins/lunaris-discord) end to end, against a ... | tools\php\php.exe | - | own Discord mock on 8098, refuses a busy port (lines 163-166); about 3 min (header) |
| `p5_payments_logic.php` | the payments plugin on a scratch database (webhooks, every coin) | tools\php\php.exe | - | own Stripe stand-in on 8097, refuses a busy port (lines 654-656) |
| `p5_payments_holder.php` | the "other request" of p5_payments_logic (holds row locks) | tools\php\php.exe | - | started by p5_payments_logic.php; goes in with it |

<a id="website-suite"></a>
## 5. website-suite (read only) (2)

*Status 2026-10-16 (R1): done (0532cbb9). pp5_creature_pages fails 2 checks (ten creatures without a picture, six of them held by the owner): finding (1) of R1's findings, a known failure.*

`website-suite.ps1` runs the suites that read only (its lines 1-8, 16-32). These two say so in their headers.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `p5_security.php` | the website refuses what the 2026-10-02 review found and keeps its protections ... | tools\php\php.exe | - | nothing logs in, nothing is written; clears its own login lock (header) |
| `pp5_creature_pages.php` | every creature page: no PHP error, its picture, spot values from the game | tools\php\php.exe | - | reads only (header) |

<a id="website-withbots"></a>
## 6. website-suite -WithBots (4)

*Status 2026-10-16 (R1): done (0532cbb9); the -WithBots run: 28 suites, all passing but pp5_creature_pages.*

`-WithBots` adds the suites that log in with a test account and put back what they set (`website-suite.ps1` lines 6-7,
33-37). These log in with Bot Tester 3's account and change nothing, by their headers. `p5_vip_loyalty_page.php` uses
another account (@player1) and puts back 95 VIP days it gives: agree that account with the other chats first.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `p5_logout.php` | log out only by POST with the page's own token | tools\php\php.exe | 3 | Bot Tester 3's account, logging in only (header) |
| `p5_name_ideas.php` | the "Suggest a Name" ideas pass the live name check, vary, follow the Sex picked | tools\php\php.exe | 3 | Bot Tester 3's account, logging in only (header) |
| `p5_name_rules.php` | the name rules: no staff-like names, vulgar names refused, taken names said | tools\php\php.exe | 3 | Bot Tester 3's account, logging in only (header) |
| `p5_vip_loyalty_page.php` | VIP and Loyalty v2 step 3: the /vip page's numbers against the game's code | tools\php\php.exe | - | @player1 with 95 VIP days, put back at the end (header) |

<a id="website-withwrites"></a>
## 7. New: website-suite -WithWrites (one at a time) (10)

*Status 2026-10-16 (R1): done, website-suite.ps1 -WithWrites (60a4ddd0): all ten pass, the characters the same after (snapshots); p5_astra03's two stale source checks fixed.*

`website-suite.ps1` keeps these out on purpose: "Others that log in, write test rows or start their own servers are not
here ... run those by hand, one at a time" (its lines 7-8). Proposal: a `-WithWrites` switch (or a new runner) that runs
them one at a time, after a message to the chats that use the website and those accounts. Each header says it cleans up.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `p3_antibot_page.php` | Admin > Anti-Bot (website/plugins/lunaris-gm). Seeds flags, hunting days, a ... | tools\php\php.exe | 1,2 | seeds test rows and cleans up (header) |
| `p3_client_highscores.php` | the client's Cyclopedia Highscores and the website show the same numbers. Logs ... | tools\php\php.exe | - | also logs "Test Sorcerer" into the game (header) |
| `p3_economy_page.php` | Admin > Economy (website/plugins/lunaris-gm/admin-pages/economy.php). Seeds 15 ... | tools\php\php.exe | 3,5,6,7 | seeds made-up snapshots dated 2031 (header) |
| `p3_halloffame_page.php` | the Hall of Fame on the website (plugin lunaris-rankings: /halloffame and the ... | tools\php\php.exe | 2,3,4,5,6 | seeds made-up records dated 2031 (header) |
| `p3_highscores_page.php` | the website's highscores (plugin lunaris-rankings). Seeds known values on ... | tools\php\php.exe | 3,4,5,6,7 | seeds test rows and cleans up (header) |
| `p3_moon_hunts_page.php` | Moon Hunts on the website (plugin lunaris-rankings: /moonhunts, the character ... | tools\php\php.exe | 3,4,5,6 | seeds test rows and cleans up (header) |
| `p5_bans_page.php` | the public Bans list (MyAAC's system/pages/bans.php) never shows a payment ... | tools\php\php.exe | - | writes account_bans for @bot7/@bot8; "Run it only while no other chat uses the game's tables" (header) |
| `p5_astra03.php` | Astra review 03: the website's account and admin fixes | tools\php\php.exe | 6 | Bot Tester 6's account, raises its website flags, puts them back (header) |
| `p5_astra03_r2.php` | Astra review 03, round 2 (deploy/reviews/astra/03-website-accounts-verdicts-r2 ... | tools\php\php.exe | 6 | Bot Tester 6; a second connection holds a row lock (header) |
| `p5_astra03_r3.php` | Astra review 03, round 3 (deploy/reviews/astra/03-website-accounts-verdicts-r3 ... | tools\php\php.exe | 6 | Bot Tester 6; a second connection changes or locks rows (header) |

<a id="login-suite"></a>
## 8. login-suite (6)

*Status 2026-10-16 (R1): done (fcd7895c): the six run against the live login server only, 6 s apart (Canary's connection guard); branding-check (stale since D104) and gamekey-check (a flake, and a missing log line once: finding (4)) fixed; 12 of 12 pass.*

`login-suite.ps1` runs the login server's live checks (its lines 1-16); its `login-session-check.php` already lets Bot
Tester 9 enter server 1's game at the end (line 11). These six talk to the login server. Three of them also log a test
character into the game: `premium-display-check.ps1` on server 1 (it reads `server\config.lua`, line 12),
`gamekey-check.php` and `branding-check.ps1` on "the running server" or "the local stack" (their headers; unsure which
server). The announcement the suite already needs for server 1 covers them.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `login-premium-check.ps1` | Checks that the login server tells the client every account is premium when ... | own script | - | Web Tester's account through the login webservice (header) |
| `p3_event_calendar.ps1` | Checks the event calendar (server/data/json/eventscheduler/events.json) and ... | own script | - | events.json against what the login server sends (header) |
| `p3_login_screen.php` | the login screen's players online ("cacheinfo") and Compendium ("news") ... | tools\php\php.exe | - | adds players_online and news rows for a moment, a throwaway account (header) |
| `branding-check.ps1` | Checks the server name and branding that players see, against ... | own script | - | world list, status, website title; logs a character in; needs the whole stack (header) |
| `gamekey-check.php` | The game login key and the login fixes (client launch chat, 2026-10-04; brief ... | tools\php\php.exe | 9,10 | Bot Tester 9 and 10 log in and out on the running server (header) |
| `premium-display-check.ps1` | Checks the premium time the game server sends the client (packet 0x9F), which ... | own script | - | empties Web Tester's premium days (line 30), logs it in twice; server 1 only (line 12) |

<a id="engine-suite"></a>
## 9. engine-suite (server 2) (43)

*Status 2026-10-16 (R1): done (f9741024): all 43, the wrappers with -Server 2, server 2's lease for the whole run, every Bot Tester snapshotted; p0e2_depot_client and a1_spell_stack fixed after the snapshots found their leaks; p2_vip_engine_queue in -WithRestarts. The fix-first ones of this section: 13e7cac8, c8713273.*

`engine-suite.ps1` runs the tests of our engine fixes that need a server, and engine chat J's tests (its lines 1-2). These
are engine chat J's (j01-j04), P0-E2's engine fixes (i01-i06), the VIP engine perks (g01-g06), the h01 coin fix, e06, i08,
D54/D55 and the two upstream ports. Parts that must run in order (a, then b after a relog) go in as one entry each, as the
suite already does for `rw_expiry_relog_a`/`_b` in systems-suite. The four wrappers marked "server 1 only" need a
`-Server` option first.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `j01_transaction_lock.lua` | j01: an async write while a transaction is open (Astra 02) | -Server 2 -Seconds 60 | - | makes and drops its own table j01_race (lines 22, 28, 57) |
| `j03_bestiary_classes.lua` | the Bestiary classes as in 15.11 | -Server 2 -Seconds 20 | - | needs a restart that loaded the monster files (header) |
| `j03_titles_a.lua` | Cyclopedia titles, part a: records the bot's kills and titles, sets state 1 | -Server 2 -Bots 1 -Seconds 20 | 1 | tests an engine fix on server 2 |
| `j03_titles_b.lua` | after the login, the titles of state 1; then state 2: Extra Dimensional one ... | no run line | 1 | after j03_titles_a and a relog, no restart (j03_titles_a header) |
| `j03_titles_c.lua` | after the login, state 2's titles: the titles that are not permanent went ... | no run line | 1 | part c of the a-e chain |
| `j03_titles_d.lua` | after the login, state 3's titles: all 21 class titles (Ink Eraser too) ... | -Server 2 -Bots 1 -Seconds 20 | 1 | part d of the a-e chain |
| `j03_titles_e.lua` | after the login, the bot is as part a found it: every kill count and every ... | no run line | 1 | part e: checks the bot is back as part a found it |
| `j03_titles_f1.lua` | Cyclopedia titles, part f1 (then f2 after a relog) | -Server 2 -Bots 1 -Seconds 20 | 1 | tests an engine fix on server 2 |
| `j03_titles_f2.lua` | Cyclopedia titles, part f2: after a login (follows f1) | -Server 2 -Bots 1 -Seconds 20 | 1 | right after f1 in the same server run (header) |
| `j04_resting_bonuses.lua` | the daily reward streak's stamina (day 4) and soul (day 7) bonuses on a ... | -Server 2 -Bots 1 -Seconds 30 | 1 | tests an engine fix on server 2 |
| `j04_resting_regen.lua` | Resting Areas: health and mana in a protection zone only with the streak bonus | -Server 2 -Bots 1 -Seconds 75 | 1 | tests an engine fix on server 2 |
| `j04_resting_status.ps1` | runs j04_resting_status.lua with Bot Tester 1's client recording every Resting ... | own script | 1 | server 2 by default (its line 6); runs the .lua and the check |
| `j04_resting_status.lua` | Resting Area statuses the bot's client receives | no run line | 1 | run by j04_resting_status.ps1 |
| `j04_resting_status_check.php` | compares the Resting Area statuses Bot Tester 1's client received ... | tools\php\php.exe | 1 | run by j04_resting_status.ps1 |
| `p0e2_clock.lua` | i03: the Tibian clock | -Seconds 40 | - | tests an engine fix on server 2 |
| `p0e2_depot_client_setup.lua` | i05: the client path, part 1 of 3 | -Server 2 -Bots 1 -Seconds 20 | 1 | tests an engine fix on server 2 |
| `p0e2_depot_client.php` | i05: the depot limit through a real client (part 2 of 3) | tools\php\php.exe | 1 | part 2 of 3: server 2 with run.ps1 not running there (header) |
| `p0e2_depot_client_check.lua` | i05: the client path, part 3 of 3 | no run line | 1 | part 3 of 3 |
| `p0e2_depot_save_a.lua` | i05: depot items survive a save (part a) | -Server 2 -Bots 1 -Seconds 30 | 1 | tests an engine fix on server 2 |
| `p0e2_depot_save_b.lua` | i05: after a relog, all 15,000 depot items are back (part b) | -Server 2 -Bots 1 -Seconds 30 | 1 | right after save_a, no restart (header) |
| `p0e2_house_bid.php` | i06: a refused house bid stops; guildhalls for guild leaders | tools\php\php.exe | 9 | server 2, Bot Tester 9 offline, run.ps1 not running there (header) |
| `p0e2_level_eight.lua` | i04: level 8 gains (D42) | -Server 2 -Bots 2 -Seconds 20 | 2 | tests an engine fix on server 2 |
| `lv2_death_setup.lua` | The level 8/9 guard on a real death from level 8 to 7 ... | -Bots 2 -Seconds 15 | 2 | the setup of p0e2_level_death_check (its header); also part 1 of lv2_death_check |
| `p0e2_level_death_check.lua` | i04: a real death from level 8 to 7 (after lv2_death_setup) | -Server 2 -Bots 2 -Seconds 20 | 2 | tests an engine fix on server 2 |
| `p0e2_rewards.lua` | i02: Lua can take items out of the reward chest | -Server 2 -Bots 1 -Seconds 20 | 1 | tests an engine fix on server 2 |
| `p0e2_titles_a.lua` | i01: titles load first at login (part a) | -Server 2 -Bots 1 -Seconds 20 | 1 | tests an engine fix on server 2 |
| `p0e2_titles_b.lua` | i01: the second login kept every title's date (part b) | -Server 2 -Bots 1 -Seconds 20 | 1 | right after titles_a, no restart (header) |
| `p4_zone_cache.lua` | The forge chat (D60), engine fix E6 (deploy/canary/fixes/e06-zone-weak-cache.d ... | no run line | - | engine fix e06 (header) |
| `p4_wheel_engine.lua` | Wheel of Destiny engine fixes (wheel chat, D54/D55), the parts server Lua ... | no run line | - | wheel engine fixes D54/D55; header: runs with p4_wheel_suite.lua |
| `a1_spell_stack.ps1` | spells on a shared square on our Optional PvP world (see a1_spell_stack.lua ... | own script (restarts) | 1,2 | engine diff i08; calls run.ps1 without -Server: server 1 only today |
| `a1_spell_stack.lua` | spells on a shared square on our Optional PvP world. Canary decides in ... | no run line | 1,2 | run by a1_spell_stack.ps1 |
| `a1_stack_hint.lua` | a player who is not the first creature on its square (attack spells and area ... | -Bots 2 -Seconds 40 | 1,2 | D35, the same area as i08 |
| `p2_vip_engine.ps1` | the engine perks g01-g04 and g06's look text) with Bot Tester 1 logged in by ... | own script | 1 | g01-g04, g06; server 1 only today (reads server\config.lua, line 11) |
| `p2_vip_engine.lua` | VIP and Loyalty v2, step 4 (owner D78; deploy/VIP-LOYALTY-PLAN.md section 5): ... | no run line | 1 | run by p2_vip_engine.ps1 |
| `p2_vip_engine_cleanup.lua` | takes the weapon proficiency p2_vip_engine gave it out of its key-value store ... | no run line | 1 | run by p2_vip_engine.ps1 |
| `p2_vip_engine_badges.ps1` | Bot Tester 2's account made 200 days old for one login, its Tibia Loyalist ... | own script | 2 | g06; server 1 only today (line 8) |
| `p2_vip_engine_badges.lua` | the Cyclopedia's Tibia Loyalist badges compare the loyalty points with their ... | no run line | 2 | run by p2_vip_engine_badges.ps1 |
| `p2_vip_engine_badges_reset.lua` | Run by deploy\tests\p2_vip_engine_badges.ps1 with Bot Tester 2 logged out ... | no run line | 2 | run by p2_vip_engine_badges.ps1 |
| `p2_coins_one_step.ps1` | starts the "website" locker (p2_coins_one_step_locker.php) and runs the game ... | own script | 1 | h01; "with Bot Tester 1 on server 1" (header line 2): needs -Server |
| `p2_coins_one_step.lua` | a coin change the website makes while the game changes the same balance is ... | no run line | 1 | run by p2_coins_one_step.ps1; makes and drops its signal table (lines 35, 46) |
| `p2_coins_one_step_locker.php` | the "website" half of p2_coins_one_step (a held transaction) | tools\php\php.exe | - | started by p2_coins_one_step.ps1 (a second connection, like the suite's Helper) |
| `up1_item_ranges.lua` | Canary #4034 (a879c931) fixed four reversed fromid/toid ranges in items.xml. ... | no run line | - | upstream sync, Canary #4034 (header); unsure: items.xml data, could be systems-suite |
| `up2_eat_sounds.lua` | Canary #4133 (04b83b51), its Lua half: the blessed steak and the hireling's ... | -Bots 1 -Seconds 30 | 1 | upstream sync, Canary #4133, its Lua half (header); unsure as up1 |

<a id="systems-suite"></a>
## 10. systems-suite (server 2) (57)

*Status 2026-10-16 (R1): in systems-suite.ps1 (24b59265) but fourteen held out (finding (5)): p1_qol, p3_antibot_botcheck, p3_antibot_multiclient, p3_hof_record, p3_moon_hunts, p3_moon_hunts_npc, p3_moon_hunts_shop, p2_store_pay_first, p2_store_r2, p2_vip_website_race and the scripts p2_store, p2_name_rules_store, p2_loyalty_v2 and pp2_spells (new, the three parts of pp2_spells in one run). The whole suite ran once: every other entry passes but the three client checks below (known failures). d3_livestream stays on server 1 (its viewers use the live login server and website): the server tier's list (9ae949b0). p2_vip and p2_vip_perks: the second quality backlog chat (its part C2).*

`systems-suite.ps1` runs our game systems' tests on server 2 (its lines 1-13). These are the Phase 1-3 systems (blessings,
premium, stages, stamina, bank, Store, VIP and loyalty, anti-bot, economy, events, Hall of Fame, Moon Hunts), the
command fixes and the level guard. D101 keeps these systems at launch. Before they join:

- systems-suite snapshots only Bot Tester 3 (lines 21, 126); these tests use Bot Testers 1, 2, 4, 5 and 10. Widen the
  snapshot, or make a sister runner built the same way.
- The wrappers say "server 1 only today" where they read `server\config.lua` or call `run.ps1` without `-Server`.
- Unsure: some tests kill a monster with the bot's own hit (`p1_qol.lua:48`, `p3_hof_record.lua:166`,
  `p3_moon_hunts.lua:113`). L06 found that such a kill can give the bot experience or weapon proficiency (`al4_hills`).
  A bot snapshot compare will show it; this draft did not check it.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `p1_commands.lua` | player commands. !serverinfo (the rates page, built from the live settings) ... | no run line | 1 | a game system of ours |
| `p1_party_bonus.lua` | shared experience bonus (data/events/scripts/party.lua) is real Tibia's ... | no run line | - | a game system of ours |
| `p1_premium.lua` | everyone is premium (freePremium = true, owner decision D5; closes audit item ... | no run line | - | run by p1_premium.ps1 |
| `p1_premium.ps1` | Runs deploy/tests/p1_premium.lua with "Web Tester" (an account without premium ... | own script | - | Web Tester logged in by the test bot; calls run.ps1 without -Server: server 1 only today |
| `p1_qol.lua` | quality of life. autoLoot on (players opt in with !autoloot on/all/off; it ... | no run line | 1 | unsure: the bot kills a monster with its own hit (line 48) |
| `p1_stages.lua` | experience / skill / magic stages (data/stages.lua, owner decision D3) are ... | no run line | 1,2 | reloads data/events/scripts/player.lua with dofile (line 39): its file-local tables start empty |
| `p1_stamina.lua` | stamina. Offline regeneration is Canary's own ... | no run line | 3 | run by p1_stamina.ps1 |
| `p1_stamina.ps1` | sets Bot Tester 3 (offline) to 1000 minutes of stamina and a last logout 600 + ... | own script (restarts) | 3 | sets Bot Tester 3's stamina, then 2520 (full; lines 16, 19); server 1 only today (line 8) |
| `p1_world_type.lua` | world 1 is Optional-PvP (worldType "no-pvp"): players cannot hurt each other ... | -Bots 2 -Seconds 35 | 1,2 | a game system of ours |
| `p2_bank.lua` | bank commands (data/scripts/talkactions/player/bank.lua). Negative, zero and ... | no run line | 1 | a game system of ours |
| `p2_founder_one_step.lua` | a Founder pack is claimed and paid out in one statement, and a part refund ... | -Bots 1 -Seconds 20 | 1 | Founder packs launch (D101) |
| `p2_loyalty_v2.lua` | VIP and Loyalty v2, step 1 (owner D78, 2026-10-04; deploy/VIP-LOYALTY-PLAN.md ... | no run line | 1 | run by p2_loyalty_v2.ps1 |
| `p2_loyalty_v2.ps1` | Runs deploy/tests/p2_loyalty_v2.lua (VIP and Loyalty v2, D78) with Bot Tester ... | own script (restarts) | 1 | puts the account back as it was (line 29); server 1 only today (line 10) |
| `p2_name_rules_namelock.lua` | A namelocked character's free rename follows the website's name rules too ... | no run line | 10 | run by p2_name_rules_store.ps1 (its header) |
| `p2_name_rules_store.lua` | The Store's names follow the website's rules (owner, 2026-10-04, D77 ... | no run line | 10 | run by p2_name_rules_store.ps1 |
| `p2_name_rules_store.ps1` | Runs the in-game name rules tests (owner, 2026-10-04, D77) with "Bot Tester ... | own script | 10 | Bot Tester 10 reset to its clean state (lines 21-28); server 1 only today (line 11) |
| `p2_skills.lua` | Skills and skill gain for every vocation (owner request 2026-09-28), against ... | -Bots 1 | 1 | a game system of ours |
| `p2_store.lua` | buys every store offer with "Bot Tester 10" through the real purchase code ... | no run line | 10 | run by p2_store.ps1 |
| `p2_store.ps1` | Runs deploy/tests/p2_store.lua (buys every store offer) with "Bot Tester 10" ... | own script | 10 | Bot Tester 10 reset to 0 coins, no VIP (lines 20-22); server 1 only today (line 10) |
| `p2_store_balance_window.lua` | the store balance poll (data/scripts/globalevents/tibiaot_store_balance.lua) ... | -Bots 1 -Seconds 20 | 1 | a game system of ours |
| `p2_store_pay_first.lua` | the Store takes the price before it delivers. It delivered first and charged ... | -Bots 1 -Seconds 20 | 1,2 | a game system of ours |
| `p2_store_r2.lua` | the in-game Store and hireling fixes. Bot Tester 1 buys; Bot Tester 2's ... | -Bots 1 -Seconds 30 | 1,2 | a game system of ours |
| `p2_store_r3.lua` | the game's fixes. Bot Tester 1; GOD runs the staff commands (captured, not ... | -Bots 1 -Seconds 30 | 1 | a game system of ours |
| `p2_vip_perks.lua` | VIP and Loyalty v2, step 2 (owner D78, 2026-10-04; deploy/VIP-LOYALTY-PLAN.md ... | no run line | 1 | run by p2_vip_perks.ps1; uses n3_lib (line 172) |
| `p2_vip_perks.ps1` | Runs deploy/tests/p2_vip_perks.lua (VIP and Loyalty v2 step 2, D78) with Bot ... | own script (restarts) | 1 | puts back the values it read (lines 28-33); a -Server option being added (uncommitted, 2026-10-15) |
| `p2_vip_website_race.lua` | VIP bought in the game right after VIP bought on the website keeps both. The ... | -Bots 1 -Seconds 20 | 1 | a game system of ours |
| `p3_antibot_botcheck.lua` | /botcheck <name> and !here (AntiBot.startCheck / answerCheck / finishCheck in ... | no run line | 1 | a game system of ours |
| `p3_antibot_hunting.lua` | the anti-bot hunting tracker and flags (data/libs/systems/anti_bot.lua). ... | no run line | 1 | a game system of ours |
| `p3_antibot_multiclient.lua` | the 2-characters rule watch (AntiBot.watchIps / tick in ... | no run line | 1,2,3 | a game system of ours |
| `p3_antibot_report.lua` | !report <name>, <reason> (AntiBot.report in data/libs/systems/anti_bot.lua ... | no run line | 1,2,3,4,8 | a game system of ours |
| `p3_double_xp.lua` | Double XP and Double Skill events work like real Tibia (TibiaWiki, Double ... | no run line | 1,2 | reloads data/events/scripts/player.lua (line 12), as p1_stages |
| `p3_economy_command.lua` | /economy (gamemasters; data/scripts/talkactions/gm/tibiaot_economy.lua) takes ... | no run line | - | a game system of ours |
| `p3_economy_snapshot.lua` | the daily economy snapshot and its alerts (data/libs/systems/economy.lua). Two ... | no run line | 5,6 | unsure: writes players.balance back as absolute values (lines 54-55), GOD online |
| `p3_economy_transfers.lua` | the big-transfer log (Economy.logTransfer / logTrade in ... | no run line | 1,2 | a game system of ours |
| `p3_events_cmd.lua` | !events, the login message for events on now, and the raid timetable ... | no run line | 1 | a game system of ours |
| `p3_full_moon.lua` | the Grimvale full moon lasts from the server save of the 12th to the server ... | no run line | - | replaces math.random and puts it back at once (lines 49, 59) |
| `p3_gm_digest.lua` | the GM login line (data/scripts/creaturescripts/player/tibiaot_gm_digest.lua): ... | no run line | 1 | a game system of ours |
| `p3_hof_record.lua` | the Hall of Fame in the game (data/libs/systems/hall_of_fame.lua and its ... | no run line | 1,2 | unsure: Bot Tester 1 kills Grorlam and Robby with its own hit (line 166) |
| `p3_moon_hunts.lua` | Moon Hunts in the game (data/libs/systems/moon_hunts.lua). The catalog (64 ... | no run line | 1,2 | unsure: kills with the attacker's hit (line 113) |
| `p3_moon_hunts_gm.lua` | /moonhunts (data/scripts/talkactions/gm/tibiaot_moonhunts.lua), called through ... | no run line | 1 | a game system of ours |
| `p3_moon_hunts_npc.lua` | Orion the Moonhunter (npc/orion.lua) with a bot that talks to him like a ... | no run line | 1 | a game system of ours |
| `p3_moon_hunts_shop.lua` | Orion's shop (MoonHunts.cannotBuy / buy). Rank locks, not enough Marks, addons ... | no run line | 1 | a game system of ours |
| `cmd1_bless.lua` | !bless (data/libs/systems/blessing.lua Blessings.BuyAllBlesses) charged the ... | no run line | 1 | a game system of ours |
| `cmd2_bank_answers.lua` | the answers of !withdraw and !transfer (data/scripts/talkactions/player/bank.l ... | no run line | 1,2 | changes an offline bot's town_id and puts it back (lines 95-111) |
| `cmd3_command_texts.lua` | !commands described !flask ("Keep or drop empty flasks." - "on" drops them) ... | no run line | 1 | a game system of ours |
| `lv1_level_stats.lua` | The level 8/9 guard (data/scripts/creaturescripts/player/tibiaot_level_stats.l ... | -Bots 2 -Seconds 30 | 1,2 | a game system of ours |
| `lv2_death_check.lua` | the level 8/9 guard on a real death, part 2 (after lv2_death_setup) | no run line | 2 | a game system of ours |
| `a5_broken_commands.lua` | broken staff commands, called as the god does (t.capture loads each script ... | -Bots 1 -Seconds 50 | 1 | a game system of ours |
| `a5_staff_commands.lua` | dangerous staff commands, called as the god does (t.capture loads each script ... | -Bots 1 -Seconds 40 | 1 | stubs Game.setGameState and the server save, puts them back (lines 30-42, 110) |
| `a6_transfer_names.lua` | a transfer to a name nobody has must not write to the server log. ... | no run line | 1,5 | uses n3_lib (line 57) |
| `bs1_raceless_cooldown.lua` | Raceless bosses keep their own cooldowns (C1 Almanac design finding 1 ... | no run line | - | an Almanac design finding, but the code is general (raceless bosses): keep live; unsure |
| `d3_livestream.lua` | livestreams, the game side (data/scripts/talkactions/player/livestream_system. ... | -Bots 1 -Seconds 150 | 1 | run by d3_livestream.ps1 |
| `d3_livestream.ps1` | livestreams end to end. Runs the server test d3_livestream.lua (Bot Tester 1 ... | own script (restarts) | 1 | login server, website /livestreams and real viewers; calls run.ps1 without -Server |
| `pp2_spells_setup.lua` | Spells come with the level (owner, 2026-10-01; toggleLearnSpells = false). ... | -Bots 1 | 1 | part 1 of 3 (header): then a bot.php cast, then pp2_spells_restore |
| `pp2_spells_restore.lua` | puts "Bot Tester 1" back (vocation, experience, magic level), full health and ... | no run line | 1 | part 3 of 3: puts Bot Tester 1 back |
| `p4_forge_dust_party.lua` | dust from an influenced or fiendish creature ... | no run line | - | the forge datapack (exaltation_forge.lua, reloaded with dofile, line 8) |
| `p4_wheel_datapack.lua` | The wheel review's datapack fixes (2026-10-04), run through the scripts' own ... | no run line | - | the wheel review's datapack fixes with stand-ins (header) |

<a id="quest-regression"></a>
## 11. quest-regression: rows proposed to the quest chats (108)

*Status 2026-10-16 (R1): sent to quest lanes 1 and 2 (both agreed with the keys; both sessions finished their batches and add nothing) and recorded for the next quest chat in finding (6) of R1's findings. Not added: quest-regression.ps1 is not R1's (its prompt). q1027 and q3022 were fixed (25b7ae49).*

**A proposal to the quest chats, not an edit for R1.** `quest-regression.ps1` belongs to them. Proposed new keys in its
`$Quests` table (lines 24-55): `q1` (the Q1 audit tests), `q2`, `q3`, `map` (the MAP-0xx fixes), `mon` (the MON-0xx
fixes). And four into rows that exist: `hor_wings` into a Q2 key (it follows Q2-019), `d1_cobra_bastion` into `gd`
(Grave Danger's Cobra Bastion), `pg_*` and `pg2_*` into `af` (`pg_setup`/`pg_check` load `af_lib.lua` and set An Ancient Feud's storages;
`pg2_*` is their second round).

What the quest chats need to know:

- Most of these headers name no `run.ps1` line. `Get-RunArgs` then throws unless `$Defaults` has the test
  (`quest-regression.ps1` lines 90-92). Each needs a header line or a `$Defaults` entry.
- `map005_rotate_*`, `map006_ingame_*` and `pg_setup`/`pg2_setup` use the setup + "@say"/"@use"/"@rotate" + check form that
  `Get-RunArgs` reads (line 102).
- `q0_custom_map` needs the test map from `custom-map/make-test-map.php` and a restart (its header): an `AfterRestart`
  entry. The custom map area is what D102 keeps.
- `q1027` and `q3022` are under "Fix first".

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `q1001_ferumbras_elements.lua` | a wrong element lever and the hourly gem timeout must reset the puzzle ... | no run line | - | a quest or map fix |
| `q1002_dark_trails_rooms.lua` | Dark Trails boss rooms (The Ravager, Death Priest Shargon). A wiped team's ... | no run line | - | a quest or map fix |
| `q1003_barrel_lever.lua` | Dangerous Depths "Explosive Growth" barrel lever. A fuse timer left over from ... | no run line | - | a quest or map fix |
| `q1004_birch_soil.lua` | Forgotten Knowledge, the birches grown on fertile soil turn back into fertile ... | no run line | - | a quest or map fix |
| `q1006_demon_oak_oldrak.lua` | Demon Oak. Oldrak only gives the hallowed-axe step (Progress 2) to players who ... | no run line | - | a quest or map fix |
| `q1007_fa_stair.lua` | Ferumbras' Ascension tower stair: floor 9 only with all seven Godbreaker parts ... | no run line | - | a quest or map fix |
| `q1008_frozen_horror.lua` | Forgotten Knowledge, entering the Frozen Horror room no longer counts as ... | no run line | - | a quest or map fix |
| `q1009_warzone_crystals.lua` | Dangerous Depths warzone crystals can be harvested once per 5 minutes (the ... | no run line | - | a quest or map fix |
| `q1010_elemental_machines.lua` | Elemental Spheres. The Lord of the Elements lever needs the four machines ... | no run line | - | a quest or map fix |
| `q1011_gnomedix.lua` | Bigfoot's Burden, talking near Doctor Gnomedix during Gnomerik's test ... | no run line | - | a quest or map fix |
| `q1012_depths_counters.lua` | Dangerous Depths kill counters count each player's own kills from the first ... | no run line | - | a quest or map fix |
| `q1013_nightmare_levers.lua` | a Nightmare Knight (rank 3) can sacrifice a small diamond at the second ... | no run line | - | a quest or map fix |
| `q1014_ferumbras_cooldowns.lua` | the archdemon levers wait 44 hours and the Ascending Ferumbras lever 13 days ... | no run line | - | a quest or map fix |
| `q1015_rift_runner.lua` | the mysterious scroll drops from Ferumbras Mortal Shell and gives the Rift ... | no run line | 1 | a quest or map fix |
| `q1016_time_guardian_loot.lua` | the Blazing and Freezing forms drop The Time Guardian's loot (killing the ... | no run line | - | a quest or map fix |
| `q1017_ravager_heal.lua` | The Ravager heals on stepping onto a rune tile, at most every 10 seconds, and ... | no run line | - | a quest or map fix |
| `q1018_death_dragon_revive.lua` | a Death Dragon killed next to Ragiaz is revived; with a Bone Capsule present ... | no run line | - | a quest or map fix |
| `q1019_tentugly_death.lua` | only one TentuglysHeadDeath handler is left (the other file is emptied), and ... | no run line | - | a quest or map fix |
| `q1023_forgotten_knowledge_log.lua` | a killed Forgotten Knowledge boss shows as its mission in the quest log (the ... | no run line | - | a quest or map fix |
| `q1024_cults_souls.lua` | the Zathroth Remnants mission shows the soul counts the task records. | no run line | - | a quest or map fix |
| `q1025_warzone_access_log.lua` | after delivering the boss item (access 1) the quest log says the warzone can ... | no run line | - | a quest or map fix |
| `q1026_mouthpiece.lua` | the mouthpiece chest gives one mouthpiece, then is empty until the cooldown ... | no run line | - | a quest or map fix |
| `q1028_blood_well.lua` | the blood well sacrifice needs the well as target, and picked grave flowers ... | no run line | - | a quest or map fix |
| `q1029_chayenne_lever.lua` | Chayenne's lever flips itself (it transformed the removed wall) and the wall ... | no run line | - | a quest or map fix |
| `q2001_glooth_horror.lua` | each Glooth Horror stage must split into two of the next stage when it dies ... | no run line | - | a quest or map fix |
| `q2003_cracklers.lua` | Heart of Destruction cracklers. Needs 3 bots (run.ps1 -Bots 3). Four players ... | -Bots 3 | - | needs 3 bots (header) |
| `q2004_devourer_lever.lua` | Heart of Destruction, World Devourer lever. A stale fight storage (after a ... | no run line | - | a quest or map fix |
| `q2005_hod_exits.lua` | Heart of Destruction boss levers send players to a walkable exit (Eradicator's ... | no run line | - | a quest or map fix |
| `q2006_kilmaresh.lua` | Kilmaresh Quest, Midnight Rituals and Alyxo's missions can be done. The tools ... | no run line | - | a quest or map fix |
| `q2007_fafnar_counter.lua` | Kilmaresh, Alyxo's cultist task. Kills count only while the task runs and stop ... | no run line | - | a quest or map fix |
| `q2008_quara_leaders.lua` | In Service of Yalahar, a quara leader kill advances mission 7 only for players ... | no run line | - | a quest or map fix |
| `q2009_koshei_amulet.lua` | Koshei the Deathless, the amulet (finished by the sweaty cyclops, recorded in ... | no run line | - | a quest or map fix |
| `q2010_seven_keys.lua` | The Dream Courts, The Seven Keys. A key found first counts as 1 (not 0 from ... | no run line | - | a quest or map fix |
| `q2011_painting_portal.lua` | both halves of the painted portal (32104/32103,31921,13) lead to ... | no run line | - | a quest or map fix |
| `q2012_thalas_levers.lua` | The Ancient Tombs, Thalas: pulling all 8 levers (aid 12121) opens his ... | no run line | - | a quest or map fix |
| `q2013_mahrdis_room.lua` | The Ancient Tombs, Mahrdis' room can be entered again (entering set the value ... | no run line | - | a quest or map fix |
| `q2014_grave_danger_bosses.lua` | Grave Danger, a lich-knight boss killed before the quest started still counts ... | no run line | - | a quest or map fix |
| `q2016_ghost_detector.lua` | the ghost detector always picks a target tile a player can stand on. | no run line | - | a quest or map fix |
| `q2017_lodestone.lua` | Spike Tasks, the lodestone charges monoliths only during Gnombold's charge ... | no run line | - | a quest or map fix |
| `q2018_arena_death.lua` | Svargrond Arena, the death event is registered at login, and dying in the ... | no run line | - | a quest or map fix |
| `q2019_lava_room.lua` | Hero of Rathleton lava room. A run is scheduled once, however many players ... | no run line | - | a quest or map fix |
| `q2020_ebb_and_flow.lua` | every Ebb and Flow map switch must update the zone's players once (callbacks ... | no run line | - | a quest or map fix |
| `q2022_primal_menace_cooldown.lua` | The Primal Menace lever uses the normal boss cooldown (it had none). | no run line | - | a quest or map fix |
| `q2023_dream_scar_days.lua` | on every weekday the Dream Scar lever spawns the boss whose arena map is ... | no run line | - | a quest or map fix |
| `q2024_king_zelos.lua` | the King Zelos lever sends the team to the knight rooms (zone covers them) ... | no run line | - | a quest or map fix |
| `q2026_koshei_amulet.lua` | without all four amulet pieces the sweaty cyclops keeps his hands off the 5000 ... | no run line | - | a quest or map fix |
| `q2029_soulpit_busy.lua` | using a soul core on the Soulpit obelisk while another team fights (active ... | no run line | - | a quest or map fix |
| `q2031_spirit_meter.lua` | the spirit meter only works on the gravestone during Spirit Hunters mission 1. | no run line | - | a quest or map fix |
| `hor_wings.lua` | machines keep their action id when switched off (also after their own decay) ... | no run line | - | follows Q2-019 and MAP-001 (header) |
| `q3001_fishnapping_door.lua` | The Thieves Guild, mission 6: Theodore Loveless' door has aid 51394, so his ... | no run line | - | a quest or map fix |
| `q3002_sam_contract.lua` | What a Foolish Quest, mission 9: Sam hands out the contract, it can be signed ... | no run line | - | a quest or map fix |
| `q3004_first_dragon.lua` | The First Dragon. Asking Tamoril about the lairs again keeps the dragon kills ... | no run line | - | a quest or map fix |
| `q3005_banshee_first_seal.lua` | Queen of the Banshees, first seal: pulling the lever (uid 30012) twice closes ... | no run line | - | a quest or map fix |
| `q3006_new_frontier_arena.lua` | The New Frontier, Mission 9 arena. A team that died or left no longer locks ... | no run line | 1 | a quest or map fix |
| `q3009_mazzinor.lua` | hits on Mazzinor are credited to the attacker (they were turned into ... | no run line | - | a quest or map fix |
| `q3012_timed_bosses.lua` | the timed Mad Mage and Pits of Inferno boss spawns add no new boss while the ... | no run line | - | a quest or map fix |
| `q3013_mirror.lua` | a mirror (3463) used on anything but the quest's crystal ball must not raise a ... | no run line | - | a quest or map fix |
| `q3014_cat_basket.lua` | What a Foolish Quest, the queen's cat basket: a cat jumps out (for 10 seconds) ... | no run line | - | a quest or map fix |
| `q3015_edge_errors.lua` | edge cases that raised Lua errors in five quest scripts. | no run line | - | a quest or map fix |
| `q3016_paradox_skulls.lua` | the Paradox Tower skull sacrifice records FirstParadoxAcess (the key was an ... | no run line | - | a quest or map fix |
| `q3017_raven_herb.lua` | after picking the raven herb, the next one can be picked 30 minutes later (it ... | no run line | - | a quest or map fix |
| `q3018_asura_portals.lua` | only the writing desk tiles hand out the ancient map (any exit portal did) ... | no run line | - | a quest or map fix |
| `q3019_husky_kill.lua` | the first husky killed counts (HuskyKill 1, not 0). | no run line | - | a quest or map fix |
| `q3020_spike_levels.lua` | the Spike division teleports only let in their level range (Upper 25-49 ... | no run line | - | a quest or map fix |
| `q3021_parchment_global.lua` | the Lokathmor parchment script no longer defines a global onUse. | no run line | - | a quest or map fix |
| `q3024_spike_quest_log.lua` | with fame points from Spike tasks the quest log shows the Spike Task quest and ... | no run line | - | a quest or map fix |
| `map001_maxxen.lua` | Professor Maxxen's 8 machines (aid 24867) power his teleport, and his reward ... | no run line | - | a quest or map fix |
| `map004_rented_horses.lua` | an expired horse rental is taken back even when other online players have no ... | no run line | 1,2 | a quest or map fix |
| `map005_rotate_setup.lua` | puts the furniture whose rotation was wrong on the squares around the god, at ... | no run line | - | part 1; then the client's "@rotate" packets, map005_rotate_move, map005_rotate_check |
| `map005_rotate_move.lua` | takes the god to the second centre (rotating needs to stand next to it). | no run line | - | between the two rotation rounds |
| `map005_rotate_check.lua` | each rotated furniture item is now its other orientation (not a store inbox ... | no run line | - | the check after map005_rotate_setup |
| `map006_bounac_chests.lua` | the three Bounac chests (aid 2000, uid 5000-5002) give their own contents ... | no run line | - | a quest or map fix |
| `map006_ingame_setup.lua` | stands the god next to the first Bounac chest; then the bot client opens it ... | -Seconds 8 | - | part 1, then "@use", then map006_ingame_check (header) |
| `map006_ingame_check.lua` | MAP-006, in the game: see map006_ingame_setup.lua | no run line | - | after map006_ingame_setup |
| `map008_falcon_chests.lua` | Falcon Bastion treasure chests refill after their 24 hours (they could be ... | no run line | - | a quest or map fix |
| `map009_corpse_decay.lua` | these monsters' corpses decay away (their corpse ids had no items.xml entry ... | no run line | - | a quest or map fix |
| `map010_raid_names.lua` | the Undead Cavebear raid no longer replaces the Draptor raid (both used ... | no run line | - | a quest or map fix |
| `map011_gold_converter.lua` | an active magic gold converter changes 100 gold coins in the backpack into a ... | no run line | - | a quest or map fix |
| `map012_kazordoon_lift.lua` | both Kazordoon lifts move the player in the cabin on every pull of their ... | no run line | - | a quest or map fix |
| `map013_banshee_seal.lua` | the third seal's lever hint effects are on floor 15, on tiles that exist ... | no run line | - | a quest or map fix |
| `map015_oskayaat_crack.lua` | the Oskayaat crack (whose area below is missing) answers with a message ... | no run line | - | a quest or map fix |
| `mon001_feroxa_once.lua` | the full moon's final phase spawns one Feroxa, and no timer keeps adding more. | no run line | - | a quest or map fix |
| `mon002_feroxa_last_form.lua` | killing Feroxa's werewolf form (Feroxa3/Feroxa4) brings her last form ... | no run line | - | Feroxa is real Tibia (Grimvale), not ours |
| `mon003_reward_spawn.lua` | reward bosses that also set monster.name get their reward chest on spawn (the ... | no run line | - | a quest or map fix |
| `mon004_reward_participants.lua` | a creature appearing next to a reward boss (a summon here) no longer wipes the ... | no run line | - | a quest or map fix |
| `mon005_reward_stacks.lua` | reward bag loot above a stack size (165 crystal coins, 211 ultimate mana ... | no run line | - | a quest or map fix |
| `mon006_legacy_raids.lua` | the raids.xml raids are Lua raids now: all 62 registered from their files, the ... | no run line | - | a quest or map fix |
| `mon007_raid_schedule.lua` | every scheduled raid name is a registered raid and the schedule starts it; the ... | no run line | - | a quest or map fix |
| `mon008_positive_damage.lua` | no monster attack has a positive damage value (a positive value heals the ... | no run line | - | a quest or map fix |
| `mon009_constants.lua` | every COMBAT_*/CONDITION_*/CONST_* name used by the monster files and monster ... | no run line | - | a quest or map fix |
| `mon011_summon_names.lua` | every monster summon names an existing monster type. | no run line | - | a quest or map fix |
| `mon012_eradicator_race.lua` | both Eradicator forms credit Eradicator's bosstiary race (1226); Rupture keeps ... | no run line | - | a quest or map fix |
| `mon013_ferumbras_bosstiary.lua` | the Nemesis bosstiary entry is Ferumbras Mortal Shell's (race 1206), not ... | no run line | - | a quest or map fix |
| `mon014_apparition_race.lua` | Monk's Apparition has its own bestiary race (2636); Druid's Apparition keeps ... | no run line | - | a quest or map fix |
| `mon015_loot_ids.lua` | the corrected loot ids, and no monster drops an item that cannot be picked up ... | no run line | - | a quest or map fix |
| `mon016_false_god_loot.lua` | boss loot chances are at most 100% (100000); above that an item always drops. | no run line | - | a quest or map fix |
| `mon017_werelord_loot.lua` | the Werelords' loot uses TibiaWiki's drop rates (nothing above 100%; rare ... | no run line | - | a quest or map fix |
| `mon018_boss_values.lua` | experience, health and loot of The Source of Corruption, Brain Head, The ... | no run line | - | a quest or map fix |
| `mon019_experience.lua` | Issavi and Soul War hunting monsters give the experience of the 15.11 era. | no run line | - | a quest or map fix |
| `mon020_izcandar_corpse.lua` | the Izcandar champion forms leave a corpse, not a wall piece. | no run line | - | a quest or map fix |
| `mon021_death_events.lua` | killing The Scourge of Oblivion gives Library Liberator and killing Giant ... | no run line | - | a quest or map fix |
| `pp4_loot_audit.lua` | spot checks that the new tables load and roll as written. Every creature's ... | no run line | - | the loot tables (tools/loot-audit): into `mon` |
| `d1_cobra_bastion.lua` | the way onto the Cobra Bastion island (data-otservbr-global/scripts/quests/gra ... | -Bots 1 -Seconds 40 | 1 | Grave Danger's Cobra Bastion boat: into `gd` |
| `pg_setup.lua` | The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md, said by GOD's real ... | -Bots 1 -Seconds 40 | 1 | GOD's client says the GM shortcuts; then pg_check (header); into `af` |
| `pg_check.lua` | The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md, part 3 of 3 (see ... | no run line | 1 | part 3 of pg_setup's run; into `af` |
| `pg2_setup.lua` | The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md (second round), said by ... | -Bots 1 -Seconds 30 | 1 | second round of the GM shortcuts; then pg2_check; into `af` |
| `pg2_check.lua` | The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md (second round), part 3 of ... | no run line | 1 | after pg2_setup; into `af` |
| `q0_custom_map.lua` | the custom-map switch-on proof. Needs toggleMapCustom = true ... | -Restart -Bots 1 -Seconds 40 | 1 | needs toggleMapCustom and the test map, then a restart (header) |

<a id="npc-regression"></a>
## 12. npc-regression: parts proposed to its owner (8)

*Status 2026-10-16 (R1): recorded for the next holder of npc-regression.ps1 (chat G or N2) in finding (6) of R1's findings; nobody holds the runner now.*

**A proposal to playtest chat A (the owner of `npc-regression.ps1`), not an edit for R1.** Proposed: a `looks` part
for the five NPC look tests (no bot, by their headers), and `a3_npc_fixes`, `n1_shop_fixes` and `d2_vasko` as parts of
their own. `a3_npc_fixes` and `d2_vasko` use `n3_lib.lua`; unsure: L06 said `n3_lib` parks the bot among monsters, and
`n3_lib.lua` line 104-105 now heals the bot before each line, so the risk is lower, not gone.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `looks1_npcs.lua` | NPC looks matched pixel by pixel to TibiaWiki's sprites (game content chat ... | no run line | - | an NPC test |
| `looks2_npcs.lua` | every look we cannot verify is researched to the most accurate version; report ... | no run line | - | generated (942 names) by tools/npc-audit/npc-looks-test.php (header) |
| `looks3_npc_items.lua` | every look we cannot verify is researched to the most accurate version; report ... | no run line | - | generated by tools/npc-audit/npc-looks-test.php (header) |
| `looks4_map_looks.lua` | every look we cannot verify is researched to the most accurate version; report ... | no run line | - | an NPC test |
| `looks5_removed_npcs.lua` | NPC looks follow-up (2026-10-05; the owner asked to fix the open findings ... | no run line | - | an NPC test |
| `a3_npc_fixes.lua` | small NPC fixes. Peter (Yalahar gate) only opens his gate after "pass"/"gate" ... | -Bots 1 -Seconds 120 | 1 | uses n3_lib (line 34) |
| `n1_shop_fixes.lua` | Rock With A Soft Spot (the Gray Beach blessing rock carried the trader's name ... | no run line | 1 | an NPC test |
| `d2_vasko.lua` | Vasko in Ingol (npc/vasko.lua), The Cradle of Monsters mission 1 "Access to ... | -Bots 1 -Seconds 80 | 1 | uses n3_lib (line 34) |

<a id="client-runners"></a>
## 13. Lunaris Client runners: teach the scan (13)

*Status 2026-10-16 (R1): done before R1 (the scan reads the client runners); the four GOD-only client checks and p4_helper_data / p4_wheel_data run in systems-suite.ps1 (24b59265); p4_npc_screen_text is stale (finding (10)) and the two data checks show the client's data behind the server (finding (11)): known failures.*

These are run already, by runners the scan does not read: `deploy\ltc\feasibility\*-run.ps1`,
`deploy\maps\hall-of-phases\tour\run-tour.ps1`, and the "scene" requests in `deploy\ltc\feasibility\deep_test\*.lua`. The
scan reads only the `deploy\tests` runners and `gate.php` (gate.php lines 459-461). `gate.php` line 51 already lists the
client runners in the server tier. Proposal: let the scan read those runners and the deep-test scenes too; then these
leave the list with no new runner. The last four are checks of the client's own files that `run.ps1` runs with GOD
only (their headers); unsure whether the client chat wants them in a client runner's step 0 or in a server suite.

| Test file | What it checks | Run line | Bots named | Why this runner |
|---|---|---|---|---|
| `p4_forge_suite.lua` | Lunaris Client Exaltation Forge suite, server side (the forge chat ... | no run line | - | deploy\ltc\feasibility\forge-run.ps1 |
| `p4_helper_suite.lua` | Lunaris Client Helper 2 suite, server side (D43, D46, D47). Runs while the ... | no run line | 1,9 | deploy\ltc\feasibility\helper-run.ps1 |
| `p4_wheel_suite.lua` | Lunaris Client Wheel of Destiny suite, server side (D52, and the engine fixes ... | no run line | - | deploy\ltc\feasibility\wheel-run.ps1 |
| `p4_otc_helper.lua` | runs on the server while OTClient (deploy/ltc/feasibility, same timeline) ... | -Bots 1 | 1,9 | deploy\ltc\feasibility\run.ps1; kills its own test character (line 164) |
| `rw_wall_scene.lua` | The server half of the Lunaris Client's Reward Wall test (the reward wall ... | -Server 2 -Seconds 450 | - | deploy\ltc\feasibility\rewardwall-run.ps1 (server 2) |
| `ltc_deep_party.lua` | The Lunaris Client's deep check, the server's part (client chat, 2026-10-05 ... | no run line | 7 | scene in deep_test\deep_game.lua line 107 (deep-run.ps1) |
| `ltc_minimap_moves.lua` | The Lunaris Client's minimap check, the server's part (client chat 2 ... | no run line | - | scene in deep_test\deep_minimap.lua line 173 (deep-run.ps1) |
| `al0_tour.lua` | the Hall of Phases walked in the Lunaris Client (the GM walk of C2's check ... | no run line | 8 | run-tour.ps1; the Hall of Phases (kept by D102) |
| `al0_tour_web.lua` | al0_tour.lua with the website's views only (the design's screenshot list ... | no run line | - | run-tour.ps1 -Test al0_tour_web (header); the Hall of Phases |
| `p4_client_calendar.lua` | the login screen's Event Schedule shows the right events on the right days ... | no run line | - | run.ps1, GOD only (header): the login screen's Event Schedule |
| `p4_npc_screen_text.lua` | what an NPC says shows on the game screen without the braces of its keywords ... | no run line | 1 | run.ps1, GOD only (header) |
| `p4_wheel_codec.lua` | the Wheel of Destiny's build codes (wheel chat, D52). Runs the client's own ... | no run line | - | run.ps1, GOD only (header): the client's wheel_codec.lua |
| `p4_helper_syntax.lua` | every Lua file of the module, the suite's client timeline and the window's ... | no run line | - | run.ps1, GOD only (header): the Helper module compiles |

<a id="tools-data"></a>
## 14. Not tests: tools and generated data (10)

*Status 2026-10-16 (R1): done (e3f1ba2e): a "Tool:" line in the first six lines is a kind the scan skips; ten files of this list say so (bots_logout was reached already), and the two generators write it.*

These check nothing, or only feed another file. A runner should not call them. Proposal: a "tool" kind in the scan
(for example a header that starts with "Tool:", or a folder `deploy\tests\tools\`), so they leave the list without a
runner.

| File | What it is | Used by / why here |
|---|---|---|
| `bots_home.lua` | Puts every online "Bot Tester N" back in its town's temple and removes the ... | a rescue tool: bots back to the temple (header) |
| `bots_logout.lua` | Logs out every test character left in the game without a client ("Bot Tester ... | a rescue tool; also called by helper-run.ps1 |
| `p0e_bot_rescue.lua` | brings Bot Tester 1 back to its town's temple at once (if a test left it ... | a rescue tool: "P0-E helper" (header) |
| `p1_welcome_preview.lua` | Shows the first-login welcome window (tibiaot_welcome.lua) to every online ... | shows the welcome window to online players: a preview for the owner |
| `j04_resting_scan.lua` | Engine chat J (2026-10-05), the Resting Areas (owner D45, D83). From every ... | "a tool, not a check" (its header) |
| `j04_resting_make.php` | builds the list of resting-area squares. 1. tools\php\php.exe ... | builds the resting-area list (header) |
| `j04_resting_seeds.lua` | Generated by deploy/tests/j04_resting_make.php seeds (engine chat J ... | generated by j04_resting_make.php; read by j04_resting_scan.lua (line 11) |
| `bb0_load_lines.lua` | Loads Bigfoot's Burden's lines and constants into a running server (P0-H1 ... | loads Bigfoot's Burden's lines without a restart (header) |
| `dj_n3_efreet.lua` | generated data: the efreet djinns' plain topics | generated by deploy/n3/p0c1_build.php; no file loads it (dj_efreet_lines.lua line 3 names it in a comment only); unsure |
| `dj_n3_marid.lua` | generated data: the marid djinns' plain topics | as dj_n3_efreet (dj_marid_lines.lua line 3); unsure |

<a id="fix-first"></a>
## 15. Fix before any runner calls them (23)

*Status 2026-10-16 (R1): done but p2_vip/p2_vip.lua (the second quality backlog chat's part C2): dad5a7b7 (two busy ports), 9f297572 (/test guards global names), 25b7ae49 (q1027, q3022), c8713273 (the depot fill), c5d0f652 and 13e7cac8 (the daily boosts, the events, the queue, the config reload and the blessings on server 2, each run there).*

Each row says only what the file shows, with its line. The fix is a proposal; the owning chat (or R1, for code no active
chat holds) makes it, with a test that fails first (CLAUDE.md section 4).

| Test file | What it checks | What the file shows (file:line) | Fix needed | Then |
|---|---|---|---|---|
| `p0e2_depot_limits.lua` | i05: the 15,000-item depot limit, counted live | Hung server 2 on 5 Oct (QUALITY-REVIEW-CHAT-PROMPT.md:572). The header now says every loop is bounded (lines 8-9), but `fill()` recounts all 20 boxes on each of up to 3000 steps (lines 47-48) | Keep a running count instead of recounting the depot at each step; then run it once alone on server 2, timed, before a runner takes it | engine-suite |
| `q1027_captured_dwarf.lua` | an escorted Captured Dwarf is removed after 5 minutes (the removal got an ... | Replaces `addEvent` and `math.random` (lines 23-28) around `action.onUse` (line 29) with no `pcall`: an error leaves them replaced. The guard does not watch `addEvent`; it puts `math.random` back after 10 minutes | Wrap line 29 in `pcall`, restore both on every path | quest-regression (q1) |
| `q3022_masters_voice.lua` | after a run is reverted, the slime-gobbler waves can summon the Mad Mage again ... | Replaces `Tile`, `Game.createMonster`, `Creature` and `addEvent` (lines 6-29); lines 34-47 run outside the `pcall` (line 30), and the put-back is line 51: an error leaves `Creature`, `Tile` and `addEvent` replaced | Put lines 31-47 inside the `pcall` (or restore in a finally step) | quest-regression (q3) |
| `p3_daily_boosts.ps1` | Runs p3_daily_boosts_rules.php (the rules and the start-up step in LuaJIT, no ... | "three restarts of server 1" (header line 6); restarts at lines 17-20 | A -Server option (server 2), and only in a -WithRestarts lane | systems-suite -WithRestarts |
| `p3_daily_boosts.lua` | the daily boosted creature and boss are picked like real Tibia ... | Writes kv_store and player_bosstiary rows (lines 90-92, 128); run by p3_daily_boosts.ps1 | Goes with its wrapper | systems-suite -WithRestarts |
| `p3_daily_boosts_after.lua` | Canary loaded the pair we wrote (it keeps a row dated today), whether the ... | Run after the wrapper's restarts (header) | Goes with its wrapper | systems-suite -WithRestarts |
| `p3_daily_boosts_missed.lua` | makes the database look like a start that missed the server save (both boost ... | `UPDATE boosted_creature SET date = ...` and `UPDATE boosted_boss ...` with no WHERE (lines 10-11): the server's real boosted pair | Run only on server 2, with its wrapper p3_daily_boosts.ps1 | systems-suite -WithRestarts |
| `p3_prey_price.lua` | rerolling the prey creature list costs 150 gold per level, as in real Tibia ... | Run by p3_daily_boosts.ps1 with -Restart (line 17) | Goes with its wrapper | systems-suite -WithRestarts |
| `p3_events_active.ps1` | Starts Canary with a test event calendar whose events cover today (every event ... | Writes a test calendar into `server\data\json\eventscheduler\events.json` (lines 7, 31) and restarts server 1 twice (lines 32, 39); the login server reads that file too (p3_event_calendar.ps1 header) | A -Server option; announce; unsure whether server 2 shares that folder | systems-suite -WithRestarts |
| `p3_events_active.lua` | the engine applies every event key LunarisOT's calendar uses. Run by ... | Run by p3_events_active.ps1 | Goes with its wrapper | systems-suite -WithRestarts |
| `p2_vip_engine_queue.ps1` | LunarisOT VIP goes first in the login queue. maxPlayers is set to 1 in ... | Edits `server\config.lua` (maxPlayers = 1, line 57) and restarts server 1 twice (lines 68, 115) | A -Server option (server 2), -WithRestarts only | engine-suite -WithRestarts |
| `p2_vip_engine_queue_on.lua` | the setting is in, and who is online besides the god | Run by p2_vip_engine_queue.ps1 after its restart | Goes with its wrapper | engine-suite -WithRestarts |
| `p2_vip_engine_queue_off.lua` | p2_vip_engine_queue.ps1, after its second restart with config.lua put back: no ... | Run by p2_vip_engine_queue.ps1 after its second restart | Goes with its wrapper | engine-suite -WithRestarts |
| `p6_config_reload.ps1` | Canary's config reload on the running server (VIP engine findings chat ... | Edits `server\config.lua` of the running server 1 (line 20) and reloads it; "nobody runs apply-config.ps1 meanwhile" (header line 9) | A -Server option (server 2) | engine-suite |
| `p6_config_reload.lua` | Canary's config reload ('/reload config', Lua Game.reload(RELOAD_TYPE_CONFIG) ... | Run by p6_config_reload.ps1 | Goes with its wrapper | engine-suite |
| `p6_config_reload_bot.lua` | Bot Tester 1 logged in by its own client (session login: authType kept) and ... | Run by p6_config_reload.ps1 | Goes with its wrapper | engine-suite |
| `p1_blessings.ps1` | with the bots offline, sets Bot Tester 2/3/4 to level 49/50/51 without ... | Sets Bot Tester 2-4 to level 49-51 by SQL (lines 19-21), then level 8 for all three (line 27), not the levels they had; server 1 database (line 8) | Read the three rows first and write those back; a -Server option | systems-suite |
| `p1_blessings.lua` | free blessings up to level 50 (adventurersBlessingLevel = 51). At login the ... | Run by p1_blessings.ps1 | Goes with its wrapper | systems-suite |
| `p2_vip.ps1` | Runs deploy/tests/p2_vip.lua with Bot Tester 1 and 2 logged in, then takes the ... | Sets vip_until, vip_days_bought and coins to 0 for Bot Tester 1 and 2's accounts before and after (working tree lines 16, 20, 25), not the values they had. A -Server option is being added (uncommitted, quality backlog chat, 2026-10-15) | Save and put back the values read before (as p2_vip_perks.ps1 does) | systems-suite |
| `p2_vip.lua` | VIP (owner decisions D10, D12). Bot Tester 2 buys "30 Days of VIP" in the ... | Run by p2_vip.ps1; reloads player.lua with dofile (line 14). Header cites D10 and D12; D78 changed D12's skipped list, so some checks may be stale (unsure) | Check its expected perks and prices (line 6) against D78 | systems-suite |
| `p5_payments_schema.php` | payment tables migrated by the installer only; pages while behind | Starts its own web server on 8096 (lines 19, 242) without checking the port is free first (p5_discord_bridge.php does, lines 163-166) | Refuse a busy port first | website-suite -WithBots |
| `healthcheck-check.ps1` | Checks deploy/linux/healthcheck.sh (deploy/tests/healthcheck-check.sh runs it ... | Runs healthcheck-check.sh (header) | Goes with the .sh | install and ops line |
| `healthcheck-check.sh` | healthcheck.sh against fake endpoints (run by the .ps1) | Serves on 18081-18083 and 17171-17172 (lines 55-61) without checking the ports are free | Refuse a busy port first | install and ops line |

<a id="obsolete"></a>
## 16. Obsolete: retire or keep as a record (9)

*Status 2026-10-16 (R1): the owner decided (D114): kept as a record, out of every runner, listed in `known-orphans.txt` with that reason; al_staged is called by the Hall of Phases tour's runner. Sections 11 and 12's rows: the next quest chats and chat G or N2 add them (D114).*

Tests for content the owner paused or scratched. Nothing is deleted under D93 and D102 ("We don't have to delete things",
D93; "Nothing is deleted", D102). So the proposal for each is **keep the file as a record**, out of every runner, until
the owner revisits; "retire" (delete) only on the owner's word. A way to keep them out of the list: the "tool" kind
above, or a `paused` kind in the scan with the D number.

| File | What it is | Used by / why here |
|---|---|---|
| `pr_reload.lua` | loads data/libs/systems/phase_regalia.lua again into the running server after ... | D93: reloads phase_regalia.lua; "Helper (not a regression test)" (header). Keep as a record |
| `pr12_bow_shot.lua` | a real bow shot (C4 step 4; the tracker row "Findings (C4 Phase Regalia chat)" ... | D93: the Phase Regalia's bow shot. Keep as a record |
| `pr12_bow_shot.ps1` | The Phase Regalia's real bow shot (C4b, 2026-10-07 ... | D93: its wrapper (makes a throwaway character). Keep as a record |
| `pr12_tester.php` | The throwaway "Regalia Tester" of deploy/tests/pr12_bow_shot.ps1 (C4b ... | D93: the throwaway "Regalia Tester". Keep as a record |
| `pr9_trade.lua` | a piece through trade, the Market, the Supply Stash and the forge ... | D93: a Regalia piece through trade, Market, stash, forge. Keep as a record |
| `pr9_trade.ps1` | The Phase Regalia's trade, Market, Supply Stash and forge test (C4b ... | D93: its wrapper (restarts once, header). Keep as a record |
| `al_staged.lua` | The Almanac's staged pictures for the website (owner D80 ... | D102: the Almanac's staged pictures. Keep as a record |
| `p4_android_apk.ps1` | checks a built Lunaris Client APK without a phone: our signature, name ... | D66: checks an Android APK. Keep as a record |
| `p4_forge_phone.lua` | the Exaltation Forge on a phone, by touch (deploy/ltc/feasibility/phone.ps1). ... | D66: the forge on a phone (header). Keep as a record |

<a id="helpers"></a>
## 17. Helpers (7)

*Status 2026-10-16 (R1): j03_titles_lib with the j03 chain (engine-suite), lib_party_participants as a test (systems-suite), p4_helper_data and p4_wheel_data with wheel_lib (systems-suite); the two *_write files are tools (section 14).*

The files the scan tagged "helper". A helper leaves the list when a test that loads it joins a runner (or the scan follows
`dofile` from a test in a runner). Who loads each was found with a search of `deploy\tests` and `deploy\ltc\feasibility`.

| File | What it is | Used by / why here |
|---|---|---|
| `j03_titles_lib.lua` | shared steps of the Cyclopedia title tests j03_titles_a..e ... | j03_titles_a, b, c, d, e, f1, f2 (engine-suite) |
| `lib_party_participants.lua` | task and quest kill credit) gives credit to the party only with shared ... | nobody loads it: it is a test (returns function(t) with checks, needs 1 bot); propose systems-suite |
| `p4_helper_data.lua` | the lists the client's Helper works with, made from this server's own datapack ... | p4_helper_data_write.lua; also a check of its own ("run.ps1 p4_helper_data", header): client runners |
| `p4_helper_data_write.lua` | Writes the Lunaris Client Helper's lists from the server's datapack (see ... | a tool: writes the Helper's lists, then rebuild the client (header) |
| `p4_wheel_data.lua` | the wheel's data the client's window works with, made from this server's own ... | p4_wheel_datapack.lua, p4_wheel_data_write.lua; also a check of its own (header) |
| `p4_wheel_data_write.lua` | Writes the Lunaris Client's Wheel of Destiny data from our server's C++ source ... | a tool: writes the wheel data, then rebuild the client (header) |
| `wheel_lib.lua` | reading Canary's C++ source and running the wheel's own functions. The wheel's ... | p4_wheel_data.lua |

## Totals

- `tools/quality-gate/known-orphans.txt` has 315 lines: 4 comment lines and **311** file lines (counted 2026-10-15).
- The sections above hold **311** files, each exactly once (the generator of this draft stops on a file listed twice, a
  file not in the list, or a file in no section). The summary table's total is 311: it matches.
- Every one of the 311 files exists in `deploy\tests` (checked with `Test-Path`, 2026-10-15). None is missing.
- The quality gate chat prompt (Part C 2) spoke of 324 orphans; the list as taken on 2026-10-15 has 311.

## What R1 could do first

1. The 23 under "Fix first" stay out of every runner until fixed; send each owning chat its rows.
2. The cheap ones: tools-suite (3), the install and ops line (4), the scratch-database group (4), website-suite (2) and
   `-WithBots` (4). They need no game server.
3. Teach the scan the client runners (13) and a "tool"/"paused" kind (10 + 9 + the 2 helper tools): 34 lines leave the
   list with no new runner.
4. Send the quest chats their 108 and playtest chat A its 8, as proposals.
5. engine-suite (43) and systems-suite (57) last: the wrappers need `-Server 2` and the snapshots the right bots first.
