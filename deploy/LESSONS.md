# Lessons learned: what went wrong, why it got through, and what stops it now

The owner (2026-10-06): "We also need to take note of lessons learned and how to improve after issues are found
especially if we created them. We need a way to track them so we don't repeat the same issues." This is that register.
`CLAUDE.md` section 6 says when to add a lesson. `deploy/QUALITY-STANDARDS.md` holds the rules and tests that came from
the lessons.

What goes where:

- mistakes in how we built, tested, reviewed or shipped something go **here**;
- how Canary itself behaves goes in memory `canary-engine-pitfalls`;
- open work goes in the tracker `deploy/LAUNCH-PLAN.md`.

## How to use it

- **Before a task:** read the index below, and the lessons for your area.
- **After a problem:** add a lesson with the next free number. Use the template, and keep it short and concrete, with
  file:line and commits.
- **When a class comes back:** add a "Seen again" line with the date and the case. Then make the prevention stronger
  and say how.
- **How strong a prevention is**, strongest first:
  1. a check that blocks the mistake (a test in a runner, the quality gate, a luacheck rule);
  2. a rule in `CLAUDE.md` or `QUALITY-STANDARDS.md`;
  3. a memory note.

  Aim for the strongest one that's practical.
- **The review nights** (`deploy/QUALITY-REVIEW-CHAT-PROMPT.md`) check recent commits against these classes and
  update the statuses.

Template:

```text
### Lnn: <the mistake in a few words> (<date>, <area>)
- What happened:
- Why it got through: (no test of that kind / a missing rule / a wrong idea of how something behaves / a process gap)
- Fixed: <commits, tests> (or: open, tracker row and item)
- Prevention: <the rule (CLAUDE.md section), the check, the memory note>
- Sweep: <what was searched for the same pattern, and what was found>
- Seen again: <date: case; what was strengthened>
```

## Index

| # | Date | Area | Lesson | Prevention | Status |
|---|---|---|---|---|---|
| L01 | 2026-10-06 | Lua, database | Async writes landed out of order (Moon Hunts totals, the economy snapshot) | Rule (CLAUDE.md 3); reverse-order stand-in test; memory | Closed (Moon Hunts 5c1ab393; the economy snapshot 1938ca22 and `players_online` 9b7917de, each with a reverse-order test in `systems-suite.ps1`) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body's "Fixed: open" lines (the economy) are older than its fixes; the reverse-order tests `qb_economy_order.php`, `qb_players_online.php` need no server and ran only in `systems-suite.ps1` until the gate took them (D118).* |
| L02 | 2026-10-05 | Website | A page wrote a whole row back: old bank gold returned | Write only changed columns; row fingerprint; race test | Closed; seen again 2026-10-07 (our own privacy form wrote all its switches: 175d80e1) |
| L03 | 2026-10-05 | Website | Read, check, then write in separate steps: five races | Rule; conditional UPDATE or `GET_LOCK`; race tests | Closed; seen again 2026-10-07 (the login server's limiter, L34); 2026-10-21 (cloud T4-01: a GM's review saved for a flag level the page never showed, d6029d47) |
| L04 | 2026-10-05 | Engine, money | Coins written as an absolute value read earlier | Relative SQL rule; h01 | Closed |
| L05 | 2026-10-05 | Lua, money | Rent paid in SQL, "paid until" in the hourly-saved store | Money and flags together (rule) | Closed (house rent 04cdba1e; the crash test `qb_rent_crash.ps1` in `systems-suite.ps1`) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body's "House rent is open" line is older than 04cdba1e; `qb_rent_crash.ps1` runs in `systems-suite.ps1`, by hand.* |
| L06 | 2026-10-06 | Tests | Tests changed the shared server (globals, registrations, bots) | Hygiene rules; log check after tests; bot snapshot | Open (old tests); seen again 2026-10-07 (client chat 2: a test's bot used unannounced, a client setting left behind; C4b: an offline save changed Bot Tester 2, which no snapshot compared, and a client's "use" closed a bot's saved-open backpack; client chat 3: test problem reports left in the login server's folder, and session marks a forced stop left in test builds, now cleared by their runners, each with a check); seen again 2026-10-08 (quest lane 1: an older test leaked new counters; a test removed a bot's outfit entry it could not see; finding (109); quest lane 2: a test's teleport left Bot Tester 1 in a monster area, where it died; a reward gave it the other sex's outfit, which no check could see); seen again 2026-10-14 (quest lane 1: a test's second put-back took `Player.getLevel` off server 1 and every login failed for 19 minutes; now a check that blocks it: `/test`'s class guard); seen again 2026-10-14 (playtest chat C: a cleanup that missed GOD's slots, a scripted client's old request file, and throwaway characters' keys written back by the server's cache: finding (158)); 2026-10-15: the gate's orphans check, /test's result line, bot_snapshot's columns, run.ps1's lease (the quality gate chat) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the 2026-10-15 "check that blocks" (the gate's orphans) only warned (`'level' => 'warn'`) until D118 made a new orphan fail; the all-bot snapshot is in `engine-suite.ps1` and `systems-suite.ps1` only (`quest-regression.ps1` compares Bot Tester 1, `npc-regression.ps1` and `run.ps1` none); the index leaves out nine of the body's cases (15 in all).* |
| L07 | 2026-10-05 | Tests, tooling | `Select-Object -First` killed a test's cleanup: bot left Super Admin | Rule; cleanup in shutdown functions | Closed; seen again 2026-10-07 (a killed test is now put back at its next start) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): "a killed test is now put back at its next start" holds for `p5_game_logins.php` only (the one journal in `deploy/tests`); the body says "proposed" for the rest.* |
| L08 | 2026-10-03 | Git | Commits swept in other chats' staged work and rows | `git-stage-rows.php`; index check before staging | Closed, seen 3 times *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body's later case (C3's whole-file add, e8bd0e8c) is a fourth.* |
| L09 | 2026-10-01 | NPC lib | A shared-lib change broke every long NPC answer; only a wide test caught it | Shared hot paths run the area's regression | Closed; seen again 2026-10-15 (96774a4b changed `login.lua` without the login group: `first_login_order` failed unseen until e11f028f) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body also has 2026-10-07 (P0-C1's catalog change).* |
| L10 | 2026-10-05 | Diagnosis | A "bug" read from the code was wrong (config reload) | Prove a bug with a test before fixing it | Closed |
| L11 | 2026-10-02 | Tooling | Editing flattened mixed line endings: whole-file diff | Check `git diff --stat` | Closed |
| L12 | 2026-10-05 | Datapack | Datapack changes committed without their `server/` copies | Both copies in one commit; a gate check proposed | Closed; check proposed; a check since 2026-10-15 (the quality gate, 7c3e1f6b) |
| L13 | 2026-10-06 | Ops | Start-up overwrote three logs: the outage's database side lost | Logs are kept (rule) | Open (start-all.ps1); fixed 2026-10-15 (e2404c93; seen in other runners, recorded) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): still open in `deploy/tests/server2/setup-server2.ps1:126-127`, which overwrites `login-server.out.log` and `.err.log` at every start.* |
| L14 | 2026-10-06 | Lua, performance | One query per online account every minute (VIP sync) | Hot-path rule; query-count tests | Closed (75ef21a4; `qb_vip_sync.php` counts the queries in the steady state); seen again in that fix's own first version (L85) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body's "Fixed: open" line is older than 75ef21a4; `qb_vip_sync.php` needs no server and ran only in `systems-suite.ps1` until the gate took it (D118).* Seen again 2026-10-21 (cloud T4-07 on the website: the Houses list's owners and the Top 5 box, a query per row; fb7339ea). |
| L15 | 2026-09-30 | Tests, data | A test's made-up day pruned today's real rows | Prune from the real day (rule) | Closed |
| L16 | 2026-10-04 | Lua | `a and b() or c()` ran `c()` when `b()` returned false | Rule (a luacheck rule proposed 2026-10-06) | Closed; seen again 2026-10-06 (a test's setup; sweep: finding (55)); a check since 2026-10-15 (the gate's luacheck rule, 20ddb92b) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the gate's rule reads datapack Lua only (`gate.php` 286-296), not `deploy/tests` or the client, where its return was (`wotm_full.lua`); its pattern misses `cond and A or B or C`.* |
| L17 | 2026-10-06 | Logs | `[error]` lines on normal actions hide real errors | Rule: `[error]` only for real errors | Open; seen again 2026-10-08 (the login server: a client that left wrote errors, X-06, fixed in 19342bfb); 2026-10-15 (lamps warned at every use: 5750a18a, check `qb_decay_to_overlap.php`; the Store's name check and the bank's refund: findings of the quality backlog chat (1), (2)) |
| L18 | 2026-10-06 | Upstream code | Bugs in upstream files we override (guild war, reward chest, Store) | Read the whole function; fix in your path or record | Open; seen again 2026-10-14 (quest lane 2: a quest key's meaning changed without a search for its other readers; caught by the adversarial review before the commit); seen again 2026-10-15 (luacheck found two of ours: 061da10e, d87f98b8); a check since *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the check is luacheck's undefined names in changed overrides; GD3's (a key's other readers) and Manop's (a ReturnValue read as a boolean) classes are rules only; the body's 2026-10-06 case is not in the index.*; seen again 2026-10-16 (Sol T1-02: upstream `Teleport::checkInfinityLoop`, called by the `addThing` our m27 changed, never returns for a cycle that does not come back to its entrance; not reachable in our maps; the Phase 6 row "Findings (Sol T1, 2026-10-16)" (2)) |
| L19 | 2026-10-06 | Process | The same tool traps cost time in chat after chat | Memory notes; `git commit -F`; the traps listed in rules | Closed (keep adding); seen again 2026-10-07 (client chat 2: Sort-Object Name put c10 before c1; engine chat K: double quotes stripped from native arguments); seen again 2026-10-08 (quest lane 1: the runner reads 25 header lines; Set-Location persists; variable names ignore case; quest lane 2: a test header the runner could not read stopped its list, now a check; `Start-Process -Wait` waited for the Canary a restart started); seen again 2026-10-15 (engine chat M: the Grep tool rooted at `server` found nothing again, twice, and a sweep said "no Lua names" the fire portals' ids, m27's review caught it; and engine chat M told playtest chat A that run.ps1 starts a stopped server 2 on its own exe: it syncs server 1's, chat D caught it) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): "Closed" while the class came back on 2026-10-15; the hook it proposed exists since D118 (a Grep rooted at `server` is refused: `tools/improvement/grep-server-guard.php`); `run.ps1 -KeepExe` does not.* |
| L20 | 2026-10-06 | Quest research | TibiaWiki's "deprecated" (today's status) left a quest live at 15.11 out of the register | Check the removal update against 15.11; memory; correction in H1 | Closed (sweep: 2 others gone before 15.11, 1 with no date) |
| L21 | 2026-10-06 | Lua, game rules | A new bonus doubled one the datapack already gave (the streak's soul and stamina) | Search config, datapack and engine for the effect first; test the real start path; memory | Closed (cacb8341) |
| L22 | 2026-10-05 | Records | A records edit merged two tracker rows into one line | Read your own records diff; keep the next row's `\n| ` | Closed (repaired with the j-series records); a check since 2026-10-15 (the quality gate, 7c3e1f6b) |
| L23 | 2026-10-06 | Git tooling | A split commit put code inside another function (`git-stage-hunks.php` offsets) | The tool fixed; compare a split commit with the working file | Closed |
| L24 | 2026-10-06 | Tests, Canary | A walk test went through walls: `Creature:move(direction)` moves with FLAG_NOLIMIT | Ask `Tile:queryAdd` before each step; memory | Closed (sweep: 5 other tests, none wrong; finding (56)) |
| L25 | 2026-10-06 | Records | Two chats took the same lesson or finding number (three times in one night) | `tools/records-check.php`; rule in CLAUDE.md 2; the quality gate; `deploy/tests/tools_records_check.php` (2026-10-15) | Closed; seen again 2026-10-07 (engine chat K: a strike written "(N) ~~**" hides its number from the check) and 2026-10-15 (engine chat M: the same strike; the check now reads that form); the gate runs it since 2026-10-15 (7c3e1f6b) |
| L26 | 2026-10-05 | Lunaris Client | Nobody could type into our new login screen: the screens were `focusable: false` and every test signed in by script | Real-input tests (`keys-run.ps1`, `deep-run.ps1`); memory `otclient-ltc` | Closed (sweep: every `focusable: false` and every text field a player types in) |
| L27 | 2026-10-06 | Lunaris Client | Enter cancelled the login it started (key down vs press, held keys' repeats, OTClient's windows), and froze the client (c8) | Act on the press, ignore repeats; test with a real login that never answers; memory | Closed (sweep: every Enter and Escape handler; the Helper's Change Key fixed) |
| L28 | 2026-10-05 | Lunaris Client | A button called another module's local function: it never did anything | Click every control and check its effect (deep-run); call only a module's globals | Closed (sweep: every cross-module call) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): "call only a module's globals" is written in no rule or memory, and no kept check holds it.* |
| L29 | 2026-10-06 | Lunaris Client | A new layout was checked only at the sizes it was built at: text cut at 1020 x 644 | Every changed screen checked at 1020 x 644 by test | Closed (sweep: login, character list, What's New); seen again 2026-10-07 (client chat 2: the minimap's static map checked at two zooms; a news-card check cut by the window's width) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): `deep-run.ps1` runs at 1280 x 800 unless given 1020 x 644 (its line 39); only the Helper, Forge, Wheel and Reward Wall suites build the size in; no rule outside this lesson says it.* |
| L30 | 2026-10-06 | Lunaris Client | A guard listed the characters known to break the settings file, not the ones it keeps | Check text that becomes file structure against what the format allows | Closed (sweep: every `g_settings` write) |
| L31 | 2026-10-07 | Tests, tooling | Tests passed for the wrong reason: a failure test failed before the code it named, others through another check | Break each check on purpose and see its test fail (a mutation check kept with the tool); make the failure happen part-way; check the message | Closed (sweep: our other Go tests); seen again 2026-10-07 (client chat 2: a colour check whose item the old rule drew too); seen again 2026-10-08 (quest lane 1: a fail-first stopped at its first guard); seen again 2026-10-08 (the Astra 04 round-3 chat: a poll let a copy check run before the old build's second forget) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the three `mutation-check.php` (boss-sprites, the gate, the release) run in no runner, after a change by hand; the method proposed for QUALITY-STANDARDS was never added; the body's fourth case (2026-10-14, engine chat M) is not in the index.* |
| L32 | 2026-10-07 | Tests, Canary | A test fed the code values the engine never sends (damage taken positive): a tank could never roll | Produce engine data through the engine at least once (a real hit, heal, kill), or cite its shape in the engine source; memory | Closed (441f9327; sweep: six handlers, tracker row "Findings (C4 Phase Regalia chat)" (12)); seen again 2026-10-07 (nine more handlers; quest-audit check `pitfall-damage-sign`) |
| L33 | 2026-10-07 | Login server, security | Remember Me's steps were tested one at a time: two uses escaped the copy check, a revocation mid-login left a session, a failure mid-login left a replaced token | Test a token's whole life as chains on the real database; a second connection holds a step while a revocation lands | Closed (sweep: reset codes, recovery keys, Log Out Everywhere, the client's forget); seen again 2026-10-07 (Astra 04 round 2: a forget erased the evidence, A-08; a session failed after the commit, A-11); seen again 2026-10-08 (Astra 04 round 3: the cap's eviction took a mark before the forget, B-10; a time read before the lock, A-12 and L65) |
| L34 | 2026-10-07 | Login server, database | The failed-login limits counted the e-mail as typed while MariaDB matched accents to the same account | A limit's key is the identity the database matches; refuse what the database would fold; a limit that counts after the work reserves room first | Closed (one Low left in the tracker: the e-mail and the account name are two keys) |
| L35 | 2026-10-07 | Database | Revocations deleted by account from Canary's `account_sessions`, which has no index on that column: each one locked the whole table | EXPLAIN in the test for every WHERE we add on a table we didn't make; a missing index made online by the code that needs it | Open (sweep: the hourly prune, Low, tracker) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the EXPLAIN rule and gate check were proposed, never built: no rule file has "every WHERE on a table we didn't make", and no EXPLAIN check exists under `tools/`.* |
| L36 | 2026-10-07 | Login server, clients | A request filter was built from reading the Lunaris Client's code, not its traffic: its HTTP library adds an Origin, so every client request was refused for 9 minutes | Test a filter against each client's recorded requests; a real Lunaris Client login after every login-server install; keep the exe before for a rollback | Closed (sweep: the login server's other header checks) |
| L37 | 2026-10-07 | Boss art, tools | A boss sprite passed our per-frame checks and looked right at 2x, yet stood across two squares, shrank when it turned and changed its lean per direction | `art check` outfit checks (base, mass, walk steps) with tests and mutations; `deploy/BOSS-SPRITES.md` rules; an independent art review before the owner sees a sprite | Closed (nothing shipped) |
| L38 | 2026-10-07 | Lunaris Client | OTClient's minimap module emptied the minimap after the login's squares arrived: black around the character | deep-run `-Part minimap` (the minimap's pictures sampled, a probe on the wipe) in the client suites; memory `otclient-ltc` | Closed *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): no "client suites" runner exists: `deep-run.ps1 -Part minimap` runs alone, by hand.* |
| L39 | 2026-10-07 | NPC lib, quests | A djinn's refusal still opened the talk: the NPC lib's greet ignores the callback's answer | Override that handler's greet; test lines sent at once after a refusal; memory | Closed (sweep: 19 upstream NPCs, finding (75)) |
| L40 | 2026-10-07 | N3 dialogue, quests | An N3 topic's question stayed open and answered the quest's "yes" | Reset the keyword handler in the message callback; test topic then quest; memory | Closed (sweep: 2 of 6 N3 NPCs, both fixed; 30 upstream NPCs, finding (76)) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body's 2026-10-07 case (P0-C2, Grizzly Adams) is a return; the library now closes a keyword's open question (`pa5_npc_traps.php`, in the gate), an NPC's own topic still has no check.* |
| L41 | 2026-10-07 | NPC Lua | A plain `addKeyword` matched inside a name again ("rat" in "rata'mari") | Whole-word matcher on every new keyword; a gate check proposed | Closed (sweep: every keyword this batch added); a check since 2026-10-15 (the gate's luacheck rule, 20ddb92b) |
| L42 | 2026-10-07 | Boss art, tools | Our clean-up made a boss sprite look pixelated: a lean that shifted finished pixel rows, then an outline added around every bump | `art check` measures how cleanly each direction is drawn against 51 of CipSoft's bosses; `art lean` shears at 8x through an edge-aware scaler; `deploy/BOSS-SPRITES.md` section 8 | Closed for the class (her frames: S1d's art commit 4bab5132, approved as they are, D-S1.16) |
| L43 | 2026-10-07 | Lunaris Client | Two windows each kept their own copy of Remember Me's device: one's old token looked copied, and the login server ended the device and the account's game sessions | The device in a file of its own, read fresh under a lock, one sign-in at a time; a token without an answer never sent again; the two-process test `twowin-run.ps1`; memory `otclient-ltc` | Closed (sweep: settings the last window writes, recorded; the minimap accepted); seen again 2026-10-08 (Astra 04 round 3: an unticked window used the other's token, A-13; a device file that could not be written, A-14) |
| L44 | 2026-10-07 | Lunaris Client, security | An address check read a URL by how it starts: "http://127.0.0.1:80@other.host/" passed as this computer, and the client's HTTP library sends it to other.host | Check an address the way the library that uses it parses it, with a standalone test of the forms where parsers differ; a build checks the text as written | Closed (sweep: the update feed's local check, Low, fixed by client chat 3 in f3a6bcbf) |
| L45 | 2026-10-07 | Quests, money | A buy-back took the item and paid nothing: `player:addMoney` adds only the coins that fit | Pay helpers credit the rest to the bank; a no-capacity test; QUALITY-STANDARDS line; memory | Open (sweep: finding (77)) |
| L46 | 2026-10-07 | Tooling | A file that read a table while it loaded hung the quest audit: the harness's stand-in database never ran out of rows | The stand-in database returns no rows; `tools_quest_audit_harness` in `tools-suite.ps1` | Closed |
| L47 | 2026-10-07 | N3 dialogue | An N3 topic word inside the NPC's own quest phrase would answer that phrase first ("voodoo" in "dworc voodoo doll") | The P0-D builder skips such words; memory | Closed |
| L48 | 2026-10-07 | Quests, tests | A test passed `nil` as a Use's target where Canary passes a table: our horn fix broke the bear hug and the mammoth, and the test still passed | Tests pass the engine's table; the type check before a target's method (QUALITY-STANDARDS 2.2); memory | Open (sweep: finding (87)) |
| L49 | 2026-10-07 | Items, tools | Item entries copied from their references copied the references' bug and lost a key written in another case: three two-handed pieces read as one-handed | The test reads what the engine made of each entry (slot bits, bond), not the text; the generator reads keys as Canary does; sweep: 40 stock weapons recorded | Closed (sweep: tracker C4 finding (16)) |
| L50 | 2026-10-07 | Lunaris Client, tests | A layout check measured whatever the mouse had left in a box (the forge's cut description text passed for days); then a new check, and a check of Canary's log, measured nothing and reported it clean | Every text set by the test through the window's own code; a check fails when a part measured nothing; words measured in their own widget; log checks read from a mark; QUALITY-STANDARDS 3.9; memory | Closed (sweep: three tracker findings); seen again 2026-10-07 (Astra 04 round 2, X-05: a login-server log check that matched nothing it writes); seen again 2026-10-08 (the release build chat: a Go walk saw no file through a junction and reported clean; the walks refuse an empty result now) |
| L51 | 2026-10-07 | Engine, key-value store | Two of our engine fixes were unsafe in their first version: one took written removals out of memory (each read became a query, on hot paths too), one undid any failed statement as a "refused key" (a player's items could commit without its keys) | Before taking something out of memory, find who reads it; an error handler names the errors it handles; a test of an error path also feeds an error of another kind and counts its readers' queries | Closed (sweep: the statements and `catch` blocks our 84 diffs add; only k04 took entries out of a cache hot paths read); seen again 2026-10-16 (Sol T3: each of Sol's three fixes and the steward's first versions needed changes; L88) |
| L52 | 2026-10-07 | Linux build, VPS | The list of downloads our VPS build may make was generated from one kind of download call; the first real build stopped twice (vcpkg's own patchelf, a licence file) | A list of allowed downloads is proven by one real run with everything else blocked; its generator stops on a download it can't classify | Closed (sweep: every cmake file of the 22 ports and 3 helper ports) |
| L53 | 2026-10-07 | Boss art, process | A quality pass on an approved boss sprite redrew her face from an art review's notes; the owner sent it back to the original | A quality pass keeps the approved shapes; a shape change goes to the owner first, beside the original (`deploy/BOSS-SPRITES.md` section 8); art reviewers are told which shapes are approved; memory | Closed (4bab5132; sweep: no other case) |
| L54 | 2026-10-07 | Lua, quests | A boss room's ten-minute timer cleared whoever was in the room, a later visit's boss too; eleven boxes missed squares | A delayed event carries a token and checks it; a test runs it after a second use | Closed (sweep: 15 uses of the shared room helpers, finding (91)); seen again 2026-10-08 (quest lane 1: the Walls' timers, lesson L59; quest lane 2: four OTServBR boss portals, `boss_portal_rooms`) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): Closed while its sweep, finding (91), is still open.* |
| L55 | 2026-10-07 | Tests, website | Website suites went stale unseen: two failed for two days after a refactor, one kept passing a claim D78 had made false | `deploy/tests/website-suite.ps1` runs the read-only website suites; a claim is checked against the code that makes it true now | Closed (sweep: the 10 read-only suites; the bot suites not run); seen again 2026-10-08 (`p5_game_logins.php` in no runner, now in `website-suite.ps1 -WithBots`); the gate lists it in its server tier (2026-10-15) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body's 2026-10-16 case (R1, five stale tests) is a second return.* |
| L56 | 2026-10-07 | Lua, game rules | A fallback we documented as rare ran at most starts: Canary's own boosted creature (the Horse) | A start-up step writes our pick first; a test starts the server after a simulated missed save; count a documented fallback in the logs | Closed (sweep: no other start-up fallback in our datapack) |
| L57 | 2026-10-08 | Release, packages | The release build guarded its own command; a runbook, the by-hand tools, files left from an earlier build and a list read from the working folder could still put held content in front of players | A guard in every tool that publishes (a stable build, its signing, a Setup: the release check's stamp); runbooks name the checked output; a build moves earlier files aside and reads its inputs from the commit; the review asks "by any path" | Closed (sweep: every upload, sign and pack step in `deploy/*.md`); seen again 2026-10-08 (a marketing fact read from this PC's Hall of Fame counted the held Antirra: the fact checks the release now) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the "by any path" review question is only in this lesson, not in `deploy/BOSS-SPRITES.md` section 9.* |
| L58 | 2026-10-08 | Release, tests | A new first step in `build-bundle.ps1` moved the owner's `deploy\out` files when another chat's test ran the real script there | A test builds only into a scratch `-Out`; read-only checks before any move or write; after changing a shared script, run every test that calls it first | Closed (sweep: every test that calls a build script) |
| L59 | 2026-10-08 | Lua, timing | A rest measured with os.time() ended up to a second before its own timer: a chamber in that second started a second raid | The state the timer clears is the wait (never os.time() against the same end); timers carry a token; a test stubs os.time to the end; QUALITY-STANDARDS 2.2; memory | Closed (f99c0fc4, before the commit; sweep: no other case) |
| L60 | 2026-10-08 | Canary, items | Items a script makes start no decay: our horns and excretions never expired, and the map's 89 excretions came back at every start | `item:decay()` where a script makes a decaying item; its test checks the time left drops; QUALITY-STANDARDS 2.2; memory | Closed for the sweep's 15 calls (28d5f89c, 0172bbb7, 02c850e2; the cup of molten gold left to chat N2; the captured merchant needs none); seen again 2026-10-16: a type with no `decayTo` never decays, L86 |
| L61 | 2026-10-08 | Lua, engine API | Four Canary Lua functions in one design did not do what their names say | Read a function's binding (`src/lua/functions`: what it pushes, its metatable, nil cases) before a design relies on it; tests compare whole texts; memory `canary-engine-pitfalls` | Closed (seen again 2026-10-08: onDeath's mostDamageKiller, findings (114), (115)) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the body has two returns (mostDamageKiller; rs9_dream's `getContainer`), the index one.* |
| L62 | 2026-10-08 | Tests | A shared test helper's safety timer was shorter than a test that used it: km2's statue check lost its message 120 s in; seen again 2026-10-14: GOD-client put-back timers fired after GOD's client had left | A helper's fallback is computed from the test or outlasts any test, and a test's own fallback fires within its run's `-Seconds`; `tools_test_fallbacks.php` in `tools-suite.ps1` | Closed |
| L63 | 2026-10-08 | Canary, datapack | An Action registered by square on a square players can stand on: the items a player carries there find no Action (potions, runes, food do nothing) | Register by the item's unique or action id; the quest audit's `pitfall-position-action`; memory `canary-engine-pitfalls` | Closed for ours; 5 others recorded (Quests finding (113)) |
| L64 | 2026-10-08 | NPC lib, tests | An NPC farewell set as a table of lines is never said (the talk's end cancels it), and the tests passed: they record what the script hands to `NpcHandler:say`, not what the player gets | A farewell or walk-away line is one line of text; the quest audit's `pitfall-npc-table-end`; `tools_npc_end_lines.php` in `tools-suite.ps1`; memory `canary-engine-pitfalls` | Closed |
| L65 | 2026-10-08 | Login server, races | A request read the time before it waited for the row it judged: a forget that committed during the wait was judged by the earlier time | A time compared with a locked row is read after the lock, on every try: the clock passed as a function, a test whose clock moves at the lookup, a live test that ends the row during the wait | Closed (sweep: the login server's and the website's time comparisons) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the clock rule was proposed for QUALITY-STANDARDS and is not there; `lockedClock` runs only with the gate's `-Go`.* |
| L66 | 2026-10-08 | Tests, client data | A use handler waited for a target the client can never send: the sacramental wine has no "use with", so the Aspiring Oracle's sacrifices could never count in the game, while its test passed a statue as the target | Tests call handlers as the engine does (`KM.onUse`: a plain use gets the engine's stand-in table, "use with" only for items with the multiuse flag); a quest item a player uses gets one real-client use in a test; the quest audit's `pitfall-use-target` | Closed for ours; The Curse Spreads' symbol open (finding (117)); seen again 2026-10-08 (quest lane 2: a test's positions for a carried item, `KM.enginePos`) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): finding (117), The Curse Spreads' symbol, was fixed in 1591af4c (2026-10-15).* |
| L67 | 2026-10-08 | Lua, items | An exchange took the old items first and gave them back when the new one did not fit; the give-back failed for the same reason (a full main backpack, a character over capacity), so parts were lost | An exchange gives the new item first and takes the old ones after; a failure test uses the engine's real refusal, not a stub for one item | Closed (sweep: no other take-then-give-back in data-otservbr-global; the engine's way: finding (120)); seen again 2026-10-14 (the engine's own equip exchange: L73; Canary's `/i`) |
| L68 | 2026-10-14 | Engine, Lunaris Client | A stream viewer got the streamer's packets as they were: a creature only the streamer's client had met crashed the viewer's client; only bots that never read creatures had watched in tests | Test a feature that sends one client's view to another with the real receiving client and a state only the sender's client has; `livestream-run.ps1` in the engine suite; QUALITY-STANDARDS 2.6; memory | Closed (sweep: no other forwarding of one connection's packets; the client's other 24 creature lookups guarded) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): `livestream-run.ps1` runs in `engine-suite.ps1`, by hand: no gate check.* |
| L69 | 2026-10-14 | Tests | A test helper's square search took a house's square: the engine refuses a forced teleport there to a player who is not invited, with no log line above debug, and the bot stayed where it was | A square picked for a player skips `tile:getHouse()`; a test checks `teleportTo`'s answer; `km_lib_squares.php` in `tools-suite.ps1`; memory | Open (sweep: 11 searches in other chats' helpers; `rsu_lib` fixed in 2d37ca16, ten listed for their owners) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): `cs_lib` got its house check in 1591af4c; nine helpers are left (`dj_lib`, `es_lib`, `gm_lib`, `af_lib`, `n3_lib`, `rm_lib`, `qw_lib`, `vdt_lib`), in no tracker row until the weekly review gives them one.* |
| L70 | 2026-10-08 | Canary, login | A login event called its quest library directly: a Lua error there (a library that failed to load, a nil) would refuse every login on the server; caught by part C's review before the commit | A login event looks its library up when it runs and calls it under `pcall` with a nil guard; a test per login event without its library; QUALITY-STANDARDS 2.2 "Login events" | Quest folders closed (aee6d383; the quest audit's `pitfall-login-unguarded` blocks a new case; V2's in its baseline); outside them closed (779a8de1, the second quality backlog chat, 2026-10-15: fifteen login and logout events; the check covers every script folder and the logout events) |
| L71 | 2026-10-14 | Engine, tests | A fix was judged by three clean runs of a symptom that came once in five: the livestream viewers' "invalid ping" had a second cause, upstream's viewer branch reading the ping bytes the wrong way round | A symptom that depends on a timer's phase is proven by a test that drives the mechanism (the exact bytes in, the exact answers out); read both ends of a protocol before naming a cause; QUALITY-STANDARDS 3.1; memory | Closed (645aa8d2; sweep: the three places in `protocolgame.cpp` that read the ping bytes; two tool traps found: a tracker finding, a memory note) |
| L72 | 2026-10-14 | NPC Lua | An NPC callback's parameter named `type` hid Lua's `type()`: every token and renown trade of Gnomally failed with a Lua error | A check that blocks: `tools_lua_shadowed_type.php` in `tools-suite.ps1` (a function with a `type` parameter that calls `type(`); the trade's own test (`bb2_tasks`) | Closed (sweep: 8,024 Lua files of both datapacks and the overrides, no other case) |
| L73 | 2026-10-14 | Engine, items, tests | An upstream move took the worn item off for an equip it then refused, and never put it back: gear above the character's level, dragged onto a worn slot, left the worn item on the floor; no test had moved gear a character may not wear, and the staff's tests ran as GOD, who wears anything | A move or exchange that takes something out first puts it back when a later step fails, in the engine too (L67's rule); a test of a refusal uses a normal character; the item-move cases run with every engine build (`eq_moves`, `engine-suite.ps1`) | Closed (6ac04447; sweep: the engine's other two-step moves, findings (146), (147), (149)) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the item-move cases run in `engine-suite.ps1`, by hand: `build-canary.ps1` runs no suite.* |
| L74 | 2026-10-14 | Datapack Lua | Four files defined a global `spellCallback` and each file's combat callback called it by name: the definition loaded last decided the damage of Dangerous Depths' rockfall and three Soul War spells | A check that blocks: `tools_lua_global_helpers.php` in `tools-suite.ps1` (one global helper defined differently in two files and called by name); a script's helper is `local` (L18) | Closed (sweep: 5,440 Lua files, the four `spellCallback` and Rottin Wood's `removeItems`) |
| L75 | 2026-10-14 | Engine, items | A fix of where an item goes changed one of two places that ask it: m04's first version gave a container's index 0 as the place, a move asks that index again and goes into the bag lying there, so a trade's test (its add) and its real move disagreed and an item could be lost | Before changing what an engine query answers, find every caller that asks it twice (a test, then the act: trades, NPC purchases, `internalAddItem`'s test) and run both in the test (em04 D7, D8) | Open |
| L76 | 2026-10-14 | Lunaris Client, tests | The Reward Wall's suite checked our own words, never CipSoft's window (the owner: "still doesn't look like real tibia"; 81,145 pixels off); an expected text built as the code builds it agreed with its doubled article; no Helper scene moved a target off the screen | A window modelled on CipSoft's is measured against CipSoft's picture and its numbers go into the test (`checkLayout`, `deploy/ltc/lookcheck/`); expected texts from the reference or the data as sent; scenes cover the moves that change the state; QUALITY-STANDARDS 3.9 | Open (sweep: finding (4) of "Findings (B: Helper and Reward Wall)") |
| L77 | 2026-10-15 | Engine, saves | The six Exiva flags were saved as booleans and read with `getNumber() != 0`, which is 0 for a boolean: every "allowed" read back as "not allowed", so after one relog nobody could find a player with Exiva on our Optional PvP world | A key-value value is read with the type it was written as (`get<T>()`, or a helper that takes both), and every new value gets a test that writes it, loads the player again and reads it back; memory `canary-engine-pitfalls` | Closed (f8e16d6c; sweep: the engine's readers; the datapack's Lua readers not swept) |
| L78 | 2026-10-15 | Engine, payments | A finding said "nothing is free today" because each payment has a funds check just before its charge; the check and the charge read the price from two lookups (an item's last shop entry, its first), so at nine NPCs a normal client got items for nothing | A check and its act read the same value from the same lookup (one function gives both), and a payment takes the money before it gives the goods, or takes them back; a review checks what the check reads, not that one exists; QUALITY-STANDARDS (Critical class) | Closed (e95e7ee4; sweep: in the lesson) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): QUALITY-STANDARDS has no check-and-charge row (the body says "to add"), and no memory note names it.* |
| L79 | 2026-10-15 | Engine, tests | Engine m04 changed where a new item goes in a full backpack; a quest test written against the old engine (km8's "does not fit") failed for a day unseen, and the 06:00 daily save then cut the run that would have shown it | An engine change to where items go runs the quest groups that fill a backpack (`quest-regression.ps1 -Only km`); long runs avoid 06:00 on both servers (`globalServerSaveShutdown` stops them; nothing starts server 1 again) | Closed (bd4e8746) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): the 06:00 note is in memory `canary-engine-pitfalls`, not `quest-bot-testing`; "-Only km before the commit" is in no runner, rule or prompt (`scripts\quality-gate.ps1 -Suggest` names it for engine diffs since D118).* |
| L80 | 2026-10-15 | NPC Lua, quests, tests | The owner's playtest of The Curse Spreads, a quest all of whose bot tests passed: an NPC's long answer came all at once, no word was highlighted, "Your questlog has been updated." came before the NPC's line, no real client could cleanse the totems, a plant was missing; the tests compared the server with our own lines and design, never with what a player sees or with real Tibia, and the NPC library's refusals and open questions let gold go | The quest audit's five checks (`pitfall-npc-no-highlight`, `pitfall-handin-kept`, `pitfall-kv-progress-no-log`, `pitfall-npc-no-talk-check`, `pitfall-alias-before-answers`) and `n3-apply`'s refusal block it; client-side tests in `npc-regression.ps1`; money in a talk tested on the real NPC files in LuaJIT (`pa5_npc_files`); BATCH-RULES "Test like a player", QUALITY-STANDARDS 2.2; memory `tibia-quest-mechanics` | Open (sweep: the five quests built before the lane process go to chats V1 and V2, the talk class to chat N2) |
| L81 | 2026-10-15 | Lunaris Client, tests | A window rebuilt to CipSoft's pictures (the Forge) matched them in an offline probe and broke in the real window: HTML flex rows laid out once (the words at the box's left, the icon at its right edge) and an icon placed by eye over a longer count; the window's own suite found both before the commit | The window's suite holds CipSoft's places (`checkCip` in `forge_suite.lua`) and runs before the commit; the probe opens the window a second time with other numbers; no flex row for parts sized by their words (box layouts with measured widths; memory `otclient-ltc`) | Closed (fixed before the Forge's commit; the sweep found no other) |
| L82 | 2026-10-15 | Research, NPC Lua | Playtest chat A's research wrote "No source gives CipSoft's pause" for NPC answers in parts, and a 2 s pause was built on it (D107); the owner still found the talk wrong, and TibiaWiki's update page 10.36 (2014) says real Tibia sends every part at once. The research read the topic pages and forums, never CipSoft's own change history | A "no source" line about how the game behaves names what was searched, and the search takes in TibiaWiki's `Updates/` pages and tibia.com news (BATCH-RULES "How to work on one quest" step 1; memory `npc-audit-sources`) | ~~Open (the sweep of our other "no source" lines about how the game behaves: chat G, part G4)~~ Closed (chat G's sweep, 2026-10-16: `deploy/L82-SWEEP-2026-10.md`; its contradicted B21 to the quest lanes) |
| L83 | 2026-10-15 | Tooling, tests | A shared test tool changed in the working tree while other chats ran it: a mutation check broke the gate in place (another chat's gate run read it), `run.ps1` edited in place during a booked window | A shared tool is changed in a scratch copy and tested through its test's path override; mutations and old-code runs use copies; QUALITY-STANDARDS 3.1; memory | Closed (20ddb92b, 740e897d; sweep: three mutation checks) Seen again 2026-10-16 (the improvement loop chat: its own tool, edited in place once after 26bf1dfd put it in `tools-suite.ps1`; its test passed after the edit; the rest went through scratch copies, be869d55). |
| L84 | 2026-10-15 | Lua, houses, saves | The first fix of house rent saved the server a second after the start, but a lost house's items reach the owner's inbox at once: a crash in that second (or a later step of the start) still duplicated them | A crash window runs from the first durable write to the last: the closing save happens in the same step (inside the start), proven by a kill at the first moment after it | Closed (fixed before the commit, found by its adversarial review; `qb_rent_crash.ps1`'s "kill now") |
| L85 | 2026-10-15 | Lua, performance, tests | The VIP sync's query-count fix and its test covered a cold start only: in the steady state every `isVip()` on a hot path still read its own account the moment its entry was 60 s old | A query-count test runs the steady state: logins at other seconds, the hot paths' calls between ticks, ticks at the engine's real spacing (59-61 s); QUALITY-STANDARDS 3.2 | Closed (fixed before the commit, found by its adversarial review; `qb_vip_sync.php`) |
| L86 | 2026-10-16 | Canary, items, tests | An item type with a duration and no `decayTo` never decays, and a test stand-in said our `decay()` started it (the vial of liquid silver, the lion's mane flower) | A type with a duration has a `decayTo` (`qb2_items_decay_to.php` blocks a new one); a stand-in follows the engine's condition (`Item::canDecay`); memory | Fixed for the two (02c850e2); twenty more listed (the second quality backlog chat's finding (1)) *Correction (the improvement loop chat, 2026-10-16; its report's part A.3): `qb2_items_decay_to.php` ran only in `systems-suite.ps1`, by hand, though it needs no server; the gate runs it since D118.* |
| L87 | 2026-10-16 | Process, records | A review that needed someone to remember to start it never ran (the review night of 2026-10-06), while records counted on it: 283 open findings named no living owner, the board kept 29 old rows | The gate's `review-queue` count at every run; `CLAUDE.md` section 2 "Every finding gets a named owner"; the weekly review (D115) | Closed (D115, D116 68aed281, be869d55; sweep: the owner's 14 quest playtests and the Sol tracks, to the weekly review) |
| L88 | 2026-10-16 | Ops, VPS scripts | The restore could replace the database while something still wrote: failed stops were warnings, and where `systemctl` said 0 cron's jobs wrote on; four reviews of the fix found more, a High among them in the fix's own new state | A destructive step checks that its precondition holds, not that a command returned 0; each step of a recovery path tested with a signal and a closed terminal; refusing beats remembering | Closed (c9215f76; `sol_t3_restore_services` in `tools-suite.ps1`; sweep: the warnings that go on in deploy/linux) |
| L89 | 2026-10-16 | Ops, backups | The daily backup left out the pictures players and staff upload (guild logos, news pictures): only the VPS has them | A backup test puts a file in every folder only the server writes and restores it; a new such folder joins backup.sh and that test in one commit | Closed (abe74c3e; `sol_t3_backup_uploads`; sweep: install.sh's writable folders, the owner's `config.ini` links recorded) |
| L90 | 2026-10-16 | Ops, shell | A file list read through a process substitution hid a failed scan; its first fix stopped on files the live site renames | Read a list whole into a variable and check its status; a scan of a live tree leaves out what the live program rewrites; its test makes a file vanish mid-scan | Closed (b7757fcb; `sol_t3_website_hashes`; sweep: the 9 process substitutions in deploy/linux) |
| L91 | 2026-10-16 | Process, secrets | A reviewer subagent printed the session's environment, a token in it, into its own tool output (a PowerShell quoting mistake in a probe) | Reviewer prompts forbid printing the environment and run probes from files | Closed (the owner rotated the token, 2026-10-16) |
| L92 | 2026-10-16 | Engine, saves | A player's save forgot its storage changes before its commit: a later failure rolled them back and no save wrote them again, while the items were written (Sol T1-01) | A save step marks what it wrote as saved only after the outer commit, and writing the same queue again is harmless; its test fails the step after it and saves the same player again; `QUALITY-STANDARDS.md` 2.6 | Open (engine chat N fixes it; a rule, by hand: no check blocks it) |
| L93 | 2026-10-16 | Lua, items, time, process | Two findings listed their cases from a read: the Lua copies of the daily-save time named two functions, the sweep found a third (the anti-bot's day); the worn items handed out named six, the sweep of every creature against items.xml and every script found five more (the death ring at two creatures, the sword ring, the ring of healing, the music box's soft boots) | Fix by the class, not the list: a check over the whole class (`lf_active_items` in the gate: every creature's loot against every timed worn form); the date arithmetic: `lf_daily_clock` (the gate) and a pattern check proposed to the checks chat | Closed for the worn forms (9549683b, a check that blocks); the date arithmetic's pattern check proposed; seen again 2026-10-21 (cloud T4-04: the website's three copies of the save-day arithmetic, 59a86278) |
| L94 | 2026-10-16 | Tests, NPCs | A test placed its bot by one NPC that walks and needed two others to hear it: hours into the NPC regression the King had walked off and his guards could not hear the bot (finding (97)); chat G's window test walked a fixed 5 squares off an NPC that walks too | A test that needs NPCs to hear the bot places it within 3 squares of every one of them, measured from where they stand at that moment (or holds them with `setMasterPos` and puts them back); a walk out of reach walks until it is out (`QUALITY-STANDARDS.md` 3.3) | Closed (59206696, `pp1_royal_guards`; a rule, by hand: no check blocks it) |
| L95 | 2026-10-16 | Process, records | An edits file for `git-stage-rows.php` built from a PowerShell array had a "pair" of four strings (the comma binds before the +); the tool took the first two as [old, new] and replaced a heading of PATCHES.md with a line break, staged and in the working file, exit 0; only an unrelated gate failure stopped the commit | `git-stage-rows.php` refuses an edit that is not two strings [old, new], nothing written (`tools_git_stage_rows`); edits files built in PHP (`json_encode`); a shared record's staged change checked with `git diff --cached --numstat` before the commit | Closed (chat G's records commit, 2026-10-17; a check that blocks: the tool refuses, its test in `tools-suite.ps1`) |
| L96 | 2026-10-21 | Lua, money, saves | Three more systems of ours split a value written by SQL from what it pays for or guards (Moon Hunts' goods, a hireling's lamp, the boosted boss's daily reset), after L05's fixes of the house rent and the Store; the fixes' reviews then found writes whose answer was ignored | `QUALITY-STANDARDS.md` 2.1's new rule; a gate check proposed (the checks chat); tests in `systems-suite.ps1` | Closed (da259c22, 9e311ba5, 9a626b0e); the check proposed |
| L97 | 2026-10-21 | Website, Discord | A work queue read a window with LIMIT and only then dropped what it had finished: after the 50th news the Discord bridge never posted another (the deaths past 500 in an hour and the review flags past 200 the same) | `QUALITY-STANDARDS.md` 2.3's new rule; `cloud_t4_discord_news`, `cloud_t4_discord_windows` in `tools-suite.ps1` (the gate) | Closed (56d759f8) |
| L98 | 2026-10-21 | Website, ops | A rate limit counted one spelling of an address the website answers in several: `/index.php/outfit` and `//suggest-name` had no limit; the sweep found the login and sign-up limits miss `//account/manage`, `/Account/Manage` and the like | `cloud_t4_endpoint_limits` in `tools-suite.ps1` (the gate: the hooks against install.sh's own keys); `QUALITY-STANDARDS.md` 2.3's new rule | Closed for /outfit and /suggest-name (bb1111d2); the account pages' keys open (the VPS deploy chat, cloud T4 row (4)); seen again 2026-10-21 (the router's forum and gallery check read the address as typed, 9d2eff7e) |
| L99 | 2026-10-21 | Website, engine, money | A website check read a table as the game's state: "a member is online" from `players_online`, which a death empties while the game still holds the guild and its newer bank | `QUALITY-STANDARDS.md` 2.1's new rule; `ws2_players_online_death` (the gate); the engine's moments to engine chat N | Closed for the death (f965260a); the engine's moments open (engine chat N, cloud T4 row (12)) |

## The lessons

### L01: Async writes landed out of order (2026-10-06, Lua and database)

- **What happened:**
  - **Moon Hunts:** `MH.flush` and `MH.savePlayer` (`data/libs/systems/moon_hunts.lua`) wrote absolute totals with
    `db.asyncQuery`. A claim could write three times back to back. If an older write landed last, the next login
    loaded stale Marks (lost, or spent ones back) and a "kills complete" row (a hunt claimable twice).
  - **The economy snapshot** (`economy.lua:482-491`) runs `DELETE` for the day, then the day's INSERTs, all async. If
    an INSERT lands first, the DELETE removes the fresh rows.
- **Why it got through:** we assumed `db.asyncQuery` runs in call order. Canary runs each async query as its own
  thread-pool task (`server/src/database/databasetasks.cpp:25`), so the order isn't kept. No test ever ran the writes in
  another order.
- **Fixed (the economy and the online list, 2026-10-15, the quality backlog chat):** 1938ca22: the snapshot's statements run one after the other in `db.asyncQuery`'s callbacks, the daily row last; 9b7917de: a character's `players_online` statements the same way. Tests `qb_economy_order.php`, `qb_players_online.php` (the stand-in runs the queue newest first).
- **Fixed:** Moon Hunts by the C3 Almanac chat (`db.query`), in its step 10 commit; name it here. The economy is open:
  Phase 6 row "Findings (quality review 2026-10-06)" (1b).
- **Fixed (Moon Hunts and the Hall of Fame, 2026-10-06):** 5c1ab393 (C3's step 10). Moon Hunts writes a character's
  totals and hunt progress with `db.query`, and a batch the database refuses stays to be written; the Hall of Fame's
  next kill id never goes back at a reload, and its marks, kills and teams are written at once. Test
  `deploy/tests/qs_scan_fixes.php` (LuaJIT with stubs): every check passes on the new files, and each fix's own check
  fails on the files from before (dbddddc7).
- **Prevention:**
  - `CLAUDE.md` section 3: async only for insert-only rows or an upsert that adds;
  - the reverse-order stand-in test (`QUALITY-STANDARDS.md` 3.2);
  - memory `canary-engine-pitfalls`.
- **Sweep (2026-10-06):** all 10 `db.asyncQuery` calls in our overrides.
  - Unsafe: Moon Hunts and the economy.
  - Low: the online list (`tibiaot_players_online.lua`).
  - Safe: `anti_bot.lua` (an upsert that adds), and the insert-only logs.
  - Same family: the Hall of Fame's kill-id counter reset from the database while an insert was still pending (told to
    C3).

### L02: A page wrote a whole row back (2026-10-05, website)

- **What happened:** MyAAC's `OTS_Player::save()` wrote the whole `players` row back. Accepting a guild invite on the
  website while the character logged out wrote the old bank balance over the new one: the withdrawn gold came back
  (gold duplication; Astra 03 round 2, A-07). Round 3 found the admin account editor did the same with Lunari.
- **Why it got through:** upstream's classes save every column, and no test ran a second writer at the same time.
- **Fixed:** ab9ae2ed (only changed columns), c369ae3f (admin editors refuse a save from a page older than the row).
- **Prevention:** the rule "write only what changed"; the race-test method (`QUALITY-STANDARDS.md` 3.4).
- **Sweep:** Astra 03 rounds 2 and 3, over every account and character page.
- **Seen again** (2026-10-07, the website and boosts chat): our own D50 privacy form (`plugins/lunaris-site/pages/character-privacy.php`) wrote all its switches from the form, so a second tab's older form, or a save landing in between, undid the other switch. Round 2's sweep covered MyAAC's models, not our plugins' forms. Fixed in 175d80e1: the form carries what it showed and only the switches the player changed are written; test `p5_character_page.php` (two tabs; a second database connection holding the row). Strengthened: a form that saves several settings sends what it showed and writes only what changed (`Privacy::changesFrom` is the pattern). Sweep: every form our plugins post (by the fields they read): the GM and payments admin pages, Game Logins and the shop pages post one action at a time (an action with its target, a status, a note, a purchase); none saves a set of settings from a form.

### L03: Read, check, then write in separate steps (2026-10-05, website)

- **What happened:** five races, found in Astra 03's three rounds, where two requests could both pass a check:
  - the character limit (dc68b0d1);
  - reset e-mails, one per interval (79db3e1a);
  - an e-mail change confirmed only as it was read (b1e23dc2);
  - a reset code used once (7e695144);
  - a recovery key made once (`system/pages/account/register.php`: `... WHERE id = ? AND key = ''`).
- **Why it got through:** the code read, checked, then wrote in separate statements, and no test sent two requests at
  once.
- **Fixed:** the commits above, each with a race test (`deploy/tests/p5_astra03_r2.php`, `_r3.php`).
- **Prevention:** a conditional UPDATE and its row count, or `GET_LOCK` (`CLAUDE.md` section 3).
- **Seen again** (2026-10-07, in memory): the login server's failed-login limiter checked finished failures, then
  counted after the password check, so overlapping attempts all passed (Astra 04 A-03; 20a0ae57: each attempt holds
  room until counted). The rule covers counters in memory too (lesson L34).
- **Seen again** (2026-10-21, the cloud T4 round, T4-01): Admin > Anti-Bot saved a GM's review for the flag as it was
  at the save, not as the page had shown it: the game had raised its level (or reopened it) meanwhile, and the review
  closed evidence the GM never saw. Fixed d6029d47 (the UPDATE waits for the level and status shown, then re-reads);
  its adversarial review found the class once more in "mark a home IP" (now `AND status IN ('open', 'watching')`).
  The game's side, `AntiBot.raise`'s read-then-write, is the tracker's cloud T4 row (8).
- **Seen again** (2026-10-21, the website stability 2 chat): that game side, fixed in d54ebeca (`AND status = <read>`,
  `ws2_antibot_raise`); and D119's guild deletion was built as one conditional `DELETE` from the start (9f4893bc), its
  race test on a scratch MariaDB database (`ws2_guild_delete_race`, the game's save holding the row).

### L04: A balance written as an absolute value (2026-10-05, engine and money)

- **What happened:** Canary's own `Account::addCoins` and `removeCoins` read the balance, then wrote the new total. A
  website purchase committed in between was lost.
- **Why it got through:** upstream code, and no test ran the game and the website at the same time.
- **Fixed:** engine diff h01 (relative UPDATE; removal with `FOR UPDATE`), test `p2_coins_one_step`.
- **Prevention:** balances change with relative SQL. `vip.lua` caches `vip_until` for 60 s: never write back the cached
  value plus a delta.

### L05: Money and its flag split across a crash (2026-10-05, Lua and money)

- **What happened:** `tibiaot_house_upkeep.lua` takes the rent from the bank in SQL at once, but the "paid until" date
  lives in the global key-value store, which reaches the database only at the hourly save. A crash in between charges
  the rent again. Per-player keys had the same gap until j02 (finding (35)).
- **Why it got through:** we didn't know the key-value store saves only hourly, and no test crashed the server between
  the two steps.
- **Fixed:** per-player keys by j02 (`j02_crash.ps1`). House rent is open: "Findings (engine chat J)" (45).
- **Fixed (house rent, 2026-10-15, the quality backlog chat):** 04cdba1e: the rent state is a row of its own table and the charge moves "paid until" in the same statement. The crash test is `deploy/tests/qb_rent_crash.ps1` (a throwaway server copy and database, in `systems-suite.ps1`): on the old file the rent was taken twice after a kill, and a lost house's items were on its floor and in the inbox (L84).
- **Prevention:** money and its flag change together (`CLAUDE.md` section 3); the crash test
  (`QUALITY-STANDARDS.md` 3.6).
- **Seen again (2026-10-15, engine chat M):** a save's keys reached the database without its items in two more ways: the
  server save wrote a failed save's keys (engine chat K's finding (1); m10, 4b1f0ae5, which also drops them when the
  player is loaded again), and a save went on in autocommit after a lost connection (engine chat J's (46); m12, 7f5dad62).
  Both have crash or cut-connection tests in `em_kv_held.ps1`.
- **Seen again (2026-10-21, the cloud T2 round):** three more systems of ours (Moon Hunts, hirelings, the boosted
  boss's reset): lesson L96, which strengthens the rule (the first write's answer is read).

### L06: Tests changed the shared server (2026-10-06, tests)

- **What happened** (logs of 3-6 Oct):
  - tests replaced `math.random` and didn't put it back: 11 Lua errors in real global events (`soul_war_mechanics`,
    `demon_oak_voices`, raids);
  - `p4_helper_suite.lua:136` ran an event file again with `dofile`: a duplicate registration;
  - the Almanac regression left Bot Tester 1's storage 45159 changed;
  - `n3_lib` parks the bot among monsters;
  - three tests keep the skill tries they give.
- **Why it got through:** tests run on the live shared server; no rule said "put every global back", and nobody read
  the server log after a test.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (16).
- **Prevention:** the test-hygiene rules and the log check (`CLAUDE.md` section 4); `bot_snapshot.php compare`.
- **Seen again** (2026-10-06, quest lane 2, P0-B): two more ways a test changes the bot. Walking it over snow counts
  toward its secret achievement Snowbunny (`data/scripts/movements/snow.lua`: 46 steps over three `wotm_map` runs),
  and a key the test sets and then fails to remove (L16's case). The regression's own before-and-after compare missed
  the stray key, because an earlier run of the same session had left it. Strengthened: compare with a snapshot taken
  before the session's first run as well. Fixed: `wotm_map` puts the counter back, and the bot's value was restored
  through the game (8; its fingerprint matches the first snapshot).
- **Fixed (one case, 2026-10-06):** the Almanac regression's change to Bot Tester 1's storage 45159: 5c1ab393 (C3).
  Rhargu, moved beside the bot in `al3n_npcs`, heard its words to a Skull and started her food demand; `al_lib` now
  sets An Ancient Feud's finished demand (2) and restores it, and the stray value was put back. Test: the quest
  regression's "al" row with its bot snapshot.
- **Seen again (2026-10-06):** `al4_hills` gave Bot Tester 1's steel axe the kills' weapon proficiency. A monster
  finished by nobody (`doTargetCombatHealth(0, ...)`) keeps the bot's earlier hit as its last hit (only a hit with
  an attacker updates it), so "scratch, then finish by nobody" does not prevent proficiency. Fixed in 5c1ab393: the bot is
  credited through a wrapped `MoonHunts.creditedPlayers`, with no hit; memory `quest-bot-testing` corrected. Sweep:
  the tests that finish a monster with `doTargetCombatHealth(0, ...)` after a bot's hit may leak the same way
  (`rm_lib.lua`'s kill/finish, `af8_full`, `gm5_kills`, `vdt4_sabotage`, `p0e2_omrafir`, `p0e1_creatures`): their
  owners check (tracker row "Findings (C3 Almanac build chat)" (9)).
- **Seen a third time (2026-10-06, engine chat J's regression):** `al7b_mechanics` killed a bound werehyaena by
  nobody's hit with the bot in the circle. Monster::death credits the monster's TARGET when no player hit last, so a
  kill by nobody or by a monster near a bot leaks too. Fixed the same day: the death event checked, its handler
  called, no real death (46/46).
- **Seen again** (2026-10-07, C4, `pr5_perks_support`): a test's arrows stayed on Bot Tester 1 (52 onyx arrows for
  about six minutes). The test added a stack to the backpack, a second stack merged into it, and the cleanup removed
  the item objects it had been handed, which no longer held what it had added. The next run's own count found them; a
  one-off step removed exactly those 52. The same chat had also taken its first bot snapshot late (00:33, after its
  first bot runs), against this lesson's rule. Strengthened: a test that adds stackable items keeps them in a container
  of its own and removes the container (`pr5` does now), and checks the bot's count of that item before and after; the
  snapshot is taken before the first bot run of the session.
- **Seen again** (2026-10-07, quest lane 1, P0-C1): the djinn and Friends and Traders test libs put back the
  bot's gold in its bags but not its bank: Bot Tester 1's bank lost 230 gold over the batch's early runs (5 a run).
  `bot_snapshot.php compare` against the session's first snapshot found it. Fixed: the balance put back with the bot
  offline (one guarded UPDATE), and `dj_lib`/`ft_lib` now restore the bank too and log it. The cause, found with a
  temporary trace: Aruda (Thais), a pickpocket as in real Tibia ("job", then 5 gold for the next line), was in a
  talk with the bot and took 5 gold per line; how she heard it from its test square is not explained yet (the bot
  logs in beside her, 32368,32211). The trace itself then broke a restore: its stub on `Player.setBankBalance` and
  `removeMoney` raised an error (`tostring` of a missing argument), six `[error]` lines, and `dj_efreet_full`'s restore
  stopped at the gold (the bot kept 600 gold and Efreet Ally; put back in game, compare SAME). Strengthened: a test
  that moves money saves and restores the bank with the bags; a debug stub on a shared function is tested alone
  before a run and wraps its own work in `pcall` (memory `quest-bot-testing`).
- **Seen again** (2026-10-07, client chat 2): two test leftovers in one night. `p1_welcome`'s header asks for Bot Tester 1
  (`run.ps1 -Bots 1`), quest lane 1's bot. I had told lane 1 my runs did not use it, and two of them logged it in (03:58
  and 06:10; one storage moved: the daily reward's notice time, a day on, as any login after the 06:05 server save
  does). And `deep_game.lua`'s Change Key step left the Helper's attack key on F9 in the test build's settings: the
  Helper suite run on the same build after it failed two checks ("Attacking: On (F9)"). Strengthened:
  `quest-regression.ps1 -List` shows each test's `-Bots`, so read it before telling other chats which bots a run uses;
  a test that changes a client setting puts it back in `T.onFinish` (deep_game.lua's attack key, in the same commit as this line).
- **Seen again (2026-10-07, S2):** a throwaway test character was deleted with its account, but its 11 `kv_store` rows
  (`player.<id>.*`: daily reward, exiva settings, quest tracker; no foreign key) stayed, twice; an adversarial review
  found them, and 264 more from other runs. Deleted, and S2's runner now deletes `player.<id>.%` too. Strengthened:
  a runner that deletes a character deletes its `kv_store` rows in the same cleanup (the sweep: tracker row
  "Findings (S2 Phase Regalia art)" (5)).
- **Seen again (2026-10-07, C4b):** `pr8_drop` loads Bot Tester 2 offline and saves it, which writes Canary's default
  Exiva settings over the bot's own (an engine bug: tracker C4 finding (15)); every run compared only Bot Tester 1, so it
  never showed. And a scripted client's "use" on the bot's backpack closed it (Canary reopens a container saved as open
  at login, and a use toggles it), so the bot's saved attribute changed. Strengthened: a test snapshots every character
  it touches (`pr9_trade.ps1` both bots, the session's baselines for Bot Testers 1-3), opens a container only when it is
  closed and puts its open-container attribute back, and an offline save in a test puts back the Exiva rows
  (`pr8_drop`); memory `quest-bot-testing`.
- **Seen again (2026-10-07, client chat 3):** two client runners left state behind them. `reports-run.ps1` left the four
  problem reports each run sends in the login server's folder (27 from runs since 2026-10-04 in the staff's report list
  on this PC), and the wheel, forge, Helper and options-game runners left the client's session mark when they stopped it
  by force, so the next run on the same build started under the question "did not close normally: send a report?"
  (keys-run's fixed in f7f474df by client chat 2). Fixed in de215603 and 0ec05c3f. Strengthened: a runner removes what
  it sent to a shared service, found by its run's word, in a `finally`, and checks it ("the run's own reports are
  removed"); a runner that stops its client by force clears the session marks before the next start, and its test
  checks that no question came (`start_no_report_question`).
- **Seen again (2026-10-08, quest lane 1, P0-G):** `q2025_sandomo_record` left GOD's new Walls counters at 0 once booking reset them (its keys put back since f99c0fc4); `rs5_eruaran`'s first version took away one of Bot Tester 1's own outfit entries: Canary's `hasOutfit` sees only the player's own sex's look, so the test could not tell what the bot had. The bot snapshot caught it, the rows were restored from it, and the check moved to stub players. When a function writes more, rerun the older tests that call it and compare the characters; never put back what a check cannot see. And 53 tests put a replaced global function back only at their natural end, while the harness ends a test early through `t.done` (finding (109)).
- **Seen again (2026-10-08, the reward wall chat):** my website test `p5_death_lists.php` ran `ALTER TABLE player_deaths
  ADD COLUMN` on the shared `canary` database with no message first (CLAUDE.md section 2 asks for one before a schema
  change): every bot snapshot with death rows then showed "md5 changed", and quest lane 1 spent time on it; tests kept
  tables keyed by item userdata (`getItems` makes a new userdata each call), so a put-back would have taken the whole
  Store inbox (dde5287f, and the inbox marker guard in `systems-suite.ps1`); old-code runs let double claims through
  and moved a bot's reward lane (put back by an offline update); a real death of a premium bot changed its familiar
  look through upstream's advance event (fixed, b9d3c18b); and my first familiar test put Bot Tester 3 on random squares
  of a live boss room (The Time Guardian's holds four Time Keepers). Strengthened: a test that changes a schema says
  so in its header; the death tests put back the familiar look, the blessings and the familiar's keys and storages;
  the room tests use fixed rooms they check empty first (`zone:getMonsters()`).
- **Seen again (2026-10-08, quest lane 2, P0-F):** two leftovers on Bot Tester 1. `km2_fafnar`'s first run (03:17)
  teleported the bot into the Ambassador's Mind and straight back; the way back did not move it (nothing in the log: the
  engine logs a refused teleport at debug only), and the earworms killed it (level 48 to 47, its skills, a death row,
  the quest tracker's known-quests written at the relog). Put back exactly the same morning; the cause is not proven
  (lesson L69's house square fits it). And `km7_wanted`'s first run (15:11) gave the bot the Citizen of Issavi outfit of
  the other sex (1387) with both addons: Canary's `hasOutfit` sees only the player's own sex (quest lane 1's case of the
  same day), so the test could not see what the reward added; the runner's snapshot caught it (storage 10001097), and
  `removeOutfitAddon` put it back. Strengthened: a bot never goes into a monster area, even for one tick (such a
  teleport is recorded by a stub, and "back at its square" is checked: `km2`, `km9`, `gd3`); a reward that gives both
  sexes' looks is recorded by a stub for the other sex (`km7`, `gd2`, `hi1`); memory `quest-bot-testing`.
- **Seen again (2026-10-14, quest lane 1, P0-H1): a test took a method off the server.** `bb1_recruitment` faked the
  bot's level with a stub of `Player.getLevel` and put it back twice: once in a step, once in its finish. The second
  put-back found no stub saved and wrote `rawset(Player, "getLevel", nil)` (its guard read "a saved stub, or a method
  there" instead of "a stub in place"). From 15:47 every login on server 1 failed (the blessing's login event calls
  `getLevel`, lesson L70's path) until the viewer crash chat found it in the log and restarted at 16:06. Fixed:
  `deploy/tests/bb_lib.lua` `BBT.stub`/`BBT.unstub`: the original is saved once (in a global, so a re-loaded copy of
  the helper never takes a stub for the original) and put back only while a stub is in place; a run's safety timer acts
  for its own run only (L62). Strengthened, a check that blocks: `/test` (`tibiaot_test.lua`) keeps the engine's classes,
  the NPC library and `math` as each test found them; at `t.done` a method that is gone fails the test and is put back
  at once, and a function a test file left in place is noted and put back 10 minutes later with an `[error]` in the log,
  unless a later test of the run puts it back first (runs that hand a stub from a setup test to a check test on purpose
  keep working: `km6b_wine_*`, `gi_setup`/`gi_check`, named by quest lane 2 and playtest chat C). Tests:
  `deploy/tests/tools_test_guard.php` (in `tools-suite.ps1`): on the old harness 6 of its 14 checks fail; `bb_lib_stubs`
  (11 checks, a second put-back among them). Tracker finding (109) is partly settled by it (the `math.random` case too;
  other plain globals stay open).
- **Seen again (2026-10-14, playtest chat C):** three leftovers of its own tests. `gi_create_item`'s first run left a
  steel helmet on GOD: `/i` put it into his empty head slot, and the cleanup looked only in his bags (removed with GOD
  offline, one `player_items` row; his snapshot the same after). An old "quit" request file of `eq_moves` logged
  `rsp_respawn`'s scripted client out the moment it logged in. And the throwaway "Equip Tester", deleted with its
  `kv_store` rows while the server ran, came back as orphan rows at the next save, 10 keys a run (11 sets on the two
  servers): the server keeps a logged-out player's keys in its cache and writes the whole cache. Strengthened: a
  cleanup covers every place the action can put an item (the slots, the bags, the square), and a test whose action
  runs between two steps arms its cleanup first (`gi_precheck`); a runner deletes `pr_client.php`'s request and answer
  files before it starts the client; a throwaway character's keys are removed through the engine (`kv.remove`:
  `eq_tester_keys.lua`, fcc13335) or the character with the server stopped (`rsp_respawn.ps1`); the 11 sets are
  deleted, and none came back after a stop. Sweep: five other tools delete characters (finding (158)).
- **A check that blocks, 2026-10-15 (the quality gate chat):** `scripts\quality-gate.ps1`'s check "orphans" names every test in no runner (a warning until R1 groups them: 301 listed in `tools/quality-gate/known-orphans.txt`, the proposal `deploy/tests/RUNNER-GROUPING.md`, 7c3e1f6b and a9f99894); `/test` leaves a FAIL and a DONE line for a test file that never runs (9d9f39c6, finding (125)); `bot_snapshot.php` compares only the columns its snapshot has (35ea3b1e, the reward wall chat's (14)); `run.ps1` takes a lease per server, so a second run waits or refuses (740e897d, finding (169)). Open: the 23 "fix first" tests of RUNNER-GROUPING.md section 15, and a test that rebinds a global name itself (`addEvent`, `Creature`): `/test`'s guard sees only the classes' fields (finding (2) of "Findings (the quality gate chat)").
- **Seen again (2026-10-16, R1, the beta readiness chat): the tests no runner called, run with every Bot Tester snapshotted.** Section 15's unsafe tests were fixed first (a busy port, stand-ins left on a Lua error, a depot fill that could hold the game thread, writes into server 1's config and calendar: dad5a7b7, 9f297572, 25b7ae49, c8713273, c5d0f652, 13e7cac8). Then the suites took the orphans with a snapshot of all ten Bot Testers (they compared one), and the snapshots found what each test's own checks never saw: `a1_spell_stack` never put its caster back (magic level, square, a blank rune whose count also sits in its attributes); `p0e2_depot_client` used a backpack Canary had reopened at login and closed it (C4b's case again); the VIP queue test left Bot Tester 3 the VIP mounts; and twelve Phase 1-3 tests change Bot Testers 1, 2, 3 or 10 (a real reward-boss kill in `p3_hof_record`, experience, skills, outfits, weapon proficiency, a Store cooldown, Bot Tester 10's purchases): held out of `systems-suite.ps1` (finding (5) of R1's findings, for R2). R1's first systems run changed five bots before the snapshots showed it; they were put back from the session's first snapshot with `deploy/tests/bot_restore.php` (new: key-value values the snapshot keeps as an md5 found again by rebuilding their encodings), all the same after but two login effects. **Why it got through:** a runner compared one bot, and a test was judged by its own checks. **Strengthened:** engine-suite.ps1 and systems-suite.ps1 snapshot every Bot Tester (f9741024, 24b59265); a test joins a suite only after a run alone with every bot compared; the restore tool for a run that went wrong; memory `quest-bot-testing`.

### L07: A pipe killed a test's cleanup (2026-10-05, tests and tooling)

- **What happened:** a website test was piped into `Select-Object -First N`. That kills the PHP process once N lines
  arrive, so its shutdown cleanup never ran: a test bot account was left with Super Admin rights and a changed password
  (Astra 03 chat).
- **Why it got through:** we didn't know the pipe ends the process early.
- **Fixed:** the account was restored at once; cleanups run in shutdown functions.
- **Prevention:** `CLAUDE.md` section 4 and memory `tibiaot-project-basics`: never pipe a test into
  `Select-Object -First`; capture the whole output, then filter.
- **Seen again** (2026-10-07, the Astra 04 verify chat): I piped `p5_game_logins.php` into `Select-Object -First 30` to
  read its first lines. The process died before its shutdown function, so its seeded rows stayed on Bot Tester 2's
  account (one step later it would have left Bot Tester 3's password changed); the next run counted them, 3 false
  failures, and the 2 rows were removed. The rule was known and still broken, and a shutdown function can't run in a
  killed process. Strengthened: the test writes down what it changes before it changes it (row ids, the password
  step), and the next run puts a stopped run's changes back first (e2f76edd; proven with a run killed after Change
  Password). Proposed for every test that changes shared state.

### L08: Commits swept in other chats' work (2026-10-03, git)

- **What happened:**
  - a plain commit took another chat's staged `git rm` of 102 images (863775fd, launch kit chat);
  - `git commit --only` took four Forge rows another chat hadn't saved (7e278a18, overnight chat);
  - a row insert merged two tracker rows (1c42e0b5).
- **Why it got through:** every chat shares one git index and one working tree.
- **Fixed:** each repaired; `tools/git-stage-rows.php` stages only your own lines on top of HEAD.
- **Prevention:**
  - `CLAUDE.md` section 2: check the index before staging and before committing;
  - `git-stage-rows.php` for the shared files;
  - a row insert keeps the next row's line start.
- **Seen again:** three times, before the tool existed. The prevention went from a memory note to a tool.
- **Seen again (2026-10-05/06):** the C3 Almanac chat's step 8 commit (e8bd0e8c) took the whole Almanac design file
  with the plan chat's uncommitted Phase Regalia rows in it (a whole-file `git add` of a shared document). No harm:
  the plan chat's later edits replaced those lines. Strengthened: before a whole-file `git add` of a shared document,
  compare its numstat with your own edits (memory `quest-bot-testing`).

### L09: A shared-lib change broke every long NPC answer (2026-10-01, NPC lib)

- **What happened:** a change in `StdModule.say` treated a list of texts as one string. Every long NPC answer across
  the server broke. The audit's NPC tests (npc0xx) passed; only the N3 city tests caught it.
- **Why it got through:** the change was tested with a narrow test, not the area's whole regression.
- **Fixed:** the same day.
- **Prevention:** a change to a shared hot path runs its area's regression (`CLAUDE.md` section 4;
  `deploy/tests/npc-regression.ps1` runs every N3 city test).
- **Seen again:** 2026-10-07 (quest lane 1): P0-C1 (8e3e4af1) fixed the Factions mission's name in a Quest Log catalog
  ("The Efreet and the Efreet" to "The Marid and the Efreet") without running `p0e2_quest_log`, which reads that text;
  P0-D found it failing and fixed the test (061e6196).
  A catalog change runs the quest regression's 'other' row, which holds `p0e2_quest_log`.
- **Seen again (2026-10-15, found 2026-10-16 by the second quality backlog chat):** 96774a4b changed `login.lua` (the
  recruiter by the account's id) without the quest regression's login group; `first_login_order`'s stand-in player
  had no `getAccountId`, so its "no errors" checks failed (10 of 66) until e11f028f. `login.lua` is on CLAUDE.md
  section 4's list of shared hot paths: its group is `quest-regression.ps1 -Only login`.
- **Seen again (2026-10-16, found 2026-10-21 by the cloud steward for T2):** 1f5d17e8 changed `Player.removeMoneyBank`
  (`data/libs/functions/player.lua`, the money helper of most NPC payments) and ran its own LuaJIT test, not the systems
  suite's scripts; its `math.ceil` takes a float price's rounding noise up to one more coin (Henricus: 30800 quoted, 30801
  taken), which `p2_vip_perks` (in the suite since 2026-10-16) shows. Found five days later by the steward's full suite
  run; the Lua fixes chat 2 fixes it (the cloud T2 row's (23)). `scripts\quality-gate.ps1 -Suggest` names
  `systems-suite.ps1` for that file: a by-hand run, the rule's weak point.

### L10: A bug read from the code turned out wrong (2026-10-05, diagnosis)

- **What happened:** a first reading said Canary's config reload empties the start-up-only settings. Tested on the
  running server (`deploy/tests/p6_config_reload.ps1`, 27/27, af4eed8d), it doesn't.
- **Why it got through:** the code was read in one place, not where the values really live.
- **Fixed:** nothing needed fixing; the finding was corrected.
- **Prevention:** prove a bug with a test before fixing it. The failing-first rule works both ways (`CLAUDE.md`
  section 4).
- **Seen again** (2026-10-14, engine chat M): finding (120) said `player:addItem` drops the item on the floor, and
  this chat read the NPC purchase's check as "the main backpack only"; the test on the exe before (79C7FE86) showed
  both wrong (the obtain containers search the bags; `Container::getFreeSlots` counts them), and m04's first version
  held an NPC change no test could fail: taken out. m01's first trace (the room count) was wrong for real players too
  (the store inbox). Strengthened: every case of an engine test runs on the exe before first, and a case that passes
  there is named a "must not change" case in the test's header.

### L11: Editing flattened mixed line endings (2026-10-02, tooling)

- **What happened:** the Edit tool rewrote a file with mixed line endings to LF only: the diff showed the whole file
  (`deploy/upstream/canary-v3.6.1-to-main.md`).
- **Fixed:** the endings were restored from HEAD.
- **Prevention:** check `git diff --stat` after editing (`CLAUDE.md` section 5).
- **Seen again:** 2026-10-07 (quest lane 1, P0-D): an edit dropped the last newline of `npc/sebastian.lua` ("\ No newline
  at end of file" in `git diff`). Caught by reading the diff before the commit and restored.
- **Seen again (2026-10-07, client chat 3; client chat 2's finding):** `tools/git-stage-rows.php` read HEAD through a
  text-mode pipe, so it staged a file with CRLF lines with every CR gone (the last CR of `LESSONS.md` went in d6956f36),
  and an edit whose text held a CR was never found. Made stronger: the tool reads and stages byte for byte (git without a
  shell, `cat-file` into a file, `hash-object --no-filters`, every exit code checked), and its test
  (`deploy/tests/tools_git_stage_rows.php`, in `tools-suite.ps1`) fails on the old one.

### L12: Datapack changes without their `server/` copies (2026-10-05, datapack)

- **What happened:** the Astra 02 round-2 fixes went into `deploy/server-overrides/`, but the `server/` copies were
  left out of the commit.
- **Why it got through:** a manual step with no check.
- **Fixed:** the copies were committed.
- **Prevention:** both copies in one commit (`CLAUDE.md` section 3). `p5_name_rules_game.php` checks both copies of
  its own files.
- **Proposed:** the quality gate checks that every override equals its `server/` copy. They were byte-identical on
  2026-10-06.
- **Now a check that blocks (the quality gate chat, 2026-10-15):** `scripts\quality-gate.ps1` compares every override with its `server/` copy in git's index (what a commit takes: this lesson's case, the disk equal and the index not) and on disk (7c3e1f6b; test `tools_quality_gate.php`, mutations 9-12).
### L13: Start-up overwrote the evidence (2026-10-06, ops)

- **What happened:** `scripts/start-all.ps1` overwrites `logs\mariadb.log`, `login-server.out.log` and `website.log`
  at every start (lines 27, 48, 60). The database side of the 5 Oct 09:33 outage is gone. It also starts Canary without
  waiting for MariaDB: Canary failed to load, then spent 70 s saving a world it never loaded.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (14).
- **Prevention:** logs are kept, never overwritten; services wait for what they need (`CLAUDE.md` section 3).
- **Fixed (the quality gate chat, 2026-10-15):** e2404c93: `start-all.ps1` keeps the log of the last start under its name plus that start's time before a service starts again, and the plain name stays for its readers (`logs\website.log`); test `tools_start_all_logs.php` (HEAD's script failed 9 checks). Seen again in other runners, recorded for their holders: `website-suite.ps1` (the quality backlog chat holds it), `setup-server2.ps1` and `release-server-run.ps1` (the login server's logs; finding (3) of "Findings (the quality gate chat)").
### L14: A query per player every minute (2026-10-06, Lua and performance)

- **What happened:** `tibiaot_vip_sync.lua` reads each online account with its own query every minute. The cache time
  equals the interval, so the cache never helps. At launch scale that's 700 queries in one burst on the game thread.
- **Why it got through:** nothing measures query counts on ticks.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (4).
- **Fixed (2026-10-15, the quality backlog chat):** 75ef21a4: one `WHERE id IN (...)` read of the online accounts a tick, nothing else between ticks; `deploy/tests/qb_vip_sync.php` counts the queries (50 accounts: 1; the old files 50) in a cold start and in the steady state. Its first version passed the cold-start count and missed the steady state (L85).
- **Prevention:** the hot-path rule; query-count tests with stand-ins (`QUALITY-STANDARDS.md` 3.2).
- **Seen again (2026-10-21, the cloud T2 round, T2-01):** a key never set is a query at every read (Canary's
  `KVStore::get` keeps no "missing"): the daily reward streak (read by the engine every second per fed player), the Store
  inbox allowance (every 2 s), the VIP flag (every minute), a monk's attack bonus (every basic attack). Fixed a39093e9
  (each written once with its default; `cloud_t2_kv_misses`). Strengthened: `QUALITY-STANDARDS.md` 2.2 (a hot-path read of
  a key that can stay missing writes its default once); a check proposed (the checks chat); the engine-wide fix is
  engine chat N's (the owner, 2026-10-20).
- **Seen again (2026-10-21, the cloud T4 round, T4-07):** on the website, the Houses list and the right column's Top 5
  box built each character's link with `getPlayerLink()`, which loads the character again: a query per row (about 130
  per view of the Houses list once rented, 5 on every page). Fixed fb7339ea (`cloud_t4_houses_list`,
  `cloud_t4_box_links` in the gate). Left: the guild pages (T4-16) and the Bans list's rows, the website stability 2
  chat's.
- **Seen again (2026-10-21, the website stability 2 chat):** those two: a guild's page about 3 queries per member
  (95 for 30), the guild list 3 per guild (62 for 20), the Bans list 5 per row (101 for 20); fixed 6b8e8d63, cd6c2a42,
  each with a test that counts the queries (`ws2_guild_page_queries` renders the real template through the site's
  Twig). The sweep of MyAAC's list pages for `getPlayerLink()` in a loop found no other public one.

### L15: A test's made-up day pruned real rows (2026-09-30, tests and data)

- **What happened:** a test ran the economy snapshot for a made-up future day. Its cleanup ("delete rows older than N
  days") counted from that day and deleted today's real rows.
- **Fixed:** the cleanup counts from the real current day (`economy.lua:497-500` says why).
- **Prevention:** `CLAUDE.md` section 4 and memory `canary-engine-pitfalls`.

### L16: `a and b() or c()` ran the wrong branch (2026-10-04, Lua)

- **What happened:**
  - a check written `cond and f() or g()` called `g()` whenever `f()` returned false: it reported good texts as bad;
  - a stock NPC line, `topic == 2 and A or B or C` (`inigo.lua:573`), fired on B or C alone.
- **Fixed:** both, when they were found (Inigo in the game content chat).
- **Prevention:** `CLAUDE.md` section 3. Grep for `and MsgContains(.*) or MsgContains` when touching dialogue.
- **Seen again** (2026-10-06, quest lane 2, P0-B): the setup of `deploy/tests/wotm_full.lua` kept a key's old value as
  `value == nil and false or value`, which is always nil when the key is unset, so the end of the test skipped the key
  and Bot Tester 1 kept `monk-basic-atk-bonus` = 5. Found by `bot_snapshot.php compare` against a snapshot taken
  before the session, proven with a debug run, fixed with an if/else (`wotm_full` 81/81, the bot the same again).
  Sweep: `and false or` and `and nil or` in the datapack, the tests and the client: six more (`foods.lua:155`,
  `potions.lua:123`, `sound.lua:21` and `:33`, `raids.lua:56`, the client's `wheel_view.lua:814`), recorded as
  LAUNCH-PLAN finding (55). Stronger next: a luacheck rule for `and false or` / `and nil or` (proposed for the
  quality gate).
- **Now a check that blocks (the quality gate chat, 2026-10-15):** the gate's luacheck check carries the rule ("and false or" / "and nil or", outside comments; 20ddb92b, a seed in `tools_quality_gate.php`, mutation 24); finding (55)'s two cases in our overrides (`potions.lua:130`, `raids.lua:56`) are in its baseline.
### L17: `[error]` lines on normal actions (2026-10-06, logs)

- **What happened:** from the logs of 3-6 Oct:
  - every character-name check logs `Monsters::getMonsterType ... not exist`;
  - a refused Store name change logs `IOLoginData::loadPlayer - Result is nullptr`.
  - On a live server these would bury the real errors.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (15).
- **Prevention:** `[error]` only for real errors (`CLAUDE.md` section 3); the log check after tests.
- **Seen again** (2026-10-08, the Astra 04 round-3 verify chat, X-06 and B-11): the login server wrote `[ERRO]` for
  every login whose player closed the client (a password login's gRPC call, a token login's character read, the login
  screen's two reads), as `LOGIN_SERVICE_UNAVAILABLE` and `CHARACTER_LIST_LOAD_FAILED`. Fixed in 19342bfb
  (`serviceerrors.ClientLeft`: a request cancelled because its client left writes nothing; one past its deadline still
  does). Its adversarial review found the class's second trap: through gRPC the HTTP side's deadline mostly arrives as
  a cancel (27 of 40 calls), so "cancelled" alone would have hidden real stalls; a cancel within the deadline's last
  second counts as the deadline. Sweep: every error line the login server writes with a request's context (the gRPC
  login, the four reads after a login's answer, the login screen's two reads, the livestream's line). Open: the
  engine's own `[error]` for a refused game login (the tracker's "Findings (Astra 04 verify chat, round 3)" (1)).

### L18: Bugs in upstream files we override (2026-10-06, upstream code)

- **What happened:**
  - `death.lua`'s guild war code calls helpers declared below it (nil at call time) and quotes a value twice;
  - `reward_chest.lua:95` doesn't nil-check `Game.getOfflinePlayer`: one character that can't be loaded stops the boss
    loot for the rest;
  - `parsers.lua:161` tests an undefined `category`.
- **Why it got through:** we override these files for our own lines, and never read the rest of the function.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (3), (7), (9).
- **Fixed (the reward chest, 2026-10-06):** 5c1ab393 (C3). A participant who cannot be loaded is left out of the loot and
  of the Hall of Fame (a warning in the log), the others get theirs, and the boss's unique items' roll goes to the
  first participant actually rewarded. Test `deploy/tests/qs_scan_fixes.php` (fails on the old file).
- **Prevention:** when you override an upstream file, read the whole function, its callers and what it calls. Fix
  what's in your path, with a test, and record the rest (`CLAUDE.md` section 3). A luacheck setup will flag undefined
  globals like these.
- **Seen again** (2026-10-06, quest lane 2, P0-B): Ambassador Manop's `addMainItems` (OTServBR) tested `if not ret`
  on `player:addItemEx`, which answers a ReturnValue number (0 when it worked), so its backpack fallback never ran and a
  monk's first item was lost when its slot was taken. Fixed in our path with a test (`wotm_full`: the first items 0/3
  with the old file loaded, 3/3 after). Sweep: every `addItemEx` result in the datapack (17 uses); the only other one,
  `dawnport_vocation_trial.lua`, was fixed by quest lane 1 the same day. The adversarial review before the commit then
  found three more old bugs in the same NPC's dialogue (the level gate skipped for a seeker never invited, the
  Dawnport shrines set back to 0 by the invitation, a "yes" with nothing to do leaving the talk stuck), each fixed with
  a check in `wotm_full`: reading the whole callback, not only the lines we changed, would have found them first.
- **Seen again (2026-10-14, quest lane 2, Grave Danger GD3; caught before the commit):** a quest key's meaning changed
  without a search for its other readers. To let the Cobra Bastion's flames pass "only once" per Custodian kill (TibiaWiki),
  the first version set `GraveDanger.CustodianKilled` back to 0 at each pass; Quaid's den (`movements_quaidDen.lua`)
  and Scarlett's room (`cobra_bastion/actions_scarlett.lua`) read that key as "the Custodian is dead", so after a pass
  the den would have sent the player out. The adversarial review found it (its brief named section 3's "callers").
  Fixed: the kill stays set for good, and a new key (`GraveDanger.CustodianPass`) holds the one pass: each of his
  deaths sets it, the flames use it up; `gd3_cobra_ids` checks the den after a pass. Strengthened: before you change
  what a storage or KV key holds, search every reader of it (`server\data` and `server\data-otservbr-global` apart,
  the Quest Log catalogs, the tests); memory `canary-engine-pitfalls`.
- **Seen again (2026-10-15, the quality gate chat): undefined names in our overrides, now a check.** luacheck with Canary's and the datapack's generated globals (20ddb92b) left 364 undefined uses on 40 names. Real ones: Vascalir's mission 3 `npc` (our own NPC-017, 070a71b8, added the argument without the parameter: a Lua error for every early "yes"; fixed 061da10e) and chest 6093's `storage = keyAction` (a nil global: the silver key at every use; fixed d87f98b8); the rest recorded ("Findings (the quality gate chat)"). Strengthened: a new undefined name in a changed override fails `scripts\quality-gate.ps1` (its baseline holds today's).
### L19: The same tool traps cost time in chat after chat (2026-10-06, process)

- **What happened:** chats lost time, again and again, to the same traps:
  - `run.ps1` hangs when piped;
  - `powershell -File` passes `a,b` as one word;
  - `git commit -m` breaks on quotes;
  - a backslash-u escape in tool input becomes the character itself;
  - Canary's log dates have day and month swapped.
- **Fixed:** each trap is in memory (`tibiaot-project-basics`, `canary-engine-pitfalls`, `quest-bot-testing`).
- **Prevention:** read those memory notes before scripting. Add a new trap the day it costs you time (`CLAUDE.md`
  section 6, "After a task").
- **Seen again (2026-10-06, the client chat):** `powershell -File` also broke an argument holding double quotes, and the
  one-line staging command went on to commit without the record it should have staged (5e828ea0; its PATCHES row
  followed in 3a291509). The same chat had lost a file the same way earlier that night (a one-liner wrote an empty
  `keys-run.ps1` after an error). Prevention made stronger: a command line that writes, stages or commits checks
  `$LASTEXITCODE` after every native command and stops on non-zero. `$ErrorActionPreference = 'Stop'` is no substitute:
  it ignores native exit codes, and in PowerShell 5.1 it turns a native tool's stderr line under `*>` into a fatal
  error (it stopped a client build half-way the same night). Text with quotes goes to a script run in the same session
  (`& script.ps1 -Name '...'`), never through `powershell -File`.
- **Seen again (2026-10-07, C4):** two PowerShell traps in one night's test edits. A helper call
  `Rep 'a' '-- text' + "`n" + '...'` passed only its first string (the documented `F 'a' + $x` trap): a test's check
  line became a comment fragment and the test ran with one check fewer; found because that check's line was missing
  from the output. And a backtick before a `b` in a double-quoted string put a backspace character into a library
  comment (found by a scan of every changed file for control characters). Prevention: build replacement text in a
  variable first or use the Edit tool for multi-line code, and scan changed files for control characters before
  staging.
- **Seen again (2026-10-07, P0-C2):** a one-liner built its list of replacements as `@(@('a', 'd'))`: PowerShell
  flattened the single pair, and every "a" in three captains' files became "d" (the diff showed it; the files were
  restored from HEAD before anything else changed). Later a backtick in a double-quoted string turned `` `target` `` into a
  tab in a test comment (found by the control-character scan). Prevention: replacements go through PHP or the Edit tool;
  after a scripted replace, `git diff --stat` and the control-character scan before anything else.
- **Seen again** (2026-10-07, client chat 2): `build-otc.ps1` applied `deploy/ltc/cxx/*.diff` with `Sort-Object Name`,
  which ignores the hyphen: c10-* and c11-* came before c1-*, while `make-cxx-fix.ps1` makes each new fix on top of the
  lower numbers. Harmless while no two fixes changed the same file; a trap once c10 changed `connection.cpp` after c8.
  Fixed in the same commit: number order in both scripts (the build and its stage-only check apply all 11 in that
  order). Sweep: `deploy/canary/build-canary.ps1` (its fixes zero-padded, a01..j04: the same order either way) and
  `build-ltc.ps1` with `make-fix.ps1` (the Lua fixes by name in both: the same order); no other. And a variable trap
  the same night: PowerShell names ignore case, so a loop's `$r` overwrote the script's `$R` (caught at once, nothing
  ran). Strengthened: files applied in order are sorted by their number, never by name; memory `otclient-ltc` and
  `tibiaot-project-basics`.
- **Seen again (2026-10-07, S2):** `build-ltc.ps1 ... 2>&1 | Out-File` stopped at its wheel-art step: the PHP tool there prints "unpacked 14 of 985 files" on stderr, and the caller's `2>&1` made that line a fatal error under the script's own `Stop` (the trap below, from the caller's side). Prevention: start a script that sets `Stop` with `Start-Process` and its own output files (`-RedirectStandardOutput`, `-RedirectStandardError`), never through `2>&1` or `*>`. Made stronger: client chat 3 makes `build-ltc.ps1` safe from such callers (its part G, with a test that fails on the old script).
  - **Done (client chat 3, 2026-10-07, its commit "build-ltc.ps1 keeps building under a caller's 2>&1"):** `Continue`, with the exit codes kept, around the wheel-art tool and step 4e's LuaJIT tests; `package-run.ps1` builds the way such a caller does (`Invoke-Captured`: `& script 2>&1 | Out-File` under `Stop`). With the script before, that build stops (exit 1); with the new one `package-run.ps1` passes 33/33.
- **Seen again (2026-10-07, engine chat K):** PowerShell 5.1 strips the double quotes inside a native program's
  argument: four inline `ssh ubuntu@... '<command>'` lines with double quotes reached the VPS broken (each a failed
  remote command, nothing harmful). The scripts went over by scp and ran as `bash script.sh` instead (memory
  `vps-deploy-ops`). And the quest audit (5 seconds), run in a background shell as `... 2>&1 | Select-Object -Last 3`,
  had not ended after two hours (cause not found); started with `Start-Process` and output files it took seconds.
  Prevention: commands with quotes for another machine go in a script file; tools started from a script get
  `Start-Process` with output files, never a pipe.
- **Seen again (2026-10-08, quest lane 1):** `quest-regression.ps1` reads a test's run line from the header's first 25 lines (a header that grew lost it, and the runner stopped); a `Set-Location` in one PowerShell call moves the working folder for the next calls; PowerShell variable names ignore case (`$R` and `$r` are one). Memory `quest-bot-testing`.
- **Seen again (2026-10-08, the reward wall chat):** a Lunaris Client test build without `-Exe` got the OTClient
  release's exe and the test's steps never started (`rewardwall-run.ps1` now refuses such a client, 87b6a8dc: a check
  that blocks it); `run.ps1 -Server 2 -Restart` after a login-server change stopped server 2 and then could not sync it
  (the trap in memory quest-bot-testing, hit again; finding (15) of "Findings (the reward wall chat)" proposes the check
  before stopping); a run.ps1 call with `*>` hung my tool for 400 s when it started Canary (Canary inherited the
  handle); and the Grep tool on the folder `server` with a `*.lua` filter returned nothing, also for code that is
  there (two sweeps said "nothing calls it" wrongly): search `server\data` and `server\data-otservbr-global` apart
  (memory quest-bot-testing).
- **Seen again (2026-10-15, engine chat M):** the Grep tool rooted at `server` found nothing again, twice (the rat raid's zone "thais.rats"; the fire portals' item ids, so a record said "no Lua names" them until m27's second review read `forgotten_knowledge/movements_entrance_teleport.lua`). The trap is in memory `tibiaot-project-basics`; a memory note was not enough. Proposed to the owner: a hook that refuses a Grep rooted at `server\` (a check that blocks; it changes the session settings, so it is the owner's). The same day I told playtest chat A that `run.ps1 -Server 2` starts a stopped server 2 on its own exe: it runs `setup-server2.ps1 -Sync` at any start (run.ps1 34-45), which copies server 1's exe, so A's quest regression would have tested the build before; chat D read run.ps1 and caught it before any run. Memory `quest-bot-testing` said "-Restart" only (corrected); a start of server 2 that keeps its exe has no script of its own yet (the tests start canary.exe themselves): a candidate check that blocks, `run.ps1 -KeepExe`, for the chat that next changes the test tools.
- **Seen again (2026-10-08, quest lane 2, P0-F):** two runner traps. K1 (9c58a260) added the `km` row, whose tests'
  headers say `run.ps1 -Server 2 ...`; `quest-regression.ps1`'s header reader did not know `-Server`, so `-List` and
  every `-Only` run stopped at `km1_ogres` until 52ba5247 (the reward wall chat found it at 04:55): the runner itself was
  never run after the row was added, only `run.ps1`. Fixed in 52ba5247: the reader skips `-Server N`, and
  `tools_quest_regression_list.php` (in `tools-suite.ps1`) fails when `-List` stops or leaves out a row's test: a check
  that blocks. And twice (10:33, 11:05) I started `quest-regression.ps1 -Restart` with `Start-Process -Wait`, which also
  waits for the Canary that the restart starts: the first call ended only at the next stop; the second hung my tool past
  600 s and went to the background, where a time-limit kill could have taken server 2's Canary with it (I stopped the
  wrapper alone). Strengthened: the runner's header says it (`-PassThru | Wait-Process`, never `-Wait`; 864c153b,
  2026-10-14). Rule: after adding a runner row, run the runner's `-List` once.
- **Seen again (2026-10-21, the cloud steward for T2):** a test runner started from the Claude PowerShell tool with
  `Start-Process -RedirectStandardOutput` hung the tool call twice for 10 minutes: redirection turns handle inheritance
  on, so Canary and server 2's login server held the tool's own pipe. The memory note's "Start-Process + files" was
  not enough; it now says to start the wrapper with no redirection (memory `canary-pitfalls-build-tools-and-tests`).

### L20: The research's "deprecated" left a live quest out of the register (2026-10-06, quest research)

- **What happened:** the H1 research (`deploy/content-research/H1-quest-list.md`, its "removed/deprecated" list)
  read TibiaWiki's "deprecated" as "not in 15.11" and left four quests out of the register. One of them, the
  Sanctuary of the Lizard God Quest, is live in our version: it is deprecated only because Dawnport left the game in
  15.12. Its teleport bug had been fixed (Q1-005), but no batch owned the quest.
- **Why it got through:** a wrong idea of what the wiki's status means: "deprecated" is today's status, not the
  status at our version. Nobody checked the update that removed each quest against our 15.11 cutoff.
- **Fixed:** quest lane 1 (P0-A2) added the row to `deploy/quests/QUEST-REGISTER.md` and verified the quest
  (`dp3_sanctuary`, `q1005_lizard_god`), and added a dated correction to the research list.
- **Prevention:** before content is dropped as removed, find the update that removed it and compare it with 15.11
  (memory `quests-and-content-plan`).
- **Sweep:** the list's three other quests, checked on TibiaWiki on 2026-10-06:
  - The Beginning Quest: gone since the Summer Update 2008;
  - the Torch Quest: gone since the Summer Update 2011;
  - the Magic Sword Quest: an early Mintwallin quest (before 5.1). TibiaWiki gives no removal date; its entrance now
    holds a monument to the quest. Taken as gone long before 15.11, but not proven by a date.

### L21: A new bonus doubled one the datapack already gave (2026-10-06, Lua and game rules)

- **What happened:** engine chat J built the daily reward streak's day-4 stamina and day-7 soul on Resting Areas
  (`data/scripts/eventcallbacks/player/tibiaot_resting_bonuses.lua`, 61d5a280, D83 (3)) believing Canary never gave
  them. Canary does, with Lua timers started at every login and claim (`Player.loadDailyRewardBonuses` in
  `data/libs/functions/player.lua`; `RegenStamina`, `RegenSoul` in `data/libs/systems/daily_reward.lua`), on every
  protection-zone square. On a resting area a day-7 player would have gained soul twice as fast. The stamina would
  also have stacked with our own `staminaPz` refill. Found while writing the records, before the install.
- **Why it got through:** the search for an existing implementation covered the engine (C++) and the tooltip, not
  the datapack's libs; the test called the new script's tick directly, with a bot whose streak was 0 at login, so
  Canary's timers never started in it.
- **Fixed:** cacb8341: with the Resting Areas the script overrides `Player.loadDailyRewardBonuses` (no timer starts,
  a running one stops), the stamina waits while `staminaPz` is on (to confirm with the owner). Test
  `j04_resting_bonuses`: the script before 19/20 (Canary's timer started), after 20/20.
- **Prevention:** before adding a game effect (regeneration, rates, rewards, bonuses), search `deploy/config-settings.lua`,
  `deploy/PATCHES.md` "Launch changes", the datapack (libs, scripts, modules: the effect's constants, e.g.
  `DAILY_REWARD_SOUL_REGENERATION`) and the engine for one that already gives it; test through the real start path
  (here the login's `loadDailyRewardBonuses`), not only the new function. Memory `canary-engine-pitfalls`.
- **Sweep:** the other effects of the same work: health and mana in protection zones come only from the engine's
  `ConditionRegeneration` (no Lua source found); stamina online also comes from `staminaPz` (`data/global.lua`
  `addStamina`, premium), now not stacked; soul outside kills only from the timers above (`addSoul` callers checked).

### L22: A records edit merged two tracker rows into one line (2026-10-05, records)

- **What happened:** engine chat J's records commit 1c42e0b5 added the row "Findings (engine chat J, 2026-10-05)" to
  `deploy/LAUNCH-PLAN.md` with `tools/git-stage-rows.php`; the replacement text ended without the line break and the
  next row's leading `| `, so that row and "Findings (C1 Almanac design chat, ...)" became one line (one row with
  ten cells) for a day.
- **Why it got through:** nobody read the staged records diff line by line; the tool checks that each old text occurs
  once, not that a table stays a table.
- **Fixed:** split again with the j-series records (same chat).
- **Prevention:** read your own records diff (`git diff --cached`) before the commit (CLAUDE.md section 5); when a
  replacement inserts a table row before another, end it with `|`, a line break and the next row's `| `. A table check
  in the quality gate (every row of a table has its header's column count) would block it.
- **Sweep (2026-10-06):** a cell-count check of every table row against its header (a scratch script) over
  `deploy/LAUNCH-PLAN.md`, `PATCHES.md`, `TEAM-BOARD.md` and `LESSONS.md`: this row (10 cells, header 5) and 8 rows of
  other chats with another count (LAUNCH-PLAN D56, D57 and lines 336, 578; PATCHES lines 36, 571, 572, 784). Each looked
  at: a missing or extra cell, or a `|` or backtick inside a cell; none is a merged row. Left to their chats and the
  review night.
- **Now a check that blocks (the quality gate chat, 2026-10-15):** `scripts\quality-gate.ps1` checks that every table row of `LAUNCH-PLAN.md`, `PATCHES.md`, `LESSONS.md` and `TEAM-BOARD.md` has its header's cell count (pipes in code spans and escaped ones do not split; 7c3e1f6b, mutations 17-18). The 11 rows this lesson's sweep left to their chats are its known lines.
### L23: A split commit put code inside another function (2026-10-06, git tooling)

- **What happened:** the C3 Almanac chat committed step 8 (e8bd0e8c) with `tools/git-stage-hunks.php`, staging only
  step 8's hunks of `data/libs/systems/moon_hunts.lua` while step 9's stayed unstaged. The committed file had
  `MoonHunts.addMarks` inside `MH.lookText` (both copies); the working files, and so the server and every test, were
  right.
- **Why it got through:** the tool hands git zero-context hunks (`git apply --unidiff-zero`), which places a pure
  insertion by its new-side line number. That number counted the skipped hunks' lines, so a kept insertion after a
  skipped one landed that many lines too far. Nobody compared the committed file with the working file.
- **Fixed:** dbddddc7 (the right file, and the tool now moves each kept hunk back by the lines the skipped hunks
  add), tested in a scratch repository (the old tool put both insertions 3 lines late, the new one in place).
- **Prevention:** after any split commit, compare `git show HEAD:<file>` with the working file (only the expected
  hunks may differ); memory `quest-bot-testing`.
- **Sweep:** the C3 chat's split commits (e8bd0e8c, dbddddc7, 5c1ab393) checked file by file: only `moon_hunts.lua` in
  e8bd0e8c was wrong. Other chats' split commits made with the old tool were not checked: their owners compare the
  files they split (tracker row "Findings (C3 Almanac build chat)" (6)).

### L24: A walk test went through walls: `Creature:move(direction)` skips the square's checks (2026-10-06, tests)

- **What happened:** the first `deploy/tests/wotm_map.lua` walked Bot Tester 1 along the two repaired ways to The Way of
  the Monk's shrines with `bot:move(direction)`, to prove them open. Canary's binding moves with `FLAG_NOLIMIT`
  (`creature_functions.cpp:1057`), and `Tile::queryAdd` answers "possible" at once for that flag (`tile.cpp:598`): the
  walk would have passed a wall that still stood, so it proved nothing about the way.
- **Why it got through:** a wrong idea of how Canary behaves: the name says "move", but it isn't a player's step (a
  player walks through `internalMoveCreature(direction, FLAG_IGNOREFIELDDAMAGE)`, which asks the square).
- **Fixed:** in P0-B's quest commit: each step first asks the square `Tile:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE)` and
  stops on a refusal, then moves with that flag (`walkRoute`; `wotm_map` 16/16). The levitates were already the spell's
  own code, and they caught two route mistakes of the first version.
- **Prevention:** memory `canary-engine-pitfalls` (what `Creature:move(direction)` skips); a test that must prove a way
  open asks the square first.
- **Sweep:** `:move(DIRECTION...)` and `:move(direction)` in `deploy/tests`: five other tests (`al0_map.lua:317-320`,
  `al5c_inner_hall.lua:175`, `iod4_gate_seer.lua:29`, `iod6_cellars.lua:121`, `vdt4_sabotage.lua:66`) use it to set off
  stairs and step-in events, not to prove a square open, so none reports a wrong result; recorded as LAUNCH-PLAN
  finding (56) for their chats.

### L25: Two chats took the same record number (2026-10-06, records)

- **What happened:** three clashes between 01:28 and 02:29:
  - **Lessons:** engine chat J took L21 and L22 at 01:28 while the C3 chat was writing its lesson as L21. C3 moved its
    lesson to L23 (6a9837c4).
  - **Findings in the Quests section's shared series:** quest lane 1 took (49)-(52) at 01:06 (dcacb9f7). J used
    (49)-(55) at 01:28 (9f156b48) and (56)-(57) at 02:28 (6e9bbc75). Quest lane 2 used (53)-(56) at 02:29 (f854b038).
    So "(51)" meant two different findings, and (53)-(56) did too.
  - **Lesson L21 again:** quest lane 2 wrote its lesson as L21 at 02:29, though J's L21 had been in HEAD since 01:28.
  - **The chat that found it made it worse for a few minutes:** it proposed new numbers twice, each time from a read a
    few minutes old. Both proposals were already taken when they arrived, and the messages crossed.
- **Why it got through:**
  - each chat took "the next number" from its own earlier read of a shared file, and nothing checked at commit time;
  - the Quests section numbers its findings as one series across several rows, so each chat continued from its own
    row's last number;
  - the team rules (D85) had no rule for numbers.
- **Fixed:**
  - C3: 6a9837c4 (L23);
  - J: 52f9af59 (its findings moved to (58)-(66), with a dated note in its row; (57) left unused);
  - quest lane 2: 27180962 (its lesson moved to L24; its findings keep (53)-(56));
  - quest lane 1 kept (49)-(52), the first claim.
- **Prevention:**
  - **a check:** `tools/records-check.php` reports any D, lesson or finding number used twice. On the files as of
    02:29 it reports all ten clashes; on the files after the fixes, none;
  - **the rule:** `CLAUDE.md` section 2, "Numbered records":
    - the number comes from the file as it is right before staging, never from an earlier read;
    - the check runs before and after the commit;
    - the later chat renumbers its own lines and their references;
    - one proposal at a time, after a fresh read;
  - **the quality gate:** the review night runs the check.
- **Sweep (2026-10-06, 02:35):**
  - D1-D85: each used once;
  - L01-L24: each used once, each with its entry;
  - every section's findings rows: the Quests section's shared series uses no number twice, and the other rows count
    from (1), each as its own list.
- **Seen again (2026-10-07, engine chat K):** not a clash but a blind spot of the check. A struck finding written
  `(N) ~~**head** rest~~` hides `(N) **` from `tools/records-check.php`, which finds a finding by `(N) **`. Engine chat
  K's records commit eba93027 struck Astra 04's (1) that way: the check then took that row as starting at (2), part of a
  shared series, and reported a clash with Phase 5 chat 1's (9); and its strikes of engine chat J's (58), (60), (62),
  (63) dropped out of the check's view (they could have been taken again unnoticed). Fixed in 7b567f86 (written
  `(N) **~~head~~** ~~rest~~`, the same text). Other rows strike the same way (Astra 04's (3) and (16), among others).
  Prevention: strike a numbered finding as `(N) **~~head~~** ~~rest~~`; stronger: `records-check.php` also reads
  `(N) ~~**` as a finding (the review night, or the next chat that changes the tool).
- **Seen again (2026-10-15, engine chat M):** the same strike. Engine chat M's records commit b2f0ee33 struck engine
  chat K's (1) as `(N) ~~**head**~~`: K's row seemed to start at (2), joined Phase 6's shared series, and the check
  reported 11 clashes with the quality review's row that were not there; five more of its strikes left the check's
  view. Why it got through: the form was a rule in this lesson, not a check, and the check ran before the edits and
  after the commit, never on the edited files before the commit. Fixed in da5b9d0e (the six strikes written
  `(N) **~~head~~**`, the same text). Prevention, now a check: `records-check.php` reads `(N) ~~**` as a finding too
  (test `deploy/tests/tools_records_check.php` in `tools-suite.ps1`; on the old check 3 of its 6 checks fail). The
  check runs on the edited files right before the commit, and again after it. Sweep: 23 more strikes in the tracker
  are written `(N) ~~**`; the check now reads them all, and no number is used twice.
- **The gate runs it (the quality gate chat, 2026-10-15):** `scripts\quality-gate.ps1` runs `records-check.php` first (7c3e1f6b): the index's "the quality gate" is true now.
### L26: Nobody could type into our new login screen (2026-10-05, Lunaris Client)

- **What happened:** the login screen we built (c5e24bd5) and its character list (1997ad69) were marked
  `focusable: false`. OTClient sends each key from the root down a chain of focused, visible widgets only, so no key
  ever reached the e-mail or password field, and the hidden OTClient window behind ours kept the focus. The owner could
  not log in with the client we gave them (cause and proof: `deploy/CLIENT-DEEP-DIVE.md` part A).
- **Why it got through:** no test of that kind. Every client test signed in by script: it set the fields' text and
  called the login, so none ever pressed a key.
- **Fixed:** 1e1666aa (the screens take the focus, only the fields and the list can hold it), with the real-keys test
  `deploy/ltc/feasibility/keys-run.ps1`.
- **Prevention:** client UI is tested with real Windows input (`feasibility/real-input.ps1`: keys with Shift, Ctrl and
  Alt really held, clicks, right-clicks, the wheel, drags): keys-run (the login screen and the character list) and
  deep-run (every part, `-Part login|game|cancel`). Memory `otclient-ltc` ("Real input").
- **Sweep:** every `focusable: false` in our client overlay (2026-10-06): the login screen's decorations (screen.lua,
  by `keysOnly`), the wheel's canvas parts (wheel_canvas.lua, wheel_styles.otui) and the `LunarisPanel` style, used
  only by OTClient's hidden bottom-menu panels: none holds a text field. The deep check typed into every text field a
  player uses (chat, the private channel's name, Bestiary, Store, Market, the Helper's two fields, the action bar's
  spell search, the problem report, Report Player, the bug report): the keys reached each one.

### L27: Enter on our character list cancelled the login it started (2026-10-06, Lunaris Client)

- **What happened:** our list started the game login on Enter's key DOWN (1997ad69; reachable only since L26's fix).
  A key comes as a down and then a press: the press went to OTClient's "Connecting to game server..." box, whose Enter
  is Cancel, so every Enter login was cancelled at once. That cancel then froze the client for good through an
  OTClient bug (c8: a cancelled connection's lookup ran on a destroyed object, inside the task that runs all Lua). The
  first fix (enter on the press) still had holes, found by two adversarial reviews: a box that closed on the down
  (What's New) left its press to the screen below, which signed in or entered the game; a held Enter's repeats entered,
  cancelled and entered again (32 logins in 1.5 s); and, after that fix, a held Enter still cancelled the login it
  started, because OTClient's own windows (the "Connecting" box among them) took a held key's repeats as Enter.
- **Why it got through:** no test entered the game with a real Enter key (keys-run stops at the list on purpose, the
  suites enter by script); a wrong idea of OTClient's key events (one event per key; in fact a down, a press, and more
  presses every ~30 ms once the key has been down half a second); and the first held-Enter test counted the logins
  instead of making one, so the box that a real login opens never appeared.
- **Fixed:** c50d3c51 (c8, the freeze, test `deep-run.ps1 -Part cancel`: the old exe froze every time); 4454ee1d
  (the list and the login fields act only on a whole key press: its down and its press on the same part, no repeat;
  What's New closes on the press); c42d89c7 (`window-key-repeat.diff`: windows act on a key's own press only). Tests
  `deep-run.ps1 -Part login` (What's New and Enter: nothing more; Enter held on a real login that never gets an answer:
  one login, still connecting; the builds before: 1, 1 and 32 logins, and both boxes gone) and `-Part game` (Enter
  enters the game).
- **Prevention:** an action that opens or closes a box acts on the key PRESS and ignores repeats (autoRepeatTicks > 0);
  a part that acts on a press checks that it took the down too. A test of what a key does lets the real action run (a
  login sent to a port that never answers keeps its box up) rather than counting calls. deep-run's game part enters
  with the real Enter key. Memory `otclient-ltc` ("key down vs press", "freeze signature").
- **Sweep:** every `onKeyDown`/`onKeyPress` in our overlay that acts on Enter or Escape (2026-10-06): the login fields,
  the character list and What's New (fixed); the Helper's "Change Key" (it ended on the key's down and let go of the
  keyboard, so Escape's press closed the Helper: fixed in 5e828ea0); the Helper's ignore list (on the press; a
  repeat finds the field empty: harmless); and the wheel's preset-name dialog (`wheel_presets.lua` 229: its Enter on
  the down closes the dialog, and the press then reaches the wheel window, which has no Enter action: harmless, left
  as built).

### L28: A button called another module's local function (2026-10-05, Lunaris Client)

- **What happened:** the login screen's sound button (c5e24bd5) called `modules.client_options.toggleOption`, which is
  a `local function` inside that module: nil, so the button never did anything, and nobody noticed for a day. What's New
  did nothing in a build without release notes (the owner's copy).
- **Why it got through:** no test clicked the buttons; the screen was checked by pictures, where a dead button looks
  like a live one.
- **Fixed:** 0f46d7cd, with `deep-run.ps1 -Part login` (every control of the login screen and the character list
  clicked, its effect checked: 40/43 before the fix, 43/43 after).
- **Prevention:** a control is tested by clicking it and checking what it does, not by its picture (deep-run); a call
  into another module uses only what that module exports (`modules.<name>.<global>`), or it is guarded and logged.
- **Sweep:** every `modules.<name>.<function>` our overlay calls (10 pairs) and our fix diffs add (15 pairs), checked by
  script against the built modules (2026-10-06): each is a module global.

### L29: A new layout checked only at the sizes it was built at (2026-10-06, Lunaris Client)

- **What happened:** the character preview we added (fa38bacc) was checked at 1280 x 800 and 2560 x 1400; at 1020 x 644,
  the smallest window the client allows, its name and "Daily Reward Ready" were cut with "...".
- **Why it got through:** the smallest supported size was not in the check list for a new layout.
- **Fixed:** 4454ee1d (the preview's text takes the next smaller size when it would not fit, and the character's
  slot is as wide as it draws); deep-run's login part checks that the preview shows the whole name and reward line
  (at 1020 x 644 it failed on the code before: negative control).
- **Prevention:** every new or changed screen is checked at 1020 x 644 as well as 1280 x 800 and a large size, by test,
  not only by eye.
- **Sweep:** the login screen, the character list and the launch screen (What's New) at 1020 x 644: no other cut text;
  What's New pages itself (1 of 2).
- **Seen again** (2026-10-07, client chat 2): c11 laid the minimap's static map from a corner that was right at zoom 0
  and above, where the deep check looked (zooms 0 and 2). Below zoom 0 it was a pixel off the seen squares at every
  other camera step (the minimap allows -5 to 5). The c11 review found it by working the arithmetic through every zoom,
  before any commit. Fixed in the same commit (`Minimap::getCameraCorner`); `deep_minimap.lua` 3c checks zoom -1: when
  the camera moves a square right and down, the static map must move by the same pixels as the seen squares (the old
  exe: (-1,0) against (0,-1)). Strengthened: a fix of where something is drawn checks the whole range of its inputs
  (every zoom or size, odd and even positions), by working the arithmetic through or by a test at both ends.
- **Seen again** (2026-10-07, client chat 2): a check of the Latest News card looked for a phrase in the card's excerpt
  that only reaches the card at some widths. It passed at 1020 x 644 and 2400 x 1300 and failed at 1280 x 800, where the
  excerpt ends two words earlier (nine test posts). The card was right; the check now reads the post's words as the
  card holds them and checks that no "&...;" is left on the card. Strengthened: a text check reads the data the widget
  shows, not a cut that depends on the window's size.

### L30: A guard listed what we knew breaks a format, not what the format keeps (2026-10-06, Lunaris Client)

- **What happened:** a Helper preset's name is a tag in OTClient's settings file. Our first fix (5c32d19f) refused a
  ":" and a leading "-" or "/", the cases the wheel review named; the adversarial review then found that a leading "#"
  (a comment to the parser) broke the whole settings file at the next start, all presets and options with it.
- **Why it got through:** the guard was a list of known bad characters, checked only against the parser lines we had
  read for those cases.
- **Fixed:** 4454ee1d: a name starts with a letter or a digit (Latin-1 letters too) and has no ":"; test
  `deploy/ltc/feasibility/preset_name_test.lua` (the code before saved "#1").
- **Prevention:** text that becomes part of a file's structure (a tag, a key, a path) is checked against what the
  format allows (a list of allowed characters), not against the characters known to break it.
- **Sweep:** every `g_settings.set`/`setNode` in our overlay (2026-10-06): fixed names, the Helper's per-character
  keys `<world>/<character>` (names the server allows start with a letter and have no ":"), and the wheel's preset
  names, kept as values under numbered tags with the prefix `n:` (`wheel_presets.lua`); only the Helper's preset names
  were typed text used as tags.

### L31: Tests passed for the wrong reason (2026-10-07, tests and tooling)

- **What happened:** the S1 pipeline's rollback test (`TestInstallRollsBack`, `tools/boss-sprites`) gave install a
  folder where a file was expected. Install refused it at its first check, before any write, so the test passed while
  nothing was ever rolled back. The uninstall-order test did the same, and three more passed through another check
  than the one they named (a missing source caught by the race check, a wrong catalog name by the assets.json hash, a
  file given as `-out` by an earlier read error). All were found before the first commit.
- **Why it got through:** new code has no old version to run a test against (CLAUDE.md section 4's method), and each
  test only asked "did it fail?", not "where?".
- **Fixed:** 41b5e48a. The failures now happen part-way, after every check has passed (a read-only file makes the write
  itself fail, or a test hook stops the run between two writes), and each test checks its own check's message.
  `tools/boss-sprites/mutation-check.php` breaks each of the tool's 46 checks on purpose, one at a time, and its test
  must then fail: 46 of 46.
- **Prevention:** for new code, break each check on purpose once and see its test fail; keep the list of those breaks
  with the tool and run it after any change to a check. A failure-path test makes the failure happen where it says it
  does, and checks the message, not just "an error". Proposed for `deploy/QUALITY-STANDARDS.md`'s test methods (for
  the rules' owner to decide).
- **Sweep:** our other Go tests (the login server's, `deploy/login-server-overrides/src`, 10 files): none checks only
  that an error happened (no `err == nil {` in them). Lua and PHP tests were not swept (another shape; left to the
  review nights).
- **Seen again** (2026-10-07, client chat 2): c11's colour-rule check first put a marble pillar in the character's
  sight. A pillar is a "bottom" thing, which OTClient 4.1 already drew, so the check would have passed without the
  rule's half of the fix. The adversarial review found it before any run. The scene now puts down a wooden railing (a
  plain item with an automap colour, which the old rule left out), chosen with `tools/minimapgen`'s ITEMS mode, and
  the build with only the Lua fix failed the check (the negative control). Strengthened: before a test runs, name what
  differs between the old and the new code, and check that the test's data has it.
- **Seen again (2026-10-08, quest lane 1, P0-G):** `rs4_walls` stopped at its first check on the old code (the functions it named did not exist yet), a fail-first that proved nothing. Each part now runs in its own pcall, and the old code failed 15 checks across every part (memory `quest-bot-testing`).
- **Seen again** (2026-10-08, the Astra 04 round-3 verify chat): `twowin-run.ps1` step 13's copy check ran right after a
  poll whose condition the old build's first forget had already met, before its second forget reached the server, so
  the old build passed a check it fails (its copy alarm is in the login server's log a moment later). Found by running
  the build before (the negative control). Fixed in e41fe9f4: a check that something did not happen waits 3 s first
  (`Wait-Settle`), never a poll; the old build then failed 6. Strengthened: a poll can only wait for something to
  happen; before a check that nothing happened, give the last request its time. (Also A-15's review: a check failed on
  the old pages because the browser had been logged out, not for the reason it named: a re-login before it, dbc0f0d0.)
- **Seen again** (2026-10-14, engine chat M): `em01_add_stack`'s first version passed only because its cleanup took
  the store inbox away (the engine then had no "room for anything" to count), A9 and A10 passed on the exe before
  because the second stack merged into the first while the test built it, and D5's "everything full" bag had a free
  slot. Found by the adversarial review and by running each case on the exe before. Strengthened: the test helpers
  keep the store inbox (`EM.clear`), build stacks with FLAG_IGNOREAUTOSTACK, and each setup checks its own state.

### L32: A test fed the code values the engine never sends (2026-10-07, tests and Canary)

- **What happened:** the Phase Regalia's share rule counts damage taken once the team's total reaches 5% of the boss's
  health. `pr8_drop` built its participants with positive damage taken, but Canary hands a health-change event the
  damage negative (`game.cpp` `combatChangeHealth` fires the events before its `std::abs`), so in a real fight the total
  never reached the floor and a tank could never roll. Two adversarial reviews and all 33 checks passed; a third review
  found it by reading the engine.
- **Why it got through:** the test made up the reward chest's records instead of producing them through the engine, and
  nobody checked the sign an event gets. Code ported from TFS, which passes damage positive, has the same blind spot.
- **Fixed:** 441f9327. `PhaseRegalia.shareOf` takes each part as a size; `pr8_drop` makes a real hit (a rat plays the
  boss) and a real heal through the chest's own event: the hit arrives as -29.
- **Prevention:** a test of code that reads engine-made data produces that data through the engine at least once (a
  real hit, a real heal, a real kill, a real login), or cites the engine line that gives its shape; the sign is in
  memory `canary-engine-pitfalls`.
- **Sweep:** the datapack's readers of `damageIn` (only the chest's loot score: negative over negative, so right) and
  every health-change handler that tests the damage's sign: six lines in OTServBR quest scripts assume positive damage
  (Soul War, Cults of Tibia, `shared_life.lua`): tracker row "Findings (C4 Phase Regalia chat)" (12), for the quests'
  chats to check with a real hit.
- Seen again: 2026-10-07 (the onHealthChange chat): the sweep above looked for sign tests (`> 0`) only and missed nine
  live handlers that add, subtract or heal with the damage (Grave Danger, The Dream Courts, Forgotten Knowledge, Cradle
  of Monsters, the Primal Ordeal) and two that nothing registers; all 48 handlers are read now. The six fixed in
  86cf0c44 (test `hc1_damage_sign`: real hits through the engine). Stronger prevention: the quest audit's check
  `pitfall-damage-sign` (952c9da0) reports any handler that reads damage as positive; the nine wait in its baseline
  (tracker row "Findings (onHealthChange chat)" (1)).

### L33: Remember Me was tested one step at a time (2026-10-07, login server)

- **What happened:** the Remember Me tokens (client launch chat, 2026-10-04) kept only the token a device had and the
  one it replaced. A thief who used a copied token twice left no trace of it, and the owner's next use was answered as
  merely invalid (Astra 04 A-01). A token login committed its new token, then made its game session: a copy check or
  Log Out Everywhere landing between the two left that login a 24-hour session (A-02), and a failure between them left
  the client a replaced token that looked copied two minutes later (A-05's review). Log Out Everywhere ignored a
  deadlock with a token login and still said everything ended (A-02's review). A live test's expected message had gone
  stale for two days (`login-session-check.php`), and no runner ran it.
- **Why it got through:** no test of that kind. The Go tests mocked one SQL step at a time and the live test used each
  token once; nothing ran a chain (T0 -> T1 -> T2, then T0), a revocation landing mid-login, or a failure between two
  steps on the real database.
- **Fixed:** c2a424c1 (A-01; `restore.sh` empties sessions and devices after a restore), 1effcb20 (A-02), e2f76edd
  (Log Out Everywhere), 9102e0a7 (the token is replaced only once the login is ready), 983006bb (the stale check);
  runner `deploy/tests/login-suite.ps1`.
- **Prevention:** a token, key or session lifecycle is tested as chains on the real database: issue, use, use again,
  an old token after two or more uses, a revocation while a use is held at its last step (a second connection holds
  the row; `p5_astra04.php` A-02 shows how), a failure between two steps, a restore. Such tests go into the area's
  runner. Proposed for `deploy/QUALITY-STANDARDS.md`'s test methods (for the rules' owner to decide).
- **Sweep:** the website's other one-time secrets (reset codes and recovery keys: Astra 03 A-04 and L03's fixes, each
  with a race test); its game-login revocation (`GameLogins::endAll`: covered by A-02's check, its own deadlock fixed in
  e2f76edd); the client's Forget This Device (A-04: client chat 2's part F).
- **Seen again** (2026-10-07, the Astra 04 round-2 verify chat): Astra's round 2 found two more gaps in the same
  lifecycle. A-08: Forget This Device deleted the device's row, and with it the chain A-01's copy check needs, so a
  thief who forgot the stolen device kept its game session and erased the evidence. A-11 (round 1's own tracker item
  (6)): a session that failed after the token's commit left the client a replaced token. Why it got through: round 1's
  chains covered uses, a revocation during a use and a failure between two steps, but not every way a row ends: a
  forget is a revocation that removes the evidence a later check needs. Fixed: c9df6911 (D94: an ended device keeps a
  24-hour mark; an older token is a copy at a login, as a forget, and in the grace once the device has ended),
  98c68c2e (A-11: one commit), 4aa2311d (B-09). Strengthened: a lifecycle's chains include every way its rows end (a
  forget, an expiry, a password change, the cap's eviction, the prune), each followed by an older token at every way
  in (a login, a forget, the grace); `p5_astra04_r2.php` runs them in `login-suite.ps1`. Sweep: the website's
  revocations (Log Out Everywhere, the password pages) end the sessions with the devices (A-09's report fixed in
  029c1328); the case left open is the tracker's round-2 row (1).
- **Seen again** (2026-10-08, the Astra 04 round-3 verify chat): Astra found two more gaps. B-10: the cap's eviction,
  named in the strengthening above, took a thief's mark at the owner's own password login before the client sent its
  old token as a forget, so the thief kept the game session. A-12: a request read its time before it waited for the
  device's row, so a forget that landed during the wait was judged as if it had not (lesson L65). Why it got through:
  the cap was checked by reading, never run as a chain with the forget after it, and no test held a request at its first
  lock wait. Fixed: a40cf749 (the owner's "Close both": marks never count, at most 20 kept; the forget of a replaced
  token ends its replacement's game session), 9710d767. Strengthened: each way a row ends runs as a chain with every
  later request that can still name it, and a request is held at its first lock as well as its last
  (`p5_astra04_r3.php`, in `login-suite.ps1`).

### L34: A limit counted another identity than the database matched (2026-10-07, login server)

- **What happened:** the login server's failed-login limits keyed an account by the e-mail as typed (lower case,
  trimmed), but `accounts.email` and `name` are `utf8mb3_general_ci`, which matches "héro@..." to "hero@...". Every
  accent or invisible variant was a new account to the limits and the same account to the password check, so the
  per-account and account-wide budgets could be bypassed (Astra 04 X-02, our find). The same limiter checked only
  finished failures, so attempts that overlapped all passed before any was counted (A-03: L03's class, in memory).
- **Why it got through:** a wrong idea of how MariaDB compares strings (its `general_ci` collations fold accents, case
  and trailing spaces), and no test sent a variant of a real account's e-mail, or two attempts at once.
- **Fixed:** e8314062 and 845133bb (the login server takes printable ASCII only, as the website makes them, and gives
  the password check the trimmed e-mail the limits count), 20a0ae57 (attempts hold room until counted).
- **Prevention:** a limit's key is the identity the database matches, normalized the same way (case, collation,
  trimming), and input the database would fold is refused where the data never holds it. A limit that counts after
  the work reserves room before it. Proposed for `deploy/QUALITY-STANDARDS.md` (for the rules' owner to decide); memory
  `canary-engine-pitfalls` (MariaDB's `general_ci` folds accents).
- **Sweep:** the website's login lock counts by address (`RateLimit`, Astra 03 X-02), so an accent buys nothing there;
  the login server's known addresses use the same key as its limits (fixed with it). Left open (tracker, Low): an
  account's e-mail and its account name are two keys for one account (twice the tries).

### L35: Revocations locked the whole sessions table (2026-10-07, database)

- **What happened:** our code deletes an account's game sessions by `account_id` (the copy check, Log Out Everywhere,
  every password change; 2026-10-04), but Canary's `account_sessions` has an index on `id` only. In REPEATABLE READ
  such a DELETE scans the table and locks every row it reads until it commits, so each revocation held up every other
  account's session insert, and the copy check's transaction held them until its commit (Astra 04 X-03, our find).
- **Why it got through:** we took for granted that Canary's table had the index our statements need; nobody ran
  EXPLAIN on them, and no test held a revocation open while another account logged in.
- **Fixed:** 1effcb20: the login server makes the index at its start, online, giving up after 2 seconds on a busy
  table; `p5_astra04.php` X-03 proves both sides on a scratch copy of the table.
- **Prevention:** every WHERE we add on a table we didn't make gets an EXPLAIN in its test (the key it uses), and a
  missing index is made online (`ALGORITHM = INPLACE LOCK = NONE`, a short `lock_wait_timeout`) by the code that needs
  it, and by the bootstrap or the installer where they make the table. Proposed for `CLAUDE.md`'s database rules ("every
  DELETE or locking read has an index too, hot path or not": for the owner to decide).
- **Sweep:** our statements on `account_sessions` and `lunaris_login_tokens`: by `id` (the primary key), by
  `account_id` (now indexed), by `chain` and `previous_id` (indexed); the website's counts by `account_id` and
  `expires` use the new index. Found: the hourly prune (`DELETE ... WHERE expires < ?` on both tables) has no index
  (tracker, Low: delete by primary key from a lock-free read). Not swept: other areas' statements (an EXPLAIN check over
  a list of statements in the quality gate is proposed).

### L36: A filter was built from the client's code, not its traffic (2026-10-07, login server)

- **What happened:** A-07's first fix (709e89a8) refused any request with an `Origin` header, on the belief that
  neither game client sends one. The Standard Client's requests had been recorded live; the Lunaris Client's were read
  from its own code (`protocolhttp.cpp` sets four headers). But its HTTP library, IXWebSocket, adds `Origin:
  <scheme>://<host>:<port>` of the request's own address to every request (`IXHttpClient.cpp:212-216`). Installed on
  8088 at 03:46, the build refused every Lunaris Client request (the login screen's data, logins, problem reports);
  client chat 2's deep-run login found it at 03:51, and 8088 was back on the build before at 03:55 (its exe had been
  kept).
- **Why it got through:** a wrong idea of what the client sends (its code was read, not its library), and every check
  before the install signed in with PHP (`p5_astra04.php`, `login-session-check.php`) or replayed the Standard
  Client's recorded headers: no real Lunaris Client logged in to the new build before it went on the shared server.
  The Go test's "Lunaris Client" header set came from the same reading, so it agreed with the mistake.
- **Fixed:** 644d7c9a (`Sec-Fetch-Site` marks a current browser's page; the Go test and `p5_astra04.php` send the
  client's headers as its code and its library write them, and both fail on the build before), then aa26c8c1 (from
  its review: an Origin of another host, or "null", marks an older browser's page; the client's names its own host).
  The prevention at once: a real Lunaris Client login passed on aa26c8c1 (client chat 2's deep-run, 83 of 83, against
  a test copy) before the second install, on 8088 at 06:13. The rollback took one step because the exe before was kept
  beside the new one.
- **Prevention:** a check on what clients send is tested against each client's recorded requests (a capture, or the
  source of the library that writes them), never against a header list written from the client's own code. A
  login-server install ends with a real Lunaris Client login (`deploy\ltc\feasibility\deep-run.ps1 -Part login`, agreed
  with the client chat) before its "done" message, and the exe before stays beside it for a rollback. Proposed for
  `deploy/QUALITY-STANDARDS.md` (for the rules' owner to decide); memory `otclient-ltc` (IXWebSocket adds Origin,
  Accept and a User-Agent).
- **Sweep:** the login server's other checks on what a client sends: the e-mail's characters (X-02: both clients send
  what the player typed, and the website makes ASCII-only e-mails and names), the body cap (8 KiB, older) and the
  forwarded headers (trusted from loopback only). None depends on a header a client library adds.

### L37: A boss sprite passed our checks and looked right, yet stood across two squares (2026-10-07, boss art)

- **What happened:** Antirra Grayhound's first finished set (ee3f0de8) passed `boss-sprites art check` with 0 warnings
  and looked right to the S1b chat beside real bosses at 1x and 2x. An independent art review (a reviewer subagent
  measuring against the lich, Megalomania and Vladrukh) found that it:
  - stood on a 32-40 px base from x 23 (real tall bosses stand on about 22 px, on their own square, x 39-62);
  - had profiles 24% smaller than its front;
  - used four different leans, so her posture jumped when she turned;
  - had a north walk that hid her only accent for half a step;
  - had a back view without a head and a blackened staff;
  - came with an effect that looked like a targeting reticle.

  Nothing had shipped: the owner's overnight limit kept it out of the clients and the server.
- **Why it got through:** no check of that kind. `art check` measured each frame alone (size, pixel kinds, outline,
  light), never how a set stands on the grid, keeps its size across directions or steps through a walk. And the look
  was judged by eye at 2x, which missed what the numbers showed.
- **Fixed:**
  - 84e1bd89: the slim second set (her base on her own square, one lean, even 16-frame walks, the outline, the ears,
    the mark redrawn). It passed a second review.
  - The check, in the same commit as this lesson: `art check` reports each direction's base, mass and walk steps.
    It warns when a base reaches into the next square, a direction has under 80% of another's mass, or a walk pauses
    or lurches (`tools/boss-sprites/art_test.go`; mutation check 50 of 50). It gives the first set 5 warnings and the
    final set 0.
- **Prevention:**
  - the check (the strongest kind);
  - `deploy/BOSS-SPRITES.md` sections 6-7: stand on your own square, one lean, 16-frame walks, and an independent art
    review before the owner sees a sprite;
  - memory custom-creature-looks.
- **Sweep:**
  - Antirra's Moon's Mark: an effect, with no base or walk; redrawn after the same review.
  - S2's Phase Regalia items: 32 x 32 objects, which the outfit checks don't cover.
  - No other LunarisOT outfit exists yet.

### L38: OTClient's minimap module emptied the minimap after the login's squares arrived (2026-10-07, Lunaris Client)

- **What happened:** the in-game minimap was black around the character (the deep check's pictures, 2026-10-06;
  finding 9 of `deploy/CLIENT-DEEP-DIVE.md`). OTClient 4.1's module Controller runs a module's onGameStart one event
  after the game starts. game_minimap's onGameStart then emptied the minimap (`g_minimap.clean`) and loaded its own
  file, after the server's first map description had been drawn into it. Squares seen later came back; the login's
  never did.
- **Why it got through:** no test looked at what the minimap draws (the suites checked that windows open), and the
  module is OTClient's own, taken as right.
- **Fixed:** in the same commit as this lesson. The module loads its file once at start and our static map at each
  game start. deep-run `-Part minimap` samples the minimap's picture at five places (not black, the right colours at
  known squares), and a probe notes whether `g_minimap.clean` ran with the map already there. The client before
  failed 45 of 121 checks, and the probe saw the wipe.
- **Prevention:** deep-run `-Part minimap` in the client suites; memory `otclient-ltc`: a module's onGameStart runs one
  event late, so it never empties state the login fills.
- **Sweep:** every `g_minimap.clean`, `g_map.clean` and `g_satelliteMap.clear` in the client's modules. The Cyclopedia's
  map tab saves the minimap before it cleans it (kept), and it emptied the static map both draw (removed in the same
  fix). No other.

### L39: A djinn's refusal still opened the talk: the NPC lib's greet ignores the callback's answer (2026-10-07, NPC lib, quests)

- **What happened:** P0-C1 built the djinns' word of greeting on the greet callback returning false for a refusal.
  `NpcHandler:greet` (`npc_handler.lua:409-425`) starts the talk after the callback whatever it returns, and the djinns
  ended it only a second later (a delayed unGreet). In that second a player's lines in the NPC channel reached the
  quest code: a human Ubaid sent away could be sworn in ("here", "no", "yes", "yes" at once), and an Efreet ally
  could take Bo'ques' missions, against the quest's one rule (one side only). Upstream's djinns did the same; our new
  greeting rule leaned on it.
- **Why it got through:** a wrong idea of how the NPC lib behaves ("return false" read as "refused", not the line
  after the callback); every test greeted, waited for the answer, then spoke, never inside the refusal's second. The
  batch's adversarial review found it (H1).
- **Fixed:** 8e3e4af1 and 77459408: `DjinnWar.greeting` gives each djinn's handler its own greet, which only runs the
  callback (the callback starts the talk when it accepts); `DjinnWar.refuse` (ids across its event, review L5); test
  `dj_talk_gates` (fails on the code before the review).
- **Prevention:** memory `canary-engine-pitfalls` (2026-10-07); a refusing NPC gets a test that sends the next lines at
  once in the NPC channel (`dj_talk_gates`' `sayAtOnce`).
- **Sweep:** every NPC's greet callback that can return false: 19 upstream NPCs (finding (75)); the djinns'
  11 delayed unGreets that kept the npc and player objects across `addEvent` (replaced by `DjinnWar.refuse`).

### L40: An N3 topic's question stayed open and answered the quest's "yes" (2026-10-07, N3 dialogue, quests)

- **What happened:** P0-C1's N3 lines gave Alesar a question ("haroun": "Did he send you?") and Nah'bob one
  ("melchior": "Is he dead?"). The keyword handler keeps such a question as its last node until another keyword
  matches; the quest's words go to the message callback, which matches none, so the question stayed open. After
  "haroun", "mission", the tear's "yes" got "Treacherous liar!" and the tear was never taken (Nah'bob's cookie the
  same).
- **Why it got through:** the generated N3 test checks each topic alone (greet, topic, answer); no test asked a topic's
  question and then the quest's. The adversarial review found it (L1).
- **Fixed:** 8e3e4af1, 77459408: `keywordHandler:reset(creature)` at the top of both NPCs' message callbacks; test
  `dj_talk_gates`.
- **Prevention:** memory `canary-engine-pitfalls` (2026-10-07); an N3 question in an NPC whose own code asks yes/no gets
  the reset and a test that asks the topic, then the quest's question.
- **Its sibling** (the same review, and the second review of the fixes): an answer with another of the NPC's words in
  it was not taken as an answer ("yes, let me pass" asked Umar's question again; "yes, here are the honeycombs"
  gave Marina's honeycomb line). Fixed by an answer-first guard in Ubaid, Umar, Fa'hradin and Marina; tests
  `dj_talk_gates`, `ft_marina_answers`.
- **Sweep:** N3 blocks with yes/no answers: 16 answers in 6 NPCs, 2 of them beside quest yes/no (both fixed); upstream
  keyword questions beside a quest's yes: 30 NPCs (finding (76), one fix proposed in the NPC lib).
- **Seen again (2026-10-07, P0-C2):** not an N3 question but Grizzly Adams' own boss question (topics 4-7): it stayed open
  after a boss was chosen, so every further boss name spent another point and reopened a room (points went negative;
  Canary #2730). Fixed in b126ff40 (the topic reset in the choice), test `kn_grizzly_boss`. Prevention made stronger:
  the branch that acts on an answer resets the question, and the test gives a second answer after the first.

### L41: A plain `addKeyword` matched inside a name again ("rat" in "rata'mari") (2026-10-07, NPC Lua)

- **What happened:** Rata'mari's "rat" topic (added by P0-C1) was a plain `addKeyword`, which matches a substring: his
  own name "rata'mari" got "Your power of observation is stunning. Yes, I'm a rat." instead of CipSoft's answer.
- **Why it got through:** the trap is known (memory `canary-engine-pitfalls`, 2026-10-06: "Dreadnought"), but only as a
  note; nothing checks a new keyword. Our own N3 test (`dj_marid_lines`) caught it before the commit.
- **Fixed:** 77459408: `callback = FocusModule.messageMatcherDefault` (whole words); `dj_marid_lines` passes.
- **Prevention:** every keyword we add uses the whole-word matcher; proposed for the quality gate (once it exists): flag
  an added `addKeyword({` line without `callback =` in an NPC file.
- **Sweep:** every `addKeyword` line this batch added or changed outside the N3 blocks (`git diff`): all whole-word,
  except Brewster's upstream "yes" to his stake question (only its text changed; the question comes right before it).
- **Now a check that blocks (the quality gate chat, 2026-10-15):** the gate's luacheck check refuses an added `addKeyword({` line in an NPC file whose first table has no `callback =` (on the lines a change adds, as this lesson asks: upstream's NPC files hold 7,623 plain keywords; 20ddb92b, mutations 25 and 30).
### L42: Our clean-up made a boss sprite look pixelated: a lean that shifted finished pixel rows, then an outline added around every bump (2026-10-07, boss art)

- **What happened:** the owner found Antirra Grayhound's outline "more pixelated" than the game's own sprites (S1b's set,
  84e1bd89, after two art reviews). S1d measured her against 51 of CipSoft's outlined, drawn bosses
  (`deploy/content-research/S1-boss-research.md` section 10): her front and back were outside their range on five
  silhouette measures (the front's zigzag 17.2%, theirs 0.8-8.2%). The upright PixelLab drafts had been inside it (the
  front 9.8%, the lich's front 10.0%). Two steps of our own `make_frames.php` did it:
  - the lean shifted finished pixel rows by round(k * height): every straight line broke into uneven steps (the front's
    zigzag 9.8 to 12.5, the back's 8.0 to 17.9, the staff a stepped dashed line);
  - near-black added outside every light edge pixel then wrapped each new bump (the front 12.5 to 18.1).
- **Why it got through:**
  - no check of that kind: `art check` measured each frame's outline share, light, base, mass and walk steps, and all
    passed; both art reviews judged size, footprint and consistency at 2x;
  - a wrong idea of how pixel art behaves: shearing finished pixels was the pipeline's documented method (S1's research
    section 3: "draw upright, lean, then clean up"; the tool's `art lean`).
- **Fixed:**
  - 77b8b625: `art quality` and its check in `art check` (seven measures per direction against the 95th percentile of
    CipSoft's drawn bosses; two or more over is a warning; her S1b set gets five);
  - the commit of this lesson: `art lean` shears at 8x through an edge-aware scaler (EPX) and samples back at each
    pixel's centre (on 16 drawn shapes: 28.8 against 338.8 for shifting rows, never rougher; mutation check 67 of 67);
  - her frames: `make_frames.php` version 3 (the clean slant, the outline inside, the brief's four tones, the bone lit by
    where it faces, hair locks, hand-painted faces), S1d's art commit 4bab5132 (approved as they are, D-S1.16).
- **Prevention:**
  - the check (the strongest kind): a direction rougher than 95% of CipSoft's drawn bosses on two or more measures warns;
  - the tool cannot do it the old way any more: its lean is the clean slant;
  - `deploy/BOSS-SPRITES.md` section 8, the route for the next boss; memory boss-sprites-pipeline.
- **Sweep:** every place we transform finished pixel art:
  - the tool's `art lean` (fixed here); `render` and the card scale by whole numbers only (safe);
  - Antirra's Moon's Mark is drawn directly by its `make.php`, without a lean (safe; measured clean);
  - S2's Phase Regalia items are 32 x 32 objects without a lean, but `art check`'s outfit and quality checks read only
    outfit frames (`idle-`/`walk-` names): an item's frames are not measured. Recorded for S2 (tracker).

### L43: Two windows each kept their own copy of Remember Me's device (2026-10-07, Lunaris Client)

- **What happened:** Remember Me's device token lived in `config.otml`, which every OTClient window reads once at its start
  and writes at its exit (`configmanager.cpp`), and players may open several windows (D18). A window that had been open
  a while signed in with the token it had read at its start. Once another window had used the device twice, the login
  server took that token for a copy (Astra 04's A-01, c2a424c1): it ended the device and every game session of the
  account, and said someone else used it. The window that closed last also wrote its older token back. Found by A-01's
  adversarial review (Astra 04's item (16)); proven on the build before the fix (`twowin-run.ps1` step 1: the server's
  copy alarm, the device and the account's 3 game sessions ended).
- **Why it got through:** a wrong idea of how OTClient keeps settings (one copy per process, saved at its exit), and
  every Remember Me test ran one window. A-01 changed what an old token means (from "invalid" to "copied") without a
  client test with two processes.
- **Fixed:** in the same commit as this lesson (part B of `deploy/CLIENT-BETA-CHAT-PROMPT.md`): the device in a file of
  its own, read fresh before each token sign-in and written right after the answer, every change under a file lock,
  one sign-in at a time across windows; a token whose answer never came is never sent again (a forget ends it, the
  password is asked once). Its adversarial review found ten more cases before the commit (a re-send after a lost answer,
  a mark the next answer erased, a window that never showed the device ending it, a held file read as empty, a turn with
  no time limit, a request number reused after Cancel, an older boot step's missing lock functions, `--user-dir`'s path):
  all fixed, each with a step of `twowin-run.ps1` that fails on the code before (17 checks).
- **Prevention:**
  - client state that more than one window can change lives in a file of its own, read fresh and written under a lock,
    never in `g_settings` (memory `otclient-ltc`);
  - a client test of anything kept on disk runs two processes of one build (`twowin-run.ps1`: commands by file, one
    settings folder, the bot accounts untouched);
  - a server change of what a stale value means gets a client test with two windows;
  - a token whose answer never came counts as used (never sent again): the client's side of L33.
- **Sweep:** what else a window reads once and writes at its exit:
  - `config.otml` (options, the Helper's settings and presets, hotkeys, wheel presets, console tabs, window places, the
    remembered e-mail), `settings/clientoptions.json` (every character's action bars) and the keybind and hotkey presets
    in `controls/`: the window closed last wins, and changes made in the other are lost. None holds a secret now
    (passwords removed 2026-10-04, the device moved out here). Recorded (tracker, low) for a later client chat;
  - `minimap.otmm` (the squares seen): `g_minimap.loadOtmm` copies whole 256-square blocks, so a merge in Lua would wipe
    this session's newer squares, and since c11 our static map shows the real map under a lost square: accepted;
  - per-character files (`characterdata/<id>/`, `settings/<name>_containers.json`): safe, a character is online in one
    window only;
  - test runners: keys-run's clean start deleted `config.otml` only; it now deletes the device's file and `crashes\`
    too (a crash the two-window test causes left a "send a report?" question that took keys-run's keys once).
- **Seen again** (2026-10-08, the Astra 04 round-3 verify chat): two windows and the device file again. A-13: a window
  whose box was unticked since its start signed in with the other window's token and dropped the new one, so a token
  already replaced stayed on disk unmarked, a copy 2 minutes later. A-14: a device file that could be read but not
  written made the client forget the same replaced token twice, the second a copy; its review added a late answer that
  forgot it a second time after another window had. Why it got through: the two-window test covered the windows' order,
  not a window that never showed the device, a file another program holds, or an answer that comes late. Fixed:
  a2fbeaf7, e41fe9f4 (a forget of a token kept on disk only once its removal is written; an answer forgets only within
  its own turn). Strengthened: `twowin-run.ps1` steps 11-14 (the mod's `untick`, `heldtoken` and `deliver`; a file held
  for reading only).

### L44: An address check read a URL by how it starts, not as the HTTP library does (2026-10-07, Lunaris Client)

- **What happened:** part C's first `secureAddress` (a login goes only over https, or plain http to this computer; Astra
  04's B-04) took any URL that began with `http://127.0.0.1:` or `http://localhost/` for this computer. IXWebSocket's URL
  parser takes a user part off the authority, so `http://127.0.0.1:80@other.host/login` goes to other.host, over plain
  http, with the e-mail and password. Our own standalone test caught it before the commit (`secure_address_test.lua`:
  7 of 27 cases failed on that version). The adversarial review then found the same kind of gap in `build-ltc.ps1`'s
  check: .NET's `[Uri]` reads `127.1` or `2130706433` as 127.0.0.1, which the client refuses (a build that could never
  sign in), and a `"` in an address went into `init.lua`'s Lua strings.
- **Why it got through:** the check was written from what an address looks like, not from how the code that sends the
  request reads it. Two other parsers (a Lua pattern, .NET's `[Uri]`) stood in for the one that matters (IX's
  `IXUrlParser.cpp`).
- **Fixed:** in part C's commit. `secureAddress` reads the authority as IX does (up to the first `/` or `?`), refuses
  `@`, `\` and spaces in it, and allows plain http only to 127.0.0.1 or [::1] (never a name, which the hosts file can
  move). `build-ltc.ps1` checks `-LoginUrl` as written (https to a name, or `http://127.0.0.1`) and refuses a quote, `\`
  or control character in its three addresses. `secure_address_test.lua` (35 cases) runs on every build (step 4e) and
  in `redirect-run.ps1`.
- **Prevention:**
  - an address check is written against the parser of the library that will use the address (its source: IX's
    `IXUrlParser.cpp`, curl, Go's `net/url`), and tested with the forms where parsers differ: a user part, `#`, `\`,
    spaces and line breaks, short and numeric IPv4, IPv6 forms, a trailing dot, percent-encoding;
  - a check a build makes reads the text as written, not as `[Uri]` normalizes it;
  - a value that goes into generated code (`init.lua`) is checked for the characters that would break it.
- **Sweep:** address checks by how a URL starts (`^https?://`, `find('^http`, `str_starts_with`, `-match '^http`):
  - the update feed's "this computer" check, `client_launch/launch.lua:746` and `build-ltc.ps1`'s `-UpdateUrl` check:
    `http://127.0.0.1:80@other.host/` counts as this computer for the test channel. Players' builds use https, and the
    feed is signed (nothing unsigned installs): Low; client chat 3's part G fixes it or records it in the tracker.
    Done: fixed by client chat 3 in f3a6bcbf (`feedKind` in `launch.lua` reads the address as IX does; `build-ltc.ps1`
    checks `-UpdateUrl` as written, before it builds anything), test `update_feed_address_test.lua` (build step 4e;
    the check before fails 6 of 23), 2026-10-07;
  - the website's checks (forum and Markdown links, the Discord webhook and avatar, the contact invite) and
    `healthcheck.sh`'s webhook: scheme checks, or full patterns with a fixed path after the host: not this class.

### L45: A buy-back took the item and paid nothing: `player:addMoney` adds only the coins that fit (2026-10-07, quests, money)

- **What happened:** The Explorer Society's buy-backs (P0-D: the skull of Ratha and the giant smithhammer, 250 gold once
  each; the explorer brooch, 50) took the item, set the once-only flag and paid with `player:addMoney`. In our 3.6.1
  build, `Game::addMoney` adds only what fits. Lua has no `FLAG_DROPONMAP`, so nothing drops at the player's feet, and
  nothing goes to the bank. With full bags or no capacity the gold was lost ("bank +0, bags +0" in `es_gates` on the
  old code). Eleonore's and Raymond Striker's rewards (The Shattered Isles) did the same.
- **Why it got through:** a wrong idea of the engine. `player:addItem` drops what doesn't fit, and our helper's comment
  assumed `addMoney` did too. The walkthrough ran with a free backpack only. P0-D's adversarial review found it before
  the commit.
- **Fixed:** 32d115f9, dd566bd7. The quest libraries' `pay` adds the coins that fit and credits the rest to the bank
  (`Bank.credit`), with Canary's own "N gold coins transferred to your bank.", as Canary's NPC sale does (`npc.cpp`
  `applyGoldSaleProceeds`). Tests: `es_gates`, `si_gates` (no capacity: the gold in the bank).
- **Prevention:** a line in `deploy/QUALITY-STANDARDS.md` (money a script pays: the coins that fit, the rest to the
  bank; a test with no capacity); memory `canary-engine-pitfalls`.
- **Sweep:** `addMoney(` in both datapack folders (2026-10-07): 22 calls in 14 files pay with no check (OTServBR's NPC
  rewards: Baa'leal, Daniel Steelsoul, Elane, Gabel, Grizzly Adams, Hjaern, Legola, Lily, Malor, Seymour, Wyrdin,
  Zebron; `lib/quests/venore_daily_tasks.lua`, `goblin_merchant.lua`). The compat wrapper `doPlayerAddMoney` has no
  callers. Finding (77): one shared helper, then the calls changed, each tested with no capacity.

### L46: A file that read a table while it loaded hung the quest audit (2026-10-07, tooling)

- **What happened:** the quest audit's Lua harness stubbed `db` and `Result` like any other engine class:
  `db.storeQuery` returned a truthy stand-in, and `Result.next` never returned false. C4b's in-progress
  `data/libs/systems/phase_regalia.lua` read its switches table while loading (`repeat ... until not
  Result.next(id)`). From about 12:20, every quest-audit run looped in luajit. Two runs were still stuck an hour later,
  and the pre-commit check couldn't finish for any chat.
- **Why it got through:** the harness had no test of its own, and the datapack had never queried at load time before.
  The audit just stopped, with no error and no time limit.
- **Fixed:** 1d63195f: `db.storeQuery` and `Result.next` return false (an empty table). C4b also bounded its loop
  (64 rows). Test `deploy/tests/tools_quest_audit_harness.php` (fails on the old harness: still running after 60 s),
  run by `deploy/tests/tools-suite.ps1` (80961024, client chat 3).
- **Prevention:** that test in the tools suite.
- **Sweep:** result loops in both datapack folders: 18 in 15 files (`until not Result.next`, `while Result.next`), all
  inside functions except C4b's loader. No other stand-in in the harness decides when a loop ends.

### L47: An N3 topic word inside the NPC's own quest phrase would answer that phrase first (2026-10-07, N3 dialogue)

- **What happened:** building The Shattered Isles' N3 lines from CipSoft's transcripts in auto mode, Chondur's plain
  topic "voodoo" would have become a keyword. Keywords answer before the NPC's own code, and whole-word matching finds
  "voodoo" inside "dworc voodoo doll" and "pirate voodoo doll". Those phrases are his quest's words (the shaman addon,
  the dolls), so the topic would have answered them.
- **Why it got through** (to the build, not to a commit): the builder dropped only words the NPC's code answers
  exactly, not words inside its longer phrases. The generated N3 test checks each topic alone.
- **Fixed:** before the commit (dd566bd7): `deploy/n3/p0d_build.php` `insideOwn` skips a topic word found inside one
  of the NPC's own `addKeyword` or `MsgContains` phrases, and lists it as skipped.
- **Prevention:** that check in the P0-D builder; memory `n3-dialogue-workflow` (other builders: check the same before
  an auto build).
- **Sweep:** the P0-D groups (The Shattered Isles' eleven NPCs, Sven): the builder skipped every such word. Older N3
  cities were built from hand-picked topics, not checked here.

### L48: A test passed `nil` as a Use's target where Canary passes a table (2026-10-07, quests, tests)

- **What happened:** P0-D's first fix of the Barbarian Test's horn script checked what the horn was used on with
  `target and target:isItem()`. The same script handles a plain Use of the sleeping bear, the unconscious bear and the
  mammoth (none of them multi-use). For a plain Use, Canary passes `Lua::pushThing(nullptr)`: a plain table
  `{uid = 0, itemid = 0, actionid = 0, type = 0}` with no methods. `target:isItem()` raised a Lua error, so nobody
  could hug the bear or knock over the mammoth.
- **Why it got through:** `bt_full` passed `nil` as the target of those Uses, and `target and ...` skipped `nil`. The
  walkthrough and the regression passed (13:18). The adversarial review found it by reading the engine's code
  (`actions.cpp` `internalUseItem`, `lua_functions_loader.cpp` `pushThing`).
- **Fixed:** 74a1c81e: `if type(target) == "userdata" and target:isItem() then ... end`; `bt_full` passes the engine's table
  (`PLAIN_USE`) and fails on the first version.
- **Prevention:** a test of a Use passes what the engine passes: the table for a plain Use, an item or a creature
  for a "use with". Before a method on `target`, check `type(target) == "userdata"` (as `falcon_shield.lua` and
  `register_actions.lua` do). A rule in `deploy/QUALITY-STANDARDS.md` 2.2 ("A Use's target"); memory
  `canary-engine-pitfalls`.
- **Sweep:** the Action scripts in both datapack folders that call a method on `target` with no type check and are
  registered for an item that isn't multi-use (by the client's flags) or by map ids: 7 files besides the horn (finding
  (87)). Multi-use items (the bone flute and the like) get a table only from a changed client: a Lua error in the log,
  no gain.


### L49: Item entries copied from their references copied the references' bug and lost a key written in another case (2026-10-07, items and tools)

- **What happened:** C4's generator (`deploy/content-research/phase-regalia/regalia-items.php`) writes each Phase Regalia
  piece's `items.xml` entry in the form of its level-300 reference. It read the reference's keys case-sensitively, so the
  inferniarch claws' `slottype` (lower case) was never copied and the meridian claws lost their two hands; it also
  copied the script block whole, and the references of the greataxe, the warhammer and the claws carry a `slot` "hand"
  there, which Canary's weapon parser turns into one hand over the top-level slot type. The generator's own check passed
  (the text was as specified); `pr1_items` on the server found the three pieces one-handed (slot bits 48, no
  two-hand bit). Checking the references against our entries also showed every 15.11 fist weapon has an elemental
  bond (the element of a monk's spells), which the plan's numbers never named.
- **Why it got through:** a wrong idea that a reference is right because it ships with the datapack, and a check that
  compared text with a spec instead of what the engine made of it.
- **Fixed:** aec9537e: the generator reads only the item's own keys, in any case; a weapon for both hands keeps no
  `slot` in its script block; the claws' bond (physical). `pr1_items` failed on the first entries (3 two-handed pieces)
  and passes on the fixed ones (12/12).
- **Prevention:** a test of generated or copied data reads it back through the engine (item type getters, the Look,
  slot bits), not only the file; when copying from a reference, list what the reference has and the copy lacks, and
  decide each one (`deploy/QUALITY-STANDARDS.md` already asks to test the real path: this is that rule for data).
- **Sweep:** every stock item with a two-handed or dual-wielding slot type and a `slot` "hand" in its weapon script: 40
  (every monk weapon, the inferniarch greataxe and warhammer kinds, two staffs, a warmace), recorded as tracker C4
  finding (16) for the item data audit; every reference attribute the 26 entries lack, each a planned difference (the
  moon's elements, protections, the references' spell augments: the level-400 pieces have none).

### L50: A layout check measured whatever the mouse had left in a box, and then a new check measured nothing (2026-10-07, Lunaris Client, tests)

- **What happened:** the forge suite's `r4_layout` measured every text in the forge window as the screen happened to
  show it. The description box under each tab shows the hover text of whatever the mouse is over, and the client's mouse
  is the last mouse message it got. With the real cursor resting over the transfer page's donor list, the long text was
  in the box and the check failed (all three runs on the morning of 2026-10-07 at 1280 x 800: "wider than its box (517 >
  465 px)"); with the cursor elsewhere it passed (the 12 runs from 2026-10-04 01:54 to 2026-10-06 02:00).
  The overflow was real for players: OTClient gives the words in a box a text of their own with the box's whole width,
  padding included, from where the padding starts (`UIWidget::updateSize`), and the box wrapped them at a width it had
  before (517 px of words in the 465 px box).
- **My own traps on the way (client chat 3, part D):**
  - my first fix gave the box a width (`width: 465px`): the box grew to 473 px (CSS adds the 4 px padding on each side)
    and the words still reached 8 px past its inside. The suite could not have shown it: see the next point;
  - my first `r4_descriptions` check took the box by `findWidget` (the first in OTClient's class index, which lists the
    window's copies backwards: on the Fusion tab it got the Transfer tab's hidden copy) and measured the box's own text
    (always empty: the words are a child): it measured nothing, failed on the old and the new build alike ("no
    description box"), and at first looked like the fix not working. A probe in a scratch build (a test mod that opens
    the window with no login) measured both in a minute;
  - the client half's `finish(200 + 107 + 2)` repeats the server half's round-4 length: I lengthened the server's case,
    the runner closed the client at its DONE, and the new check never ran in the first runs;
  - my own check of Canary's log after these runs read its dates as year-month-day, but Canary writes year-day-month
    (`[2026-07-10 ...]` is 7 October; `QUALITY-STANDARDS.md` 3.7 says so): every line read as 10 July, before the start,
    and the check said "0 error lines" for each window. Read again: each forge run logs the three known lines the
    tracker notes (refused actions, since 2026-10-05) and nothing new;
  - the new 2560 x 1400 pictures showed the fusion rows squeezed (an engine race, now in the tracker). I tried four fixes
    in CSS and Lua, each proven not enough offline, before checking whether Lua can make OTClient lay an HTML flex row
    out again at all (it cannot: `updateLayout()` runs the widget layout, not the HTML flex pass). Asking first what
    the engine lets Lua do would have sent it to the tracker an hour sooner.
- **Why it got through:** the check measured the screen as it was, not the states a player can make; nothing set the
  hover texts on purpose. Then a check that found nothing to measure reported it as the thing measured failing, not as
  "measured nothing".
- **Fixed:** in part D's commit: `forge-window.diff` puts the words in a paragraph as wide as the box's inside (457 px)
  and starts each tab with an empty description; `r4_descriptions_<size>` sets all 40 texts through the window's own
  `Helpers.handleDescription`, finds the box the tab shows and the words in it, measures them against the box's inside
  (its padding rect), and passes only when every tab measured texts. Tests on server 1: the build before fails
  at all three sizes (7 of 40 texts past their box, the transfer text 517 px in the 465 px box), the new build passes
  (40 of 40 inside), and the whole suite on it is 56/56 and 39/39 (2026-10-07 16:00).
- **Prevention:**
  - a layout check covers every text a box can show, set by the test through the code that makes the words (each
    state that changes them), never what the mouse or an earlier step left (`QUALITY-STANDARDS.md`, tests);
  - a check counts what it measured and fails when a part measured nothing, so "nothing seen" can neither pass nor
    pose as the bug; a log check reads from a mark taken at the start (the log's length, as `run.ps1` and
    `forge-run.ps1` do), not by the lines' dates;
  - in OTClient's HTML, measure words where the engine draws them (the text's own widget) against the box's padding
    rect, and find the copy the tab shows with `findWidgets` and `isVisible`;
  - a number the server half and the client half of a test share names the other file in a comment (both forge files
    do now);
  - before fixing an HTML layout glitch from CSS or Lua, check in the engine's source which pass would redo the
    layout and whether CSS or Lua can reach it;
  - memory `otclient-ltc`: text nodes, the class index's order, the offline probe, and that Lua cannot run the HTML
    flex pass again.
- **Sweep:** hover texts written into fixed boxes: the forge's (fixed here); the reward wall's info panel and the
  `onHoverChange` handlers of imbuing, prey, the Helper window and the console: not measured (tracker, low). Words in
  HTML boxes (a read-only sweep of every `{{...}}` in the client's HTML windows): the soul seal list's long names and
  two buttons with a set width and padding (tracker, low); the others sit in a box with a set width and no padding, or
  in one sized to its text. On the way, the new 2560 x 1400 pictures found an engine race in the forge's fusion rows
  (tracker, low-medium; the suite counts it apart until it is fixed).
- **Seen again** (2026-10-07, the Astra 04 round-2 verify chat, our X-05): round 1's `p5_astra04.php` checked the
  login server's log for `[ERROR]` or `level=error`, but its logger writes four-letter levels (`[ERRO]`, `[WARN]`,
  `[INFO]`), so that check could never fail; `login-session-check.php` read the same log for other lines and never
  looked for errors. Found while this chat's tests read that log. Fixed in 2cb8db60 and 1049f3f4: the pattern takes
  `[ERRO]` (proven on a log with one real error line: the old pattern counts 0, the new 1), and each reader fails when
  the log holds none of the test's own `[INFO]` lines, so a log it can't read can't pass as clean. Strengthened: a log
  check is proven once against a real line of the kind it looks for; memory `tibiaot-project-basics` names the login
  server's levels.
- **Seen again** (2026-10-08, the release build chat): Go's `filepath.WalkDir` does not enter a root that is a junction: `boss-sprites release` given a client through one found no file outside its assets and wrote a copy without them, and `release-check` walked such a folder, saw nothing and reported it clean. Both walk the folder's real path now and refuse a walk that finds no file (tests `TestReleaseThroughAJunction`, `TestReleaseRefusesAClientWithoutItsProgram`, `TestReleaseCheckFilesThroughAJunction`; mutation-checked).

### L51: Two of our engine fixes were unsafe in their first version: a hot-path query and errors isolated that shouldn't be (2026-10-07, engine, key-value store)

- **What happened:** engine chat K's part A, before any commit:
  - k04's first version took a removed key out of memory once its DELETE was written (as its prompt put it: "dropped
    from memory once written"). Canary never caches a key the database doesn't have, so every read of such a key became
    a SELECT: every monster kill reads `eventscheduler.double-bestiary`, which the server removes at start-up, and
    every experience gain reads a player key removed at login;
  - k02's first version undid ANY failed statement behind its savepoint as a "refused key": a full disk, a stopped
    statement or a lost connection would have committed a player's items without its keys;
  - and k02 left `RELEASE SAVEPOINT` unchecked, so a transaction lost to a reconnect (finding (46)) counted as saved.

  The adversarial review before the commit (`CLAUDE.md` section 5) found all three.
- **Why it got through:** the design asked "what does this change write?" but not "who reads what it takes away?". And
  "what fails here?" was answered with the one failure we meant (a refused key), not with every error a statement can
  return. The tests made only the intended failure (a trigger refusing a key) and never counted reads.
- **Fixed:** c5bd5680 (only a row's own data errors are undone alone, by error code; any other error and a failed
  RELEASE fail the whole save; at most 8 refused keys per save) and b7292ea3 (a written removal is never sent again but
  stays in memory as removed). Tests that fail on the first versions: `k02_kv_savepoint` (a 1114 "table full" key fails
  the save whole; 6 refused keys among 4,000), `k02_lost_connection` (the connection killed mid-save) and
  `k04_kv_removed_keys` step 3 (no read reaches the database).
- **Prevention:**
  - before a change takes something out of memory, find its readers: a read that falls through to the database on a hot
    path is a query on a hot path (L14);
  - an error handler names the errors it handles; any other error fails the whole operation;
  - a test of an error path also feeds an error of another kind, and a cache change counts its readers' queries;
  - proposed for `CLAUDE.md` section 3 (the rules' owner decides): the first two as rules.
- **Sweep:** the lines our 84 diffs add, for code that carries on after a failed statement (`ROLLBACK TO`,
  `SAVEPOINT`, a `catch` that continues, a statement whose result is ignored): every statement they add checks its
  result and fails its caller (h01, j01, a08, k02, k04); the one `catch` (f04) turns a broken game key into a stopped
  start; e15's forge history keeps upstream's "warn and go on" for a row it can't add (a history table, not money or
  progress). Only k04 took entries out of a cache that hot paths read.
- **Seen again:** 2026-10-16 (Sol T3, `deploy/reviews/sol/t3-verdicts-r1.md`): each of Sol's three fixes needed changes
  before main (T3-01 left the services down at a failed start, T3-02 would have stopped the install on files the live
  site renames, T3-03 mixed the pictures with the secrets), and so did the steward's own first versions (tar's exit 1
  accepted for the secrets; the restore's new mark and trap, through four reviews). Strengthened: a recovery change
  gets one more review while the last one found anything above Low (L88).

### L52: A generated list of allowed downloads missed two kinds (2026-10-07, Linux build)

- **What happened:** the list of files our VPS build may download (`deploy/linux/canary-build-downloads.txt`) was
  generated from the ports' `vcpkg_from_github` calls. The first real build on the VPS stopped twice:
  - on Linux vcpkg fixes every library with patchelf and downloads its own when the system has none (a Windows build
    never needs it);
  - bext-di downloads Boost's licence text with `vcpkg_download_distfile`.

  `x-block-origin` did its job: the build stopped, and nothing unlisted was fetched.
- **Why it got through:** the generator read one kind of download call and took it for the only one. The only real run
  before was the Windows build, which has other tools and fetched the licence without asking.
- **Fixed:** 635a9857: Ubuntu's patchelf in install.sh's build packages and in `build-canary.sh`'s tool check; the
  generator reads `vcpkg_download_distfile` too and stops on any other kind of download (the owner approved the licence
  file: 25 files).
- **Prevention:** a list of allowed downloads is proven by one real run with everything else blocked, and its generator
  stops on what it can't classify.
- **Sweep:** every cmake file of the 22 ports and the 3 helper ports (recursive): only bext-di's licence, and openssl's
  Windows-only msys2 packages. vcpkg's own tools on Linux: patchelf and pkg-config from the system, CMake and Ninja
  from the list.

### L53: A quality pass redrew an approved boss's face from an art review's notes, and the owner sent it back (2026-10-07, boss art)

- **What happened:** S1d's task was to draw Antirra Grayhound's approved design (D-S1.11) to CipSoft's quality. The
  first independent art review read her skull and ears as a mascot's, and S1d redrew the skull from the reviewer's
  notes and built it into her frames. The owner's first look: "Why does she have that hump in her nose? Makes her face
  look cartoony". S1d redrew the nose; the owner's second look sent the face back to the original: "I like the design
  of the original, it's just it looked too low quality and cheap. Let's not deviate from that. Let's fix the face, I
  like everything else." Two redraws and two of the owner's looks went to a face the owner had already chosen.
- **Why it got through:** a process gap:
  - the brief said to keep her design but not which parts are the design, and the art reviews judged her against
    CipSoft's own sprites: their faults included shapes, and S1d took a shape change for a quality fix;
  - nothing put a shape change before the owner, beside the original, before it went into the set.
- **Fixed:** 4bab5132: the four heads are the original's with cleanup only (dark specks to the skull's shade, the mouth
  one clean line, the eye sockets closed); the redrawn heads were set aside in S1d's scratch folder. The second art
  review's face and texture redesigns were not taken. The owner approved the set as it is (D-S1.16).
- **Prevention:**
  - a rule in `deploy/BOSS-SPRITES.md` section 8: a quality pass changes how the approved shapes are drawn (the outline,
    the slant, the tones, the light, stray pixels), never the shapes (the silhouette, the head and face, the
    proportions, the parts). A shape change, even one a reviewer asks for, goes to the owner first, beside the approved
    original at the same zoom;
  - art reviewers are told which shapes are approved; a note on a shape comes back as a question for the owner;
  - memory `keep-approved-design-fix-quality`;
  - no check: the clean slant moves every edge pixel, so an outline compared with the approved set can't tell a new
    shape from a redrawn one.
- **Sweep:** the art passes made after an owner's approval: Antirra's Moon's Mark (not redrawn; only its hold,
  220a0111) and her card (remade by its unchanged script from the approved frames); S2's Phase Regalia armor (its
  detail pass went to the owner first, "Yes, go ahead", D-S2.5, and each set after it was approved or sent back by the
  owner, D-S2.6). No other case.

### L54: A room's ten-minute timer cleared whoever was in the room, not its own visit (2026-10-07, Lua, quests)

- **What happened:** Killing in the Name of...'s boss rooms (`movements_boss.lua`) scheduled `clearBossRoom` ten minutes
  after each entry. It removed every monster in the room and sent out every player in it, so a player who entered
  after the first had left lost the boss when the first player's ten minutes ran out (one-chance bosses too). Eleven
  of the room boxes also missed squares of their rooms, so a player there was not seen.
- **Why it got through:** every test walked one visit; nothing ran two visits in a row, and nobody checked a box
  against the map.
- **Fixed:** b126ff40: each entry is a visit with its own number, and a timer acts only for the visit that started it;
  the boxes checked square by square; test `kn_boss_rooms` (two visits, the first visit's timer run last; every room
  walked from its arrival square on the live map).
- **Prevention:** a delayed event (`addEvent`) that changes shared state (a room, a lever, a door, a spawn) carries a
  token (a visit number, the player's id) and does nothing when the state has moved on; its test runs the event after
  a second use. Memory `canary-engine-pitfalls`.
- **Sweep:** `clearBossRoom` and `clearRoom` (`data/libs/functions/functions.lua`) on timers: 15 uses in 9 files of
  other quests, the same class (finding (91)); not changed here.
- **Seen again (2026-10-08, quest lane 1, P0-G):** the Walls' plateau and shrine timers (lesson L59): tokens added before the commit, and their state kept through a `/reload` of the libs (`Roshamuul = Roshamuul or {}`).
- **Seen again (2026-10-08, quest lane 2, P0-F):** OTServBR's "portal minis" (`actions_portal_minis_kilmaresh.lua`,
  `_grimvale.lua`, `_ancient_feud.lua`, `_feaster.lua`) each scheduled their own ten-minute kick-out without a token, not
  through the shared helpers, so the sweep above (the helpers' 15 uses) did not list them; Wanted's outlaws showed it.
  Their rooms' boxes had the second half of this lesson too: the Spectators library halves an odd size downwards, so
  nine of the fifteen boxes left out a row or column (Wanted's adversarial review). Fixed in the commit that adds this
  line (a visit number per room; every square of the box), test `deploy/tests/boss_portal_rooms.php` (all four scripts,
  their rooms read from the scripts, a player on each corner; in `tools-suite.ps1`). Sweep: every `removePlayers()` in
  `data-otservbr-global/scripts` and `data/scripts`: the four portals fixed; the Encounter rooms (Timira, the Magma
  Bubble) schedule their kick-out in `onReset`, which `Encounter:reset()` cancels at once (`enterStage` ->
  `cancelEvents`, by reading: finding (119)); the Soul War raids and the Soulpit not checked for this class. The
  Spectators library's box (`setCheckPosition`) is used by these four scripts only (both datapacks searched).
- **Seen again (2026-10-21, the cloud T2 round):** The Rookie Guard's Kraknaknork timer moved its player wherever they
  were, a rookie who had died there from the temple into the orc fortress (T2-07, fixed 743922c9: only a player still in
  the room); Dangerous Depths' "close the way" timer has no token (T2-13, quest lane 1's P0-H3).

### L55: Website suites went stale unseen (2026-10-07, tests, website)

- **What happened:** two website suites failed for two days and nobody saw it. `p5_trust_pages.php` (the refund lock)
  and `p5_rules_page.php` (a locked name renames for free) checked the code by its text, and the Astra 02 fixes of
  2026-10-05 (b91bc747, 76afbeea) rewrote those lines in an equivalent form; the behaviour stayed right. A third check
  kept passing a claim that D78 had made false on 2026-10-05: `p5_trust_pages.php` proved "Loyalty comes with the
  account's age, never from buying" from config.lua's engine loyalty settings (0), while our own `loyalty.lua` counts
  VIP bought.
- **Why it got through:** no runner called the website suites (`QUALITY-STANDARDS.md` section 5: "There is no single
  runner yet"), so nothing ran them after other chats' commits; and the loyalty check read a setting that no longer
  decides loyalty.
- **Fixed:** e0fb8987: both regexes accept the current form; the loyalty and VIP checks read `loyalty.lua` and
  `vip.lua`; `deploy/tests/website-suite.ps1` (new) runs the 10 read-only website suites, all passing.
- **Prevention:** the runner (a check that blocks once something runs it: the quality gate should call it); a source
  check accepts the code's equivalent forms or, better, tests the behaviour; a claim is checked against the code that
  decides it today (after a design change such as D78, search the tests for the old claim too).
- **Sweep:** the 10 read-only website suites, run on e0fb8987: two stale, both fixed. The suites that log in with bots or
  write test rows (`deploy/QUALITY-REVIEW-CHAT-PROMPT.md` section 9.1) were not run: they need agreed bot slots.
- **Seen again** (2026-10-08, the Astra 04 round-3 verify chat): `deploy/tests/p5_game_logins.php` (the password pages'
  game logins, Astra 04 round 2) was in no runner, so its checks protected nothing after their own commit. It is in
  `website-suite.ps1 -WithBots` since dbc0f0d0 (A-15). Sweep: the `p5_*` tests the round-2 and round-3 chats added
  (`p5_astra04_r2.php`, `p5_astra04_r3.php`: `login-suite.ps1`; `p5_game_logins.php`: now `website-suite.ps1`).
- **Seen again (2026-10-16, R1):** five more tests in no runner had gone stale unseen: `server-info-check.ps1` (it still asked for the engine's loyalty line D78 replaced), `p5_astra03.php` (two source checks of an old shape since 029c1328 and dbc0f0d0), `branding-check.ps1` (it asked for the Standard Client's zip D104 took off the page), `lv1_level_stats.lua` (an engine quirk the engine no longer has) and `gamekey-check.php` (a check that failed about one run in five). Fixed in 6c0cd82c, 60a4ddd0, fcd7895c and 24b59265; every group now runs in a runner, and the gate's orphan list holds only what RUNNER-GROUPING.md's status block names.
- **Status (the quality gate chat, 2026-10-15):** the gate does not run `website-suite.ps1` (it needs the website on 8080); `scripts\quality-gate.ps1 -ListServerTier` prints it, with and without `-WithBots`, and its announcements. The offline website tests in no runner run in the gate's check "offline-tests" (7c3e1f6b; `p5_name_corpus` was failing unseen, fixed 1600a85f).
### L56: A fallback we documented as rare ran at most starts (2026-10-07, Lua, game rules)

- **What happened:** the daily boosts (140f801d, 2026-09-28) wrote the next pair at the server save and let Canary pick
  its own at a start that missed it ("Canary's own pick stands until the next save", `daily_boosts.lua`'s header).
  Canary's day turns at midnight, and our servers start often: 13 starts since 28 Sep picked on their own (11 on server
  1, 2 on server 2), from any bestiary creature. The owner saw a harmless one boosted, the Horse (3 Oct, 06:31); six of
  the others were Hard creatures our rules refuse (Ink Blob, Ironblight, Cliff Strider, Burster Spectre, Shock Head,
  Weeper).
- **Why it got through:** the fallback was judged rare (a crash, a manual start) and never counted; its log line was
  an info line nobody read; no test started the server after a missed save.
- **Fixed:** 1b795f58: a start-up step (`data-otservbr-global/npc/tibiaot_daily_boosts_start.lua`, before Canary
  reads the boost) keeps the save's pair until the next save or picks by our rules; the rule "attacks players" (D97);
  tests `p3_daily_boosts_rules.php` and `p3_daily_boosts.ps1` (a start after a simulated missed save, its log read).
- **Prevention:** a fallback we accept is counted in the logs before we call it rare (`Select-String` over `logs\`),
  and the start path it covers gets a test; memory `canary-engine-pitfalls` (the boost loads after the npc folder).
- **Sweep:** our datapack's other "until the next save" / "Canary picks" fallbacks: none (grep of `server/data` and
  `server/data-otservbr-global`).

### L57: The release build guarded its own command; the ways around it reached players (2026-10-08, release, packages)

- **What happened:** the release build chat made `deploy\build-bundle.ps1` check every artifact it packs (D101), and
  its proof passed. The adversarial review before the commit then found the ways around it, each one able to put held
  content in front of players:
  - `deploy/DEPLOY.md` step 5 uploaded the whole feed folder `deploy\out\update`, which keeps every channel's objects:
    its test channel held the Phase Regalia's 26 objects (D93);
  - `deploy/ltc/UPDATE-KEYS.md`'s "by hand" steps: `build-ltc.ps1` built a stable client from `client\` (all our
    content) with no check, `release-update.ps1 -Channel stable` signed it, `make-installer.ps1` packed a Setup;
  - a build stopped by its check left the earlier bundle and client zips (held content in both) at the names DEPLOY.md
    uploads;
  - the list, the minimap's areas and the sources were read from the working folder while the server files came from
    the commit (another chat's unsaved edit to the list would have decided what ships);
  - the server-file check looked for our race and look ids only in the monster folder (`almanac_fight.lua:14` names
    race 10001, and the Almanac's boss credit depends on it), and missed seven shapes a held name or global can take.
- **Why it got through:** the check was built into the one command and tested on that command's artifacts. Nobody
  listed every way an artifact leaves this PC: the runbooks, the tools a person runs by hand, files left from an
  earlier build. The id check was written for where our ids were found, not for where they can be.
- **Fixed:** `e2aed566`:
  - `build-ltc.ps1` refuses a stable build without the release list and writes the check's stamp beside the client;
    `release-update.ps1 -Channel stable` and a release Setup refuse a client without a matching stamp
    (`deploy/ltc/release-stamp.ps1`; test `release-stamp-check.ps1`);
  - `build-bundle.ps1` moves the earlier files at the upload names into `build-<time>\previous` and reads the list, the
    areas and the sources from the commit;
  - DEPLOY.md, UPDATE-KEYS.md and PLAYER-REPORTS.md corrected (dated, originals kept);
  - the server-file check reads our ids in every Lua and XML file, and names in long strings, escaped quotes and with
    spaces;
  - `release-build-run.ps1` checks the moved files, the stamp, the commit's list and build-ltc's own stop.
- **Prevention:** a guard that keeps content from players sits in every tool that publishes it (build, sign, pack),
  not only in the command that usually runs them; a runbook names the checked output, never a working folder; a build
  clears what it would replace before its checks. The review question that found them: "get a held piece into any
  artifact, by any path, the documents' commands too" (`deploy/BOSS-SPRITES.md` section 9).
- **Sweep:** every document and script that uploads, signs or packs (`scp`, `release-update`, `make-installer`,
  `-Channel stable` in `deploy/*.md` and `deploy/**/*.ps1`): DEPLOY.md step 5, UPDATE-KEYS.md step 3 and
  PLAYER-REPORTS.md step 6 corrected; `CLIENT-LAUNCH-RESEARCH.md` 1.10 is research notes (no command to run); the test
  runners build the test channel only.
- **Seen again** (2026-10-08, the release build chat, the same night): the marketing fact `hof.bosses` was read from this PC's Hall of Fame page, which counts every boss the local server loads, the held ones too: "244 bosses" with Antirra in eight texts meant for players. The owner: "No antirra release planned so fix it". `check-facts.php` now takes the release list's held bosses off (ff40c920; it failed on the old code with FACTS.md's 243), and W1's prompt says nothing held is presented. Strengthened: a fact about what players get is checked against the release, not against this PC's servers. Sweep: check-facts' other page facts (`/moonhunts`, `/downloads`) and FACTS.md for held names (the Phase Regalia, 4004, Antirra, the custom creatures): none.

### L58: A new first step in the bundle build moved the owner's files when another chat's test ran it (2026-10-08, release, tests)

- **What happened:** to fix the adversarial review's M1, `deploy/build-bundle.ps1` got a first step that moves the
  earlier build's files at the upload names into `build-<time>\previous`. `deploy/ltc/feasibility/package-run.ps1`
  (client chat 3's test) runs the real `build-bundle.ps1` in `deploy\out` to prove that a half-done client install stops
  it before it builds anything. With the release copy, that stop came later (the copy takes only what the catalog names,
  so a leftover `x.s1tmp` no longer stopped it), after the move: at 01:30 the owner's `deploy\out\tibiaot-bundle.tar.gz`
  and `LunarisClient-4.1-windows.zip`, with their `.sha256` files, went into `deploy\out\build-20261008-013053\previous`.
  package-run's own check found it ("new folders 1"); the four files went back unchanged (each matches its `.sha256`, the
  zip equals the website's copy) and the build folder was removed, about 25 minutes later.
- **Why it got through:** a test ran a build script in the folder that holds the owner's files; my new step ran before
  the script's read-only checks; and I ran my own runner (scratch outputs, protected files hashed) but not every other
  test that calls the script I had changed until after the change.
- **Fixed:** `e2aed566`: build-bundle checks the client again, read only, before it makes or moves anything;
  package-run's stop test builds into a folder of its own; package-run, release-build-run and the suite green.
- **Prevention:** a test runs a build script only with a scratch output folder, never in `deploy\out`; a script's
  read-only checks come before anything it moves or writes; after changing a shared script, run every test that calls
  it (search the test folders for its name) before running anything else that does.
- **Sweep:** the tests that call `build-bundle.ps1`, `build-ltc.ps1`, `release-update.ps1` or `make-installer.ps1`
  (`deploy\tests`, `deploy\ltc\feasibility`, `scripts`): package-run's stop test was the only one without its own output
  folder (fixed); the others pass `-Out`/`-Feed` to scratch, or refuse before building (redirect-run).

### L59: A rest measured with os.time() ended up to a second before its own timer (2026-10-08, Lua, timing)

- **What happened:** the Silencer Plateau (P0-G, the Walls of Roshamuul) rested 25 minutes after a raid. Our code
  refused a chamber while `os.time() < busyUntil` and ended the rest with an `addEvent` of the same 25 minutes.
  `os.time()` counts whole seconds and the timer milliseconds, so the rest ended up to a second before its timer ran.
  A chamber used in that second lit a sixth lava hole and started a second raid, and the first raid's timer then
  opened the plateau in the middle of the second.
- **Why it got through:** the test checked the plateau during the rest and after it, never at its edge; `os.time()`
  and `addEvent`'s time looked like one clock.
- **Fixed:** f99c0fc4 (found by the adversarial review before the commit): the plateau takes no chamber while its five
  lava holes are lit, and only the rest's timer puts them out; raid timers carry the cycle's number (L54), shrine
  timers their end time; the state lives in the `Roshamuul` table, so a `/reload` keeps it. Test `rs4_walls`: a
  chamber with `os.time` stubbed to the rest's end is refused (the old code started a second raid of 90 silencers).
- **Prevention:** a wait that a timer ends is ended only by that timer: the state the timer clears is the check, never
  `os.time()` against the same end; a test stubs `os.time` to the end. `deploy/QUALITY-STANDARDS.md` 2.2 ("Waits a timer
  ends"); memory `canary-engine-pitfalls` ("Seconds vs milliseconds").
- **Sweep:** `server/data` and `server/data-otservbr-global`, files with an `os.time()` comparison, an
  `os.time() + ...` end and an `addEvent`: 3. Ours (fixed); The Primal Menace's spawn intervals and Soul War's taint
  cooldown use `os.time()` alone, and no timer ends their wait: no other case.

### L60: Items a script makes start no decay (2026-10-08, Canary, items)

- **What happened:** the Walls of Roshamuul's crude horn of bone (`player:addItem`) and the silencers' excretions
  (`Game.createItem`) were to expire after 24 hours and 60 minutes (items.xml), but Canary starts an item's decay only
  when it is moved, transformed or loaded at a login: they never expired. The map's 89 excretions were worse: Canary
  turns decay off for map items of a type with a decayTo (mapcache.cpp), and the map brought them back at every start,
  890 inquisition gold a day for no fight.
- **Why it got through:** we took items.xml's duration to start by itself, and the test read
  `getAttribute(ITEM_ATTRIBUTE_DURATION)`, which shows the full time on an item whose decay never started: it passed
  with the bug.
- **Fixed:** f99c0fc4 (the adversarial review, before the commit): `item:decay()` (no argument: it only starts the
  decay) where the items are made; the map's 89 excretions taken away at start-up (`startup_excretions.lua`). Test
  `rs4_walls`: the time left drops in 2.5 s (the old code kept the full time).
- **Prevention:** `deploy/QUALITY-STANDARDS.md` 2.2 ("Decay"): a script that makes an item of a decaying type starts
  its decay, and its test checks that the time left drops; memory `canary-engine-pitfalls` ("Decay"). A check could
  follow: a quest-audit check for a decaying type made by script with no `decay()` after it (the sweep below, as a
  rule).
- **Sweep:** items.xml's 3,675 decaying types against the Lua calls that make one with a literal id (`Game.createItem`,
  `:addItem`, `doCreateItem`, `doPlayerAddItem`) and no `:decay()` after: 15 calls in 11 files (finding (108)), the
  fields first (two fire fields and a poison field, which on the floor may never go out). Calls with an id in a
  variable are not covered.

- **Seen again (2026-10-16, the second quality backlog chat, part B):** the sweep's rest fixed (02c850e2), and its own
  method had a hole: `item:decay()` starts nothing on a type with a duration and no `decayTo`, which Canary reads as -1
  (the vial of liquid silver, the lion's mane flower): L86. The moonlight crystals' helmets needed no `decay()` at all
  but CipSoft's resting ids, which turn into their timed form when worn (an equip event items.xml must register).

### L61: Four Canary Lua functions taken at their names in one design (2026-10-08, Lua, engine API)

- **What happened:** the 7-day expiry of the daily rewards (35e4fe22) was designed on four assumptions about Canary's
  Lua API, and all four were wrong. `Item:getContainer()` returns a userdata with no methods (`luaItemGetContainer`
  sets no metatable): the login check would have skipped every backpack. `ItemType:getDescription()` returns the whole
  look ("a temporary gold converter that has 65535 charges left. It weighs ..."), not items.xml's description: every
  reward would have said so. An action's `target` is never nil (`Lua::pushThing(nullptr)` pushes a table): a "fix" for
  a nil target was dead code, and its commit text would have claimed a Lua error that never happens. Advance, login and
  logout events reach every player whatever `registerEvent` says: a test's `unregisterEvent("FamiliarAdvance")` held
  nothing.
- **Why it got through:** the names read clearly and nothing made us open the binding; the first test of the look text
  only searched for "It expires on", so it passed on the wrong text.
- **Fixed:** 35e4fe22 (the slot item's own Container methods, a table of the items' own sentences, the dead guard
  removed); the tests assert whole strings (`rw_expiry`'s literal "It expires on 15 October 2026 at 06:00, US
  Eastern."); the death test puts the familiar look back itself, and the advance event's guard was fixed (b9d3c18b).
- **Prevention:** before a design relies on a Canary Lua function, read its binding in `src/lua/functions` (what it
  pushes, its metatable, the nil cases); tests compare whole texts, not a fragment. Memory `canary-engine-pitfalls`
  lists the four, with two more found the same night: the events' functions are taken off their class when Canary
  loads them, and a summon that moves more than 30 squares from its master is removed.
- **Sweep:** `:getContainer()` in `server\data` and `server\data-otservbr-global`: only `talkactions/god/test.lua` 66,
  as a yes/no (it works; the binding is finding (10) of "Findings (the reward wall chat)"); `ItemType():getDescription()`:
  only `libs/compat/compat.lua` 1132 (`getItemDescriptions`, called nowhere); the advance events that assume
  `registerEvent` matters: only the familiars' (fixed). The search itself had a trap: the Grep tool on the folder
  `server` with a `*.lua` filter found nothing, also code that is there (two sweeps said "nothing calls it"); the
  folders were searched one by one (L19, seen again below).
- **Seen again:** 2026-10-08 (quest lane 2, K6 Aspiring Oracle, its adversarial review): onDeath's `mostDamageKiller`
  is not the creature that did the most damage. While a party shares experience, Canary names the party's leader
  whatever the damage (`Creature::onDeath`, creature.cpp:557-560), and only attackers who hit within `pzLocked` count.
  Enusat's kill credit used it: fixed before the commit with `Kilmaresh.mostDamagePlayer`, which sums the damage map.
  K4's cultist count did too (finding (114), fixed the same day); 70 datapack files read `mostDamage*` (finding (115)).
  Strengthened: memory `canary-engine-pitfalls`. The Grep tool on `server` with a filter found nothing again; the
  folder `server/data-otservbr-global` found the 70.
- **Seen again (quest lane 1, P0-G2 part B, 2026-10-08):** the finished tea's check used `Item:getContainer()` on an
  item that is no container; `rs9_dream` caught it before the commit (cf34d093).
- **Seen again (2026-10-21, the cloud T2 round, T2-05):** `creature:getOutfit()` is the outfit shown now (a disguise
  while one is on) and `setOutfit()` writes the saved default: the guild leader's `!outfit` saved a member's illusion
  for good. Fixed 73024c65 (`cloud_t2_guild_outfit`).

### L62: A shared test helper's safety timer was shorter than a test that used it (2026-10-08, tests)

- **What happened:** `deploy/tests/km_lib.lua`'s `KM.listen` (K1, 9c58a260) recorded a bot's server messages and,
  should a test die without its finish, stopped recording 120 s after it started. `km2_fafnar` (1e0a9866) checks the
  statue message about 120 s in: it passed at 119.7-120.0 s, then failed at 120.015 s in K4's regression run (2026-10-08
  08:23, "a statue twice: Your questlog has been updated."): the listener had stopped, and the check read an older
  message. `qw_lib.lua`'s walkthrough fallback (P0-E) counted the default 1.3 s for every step, so a walkthrough whose
  steps wait longer (the `gap` field) could be ended by its own fallback before its last steps.
- **Why it got through:** the fallbacks were set by feel, not measured against the tests that use them; `km2_fafnar`
  grew past 120 s after the listener was written, and passed on luck by fractions of a second.
- **Fixed:** (the commit with this lesson) `KM.listen`'s fallback is 30 minutes (each test's finish stops listening
  first); `QW.fallbackDelay` adds every step's own gap. Test `tools_test_fallbacks.php` in `tools-suite.ps1` loads both
  helpers in LuaJIT with stand-ins and measures the delays (the old helpers: 120,000 ms; 72,200 ms for 129,000 ms of
  steps).
- **Prevention:** a check that blocks (`tools_test_fallbacks.php`); a shared helper's safety timer is computed from the
  test's own length or outlasts any test; memory `quest-bot-testing`.
- **Sweep:** the 25 shared helpers (`deploy/tests/*_lib.lua`): `addEvent` only in `km_lib.lua` and `qw_lib.lua`, both
  fixed. Tests with their own fallback (21 single tests, e.g. `af3_rhargu` 85 s, `ciq_full` 120 s) size it for
  themselves and were not checked one by one. One walkthrough fallback message stands in a server-1 log of 2026-10-07
  (`si_gates`, after its own DONE: a second walkthrough in the same test, not looked into).
- **Seen again** (2026-10-14, quest lane 2 K14, found by its adversarial review): the other edge. The GOD-client steps
  `km3b_carried_setup`, `km6b_wine_setup` (both 2026-10-08) and the new `km9b_boats_setup` put GOD back 60 s after the
  setup, should the run stop half-way, but `run.ps1 -Seconds 30`/`40` logs GOD out before that: the timer found no GOD
  and still threw the saved state away, so not even the next setup could put his keys and place back. Fixed (the commit
  with this line): the three timers fire 20-25 s after the setup, and keep the state when GOD is gone. Stronger
  prevention, a check that blocks: `tools_test_fallbacks.php` now reads every test's own literal `addEvent` delay against
  its run line's `-Seconds` and fails a delay that outlasts the clients. Its first run found three more, recorded and
  left to their owners: `ciq_full` (120 s for a 60 s run), `al3n_npcs` (200 s for 120 s) and `pr8b_suhayla` (50 s for
  45 s); the last two belong to the custom content D102 scratched.

### L63: An Action registered by square stopped the items players carried on that square (2026-10-08, Canary, datapack)

- **What happened:** A Shark in Need's book (K5) and Midnight Rituals' bark peeler crates (K3, cf09f8af) had Actions
  registered by square (`action:position(...)`), and players can stand on those squares. Canary's
  `Actions::getAction` (`src/lua/creature/actions.cpp:223-230`) looks the used item's square up first; an item a
  player carries stands on its carrier's square, and for a carried item it answers "no Action". So a player standing
  there could use no potion, rune or food from the bags ("You cannot use this object."). `km3b_carried_setup` showed
  it through GOD's real client on the old code: a ham used by its hotkey was eaten on a plain square of the crates'
  room and not on a crate's square.
- **Why it got through:** a wrong idea of how Canary behaves (OTServBR registers many objects by square, and we
  copied the habit), and no test of that kind: our tests called the handlers directly (`t.capture`), and no player
  used their own items on those squares. K5's adversarial review found the book (High).
- **Fixed:** the book by its unique id 57549 (76f98b73); the crates by the unique ids 57518-57520 on their top crates
  (the commit with this lesson). Tests: `km3b_carried_setup` (8 of 9 on the old code), `km3_rituals` (the crates'
  ids), `km5_shark` (the book's).
- **Prevention:** a check that blocks: the quest audit's `pitfall-position-action` (`tools/quest-audit`; the squares
  as the server has them, from `tools/mapaudit`'s new `squares.tsv`; a blocking item a startup script puts on a square
  goes in the global `StartupItems`). Register an Action by the item's unique or action id. By square only where
  nobody can stand (a wall, a sarcophagus, water), or on a teleport or a floor change. Move events by square are not
  affected. Memory `canary-engine-pitfalls`.
- **Sweep:** every Action registered by square (51 registrations, 176 squares): 163 squares are blocked or without
  ground; 13 can be walked on. Ours: the 3 crates (fixed); the Scorpion Grave's 2 squares (K1), blocked once its
  startup script places the grave (listed in `StartupItems` now). Rotten Blood's entrance (33069,32405,15) holds a
  teleport. Seven others are in the audit baseline and the tracker's Quests finding (113): `actions/object/rope_down.lua`
  (33014,32983,7), The Adventures of Galthen's Yselda shortcut (32419,32458,7; 32528,32488,11), An Ancient Feud's
  stump (33136,32353,5), The New Frontier's hidden note (33165,31249,11) and vine (33021,31536,4), and The Way of the
  Monk's Blue Valley teleport (32203,32303,6).
- **Corrected (2026-10-08):** An Ancient Feud's stump (33136,32353,5) and The Way of the Monk's Blue Valley sphere
  (32203,32303,6) are placed at startup and block their squares (the P0-B chat's catch): both are in `StartupItems`
  now, and `startup_items_block` checks every entry on the running server. Five others remain (Quests finding (113)).

### L64: An NPC farewell set as a table was never said, and the tests passed (2026-10-08, NPC lib, tests)

- **What happened:** Alyxo's farewell (The Boards that Mean the World, a6283db6) was set as a table of lines
  (`npcHandler:setMessage(MESSAGE_FAREWELL, LINES.farewell)`), and so was Ninev's while A Shark in Need was built.
  `NpcHandler:unGreet` says the farewell and then ends the talk (`removeInteraction`), which cancels a table's delayed
  lines (`eventDelayedSay`); one line, as text, goes through `eventSay` and is said. `onWalkAway` hands its line to
  `npc:say` as it is, so a table there is no line either. A greeting set as a table is said (the talk goes on).
  `deploy/tests/tools_npc_end_lines.php` shows it with Canary's own npclib.
- **Why it got through:** a wrong idea of the npclib (a table of lines is always said in order), and a test gap: our
  walkthroughs (`qw_lib.lua`) record what the NPC script hands to `NpcHandler:say`, not what reaches the player, so
  `km4_boards` saw the farewell's lines. K5's adversarial review found it (Medium).
- **Fixed:** both farewells as one line of text (76f98b73).
- **Prevention:** a check that blocks: the quest audit's `pitfall-npc-table-end` (the harness records every farewell
  and walk-away line set as a table, by file; with Alyxo's file of a6283db6 it reports her farewell), and
  `tools_npc_end_lines.php` in `tools-suite.ps1` (the npclib's behaviour the check rests on). A farewell or walk-away
  line is one line of text. Memory `canary-engine-pitfalls`. Found on the way: the audit's harness never runs the real
  npclib (`npc_handler.lua`'s `if NpcHandler == nil` sees the harness's stand-in), so the check records on the
  stand-in's instances (README "Limits").
- **Sweep:** `setMessage(MESSAGE_FAREWELL` or `MESSAGE_WALKAWAY` with anything but a text in the datapack's NPC files
  and libs: Alyxo, Ninev (both fixed) and The Oracle (`T["Oracle:14"]`, a text). The audit over all 1027 NPC types finds
  none now. Not checked: an NPC callback that says a table and then ends the talk itself (the same cancel).

### L65: A request read the time before it waited for the row it judged (2026-10-08, login server)

- **What happened:** the login server's Remember Me login and its forget took `time.Now()` before their transaction,
  then compared the device's row, read under its lock, with that time. A forget that committed while the request
  waited for the row (or for a database connection, or between two deadlock tries) was judged by the earlier time: the
  waiting login made the forgotten device work again, a lost reply's grace let the replaced token in after the device
  ended, and the owner's forget of that token counted as an ordinary one, so the thief's game session lived on (Astra
  04 round 3, A-12). The password login's 10-device cap had the same shape (A-12's review).
- **Why it got through:** the Go tests passed one fixed time, so the order of "read the clock" and "lock the row" never
  showed; the live race tests (L33) held a request at its last step, never at its first lock wait with an end landing
  during it.
- **Fixed:** 9710d767 (the token login and the forget read the clock once their lookup has returned, on every try),
  a40cf749 (the cap's time once the account is locked).
- **Prevention:** a time compared with a locked row is read after the lock, on every try. The clock is passed as a
  function; the Go test's clock moves when the lookup runs (sqlmock's matcher counts the lookups: `lockedClock` in
  `remember_tokens_test.go`); a live test holds the row from a second connection while the request waits and ends it
  during the wait (`p5_astra04_r3.php`, in `login-suite.ps1`). Proposed for `deploy/QUALITY-STANDARDS.md` (for the
  rules' owner to decide).
- **Sweep:** every time the login server and the website compare with a row or a lock. The login server: the cap
  (fixed with B-10); the failed-login limits read their time under their mutex already (`failures.go`); a new session's
  expiry and the hourly prune only write or delete by time (an early time ends a session a wait sooner, or prunes it an
  hour later). The website: Payments' VIP days read the time after the row's lock (`Payments.php:1001-1003`); the
  highscores cache compares with a time read before its lock (`Highscores.php:257-265`: a cache, at worst a list a few
  seconds older); the character-creation lock compares no time. Nothing else found.

### L66: A use handler waited for a target the client can never send (2026-10-08, tests, client data)

- **What happened:** the Aspiring Oracle's sacrifices (quest lane 2, K6, before its commit) went by the wine used on a
  statue: `Kilmaresh.Oracle.onWine` waited for the statue as the use's target. The sacramental wine (36601) has no
  "use with": no multiuse flag in the server's or the client's appearances. So the client offers no crosshair,
  Canary's `Game::playerUseItemEx` refuses a "use with" of it (`game.cpp:4380`), and its plain use hands the Action
  the engine's stand-in for no target (`Lua::pushThing(nullptr)`: a table, L61). No player could have finished the
  mission, and `km6_oracle` passed 91 of 91: it captured the handler and passed a statue item as the target.
- **Why it got through:** a test gap and a reading gap. The test fed the handler a call the game can never make, and
  the item's client flags were not checked (they were for K1's key and holy water). TibiaWiki BR's walkthrough
  ("usar o vinho na estátua") was read as "use with", while TibiaWiki's spoiler, saved in the same folder, says
  "use the Sacramental Wine near each statue". A check of the item flags and K6's adversarial review found it the
  same hour.
- **Fixed:** the sacrifice goes by where the player stands (a listed statue within two squares, on the player's floor),
  with the spoiler's words for each statue (the commit with this lesson). `km6_oracle` calls the handlers with the
  engine's shapes, and `km6b_wine_setup` uses the wine through GOD's real client by its hotkey (the waiting version
  counted nothing there).
- **Prevention:** `KM.onUse` (`deploy/tests/km_lib.lua`): a plain use gets the engine's stand-in table, and a "use
  with" call for an item without the multiuse flag fails the test. A quest item a player uses gets one real-client
  use in a test (the `km3b`/`km6b` pattern: GOD's client, `"@use 65535,0,0,<id>,0"`). A check that blocks: the quest
  audit's `pitfall-use-target` reports an Action on item ids whose handler reads its target while none of the ids has
  the multiuse flag (the commit that adds this line; with the first Oracle it reports the wine). Memory
  `canary-engine-pitfalls` (use and use with, the stand-in table).
- **Sweep:** every Kilmaresh item a handler uses on something: the sceptre 31414, the potion 31350, the shards
  31354-31356, the pick 31613, the peeler 31328, the honey glass 31331, the auger 31334, the cage key 31379, the wool
  31725, the net 31489, the small emerald 3032 and the gem 36706 have the flag; only the wine has not
  (`server/data/items/appearances.dat` and both client assets agree). 93 test files call use handlers directly (285
  calls in `deploy/tests`); they were not checked one by one: the audit check covers the code they test. Its first
  run over the datapack found one more: The Curse Spreads' golden symbol of Suon (27499), whose handler waits for a
  totem as its target, so the mission's totems step cannot be done (finding (117), High; its test passed a totem).
- **Seen again (2026-10-08, quest lane 2, Wanted before its commit; its adversarial review):** `km7_wanted` called the
  knives' handlers with the bot's own square as the positions of the mirror it carried, while the engine passes the
  client's container position (x = 0xFFFF) for an item in a bag. The secret agent tools' chain (`toolgear.lua`: rope,
  shovel, pick, then the machete's `onDestroyItem`) refuses any item in a bag ("Sorry, not possible."), so the
  spoiler's way failed for a carried mirror while the test passed. Fixed in the commit that adds this line: the tools'
  hook before their chain, and `KM.onUse` passes the engine's positions by default (`KM.enginePos`: a carried item at
  0xFFFF, a map item at its square), so km7 now calls the tools' own Actions. Sweep: every km test calls use handlers
  through `KM.onUse` (the km group passed with the new positions); the other test files' direct calls not checked one
  by one. The review's other finding of the same kind, a quest's table read unguarded in a shared tool script (a load
  failure of the quest's lib would break every knife): Wanted's hooks guarded; An Ancient Feud's flower line
  (`AncientFeud.ITEM.FLOWER` in `onUseKitchenKnife` and `skinning.lua`) still reads it unguarded (Low, left for its
  next change).

### L67: An exchange took first and gave back on failure, and the give-back failed too (2026-10-08, Lua, items)

- **What happened:** the Regalia of Suon's first version (quest lane 2, K13, before its commit) took Yonan's four parts,
  then gave the Regalia, and gave the parts back when the Regalia did not fit. Whatever refused the Regalia refused the
  parts too: a full main backpack (Canary's `Player::queryDestination` skips a full container and never looks in its
  bags for a non-stackable item) or a character over its capacity (wheel points moved, an imbuement ended, levels
  lost). With a full main backpack all four parts were lost, once-only mission rewards. Its adversarial review found
  it and reproduced it with a LuaJIT model before the commit.
- **Why it got through:** the design assumed "their places are free, so it fits"; and the test stubbed
  `Kilmaresh.give` to refuse the Regalia only, while the parts went back through the real give: a stub that refuses
  one item cannot show a cause the others share.
- **Fixed:** the Regalia into the bags first, nothing taken when it does not fit, then the four parts (the other
  Kilmaresh rewards' order); `km8_regalia` fills the main backpack for real (labels) with the parts in a bag inside it.
- **Prevention:** an exchange (parts for a whole, an item for a reward) gives the new item first and takes the old
  ones after, never a give-back; a test of "it does not fit" uses the engine's real refusal (a full main backpack, too
  little capacity), not a stub for one item. Memory `canary-engine-pitfalls` (a full main backpack hides its bags).
- **Sweep:** data-otservbr-global searched for other take-then-give-back code by the review: none. The engine's
  behaviour is finding (120) (rewards given "anywhere" fail or drop while inner bags have room).
- **Seen again (2026-10-14, playtest chat C):** the class in the engine itself: its equip exchange took the worn item
  off and gave nothing back when the equip was refused (L73, fixed in 6ac04447). And finding (120)'s full main
  backpack made Canary's `/i` put every stack into a backpack it never placed, with `addItemEx`'s answer unchecked
  (8e6caccb: `/i` places the stacks itself). Strengthened: L73's rule covers the engine; the datapack's other
  unchecked adds are finding (152).

### L68: A stream viewer got the streamer's packets as they were, built for what the streamer's client knew (2026-10-14, engine, Lunaris Client)

- **What happened:** the owner streamed with one Lunaris Client and watched with another; the viewer crashed
  (2026-10-08 16:47, report LR-QNC2D6: an access violation in OTClient's `ProtocolGame::getCreature`,
  `LunarisClient.exe+0x28133c`). Canary's livestream sends the streamer's own packets to its viewers as they are
  (`LivestreamManager::broadcastPacket`), and the server builds them with the streamer's known-creature set: a creature
  the streamer's client had met before the viewer came arrived as "known" (0x62), and the viewer's client had none. The
  same forwarding sent the answers to the streamer's pings to the viewers, and the packets carry the layout of the
  streamer's kind of client, so a Standard Client could not read a Lunaris Client's stream, nor the reverse.
- **Why it got through:** Part D (chat 5, 2026-10-01, fdbdd3a0) tested the stream only with `setup/bot.php` viewers,
  which never read a creature description, and its scene never let the streamer meet a creature before a viewer came;
  no real client watched a stream in any test. "Watching works on 15.11 without engine changes" was concluded from those
  bots. Canary's own contract for the feature (`docs/systems/livestream/system-contract.md` upstream) covers the
  viewer's login and the packet filters, not what each client knows. The same family as L26 and L36: a stand-in for the
  real client hid what the real client does.
- **Fixed:** engine f05 and client c13 in 8fabf1f7. Test `deploy/ltc/feasibility/livestream-run.ps1` with
  `deploy/tests/ls1_viewer_scene.lua`: a real Lunaris Client watches while a Rabbit the streamer met before comes back
  and Bot Tester 2, logged out at the join, logs in again with its old id. On the engine before, the client before c13
  crashed at the owner's address and the one with c13 missed both creatures; now both pass. f05's first version taught
  the viewer every creature the streamer knew at the join; its adversarial review found that a player who had logged out
  was never taught and came back "known", so the final version marks such creatures for a full description instead.
- **Prevention:** a feature that sends one client's view or data to another client (the livestream, anything like it)
  is tested with the real receiving client, with a state only the sender's client has (a creature it met before) put
  in front of the receiver; bots that don't read what they get prove only that the connection stays up
  (QUALITY-STANDARDS 2.6). A check that blocks: the test runs in `deploy/tests/engine-suite.ps1`. Memory
  `canary-engine-pitfalls` (the livestream section) and `otclient-ltc` (c13).
- **Sweep:** the livestream is the only place where one connection's packets are written to another
  (`writeToOutputBuffer` on another protocol: `livestream.cpp` only; `player.cpp` and `player_wheel.cpp` write to the
  player's own client). Every packet that teaches a client a creature starts with an opcode the viewers get. In the
  client, the other 24 creature lookups in `protocolgameparse.cpp` already return or skip on a missing creature. The
  website's Livestreams page already told viewers to use the streamer's client.

### L69: A test helper's square search took a house's square, where the engine silently refuses a forced teleport (2026-10-14, tests)

- **What happened:** `KM.quietSpot` (`deploy/tests/km_lib.lua`, K1 9c58a260) looks for a free protection-zone square
  near Thais' temple to park Bot Tester 1. Houses are protection zones too, and when the squares nearer the temple were
  taken (an NPC walking within 8 squares, another creature), it took "Farm Lane, 1st floor (Shop)" (32377,32233,7).
  `Creature:teleportTo` answered false: `Game::internalTeleport` asks the square with `FLAG_NOLIMIT`, but
  `HouseTile::queryAdd` answers PLAYERISNOTINVITED (7) for a player who is not invited before `Tile::queryAdd` looks at
  the flag, and the reason is logged at debug only. `km9_shortcuts` (K14) failed "the bot never left its quiet square"
  twice on server 2 (12:56 and 13:00); a diagnostic test showed the house. `KM.freeNear` and `KM.stepOnto` searched
  the same way.
- **Why it got through:** the searches tested the flags that make a square walkable (ground, blocking, floor change,
  teleport, creatures, protection zone); a house's rule is per player and is in no flag. The tests passed whenever the
  nearer squares were free, and nothing checked `teleportTo`'s answer (the helpers compared positions later or not at
  all).
- **Fixed:** (the commit with this lesson) the three searches skip a house's square; `km9_shortcuts` checks the first
  teleport's answer. Test `km_lib_squares.php` (LuaJIT, stand-ins) in `tools-suite.ps1` fails on the old helper (three
  checks) and passes now.
- **Prevention:** a check that blocks for these helpers (`km_lib_squares.php`); a square picked for a player also skips
  `tile:getHouse()`, and a test that moves a character checks `teleportTo`'s answer; memory `canary-engine-pitfalls`.
- **Sweep:** `deploy/tests/*_lib.lua`, every search that picks a square for a character by its flags: 11 more without
  a house check, in other chats' helpers. `dj_lib.lua:101`, `es_lib.lua:216` and `rsu_lib.lua:115` look for a
  protection-zone square as `KM.quietSpot` did, the likeliest to take a house (`rsu_lib`: fixed by quest lane 1 in
  2d37ca16, the same day); `gm_lib.lua:142`, `cs_lib.lua:104`, `af_lib.lua:112`, `n3_lib.lua:20`, `rm_lib.lua:131`,
  `qw_lib.lua:40` and `:69`, and `vdt_lib.lua:103` take any walkable square. `kt_death_lib.lua:88` checks the house
  already, and `pr_lib.lua:125` takes no protection zone, so no house. The other ten are listed for their owners (told:
  quest lane 1). Possibly, not verified: the
  unexplained way back of K2's bot (L06 seen again, 2026-10-08: left in the Ambassador's Mind) was a teleport to
  `KM.quietSpot`'s square that fell on a house.

### L70: A Lua error in a login event refuses every login (2026-10-08, Canary, login)

- **What happened:** Waters of Life (P0-G2 part C, 9f5b457e) added a login event that calls its quest library to put a
  player out of the reward room after its time. The first draft called `Roshamuul.Waters.onLogin(player)` directly.
  Canary's `CreatureEvents::playerLogin` (creatureevent.cpp:63-73) runs every registered login event and refuses the
  login when any of them fails: a library that did not load, or a nil inside it, would have locked every player out of
  the server, not just out of Roshamuul.
- **Why it got through:** login events looked like any other event, where an error only breaks that one script; the
  tests called the handler with a loaded library, so the failing case never ran. The adversarial review of part C caught
  it before the commit.
- **Fixed:** (9f5b457e) the login event looks the library up and calls it under `pcall` with a nil guard, logging the
  error; test `rs10_waters` "without the library the login still goes through". The later login events of P0-G2
  (`actions_mend.lua`, `actions_soothe.lua`) do the same, with the same test (`rs12_mend`, `rs13_soothe`).
- **Prevention:** a rule (QUALITY-STANDARDS 2.2 "Login events": a login event's own work runs under `pcall`, its
  library looked up at call time) and a test per login event that removes the library; a quest-audit check is proposed
  in finding (121).
- **Sweep:** `data-otservbr-global/scripts`, every `onLogin` body that calls a quest library: three without a guard,
  `almanac/almanac_places.lua:116` (`Almanac.onLoginPlace`), `the_way_of_the_monk/login.lua:7`
  (`TheWayOfTheMonk.onLogin`), `child_of_destiny/child_of_destiny_events.lua:18` (`ChildOfDestiny.TOWN`): finding (121)
  for the quality chat. `data/scripts` holds Canary's own login events (left: upstream).

- **Seen again (2026-10-15/16, the second quality backlog chat): outside the quest folders, and in the logout events.**
  Twelve login events of finding (7) used their library straight, and the check that blocked the class covered the
  quest folders only, reported only a function's first use, and left the logout events out, though Canary refuses a
  logout the same way (`CreatureEvents::playerLogout`; a failing one also stops the logout events after it, the Moon
  Hunts' kill write among them). The adversarial review found more the first pass missed: `login.lua`'s other calls of
  our systems (VIP, Founder packs, loyalty, the events calendar), the familiar's login (`FAMILIAR_ID[...]`: an index the
  check could not see), and a log keyed on the error text alone (two parts failing alike logged one line). Fixed:
  779a8de1 (fifteen events; each distinct failure logged once with what was left undone; test `qb2_login_guards.php`,
  235 checks, mutations caught). Strengthened: `pitfall-login-unguarded` checks every script folder, the logout events,
  indexes, global calls, the `x.onLogin = function` form and a call right after `Lib and`; QUALITY-STANDARDS 2.2.
  Still not seen by the check: methods our libraries add to Canary's classes (recorded).
- **Seen again (2026-10-21, the cloud T2 round, T2-08):** `player:loadTrackedMissions(false)` ran bare in
  `login.lua`: a helper of `data/libs/functions` that builds text from our Quest Log catalog is not "Canary's own".
  Fixed 92862c98 (`cloud_t2_login_tracker`). The check's blind spot above: proposed to the checks chat (the cloud T2
  row's (16)).

### L71: A fix was judged by three clean runs of a symptom that came once in five (2026-10-14, engine, tests)

- **What happened:** f05 (8fabf1f7) stopped forwarding the answers to the streamer's pings to livestream viewers, and
  its record said that ended "Got an invalid ping from server" in the viewers' log: three runs on the new engine had no
  such line. At 15:15 playtest chat C's engine suite failed on six of them in `livestream-run.ps1`; the run passed alone
  at 15:21. The error had a second cause: upstream Canary's viewer branch reads a client's ping bytes the wrong way
  round (it drops the viewer's 0x1D ping and answers its 0x1E reply). The viewer replies to the streamer's forwarded
  5-second server pings, and when the first of those reaches it before the client's own first ping (a second after it
  enters), its counters never match again: about one join in five. The engine suite failed on it, by chance, for a chat
  whose change had nothing to do with it.
- **Why it got through:** the cause was taken from the first explanation that fitted (a forwarded answer), and the fix
  was judged by the symptom across a few runs. Three clean runs miss a one-in-five symptom about half the time
  (0.8 x 0.8 x 0.8 = 0.51). Neither end's ping code was read: the client's (`Game::processPingBack` and its counters)
  and the server's viewer branch.
- **Fixed:** f06 in 645aa8d2: the viewer branch answers 0x1D and leaves 0x1E alone, as the player branch does. Test
  `deploy/tests/ls2_viewer_ping.php`: a bot viewer sends the bytes itself, alone on the stream (the scene's new "leave"
  and "ping" steps), and its pings must be answered while its replies to a server ping must not be. On the engine
  before f06 it failed both checks (0 of 3 pings answered, 3 answers it never asked for) while every other check of the
  run passed; on f06 it passed both, and the run passed. It runs in `livestream-run.ps1`, so in the engine suite. Its
  adversarial review found that the test as first written put a second viewer beside the real client: two viewers at
  once raise the streamer's livestream record, which a test can't put back from Lua. The ping viewer now comes alone.
- **Prevention:** a symptom that depends on a timer's phase (pings, creature thinks, saves, respawns) is proven fixed by
  a test that drives the mechanism itself (the exact input in, the exact answer out), not by clean runs of the symptom;
  read both ends of a protocol exchange before naming the cause. QUALITY-STANDARDS 3.1; memory `canary-engine-pitfalls`
  (the ping bytes, and `setup/tibia-protocol.php` naming them Canary's way).
- **Sweep:** the ping bytes are read in three places in `protocolgame.cpp`: the player branch and `parsePacketDead` read
  them as the client sends them, and the viewer branch read them the other way round (f06). The Lunaris Client's side
  was checked in `protocolgamesend.cpp`, `protocolgameparse.cpp` and `game.cpp`. Two traps found on the way: our bot
  client's `readFrame` drops a frame's length when the body misses a short timeout (Phase 7 finding (7)), and an
  uncommitted fix diff in `deploy\canary\fixes` goes into any chat's engine build (f06's sat there 15:36-15:38 while
  chat C's install build was due; moved out, chat C told; Phase 7 finding (8), memory `tibiaot-project-basics`).

### L72: A callback's parameter named `type` hid Lua's type() (2026-10-14, NPC Lua)

- **What happened:** P0-H1 rewrote Gnomally's token trade. Its callback kept the NPC files' usual signature
  `creatureSayCallback(npc, creature, type, message)`, whose third parameter is the talk type, a number, and the new
  code asked `type(chosen[playerId]) == "table"`. Every "yes" after an offer or a token count raised "attempt to call
  local 'type' (a number value)": no token trade and no renown trade worked, and each further "yes" logged the error
  again. Nothing moved before the error, so nothing could be duplicated.
- **Why it got through:** LuaJIT's syntax check and our load check cannot see it (a local may hold anything), and
  the parameter's name came from the template every NPC file copies; the NPC's own walkthrough test was its first run.
- **Fixed:** the parameter is `talkType` (`npc/gnomally.lua`, both copies). Test: `bb2_tasks` (the relations count, the
  tokens taken away before the "yes", the supply package): 139 passed and 21 failed on the first version, 172 passed
  on the fix; the adversarial review of the batch found the same.
- **Prevention:** a check that blocks: `deploy/tests/tools_lua_shadowed_type.php` (in `tools-suite.ps1`) reads every
  Lua file of `server/data`, `server/data-otservbr-global` and `deploy/server-overrides` and fails on a function with a
  `type` parameter that calls `type(` in its body; it fails on the buggy callback and passes the fix.
- **Sweep:** 8,024 Lua files: no other case. 491 NPC files name the parameter `type`; outside Gnomally, the two calls
  of `type()` in NPC files (`blind_orc.lua:52`, `walter_jaeger.lua:166`) sit outside those callbacks.

### L73: An upstream move took the worn item off for an equip it then refused, and never put it back (2026-10-14, engine, items)

- **What happened:** in the owner's playtest of 2026-10-14, gear above the character's level, dragged onto a worn slot,
  left the worn item on the ground where the new one had lain, and nothing was equipped. Canary's `Player::queryAdd`
  answered "needs an exchange" for an occupied slot before it checked whether the player may wear the new item;
  `Game::internalMoveItem` moved the worn item to the new one's place, asked again, got "You cannot dress this object
  there." and never moved it back. The same for another vocation's armor, for an item too heavy once the worn one was
  off, for the equip hotkey (it took the worn item off before its own check), and for `player.lua`'s two-handed block
  (it moved the other hand's item into the bag first).
- **Why it got through:** upstream code that no test walked: no test moved gear a character may not wear onto an
  occupied slot, and the staff's tests ran as GOD, whose group wears anything (`ignoreweaponcheck`). A refusal is an
  ordinary message, so only the result showed (the item on the floor), and only a player saw it.
- **Fixed:** engine l01 and `player.lua`'s block in 6ac04447 (playtest chat C, part C1): the equip check before the
  exchange, the undo of a failed exchange (its decay started again), the hotkey's check before it takes anything off
  and its put-back, `player:canWearItem` for scripts. Test `eq_moves`: 17 cases by a scripted real client with a
  normal level-25 knight (from the floor, the backpack, a bag on the floor, the hotkey), in `engine-suite.ps1`: the 14
  bug cases failed on the exe before, 3 more on l01's first build (its review), 52 of 52 now.
- **Prevention:** a move or exchange that takes something out first puts it back when a later step fails, in the
  engine too (L67's rule, written for scripts); a test of something a player may not do uses a normal character
  (group 1), never only GOD; the item-move cases run with every engine build (`engine-suite.ps1`).
- **Sweep:** the engine's other moves of an item in two steps, read in C1 and its review: the onItemMoved event fires
  after a move that failed (finding (146)), a trade's second move is not checked (147), and an exchange can put the
  worn item onto a square that passes it on (149). None was run; all three are for engine chat M.

### L74: Four files defined the same global helper, and each combat callback called whichever loaded last (2026-10-14, datapack Lua)

- **What happened:** P0-H1's review of Dangerous Depths' rockfall (`movements_gnome_avalanche.lua`) found that it and
  three Soul War monster spells (`freed_soul_spell.lua`, `remorseless_wave.lua`, `source_of_corruption_wave.lua`) each
  defined a global `function spellCallback(param)` and called it from their own `onTargetTile`.
  `combat:setCallback(CALLBACK_PARAM_TARGETTILE, "onTargetTile")` binds the file's `onTargetTile` when the file loads,
  but the `spellCallback` it calls is looked up when it runs: the definition of the file loaded last. One of the four
  decided the damage of all four, and the load order differs between Windows and the VPS.
- **Why it got through:** each file is right on its own. LuaJIT's syntax check, our load check and the quest audit read
  one file at a time; the spell template that upstream copied names its helper the same in every file; nothing compared
  the rockfall's damage with TibiaWiki's.
- **Fixed:** the helper is `local` in each file (both copies), in P0-H1's Dangerous Depths commit; the same sweep gave
  Rottin Wood's trap its own `rottinWoodRemoveItems` (Grimvale's library defines a global `removeItems` too).
- **Prevention:** a check that blocks: `deploy/tests/tools_lua_global_helpers.php` (in `tools-suite.ps1`) reads every
  Lua file of both datapacks and fails when two files define a top-level function of one name differently while code
  calls it by name (a name only bound by `combat:setCallback(..., "name")` is allowed, as the runes'
  `onGetFormulaValues`); it fails on the old copies and passes now. The rule: a script's helper is `local`, declared
  above its first use (L18).
- **Sweep:** 5,440 Lua files: the four `spellCallback` and Rottin Wood's `removeItems`; `setFlag` (two definitions with
  the same result, `bit.lua` and `bitwise_flags.lua`) is listed as equivalent.

### L75: A fix of where an item goes changed one of the two places that ask (2026-10-14, engine)

- **What happened:** m04 (finding (120)) let `Player::queryDestination` look into the bags of a full backpack. Its
  first version kept upstream's answer, the container's index 0, which is an item's index; `Game::internalMoveItem`
  asks that index again (`Container::queryDestination`) and goes into the bag lying there. A trade tests the add with
  `internalAddItem` (one step), then moves with `internalMoveItem` (every step): the test said yes, the move went into
  a full inner bag and failed, and a trade's second move is not checked (finding (147)), so an item could be lost. The
  same step-in was Canary's own when the backpack itself had room and its first item was a full bag (a pick-up
  refused). Found by m04's adversarial review before any commit.
- **Why it got through:** the test checked the add (`addItemEx`), not the move; nobody listed the callers that ask the
  same query twice.
- **Fixed:** e039bf19 (m04: the place is the container's first free slot); `em04_inner_bags` D7 and D8 (`item:moveTo`;
  both fail on the exe before).
- **Prevention:** before changing what an engine query answers (`queryDestination`, `queryAdd`, `queryMaxCount`), find
  every caller that asks it twice, a test and then the act (trades, NPC purchases, `internalAddItem`'s test,
  `internalMoveItem`'s loop), and run both in the test; memory `canary-engine-pitfalls` (the index a destination
  answers is asked again).
- **Sweep:** the callers of `Player::queryDestination` and `Container::queryDestination` in `src/` (`internalAddItem`,
  `internalMoveItem`, m05's check): the trade's unchecked second move is finding (147), for part A5; the stackable
  search's skipped index is finding (176).

### L76: A window judged by its own words, and a move no scene ever made (2026-10-14, Lunaris Client, tests)

- **What happened:**
  - **The Reward Wall:** its suite (`deploy/ltc/feasibility/rewardwall_test/`, the reward wall chat, 2026-10-07) checked
    every hover's words, the timer's text and the buttons' sizes against their words, and all passed. It never
    compared the window with CipSoft's, which is what the owner judges by. The owner's playtest (2026-10-14): "reward
    wall still doesn't look like real tibia". Measured against the owner's Standard Client:
    - the window was 573 x 547 (CipSoft's: 538 x 522), and every panel was off by up to 17 px;
    - black and grey lines were drawn over CipSoft's boxes;
    - the buttons were 63 px wide (43);
    - a reward's two columns were cut to one line each and overlapped;
    - 81,145 pixels differed.
  - **Two more cases from the same root:**
    - rewardwall.diff's mapped fact "are Premium and for days 4 to 7" was wrong for a premium player (the owner's
      picture of day 2 shows it);
    - B3's own first new words said "a a training sword". The server sends names with their article, and the test
      built its expected words the way the code did, so the two agreed. Only the new check "the words stay inside the
      box" caught it (a 250 px line in a 240 px column).
  - **The Helper:** its targeting scenes (`helper_suite.lua`, `p4_helper_suite.lua`) kept every monster on the game
    window. A target walking off it stays known to OTClient (its aware range is 18 x 14), so the Helper kept attacking
    it or waited 3 s. No scene ever moved a target off the screen (the owner's playtest).
- **Why it got through:**
  - The tests compared the window with our own idea of it, never with the reference (CipSoft's window, the owner's
    picture).
  - An expected value built by the same logic as the code agrees with the code's mistakes.
  - A scene tests only the states it sets up, and nobody set up "the target leaves the screen".
- **Fixed:**
  - the Helper: d8e1d88f (the scene at B = 346: `off_window_switch`, `never_off_window`, `hurt_target_off_window`);
  - the Reward Wall: 3ef3865e and c0d84c52. `checkLayout` checks every part's place and size against CipSoft's measured
    numbers within 1 px, at 1280 x 800 and 1020 x 644, plus "no article twice" and the words inside the box's frame.
    The build before fails 23 checks.
- **Prevention:**
  1. **The checks above**, in the runners `rewardwall-run.ps1` and `helper-run.ps1`.
  2. **A rule** (`QUALITY-STANDARDS.md`):
     - a look fix modelled on CipSoft's client is measured against a picture of CipSoft's window, part by part, with a
       pixel heat map;
     - its numbers go into the test;
     - an expected text comes from the reference or the data as sent, never from the code's own steps;
     - a scene covers the moves a player makes that change the state (leaving the screen, a relog).
  3. **A memory note** (`otclient-ltc`): the HTML engine traps met on the way.
- **Sweep:**
  - **Searched:** `deploy/ltc/feasibility/*_test/` for a comparison with a picture of CipSoft's window.
  - **Found:** only the Reward Wall's, now. The forge suite measures texts inside their boxes (L50); the wheel suite
    checks our own drawing. The other windows modelled on CipSoft's (the Forge, Prey, the Store, the Cyclopedia) were
    never compared with CipSoft's pictures: finding (4) of "Findings (B: Helper and Reward Wall)"
    (`deploy/LAUNCH-PLAN.md` Phase 4), for the client chat of `deploy/playtest-fixes/D-CLIENT-CIPSOFT-LOOK.md`.
  - **Helper:** the other Helper scenes (heal, mana, cures, supplies) don't depend on what is on the screen.

### L77: A value saved as one type and read as another (2026-10-15, engine)

- **What happened:** `IOLoginDataSave::savePlayerExivaRestrictions` writes the six Exiva flags as booleans;
  `IOLoginDataLoad::loadPlayerExivaRestrictions` read them with `getNumber() != 0`, and `ValueWrapper::getNumber()` is 0
  for anything that is no number: every "allowed" read back as "not allowed", and the next save wrote that. On our
  Optional PvP world (`Player::canExiva`) nobody, no guild mate, party member or VIP, could find a player with Exiva
  after one relog. Upstream, since the feature came in; found by m09's own test (E3), not by a player.
- **Why it got through:** C4's finding (15) and m09 tested the save only; no test wrote the flags, loaded the player
  again and read them back; a read of the wrong type answers 0 without a word.
- **Fixed:** f8e16d6c (m11: a boolean read as itself, a number as before); test E3 of `em09_offline_exiva` (after
  `em02`'s relog) fails on the build before (1FE89F9C). The characters that relogged before keep the flags saved
  wrong: finding (183).
- **Prevention:** a key-value value is read with the type it was written as (`get<T>()`, or a helper that takes
  both), and every new value gets a test that writes it, loads the player again (a relog, `Game.getOfflinePlayer`) and
  reads it back; memory `canary-engine-pitfalls` (`getNumber()` is 0 for a boolean).
- **Sweep:** the engine's readers with `getNumber() != 0`: only these six (`src/`); its other boolean keys are read
  with `get<bool>()` or by presence (m11's review). Not swept: the datapack's Lua readers of keys other code writes.

### L78: A check and its charge read the price from two lookups (2026-10-15, engine, payments)

- **What happened:** finding (171) said "nothing is free today" after m02's second review: each payment has a funds
  check just before its charge. At an NPC shop the check (`hasInsufficientFunds`, `Npc::onPlayerBuyItem`) read the
  item's last shop entry and the charge (`npc:sellItem`) its first, neither by a fluid container's kind, and the charge
  came after the items and only logged its failure: Bashira lists a vial of oil at 20 and a vial of water at 10, so 10
  vials of water passed the check at 10 each with 100 gold, failed the charge at 20, and were the player's for nothing
  (nine NPCs list such pairs). A container bought with "ignore capacity" failed its charge too: the drop path counted
  it as a shopping bag never made.
- **Why it got through:** the review checked that a funds check exists before each charge, not that the check reads
  what the charge takes; no test bought an item with two entries, or with "ignore capacity".
- **Fixed:** e95e7ee4 (m23: one entry for the sale check, the funds check and the charge; the money checked before any
  item is made; the drop path counts no bag); test `em23_shop_storage` S3 and S6 fail on 1B9230E9.
- **Prevention:** a check and its act read the same value from the same lookup (one function gives both), and a
  payment takes the money before it gives the goods, or takes them back; a review of a payment names what the check
  reads and what the charge reads (QUALITY-STANDARDS, the Critical class: to add by the owner's review night).
- **Sweep:** the other payments: the Bosstiary slot (finding (170): no check before its charge, not fixed), the
  Market's fees (a check of the same total just before), `Player.removeMoneyBank` ((171)), the Store (coins checked in
  one statement, h01), house rent (Lua). The sale prices: finding (207).

### L79: An engine change to where items go broke a quest test nobody ran (2026-10-15, engine, tests)

- **What happened:** engine m04 (2026-10-14) gives a new item a place in a full main backpack's bags, as real Tibia
  does. km8_regalia's case "the Regalia that does not fit" had been written against the old engine (it filled only
  the main backpack), so after m04 the Regalia found room and the case failed; checkpoint 1's quest groups showed it
  only on 2026-10-15, and its first run was cut by the 06:00 daily save (`globalServerSaveShutdown` stops both local
  servers; nothing starts server 1 again).
- **Why it got through:** m04's tests checked the engine's new rule, not the quest tests that rely on the old one; no
  quest group ran after m04.
- **Fixed:** bd4e8746 (km8 fills every bag); 43/43 on 1B9230E9.
- **Prevention:** an engine change to where items go runs the quest groups that fill a backpack (`quest-regression.ps1
  -Only km`) before its commit; long runs avoid 06:00 on both servers (memory `quest-bot-testing`).
- **Sweep:** 43 test files speak of a full backpack or no room (a grep of `deploy/tests` for "does not fit", "no room",
  `getEmptySlots`, `NOTENOUGHROOM`); after m04 the quest groups km, gd, tt and pm and the engine and systems suites
  passed (checkpoint 1, 2026-10-15); the rest run in playtest chat A's full quest regression on 54293390 the same day,
  and a failure there that comes from a full backpack goes to the next engine chat with this lesson.

### L80: Quest talk tested by our own lines, never by what a player sees (2026-10-15, NPC Lua, quests, tests)

- **What happened:** the owner's playtest of 2026-10-14 on The Curse Spreads, a quest all of whose bot tests passed:
  - a long answer came all at once (0.3 s a part: upstream's pace, which no test measured at the client);
  - no word was highlighted: our N3 lines came from s2ward's transcripts, client logs with the braces removed (4,150 of
    4,189 lines), and our quest libraries' lines were copied the same way;
  - "Your questlog has been updated." came about a second before the NPC's line and scrolled away;
  - Milos repeated "find my notes" to the mission's word with all four notes; the golden symbol of Suon could not
    cleanse a totem with a real client (its handler waited for a target the client never sends); a shadow bite plant
    was missing ("not needed", said the design).
  - On the way, the same root in the NPC library and its tests: a refused greeting still started the talk, a keyword's
    question stayed open past another word, an exemption flag kept a donation question open (Captain Dreadnought gave
    4500 gold away for "donate", any word, "yes", and to a player who never greeted her), and an unchanged write of a
    Quest Log key silenced the quest's next move in the same moment (an upstream rule that `cs8_full` caught).
  - A2's own first pass, caught by the regressions before its commit: copies of spec lines outside the N3 blocks kept
    no marks (own keywords that answer before the block, P0-A2's way, and quest libraries' tables: thirteen lines heard
    unmarked), a mark landed inside a placeholder ("you're a |{VOCATION}| now"), and two tests' edited lines expected
    marks where the test strips them or a template keeps the line plain (dp2_leave no longer loaded: NO RESULT).
- **Why it got through:** the tests compared the server's answers with our own lines (n3_lib: what NpcHandler:say got;
  cs1-cs7: our design, D-CS1-18) and called handlers with the arguments we thought the client sends. None checked the
  client's side (the pace, the marks, the order of the message), nor real Tibia's facts: the quest was built on
  2026-10-04, before the truth sheets. The bot could not safely carry gold or paws, so the money paths were never
  tried; an old-code run that stopped at its first error hid every later case. The same root as L76 (a window judged by
  its own words), in quests.
- **Fixed:** A1 759a878b (the pace, D107: `pa1_npc_pacing`, `pa1_talk` with two bot clients), A3 66068107 (the
  message after the NPC's last part: `pa3_questlog_logic`, `pa3_questlog` at the client), A2 b45087f3 (the highlights,
  D108: `pa2_marks`; `n3-apply` refuses a spec without its marks), A3b 299ff30b (the unchanged write:
  `pa3_questlog_logic`), A4 1591af4c (The Curse Spreads against its truth sheet: `cs8_full`, `cs9_symbol_*` with a real
  client, `pa4_cs_logic`), A5 e31e9e1b (N1's two traps and the money paths: `pa5_npc_traps`, `pa5_npc_files`,
  `pa5_greet_gates`).
- **Prevention:**
  1. **Checks that block:** the quest audit's `pitfall-npc-no-highlight` (with own copies of an NPC's spec lines),
     `pitfall-handin-kept`, `pitfall-kv-progress-no-log`, `pitfall-npc-no-talk-check` and `pitfall-alias-before-answers`
     (A6 07423f00; the cases of today in the baseline, pointing at the tracker), beside Q0's `pitfall-use-target`;
     `n3-apply`'s refusal (and no mark next to a placeholder's pipe: `pa2_marks`); the client-side tests in
     `npc-regression.ps1`; `pa5_npc_files.php` runs real NPC files in LuaJIT, so money and items in a talk are tested
     without a bot.
  2. **Rules:** BATCH-RULES "Test like a player" (what the player sees in a talk, hand-ins, every object, a real client
     for every quest item, a standalone test for money in a talk, the audit's checks); QUALITY-STANDARDS 2.2 (NPC talk,
     NPC lines, quest progress).
  3. **Memory notes:** `tibia-quest-mechanics` ("what turned out different"), `canary-engine-pitfalls` (the NPC
     library's two traps, fixed).
- **Sweep:** the five quests built before the lane process (Ravenous Madness, the Goblin Merchant, the Venore Daily
  Tasks, the Isle of Destiny route, An Ancient Feud): A1 and A3 reach them through the library; A2 marked their lines
  (the specs; Benjamin 4, Child of Destiny 5, the Venore Daily Tasks 1 library lines); the new checks find nothing more
  in their files. What is left is the comparison with real Tibia: the follow-up chats V1 and V2. The new checks' other
  cases (45 own callbacks or handlers without a talk check, 2 aliases, 7 hand-ins kept on purpose, 4 own lines that
  answer the word they would mark) are in the baseline and the tracker (chat N2). Spec lines copied outside the N3
  blocks: every NPC file swept against its own spec entries (17 lines in 10 NPCs marked, 4 left plain on purpose),
  every quest library's tables against their NPCs' specs (20 lines: the Child of Destiny's, Kilmaresh's, Bigfoot's
  Burden's, the Almanac's); placeholders: all 29 specs and every NPC file (one, Paladin Narai's greeting).

### L81: A window matched CipSoft's offline and broke in the real window (2026-10-15, Lunaris Client, tests)

- **What happened:** chat D rebuilt the Exaltation Forge to CipSoft's pictures with an offline probe (one state: the
  window opened once, with no dust, gold or items). The Forge suite's real window (built again after a resize, the
  numbers set after the first layout) then showed the Conversion page's lines broken: "Generate 3" at the box's left
  edge with its icon at the right edge, "225 [dust] to 226" spread over the box; and the footer's dust icon over the
  last digit of "200/225". The suite's text checks (`checkLayout`: a text under another part) found them; the probe's
  pictures and heat maps had shown them right.
- **Why it got through:** the lines were HTML flex rows that centred their parts: OTClient's HTML engine lays such a
  row out once and does not lay it out again when a part's words change or the window is built in another frame; the
  probe opened the window in the one state its pictures came from, so it never met either. The footer's icon was
  placed by eye against a count of three digits.
- **Fixed:** in `fixes/forge-window2-look.diff` before its commit: the lines are box layouts whose words' widths are
  measured in their font (`textWidth`, `rowStart`), the icon moved to CipSoft's place; the suite then passed.
- **Prevention:** (1) a window rebuilt to CipSoft's look runs its own suite (the real window, real numbers, all its
  sizes) before the commit, not only the probe: `checkCip` in `forge_suite.lua` now holds CipSoft's places there;
  (2) the probe opens the window a second time with other numbers (`fgprobe`'s "rich" step); (3) no flex row for a part
  whose size follows its words: a box layout with measured widths, or a fixed width (memory `otclient-ltc`).
- **Sweep:** every `display: flex` in our fix diffs (`deploy/ltc/fixes/*.diff`): no other diff adds a centred flex row;
  in the Forge, the flex rows left hold fixed sizes or fixed words (the tabs, the panels' rows, the footer, the Fusion
  page's (i) lines).

### L82: "No source" said of real Tibia without reading its update history (2026-10-15, research, NPC Lua)

- **What happened:** the owner's playtest of 2026-10-14 said NPC answers came all at once. Playtest chat A's research
  for A1 (TibiaWiki's NPC and transcript pages, CipSoft's site, OTLand) wrote "No source gives CipSoft's pause", and
  the owner chose a 2 s pause after a try-out (D107, 759a878b). On 2026-10-15 the owner still found the talk wrong. A
  search of TibiaWiki's update pages then found "Updates/10.36" (2014-03-06): since then real Tibia sends every part of
  an answer at once (CipSoft's news id 2694); the pause was Tibia before 2014. So the 0.3 s the playtest saw was close
  to 15.11, D107 moved us away from it, and what the owner wanted was time to read, not a pause. D113 replaces D107.
- **Why it got through:** the research looked where the topic lives (the NPC pages, the transcripts, forums), not in
  CipSoft's change history, where a change of behaviour is announced. "No source" was written as a fact, with nothing
  on what had been searched, and it went into the code's comment, D107 and the owner's question. The playtest's words
  ("should be just like real tibia not show up every dialogue at once") were taken as the description of real Tibia,
  not checked against it.
- **Fixed:** the records (D113; D107 marked superseded); chat G (`deploy/playtest-fixes/G-NPC-TALK-AT-ONCE.md`) builds
  D113 and corrects the library's comment.
- **Prevention:** (1) a rule: BATCH-RULES "How to work on one quest", step 1: how the game behaves (a timing, a rule, a
  mechanic) is also searched in TibiaWiki's `Updates/` pages and tibia.com news, and a "no source" line names what was
  searched; (2) memory `npc-audit-sources`: searching the update pages through the API; (3) when a playtest describes
  real Tibia, the research checks the description before it is built.
- **Sweep:** "no source gives/says/records/shows/names" occurs 206 times in 134 files of `deploy/`, `server/data*` and
  `tools/` (2026-10-15; about half are the datapack's two copies), most about quest lines nobody recorded. The ones that
  state how the game behaves go to chat G, part G4, to be checked against the update pages; G4 writes the result here.
  *2026-10-16 (chat G, G4): done (`deploy/L82-SWEEP-2026-10.md`). 218 occurrences, 150 different texts; the 50 about how
  the game behaves make 36 claims, each searched in all 817 of TibiaWiki's `Updates/` pages (saved through the API)
  and about 90 topic pages. 3 contradicted: B1 (D107's pause: D113, built by chat G), B5 in part (the Grave Danger
  bosses are Premium only, Updates/12.31: moot by D5) and B21 (Soul Pit kills count for the Dream Butterfly's tasks:
  chat G's finding (6), the quest lanes). 10 found in full or in part: dated lines where they stand (the Owner to-do's
  P0-E2, engine chat J, P0-C1 and P0-F items; the overnight chat's findings row; B1b, the library's own comment). 23
  still without a source: listed in the report with what was searched. tibia.com was not used (its bot check).*

### L83: A shared test tool changed in the working tree while other chats ran it (2026-10-15, tooling)

- **What happened:** the quality gate chat, twice in one evening. Its mutation check (`tools/quality-gate/mutation-check.php`, lesson L31's method) broke `gate.php` and `lib.php` one line at a time in the working tree, and the quality backlog chat's gate run at 21:03 read a broken gate: "FAIL tools-suite", five checks that were not failing. Then part D1's `deploy/tests/run.ps1` was edited in place for some minutes while the backlog chat had server 2 booked; no run started in that time (no `run.ps1` process, no lease file, the last server 2 suite at 20:46), and HEAD's file went back at once.
- **Why it got through:** a file in the shared working tree is live for every chat the moment it is saved; memory said so for `server\` (the datapack), not for the test tools. CLAUDE.md section 4's fail-on-old method (`git checkout HEAD -- <file>`, then the test) does the same to a shared tool.
- **Fixed:** 20ddb92b: the mutation check breaks a copy of the gate in a temporary folder (`QUALITY_GATE_DIR`, `QUALITY_GATE_ROOT`) and checks the repository's files did not change during its run; `run.ps1` was changed in a scratch copy, tested through `tools_run_ps1.php`'s `QG_RUN_PS1`, and written into the working tree only at its announced, booked check (740e897d). The other two mutation checks (`tools/boss-sprites`, `deploy/release`) already work on copies.
- **Prevention:** a tool other chats run (`run.ps1`, the suites, `/test`, `bot_snapshot.php`, `copy-to-overrides.ps1`, the gate) is changed in a scratch copy and tested through its test's path override (the `QG_*` variables of its test), and reaches the working tree only at its announced commit; its old version for the fail-on-old run is a copy too, never a checkout over the shared file; `QUALITY-STANDARDS.md` 3.1; memory `tibiaot-project-basics`.
- **Sweep:** the mutation checks (three; one in place, fixed) and the old-code runs of this chat's tests (all from copies under the scratch folder).
- **Seen again (2026-10-16, R1):** `website-suite.ps1` was edited in the working tree, and a quoting slip left its last line broken for about a minute (nobody ran it then; the gate does not run it). The gate, `/test`, the engine-suite and the gate's own test were changed in scratch copies or a scratch mirror of the repository first (the gate's test and its mutation check find the repository from their own folder: a mirror of junctions with real copies of the changed files, `QUALITY_GATE_ROOT` pointing back at the real one). **Strengthened:** the runners are shared tools too: a scratch copy first, written in at the run or the commit it is announced for.

- **Seen again (2026-10-16, the improvement loop chat):** after 26bf1dfd put `tools_improvement.php` in `tools-suite.ps1`, I
  edited `tools/improvement/prompt-check.php` in place (a `--keys` mode) while other chats' gate runs could start; its test
  passed after the edit. Every later change went through scratch copies, tested with the path overrides, and was written
  back at its commit (be869d55). Strengthened: `CLAUDE.md` section 4 says it where the fail-first recipe is (D118).

### L84: A crash window shortened to a second is still a window (2026-10-15, Lua, houses, saves)

- **What happened:** the first fix of house rent (part A of the quality backlog chat) made the rent durable at once, and for a lost house it scheduled `saveServer()` one second after the start. Canary moves a lost house's items into the owner's inbox and saves that player at once, but writes the house's floor only at a map save: a crash anywhere in the rest of the start, or in that second, still left the items in both places.
- **Why it got through:** the crash test killed the server about 15 seconds after the start, after the delayed save, so it proved the save, not the window.
- **Fixed:** before the commit (04cdba1e), after the adversarial review: the save runs inside `onStartup` (with `toggleSaveAsync = false` it finishes in that call, before the game opens), as Canary's own house transfer saves inline; the crash test kills at the first moment after the start (the probe's "kill now"), and fails on the file before.
- **Prevention:** a crash window is counted from the first durable write to the last; the closing write happens in the same step, and the crash test kills at the earliest point after the step, not after a pause; memory `canary-engine-pitfalls` (a lost house and the save).
- **Sweep:** this chat's other changes write durably in one statement (the rent, the warnings) or need no save (the async chains); no other delayed save in our scripts (`saveServer` callers: the hourly save, `/economy`, `/save`, `/reload`).

### L85: A query-count test that covered a cold start only (2026-10-15, Lua, performance, tests)

- **What happened:** the VIP sync's fix read the online accounts in one query and its test counted one query for 50 accounts, then none half a minute later. In the steady state the hot paths (`isVip()` on every exercise hit, experience gain and familiar hit) read each account alone the moment its entry was 60 seconds old, before the sync saw it as due, so active players still made one query a minute each; and a tick 59 seconds after the last (the engine runs global events at a fixed rate) found nothing due.
- **Why it got through:** the test ran the state the code starts in, not the one it lives in: no login at another second, no hot-path call between ticks, no real tick spacing.
- **Fixed:** before the commit (75ef21a4), after its adversarial review: the sync reads every online account each tick, and between ticks nothing reads but a login, a VIP write, a missing entry or one older than three minutes; the test's steady-state scenario (a login at +17 s, `isVip()` between ticks, ticks 59 s apart) expects queries only from the sync and the login.
- **Prevention:** `QUALITY-STANDARDS.md` 3.2: a query-count test runs the steady state as well as the start.
- **Sweep:** this chat's other counts (the rent pass at a start, once a day; the economy snapshot, once a day) have no steady state; the other caches read on hot paths (`HOF.excluded`, `TibiaOTRestingBonuses`) read no database.

### L86: An item type with no decayTo never decays, and a test's stand-in said our decay() started it (2026-10-16, Canary, items, tests)

- **What happened:** part B of the second quality backlog chat (finding (108)'s rest, L60) added `item:decay()` where
  scripts make the vial of liquid silver and the lion's mane flower. Both types have a duration and no `decayTo`, which
  Canary reads as -1 (`items.hpp`), and `Item::canDecay` refuses such a type: the decay could never start, by the engine
  or by a script. The LuaJIT test passed, because its stand-in `decay()` marked any call as running.
- **Why it got through:** L60's rule said "call `item:decay()`", taking every type with a duration as able to decay;
  the stand-in modelled our call, not the engine's condition (L31's class: a test that passes for the wrong reason).
- **Fixed:** before the commit (02c850e2), after the adversarial review: `decayTo` 0 for both (TibiaWiki gives their
  time and no next form); the stand-in decays only what `Item::canDecay` would (a duration and a `decayTo`); the
  server test checks both items' time drops.
- **Prevention:** `deploy/tests/qb2_items_decay_to.php` (`systems-suite.ps1`): every item type with a duration has a
  `decayTo` or its line in a known list, so a new one fails (a check that blocks); QUALITY-STANDARDS 2.2 "Decay";
  memory `canary-engine-pitfalls`.
- **Sweep:** items.xml: 22 types with a duration and no `decayTo`; 2 fixed here, 20 listed for a sweep, each to check
  against real Tibia first ("Findings (the second quality backlog chat, 2026-10-15)" (1)). The first chat's three
  fields (28d5f89c) have a `decayTo` (their server test saw them decay).

### L87: A review that needed someone to remember to start it never ran (2026-10-16, process, records)

- **What happened:** `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` (b1df0e5d, 2026-10-06) set up an overnight review, "repeatable".
  The only call to start it was a clause inside another chat's Owner to-do ("Beside it, when you like: ... the quality
  review night"). It never ran: no `deploy/QUALITY-REVIEW-<date>.md` exists. Other records relied on it as if it ran:
  - the board: "the review nights remove Finished rows older than 7 days" (on 2026-10-16, 29 of its 49 were older);
  - this file: "the review nights ... update the statuses";
  - `QUALITY-STANDARDS.md`: "the quality review nights extend this file";
  - the tracker: "a review night" written as an owner. On 2026-10-16, 283 open findings named no living owner, 226 of
    them older than 7 days (the improvement loop chat's part B.3).
- **Why it got through:** a process gap. A recurring step had no trigger, no owner and nothing that showed whether it
  ran. Its prompt was a dated snapshot (section 9, 2026-10-06 00:40), stale the next day. And "a review night" was
  written as an owner as if it were a chat that would come.
- **Fixed:** the owner's D115: the queue (`tools\php\php.exe tools\improvement\records-view.php --stale`), its count in
  every gate run (the check `review-queue`), the review prompt as a standing one that reads the queue, started weekly
  from its Owner to-do line. D116 (68aed281): the 283 given owners; the Astra 03 chat's stale board row moved.
- **Prevention:** the gate shows the queue at every commit (a note, not a block); `CLAUDE.md` section 2: "Every finding
  gets a named owner ... never 'a later chat' or 'a review night'" (D118). The test: `tools_improvement.php` and
  `tools_quality_gate.php` (`review-queue`, `records-view --stale`).
- **Sweep** (searched the prompts and the Owner to-do for "when you like", "repeatable", "weekly", "review night", "run
  it again"):
  - the review night: this case;
  - the owner's quest playtests, each "play it, then OK our lines": 14 Owner to-do rows open, the oldest from
    2026-10-04. Not a defect of a chat, but the same shape (no date, no trigger): the weekly review reads the oldest
    out to the owner and asks which still matter (some quests changed since, D102 scratched the Almanac);
  - the Sol tracks T1, T2 and T4 start "when the owner opens Codex" (`SOL-STABILITY-PROMPT.md`): their steward chats
    hold them; the weekly review asks;
  - the quest lanes need the owner's paste per batch: they ran every day; no change.

### L88: The restore could replace the database while something still wrote (2026-10-16, ops, VPS scripts)

- **What happened:** Sol (T3-01) found that `deploy/linux/restore.sh` turned every failed `systemctl` into a warning: a
  stop that failed went on to the safety dump, `DROP DATABASE` and the import while that service might still write.
  Four adversarial reviews of the fix then found the same class where `systemctl` returns 0: Ubuntu's `cron.service`
  stops cron alone (`KillMode=process`), so MyAAC's cron job and the Discord bridge wrote on; the PHP-FPM lookup read a
  failed unit's status mark ("●", or "*" in a C locale, which `systemctl stop` takes for every unit) and only the first
  PHP version; a service started again from another terminal or by a package update; two restores at once. And in the
  fix's own new state (a mark for a restore that did not finish, an exit trap): "Done" after a retry named a dump of
  the half-restored database as the way back (a High: `LAUNCH-DAY.md` F3 would restore it), a trap cut short by a dead
  terminal or a second signal, a stale mark.
- **Why it got through:** the restore's harness (`backup-restore-check.sh`, 2026-10-04) tested the order of the steps
  and the failures we expected (a short dump, a failed import), with a `systemctl` stand-in that always succeeded.
  Nobody asked what a 0 from `systemctl stop` promises (the unit is stopped, not every process it started), and no test
  interrupted the script. Then the steward's own additions were state that lives across runs (the mark) and paths that
  run on signals (the trap), and each review found the next gap in them.
- **Fixed:** c9215f76; test `deploy/tests/sol_t3_restore_services.sh` (66 checks, real TERM and HUP at each step, a
  closed terminal) in `sol-t3-ops-check.ps1`, run by `tools-suite.ps1`.
- **Prevention:**
  - a destructive step checks that its precondition holds (the writers' processes are gone: cron's control group is
    empty, the units are inactive right before the step), not that a command returned 0;
  - a recovery path is tested with a signal at each step, a second signal, and a closed terminal;
  - refusing beats remembering: a mark that outlives a run is trusted only while nothing contradicts it (the game
    running means someone acted by hand, so the restore refuses and the operator decides);
  - a recovery change gets one more review while the last one found anything above Low (here: four rounds);
  - proposed for `deploy/QUALITY-STANDARDS.md` 2.5 (that file had another chat's uncommitted lines that day): the first
    two, as rules.
- **Sweep:** `deploy/linux` for a failure turned into a warning before a step that changes data: restore.sh's was the
  only one; `install.sh`'s fail2ban warning is meant; the health check only reads.

### L89: The backups left out the pictures players upload (2026-10-16, ops, backups)

- **What happened:** `deploy/linux/backup.sh` archived the database and a list of settings files. The website's upload
  folders (`images/guilds`: the logos guilds upload; `images/editor`: the news pictures; `images/gallery`) exist only on
  the VPS (the database keeps only their names) and were in no backup: losing the VPS lost them for good. Sol found it
  (T3-03). Its fix put them into the secrets archive; the review showed that a copy of the pictures would then carry
  the keys, and the steward's first addition (tar's exit 1 accepted) would have kept a settings file cut short while
  read.
- **Why it got through:** the backup was designed from "what holds secrets and settings", and its tests checked that
  those came back; the weekly restore drill compares the database only. Nobody listed the folders the server writes
  after the install.
- **Fixed:** abe74c3e (`uploads-<time>.tar.gz`, apart from the secrets); test `deploy/tests/sol_t3_backup_uploads.sh`.
- **Prevention:** a backup test puts a file in every folder only the server writes and restores it byte for byte, from
  the local and the decrypted off-site copy; a new such folder joins `backup.sh` and that test in one commit; what an
  archive tolerates (tar's exit 1) is decided per archive, by what a file cut short would cost.
- **Sweep:** `install.sh`'s writable website folders: `system/cache`, `system/logs`, `system/php_sessions`,
  `images/outfits` (made again, or not worth keeping), `files/` (the client downloads, from the release), the three
  upload folders (now backed up); the template's owner links in `config.ini` (set on the VPS, in no backup: the Phase 6
  row "Findings (Sol T3, 2026-10-16)" (7), Low).

### L90: A file list read through a process substitution hid a failed scan (2026-10-16, ops, shell)

- **What happened:** `install.sh`'s website sync read its two file lists with `done < <(website_hashes ...)`: a failed
  `find` or `sha1sum` there is invisible, to the loop and to `set -euo pipefail`. A cut-short list of the bundle moved
  good files out; one of the installed site overwrote files without keeping their old copies (Sol, T3-02). Sol's fix
  checked the lists' status, but the installed site's list included the folders the live site writes during the
  install (Twig renames a temp file into its cache): it would have stopped re-runs at random.
- **Why it got through:** `set -euo pipefail` reads as "every failure stops", but a process substitution's status is
  lost, and shellcheck says nothing about it. Sol's test ran on a quiet scratch folder, never on a tree that changes
  while it is scanned.
- **Fixed:** b7757fcb; test `deploy/tests/sol_t3_website_hashes.sh` (a cache file vanishing mid-scan among its checks).
- **Prevention:** a list a script acts on is read whole into a variable first and its status checked
  (`x="$(cmd)" || die`); a scan of a live tree leaves out what the live program rewrites; its test makes a file vanish
  mid-scan.
- **Sweep:** the 9 process substitutions in `deploy/linux`: the website sync (fixed); `build-canary.sh` 147, the stage
  from a fresh source (a failed `find` would leave old files: the Phase 6 row "Findings (Sol T3, 2026-10-16)" (8),
  Low); `install.sh` 272 fails closed (it checks the exe's checksum after); `restore.sh`'s and the health check's only
  read.

### L91: A reviewer subagent printed the session's environment, a token in it (2026-10-16, process, secrets)

- **What happened:** the third adversarial review of Sol's T3-01 ran a probe whose PowerShell quoting went wrong, and
  the session's environment variables, `PIXELLAB_API_TOKEN` among them, appeared in the subagent's own tool output (its
  transcript on this PC). It said so in its report; nothing was written to the repo or sent anywhere.
- **Why it got through:** reviewer prompts named the tools to avoid (the paid ones) and the files not to touch, not the
  output that can carry a secret; PowerShell's `$` expansion inside a pasted multi-line probe is easy to get wrong.
- **Fixed:** the owner rotated the token on 2026-10-16 (the Owner to-do).
- **Prevention:** every reviewer or helper prompt says: never print environment variables (no `Get-ChildItem env:`,
  `set`, `env`, `printenv`, nor unquoted `$` expansions in PowerShell); write a probe to a file and run the file. The
  memory note `rules-quality-lessons-team` says so.
- **Sweep:** this chat's other eight reviewer reports mention no such output (their transcripts were not read).

### L92: A player's save forgot its storage changes before the commit (2026-10-16, engine, saves)

- **What happened:** `IOLoginDataSave::savePlayerStorage` (upstream) clears the player's list of changed storages right
  after its SQL, inside the save's transaction. Our j02 (2026-10-05) put the key-value write after it in the same
  transaction, and m12 made a lost connection fail the transaction, saying "a save is tried again whole at the next
  one". A failure in the key write or in the commit rolls the storages back, but the list is already empty: the next
  save writes the items and not those storages, so a quest's reward can stay while its flag returns. Forge history
  clears its queues the same way. Sol found it from the source (T1-01); it was not seen live.
- **Why it got through:** j02's and m12's reviews checked that a failed save leaves the database consistent (the
  rollback), not that the next save of the same character writes everything again: "tried again whole" was assumed,
  not traced through each component's state in memory. Their crash tests kill the process between two steps
  (`j02_crash.ps1`), which loses the memory too, so a retry gap can't show there.
- **Fixed:** not yet. Engine chat N (the Phase 6 row "Findings (Sol T1, 2026-10-16)" (1), its part A): Sol's diff plus
  an idempotent forge-history insert (the review: a commit whose reply is lost would otherwise fail every later save).
- **Prevention:** a rule in `QUALITY-STANDARDS.md` 2.6: a save step marks what it wrote as saved only after the outer
  commit, and writing the same queue again is harmless; a save path's test makes the step after it fail on a throwaway
  database and saves the same in-memory player again. By hand (engine chat N's test, in `engine-suite.ps1`): no check
  blocks it.
- **Sweep:** the player's save path (`savePlayerGuard`'s steps and `saveOnlyDataForOnlinePlayer`'s): only the storage
  clear and the two forge-history clears acknowledge early; the wheel's `m_kvChanged` clears early but its keys stay
  pending in the key-value store until `markSaved` after the commit; the rest is written whole at every save. Not
  swept: the house, guild and map saves (engine chat N's (184) is the house one).
### L93: A finding's list of cases is not the class (2026-10-16, Lua, items, time, process)

- **What happened:** two of engine chat M's findings were written from a read and named their cases. (205), the Lua
  copies of the daily-save time, named `GetNextOccurrence` and `GrimvaleMoon.day`; the Lua fixes chat's sweep of every
  `os.date` with fixed-second arithmetic found a third, `AntiBot.dayOf` (01:00-06:00 EST on 1 November booked to the
  next server day). (194), worn ("active") items handed out unworn, named six ids; a check of every creature's loot
  against items.xml's 40 timed worn forms found five more drops (the death ring at fury and furyosa, the sword ring at
  the mooh'tah warrior, the ring of healing at Lloyd) and the surprise music box's soft boots.
- **Why it got through:** a finding from a review is a list of what the reviewer saw; the fix chat's prompt quoted the
  list, and fixing only the list would have closed the finding with the class still open.
- **Fixed:** 1c7ffa96 (the clock, `lf_daily_clock`), 9549683b (the worn forms, `lf_active_items`).
- **Prevention:** a check that blocks, for the worn forms: `lf_active_items.php` reads items.xml's timed worn forms and
  every creature's loot, in `systems-suite.ps1`'s standalone list, which the gate runs (a new drop of a worn form fails
  the gate). For the date arithmetic: `lf_daily_clock.php` (the gate) covers the three functions; a pattern check
  (`os.date` of `time - 24 * 60 * 60`, `+ 86400` for "tomorrow", `time - seconds - 1`) is **proposed** for the checks
  chat (`deploy/CHECKS-CHAT-PROMPT.md`). A rule in `QUALITY-STANDARDS.md` 4.1: before fixing a finding's list,
  search for its class and fix or record every case.
- **Sweep:** `os.date("*t"` in both datapacks and the overrides (13 sites: the three fixed, the rest read only today's
  date or use the calendar already); every creature's loot (1,671 files) and every script's literal of the 40 timed worn
  ids (the music box found; the rest are unique ids, positions or the elixir's plain-to-worn map).
- **Seen again:** 2026-10-17, the same chat: the claim that Gnomission bought only the worn claw (9392) came from a
  search for one spelling of the item's name; the shop listed its other five forms with capitals. The change made a
  double 9393 line (9549683b); chat G's NPC regression (`npc-shops --received`) caught it, fixed in 285afb03. Search a
  list by its ids, not a name, and read the whole list before changing one line of it.
  2026-10-21, the cloud T4 round (T4-04): (205)'s sweep searched the Lua; the website kept three copies of the same
  6-hours-of-seconds arithmetic (`Highscores::serverDay`, Admin > Anti-Bot's 14 days, Admin > Economy's axis), a day
  off for an hour when the clocks change. Fixed 59a86278 (`tibiaot_server_day()`, `cloud_t4_server_day` in the
  gate). A class's sweep covers every language that computes it: the website reads the game's day too.

### L94: A test placed its bot by one walking NPC and needed others to hear it (2026-10-16, tests, NPCs)

- **What happened:** `pp1_royal_guards` (2026-10-01) put Bot Tester 1 beside King Tibianus, wherever he stood, and
  checked that his guards Stutch and Harsky answer the royal greeting and punish swearing. The King walks up to 2
  squares around his spawn (`walkInterval` 2000, `walkRadius` 2); his guards stand still 2 squares north of it. Fresh
  after a start the King stands at his spawn and the test passed; hours into the full NPC regression he had walked off,
  the bot stood up to 5 squares from a guard (an NPC hears within 4: Canary's `npc:isInTalkRange`), the guards never
  heard it, and 9 checks failed (finding (97), 2026-10-07; seen again on 2026-10-16 in chat G's run).
- **Why it got through:** the test was written and run on a freshly started server, and by itself; a test that needs
  several NPCs placed the bot by one of them, and nobody asked whether that NPC walks.
- **Fixed:** 59206696: the bot stands on a square within 3 squares of the ruler and of every guard, measured from where
  they stand; with the King moved 2 squares off (as his walking does) the old placement fails 9 checks, the
  regression's 9, and the new one passes 24 of 24 (`pp1_royal_guards`, server 2, 2026-10-16; 23 of 23 with the King
  at his spawn; 23 of 23 inside the full NPC regression of 2026-10-16 22:05). Chat G's own G3 scene holds the NPCs it
  needs around their squares (`setMasterPos`, put back at the end).
- **Seen again** (2026-10-16, before its commit): chat G's window test walked the bot 5 squares off Daniel Steelsoul and
  waited for the talk to end; Daniel walks 2 squares around his spawn, so five steps can leave him within 4 squares,
  and in one of six runs the talk did not end (the distance was not logged then). It now walks until it is more than 4
  squares from where Daniel stands, at most the scene's six free squares (`walkAway`), and logs the distance; and the
  scene holds Daniel still for its run (`setMoveLocked`, freed at its end), since in the runner's run of 2026-10-17
  02:55 he stepped into the way off and the walk stopped after one step.
- **Prevention:** a rule in `deploy/QUALITY-STANDARDS.md` 3.3 ("NPCs that walk"): a test that needs NPCs to hear the
  bot places it within 3 squares of every one of them, measured from where they stand at that moment (or holds them
  with `setMasterPos` and puts them back); a test that walks out of an NPC's reach walks until it is out. A rule, not a
  check.
- **Sweep:** `deploy/tests/*.lua` searched for a placement beside one NPC followed by checks on others (`guards = {`,
  two `Npc("...")` in one test): `pp1_royal_guards` (fixed), `n1_shop_fixes` (the two rocks never walk:
  `walkInterval` 0), `pa3_questlog` (Daniel Steelsoul and Milos, talked to one at a time, each placed by itself:
  fine), chat G's `g3_window_scene` (fixed before its first run). The N3 city tests place the bot by each NPC before
  its lines (n3_lib.lua `beside`), one NPC at a time: fine.

### L95: An edits file built from a PowerShell array replaced a heading of PATCHES.md (2026-10-16, process, records)

- **What happened:** chat G built G2's edits file for `tools/git-stage-rows.php` in PowerShell:
  `@{ 'deploy/PATCHES.md' = @(, @($anchor, "`n" + $row + $anchor)) } | ConvertTo-Json`. The comma binds before the +,
  so the "pair" was four strings (the anchor, a line break, the row, the anchor). The tool took the first two as
  [old, new] and replaced the "## Login server" heading with a line break, in the staged blob and in the working file,
  and exited 0. The quality gate reads no record's content; only a luacheck failure in the same commit stopped it, and
  the working file's diff then showed one line deleted. Nothing was committed; HEAD's PATCHES.md was put back (the
  working file differed from it by that line only).
- **Why it got through:** the tool trusted the shape of its input; the staging step checked only the tool's exit code;
  PowerShell's precedence (`a, b + c` is `(a, b) + c`). Memory `tibiaot-project-basics` named this very trap twice
  (the release build chat: build the JSON with PHP; playtest chat B: "`@($a, $b + $c)` binds the comma before the
  `+`"): a note read at the start of a chat was not enough at the moment it mattered.
- **Fixed:** chat G's records commit (2026-10-17): `git-stage-rows.php` refuses an edit that is not two strings [old, new] (old not empty) before it
  writes anything; `tools_git_stage_rows` feeds it a four-string edit (the tool before accepts it: exit 0, the file
  changed; now refused, the working file and the index as they were). Chat G's later edits files were built in PHP
  (`json_encode`), and each staging checked `git diff --cached --numstat` of PATCHES.md (only its added rows).
- **Prevention:** a check that blocks: the tool's own refusal, tested in `tools-suite.ps1` (the gate runs it). Memory
  `tibiaot-project-basics`: build edits files in PHP, and check a shared record's staged change before the commit.
- **Sweep:** no script in the repository builds this tool's input (`git-stage-rows` is named only by the tool, its test
  and `tools-suite.ps1`); chats write edits files by hand or in their scratch folders, and the tool's refusal now
  covers all of them.

### L96: Three more systems split a value written by SQL from what it pays for or guards (2026-10-21, Lua, money, saves)

- **What happened:** the cloud T2 round (`deploy/reviews/cloud/t2-verdicts-r1.md`) found L05's class in three systems
  of ours after its fixes of the house rent (04cdba1e) and the Store ((187), ed43cd55): Moon Hunts wrote the Marks at
  once while the mount, outfit, wildcards or backpack (and a claim's experience) waited for the player's save
  (T2-02); a hireling's row was written only at a clean shutdown while its lamp moved with the owner's save (T2-03);
  the boosted boss's once-a-day cooldown reset was guarded by a global key that reaches the database only at the
  hourly save (T2-04). A crash in between lost the goods or the hireling, or reset the boss twice the same day. The
  adversarial reviews of the fixes then found the second half of the class: the value's own write could fail with its
  answer ignored (a refused Marks write never written again, now with the goods saved at once; a refused cooldown
  reset recorded as done, now for good), and the shutdown runs `SaveHirelings` before it saves the players.
- **Why it got through:** each fix's sweep stayed in its own system (the house rent's keys, the Store's purchases); no
  sweep looked at every place a value goes to the database at once beside a grant held in memory. The rule said "change
  together" but not "check the answer of the write that comes first", and nobody had read which stop step runs first.
- **Fixed:** da259c22 (the player saved after the grants; a refused Marks write retried by the flush, the state kept
  until then), 9e311ba5 (the row written when placed; inactive only after the owner's save and with the lamp in the
  inbox), 9a626b0e (the guard in `global_storage` by SQL; a refused reset not recorded). Tests:
  `cloud_t2_moon_hunts_save`, `cloud_t2_hireling_row`, `cloud_t2_boosts_crash` in `systems-suite.ps1`'s stand-alone
  list (the gate runs them).
- **Prevention:** `QUALITY-STANDARDS.md` 2.1, a new rule: a value written by SQL comes before the save that grants
  what it pays for, and its answer is read (a refused write is retried or the grant refused, never left). A gate
  check is **proposed** (the checks chat, the tracker's cloud T2 row (14)): a `db.query` write and an in-memory grant in
  one function with no `:save()` after, or a write whose answer is never read. Memory `canary-engine-pitfalls`: the
  shutdown's order and what an online player's `save()` answers.
- **Sweep:** every `db.query` write in `data/libs/systems` (36 in 9 files) and the Marks' and coins' writers in both
  datapacks: Founder packs write the account's part in one statement and give each character's mounts and outfits again
  at a login when its key is missing (self-healing); the Store since ed43cd55; the daily reward's history row is the
  Lua fixes chat 2's (its part A (3)); the Almanac's last reading (paused, D102) writes 25 Marks before its stage
  (recorded for the owner: the row's (21)). No other case.

### L97: A work queue read its window before leaving out what it had finished (2026-10-21, website, Discord)

- **What happened:** the Discord bridge's news feed read `... id > news:after ORDER BY id LIMIT 50`, then skipped the
  ledger's finished refs in PHP. `news:after` moves only at the first run and with `--backfill-news`, so once 50 news
  had been posted the same 50 came back every minute and the 51st was never posted, with no log line (cloud T4-02).
  The last hour's deaths (LIMIT 500) and the open review flags (LIMIT 200) filled the same way.
- **Why it got through:** the bridge's end-to-end test (`p5_discord_bridge.php`, 112 checks) posts each item once and
  never has more rows than a window: the ledger proved "nothing twice", and nothing tested "the next one after N".
  No rule said where a queue's finished rows leave the window.
- **Fixed:** 56d759f8 (each window leaves out the ledger's finished refs in its query; no cursor moves).
- **Prevention:** a check that blocks, for these three feeds: `cloud_t4_discord_news.php` and
  `cloud_t4_discord_windows.php` in `tools-suite.ps1` (the gate) fill each window with finished rows first. For new
  code a rule, not a check (the pattern needs a reading): `QUALITY-STANDARDS.md` 2.3, a list read with a LIMIT and
  filtered afterwards leaves out what it finished in the query, or moves a cursor past it, and its test fills the
  window with finished rows first.
- **Sweep:** every `LIMIT` in `website/plugins/lunaris-*` (about 50): the three feeds were the only work queues; the
  rest show the newest rows or one row. Not searched: the datapack (the cloud T2 round's area).

### L98: A rate limit counted one spelling of an address the website answers in several (2026-10-21, website, ops)

- **What happened:** nginx limits `/outfit` and `/suggest-name` per address with keys read from `$request_uri`
  (`install.sh`: `"~^/outfit"`, `"~^/(index\.php/)?suggest-name"`), while the plugin's hooks answered
  `^/+(index\.php/+)?...`: `/index.php/outfit` reached PHP through `try_files` with no key (unlimited drawing, which
  also filled the picture folder, T4-03), and `//suggest-name` gave unlimited name ideas (cloud T4-14).
- **Why it got through:** the limit and the code that answers were written and tested apart: `install-nginx-check.sh`
  checks nginx's config, the website's tests call the canonical address, and nobody compared what the key counts with
  what the code answers. nginx's `$request_uri` is the raw address (double slashes and case kept); MyAAC's router is
  looser.
- **Fixed:** bb1111d2 (the hooks answer only the addresses the site builds).
- **Prevention:** a check that blocks, for these two: `cloud_t4_endpoint_limits.php` in `tools-suite.ps1` (the gate)
  runs the real hooks against install.sh's own keys. A rule: `QUALITY-STANDARDS.md` 2.3, an address with a rate limit
  is answered only in the spellings its key counts, or the key counts every spelling the code answers, and its test
  reads the key from install.sh.
- **Sweep:** every `limit_req_zone` key in `install.sh`. The admin, game login and report zones key on the address
  alone; the captcha's key and its route take one spelling. The login and sign-up keys
  (`"~^POST:/(index\.php/)?account/(manage|login|lost)"`, `.../account/create`) miss `//account/manage`,
  `/index.php//account/manage`, `/account//manage`, `/Account/Manage`, `//account/create` and `/ACCOUNT/create`, which
  MyAAC answers with the same pages (GETs on the local site, 2026-10-21): the tracker's cloud T4 row (4), Low (MyAAC's
  own lockout and the captcha still apply), the VPS deploy chat's (its prompt's added section).
- **Seen again (2026-10-21, the website stability 2 chat):** the router's refusal of the pages we do not offer (the
  quality backlog chat's N-2) read the address as typed, while MyAAC resolves `//gallery/1`, `/Gallery` and
  `?subtopic=/forum` to the same files. Fixed 9d2eff7e: the router also refuses by the resolved file;
  `ws2_pages_off` (website-suite) tries 14 spellings. A check of an address checks what the address resolves to.

### L99: A website check read a table as the game's state (2026-10-21, website, engine, money)

- **What happened:** D119 (the owner, 2026-10-20) has the website refuse to delete a guild while a member is online,
  because the game then holds the guild in memory and saves its newer bank later with a plain `UPDATE` of the row.
  The first version read "online" from `players_online` (9f4893bc). Its adversarial review found the table is not
  the game's state: our own `tibiaot_players_online.lua` deleted the row at a death, while the character stays
  connected, respawns with no login event and its guild stays in memory (up to 10 minutes until Canary's rewrite);
  and the logout's async delete can commit before the guild's save, the login's guild load comes before the insert.
- **Why it got through:** the prompt (written by the cloud T4 steward, the same chat) mapped "a member online" to
  the table the website already used for Who Is Online, without reading who writes it and when. The table was
  built for a display, where a death dropping the row is right.
- **Fixed:** f965260a (a death keeps the row, the owner's choice of 2026-10-21; `ws2_players_online_death` in the
  gate); the engine's moments are engine chat N's (its prompt's added section; the cloud T4 row (12)).
- **Prevention:** a rule in `QUALITY-STANDARDS.md` 2.1: a website decision about money or items that depends on
  what the game holds reads who writes its table and when (every write, every path: login, logout, death,
  respawn, the 10-minute rewrite) and errs toward refusing; the test covers the paths that change the table. No
  check can block the class (it needs a reading).
- **Sweep:** the website's other uses of `players_online` (`tibiaot_public_online_ids()`, Who Is Online, the
  header's count, `Today::playersOnline()` with no caller, the Discord bridge's online message, the anti-bot page):
  all display; none decides about money or items. The guild bank's own reads (`delete_guild()`) are the one.
