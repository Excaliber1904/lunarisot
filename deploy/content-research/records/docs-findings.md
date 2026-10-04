# Quest facts from our own project records (H2 docs pass) - PARTIAL

Status of this file: written by the main research agent before its five helper agents finished.
It covers in full: OVERNIGHT-REPORT-2026-10-04.md, GAME-CONTENT-CHAT-PROMPT.md, LION-SANCTUM-DESIGN.md, LION-SANCTUM-PLAYTEST.md,
ARENA-CHAT-PROMPT.md, NARAI-CHAT-PROMPT.md, TASK-SYSTEM.md, upstream/report-inigo-rookgaard.md, git log/status (read-only).
NOT yet merged here (helper agents were still running at handback; their files land in this same folder if they finish):
- launchplan-quest-items.md   (LAUNCH-PLAN.md: all quest rows, Owner to-do, Blocked, left-for-later)
- patches-quest-rows.md       (PATCHES.md: every quest row, id | files | summary)  -> Section D
- audit-quest-findings.md     (AUDIT-REPORT.md: every quest finding, id | quest | severity | summary | fixed/open)
- quest-designs-summary.md    (deploy/quests/*.md: the six designs in detail)
- tests-quest-list.md         (deploy/tests: quest-related tests)  -> Section C (only partly below)
Also found (not in the requested list): deploy/audit-work/quests-1-verified.md (Quests A-F: 30 findings, 27 confirmed,
1 uncertain, 2 refuted Q1-021/Q1-022), quests-2-verified.md (Quests F-T: 31 findings, 28 confirmed, refuted Q2-015/028/030),
quests-3-verified.md (Quests T-W: 24 findings Q3-001..024, 20 confirmed, refuted Q3-003/008/010, new issue N1 needs an
in-game test), map-items-verified.md (MAP-001..016, all confirmed), npcs-verified.md (NPC-001..023), monsters-verified.md,
plus *-findings.json: the raw verifier passes behind AUDIT-REPORT.md.

## Section A: Per-quest facts

### Dawnport tutorial / Inigo's Rookgaard trip (Dawnport -> Rookgaard)
- OVERNIGHT-REPORT s.1 item 1 | BUG (was OPEN at report time) | HIGH: Inigo sends anyone saying "sure"/"leave" to Rookgaard:
  town set, vocation removed, teleport, equipment and most backpack deleted, no question asked; missing brackets
  npc/inigo.lua:573. Scan of every other NPC/quest script found the same mistake nowhere else. Tracker Phase 3
  "Findings (overnight chat, quest designs)" (1).
- git 96b6bbd3 (2026-10-04 12:04) + upstream/report-inigo-rookgaard.md | BUG-FIXED | brackets added; answers with
  no/not/don't/never never confirm; CALLBACK_ON_SAY drops the topic unless answered right away; typo "loso" -> "lose".
  Files server/ + deploy/server-overrides/ data-otservbr-global/npc/inigo.lua; PATCHES Inigo row; tracker finding (1) done.
- TEST | deploy/tests/npc025_inigo_rookgaard.lua 67/67, risky engine calls guarded; deploy/tests/bot_snapshot.php (Bot Tester 1
  DB unchanged).
- NOTE | upstream Canary main still has the bug (inigo.lua:554 on main, :552 in v3.6.1); report text written, NOT posted
  (owner posts it if wanted).

### Ravenous Madness (Hector the Mentor, Thais Wolf Den)
- OVERNIGHT-REPORT Package C, commit 9ff9e8cf | DESIGN | deploy/quests/ravenous-madness.md: Wolf Den is on our map with
  every door and chest, but its three creatures, spawns and the quest are missing; no source has Hector's mission lines
  (ours, listed for owner). Decisions D-RM1-20. 5-6 h.
- OVERNIGHT-REPORT s.5 | NOTE | the Ravenous Madness creatures need website pictures once they exist (design finding 8,
  tools/fetch-creature-images.php).
- GAME-CONTENT-CHAT-PROMPT step 2 | OWNER-DECISION | biggest choice asked: Hector's lines are ours; the 20 wolves are
  required. Owner answers recorded in commit 96b6bbd3 (tracker D-RM rows).
- git working tree 2026-10-04 (uncommitted, observed read-only) | IN PROGRESS (not committed, not marked done) | new
  lib/quests/ravenous_madness.lua, monster/mammals/rabid_wolf.lua + ragged_rabid_wolf.lua, monster/quests/ravenous_madness/,
  scripts/quests/ravenous_madness/, first override copy of world/otservbr-monster.xml, quest catalog 031_tibia_tales.lua,
  storages.lua, lib/quests/quest.lua, startup/tables/door_quest.lua, items.xml, npc hector_the_mentor.lua, benjamin.lua;
  tests rm_lib, rm1_hector, rm2_kills, rm3_doors, rm4_rewards, rm5_benjamin, rm6_spawns, rm7_full, p3_hector_flow (modified);
  website gifs rabidwolf, raggedrabidwolf, trollwut.
- GAME-CONTENT-CHAT-PROMPT s.At the start 3 | NOTE | tracker row "Owner playtest: Hector the Mentor missing" exists
  (details in launchplan-quest-items.md when merged).

### Isle of Destiny (Child of Destiny; Oracle, four masters, Captain Kurt)
- OVERNIGHT-REPORT Package C, commit 7407209d | DESIGN | deploy/quests/isle-of-destiny.md: the Oracle, the festival,
  the four masters' vocation, the cellars, Captain Kurt; D-IoD1-25; 7-9 h. Not built.
- OVERNIGHT-REPORT s.5 | BUG-OPEN | "the Oracle's level-10 line" finding (from this design).
- GAME-CONTENT-CHAT-PROMPT step 3 | OWNER-DECISION | Oracle sends level 8-9 players to the Isle instead of picking town +
  vocation; Monk only through Dawnport (as in 15.11). Build adds spawns to the otservbr-monster.xml copy; must test both
  ways in (Rookgaard -> Oracle, Dawnport -> Inigo). Status: queued after Ravenous Madness (open).
- NARAI-CHAT-PROMPT | BUG-OPEN / DESIGN | Paladin Narai's quiz: CipSoft transcript has only wrong-answer replies; right
  answers bow/holy/distance only ask the next question, "arrows" gets her ordinary topic answer: quiz never ends. Four
  lines to be written by us in her tone (owner 2026-10-01), shown to owner first. Files deploy/n3/isle_of_destiny.json
  (q1-q4 states), n3-apply.php, test n3_isle_of_destiny (439 tests at the time). Becoming a paladin via the island route
  stays N4. Decision D37 ("to confirm"). Folded into game content chat step 3 (open).

### The Curse Spreads (Milos, Yoem, Moonshadow Temple, Last Sanctum, five alpha leaders)
- OVERNIGHT-REPORT Package C, commit 7407209d | DESIGN | deploy/quests/the-curse-spreads.md, D-CS1-18, 6-7 h. Not built.
- OVERNIGHT-REPORT s.5 | BUG-OPEN | map gaps for The Curse Spreads (details in the design).
- LION-SANCTUM-DESIGN "Findings" | BUG-OPEN | Daniel Steelsoul lacks The Curse Spreads missions ("curse", "moon", "were",
  Maeryn, Grimvale...): N4. His 42 plain topics were added 2026-10-02 (N3 block), missions still N4.
- GAME-CONTENT-CHAT-PROMPT step 5 | OWNER-DECISION | Last Sanctum flame and death portals open only through the quest
  (real Tibia); Werecreatures Moon Hunt stays doable in Edron's cave and Grimvale. Build also closes Lion Sanctum finding
  (1) (Daniel's missions). Queued (open).

### Goblin Merchant Quest (Rafzan, east of Venore)
- OVERNIGHT-REPORT Package C, commit c5d5dbb3 | DESIGN / BUG-OPEN | missing in our datapack: Rafzan's "task" leads
  nowhere, the tools he sells do nothing; six daily tasks, 5,200 exp + 1,100 gold a day, Task Manager after 500;
  D-GM1-23; 5-6 h.
- OVERNIGHT-REPORT s.5 | BUG-OPEN | Rafzan never given his CipSoft lines; two items.xml slips (perfume gatherers' texts,
  a sign that never decays); a loose task tool on the map that may come back after every restart.
- GAME-CONTENT-CHAT-PROMPT step 4 | OWNER-DECISION | each task repeatable 20 h after payment; guardcatcher hits one time
  in two. Built before Venore Daily Tasks, never interleaved (shared storages.lua U9_80, deploy/n3/venore.json, n3_venore).

### Venore Daily Tasks (Norman the Foreman)
- OVERNIGHT-REPORT Package C, commit 7407209d | DESIGN | deploy/quests/norman-the-foreman.md, D-VD1-16, 4-5 h. Not built.
- GAME-CONTENT-CHAT-PROMPT step 4 | OWNER-DECISION | repeatable 20 h after payment, not at the server save. Queued.

### Peter / Yalahar gate guards
- OVERNIGHT-REPORT Package C | BUG-FIXED (earlier) | Peter already fixed in chat 5 (commit eb5e7c33); the other six Yalahar
  gate guards checked (deploy/quests/peter-yalahar-gate.md). No build needed.

### Grimvale Quest: An Ancient Feud (Lion Sanctum) - BUILT, tested, decisions confirmed (D40, D-AF1..D-AF20, owner 2026-10-02)
- LION-SANCTUM-DESIGN "The steps" | DESIGN (built) | 13 stages, Daniel Steelsoul (Edron) -> Domizian (Darashia) -> Hyaena
  Lairs (3 places + talking skull at night) -> Rhargu's Demand (food, net/salt/cask) -> torch -> ritual (phrase door,
  chopped petals, sparkling torch) -> shrine -> 300 werehyaenas -> Lion Ring -> statue -> 4 bosses -> Heliodor (achievement
  Drama in Darama, id 510) -> Lion Mosaics (Mane 34217, Head 34218), shortcuts, Domizian's trade (18 items).
- Storages | NOTE | Storage.Quest.U10_80.GrimvaleQuest: AncientFeudDoors 45150, AncientFeudShortcut 45151 (nobody held
  them before: no script set them), AncientFeud.{Questline 45154, PoolOfBlood 45155, Stonepile 45156, Pagoda 45157, Skull
  45158, RhargusDemand 45159, Kills 45160, BossDoor 45161, Stump 45162}; 45163-45179 free.
- Map gaps fixed from Lua | BUG-FIXED | blood pagoda 34227 missing -> created at startup at 33204,32431,10 (D-AF1); stump
  missing -> tree stump 7958 at 33136,32353,5 (D-AF15, built 2026-10-02 follow-up).
- Door system | BUG-FIXED | startup/tables/door_quest.lua: one key per door (D-AF12): 33124,32261,10 -> AncientFeudDoors;
  33123,32230,12 -> AncientFeud.BossDoor; 33159,32322,12 -> AncientFeudShortcut; entries name door items (5122, 31570) so
  a moved door is logged at startup.
- Bosses | BUG-FIXED | Yirkas Blue Scales, Srezz Yellow Eyes, Utua Stone Sting, Katex Blood Tongue cooldown 10 h -> 20 h
  (owner 2026-10-02; Canary and Crystal Server had 10); boss item always drops for a participant on the boss step (D-AF5)
  via data/scripts/systems/reward_chest.lua hook AncientFeud.addBossItem; slabs need level 250.
- Files | NOTE | new npc/domizian.lua, rhargu.lua, heliodor.lua, a_skull.lua; npc/daniel_steelsoul.lua (+lion, +42 topics);
  lib/quests/ancient_feud.lua; scripts/quests/grimvale/ancient_feud_*.lua; actions_ancient_feud_entrances.lua rewritten;
  scripts/lib/register_actions.lua + scripts/actions/tools/skinning.lua (chopping); items.xml 34078 -> 33948 after 3 s;
  world/otservbr-npc.xml spawns; lib/core/quests/catalog/054_grimvale_quest.lua (Quest Log "Grimvale Quest": missions
  "An Ancient Feud", "Rhargu's Demand", our own words D-AF9); deploy/n3/ancient_feud.json;
  actions_portal_minis_ancient_feud.lua (boss timer, follow-up part 2).
- Kill counter | NOTE | werehyaena + shaman deaths credited by MoonHunts.creditedPlayers rule (damage map, summons ->
  master, party sharing exp, staff never), counts from stage 1 to 8, cap 300.
- TEST | af1_start, af2_investigation, af3_rhargu, af4_ritual, af5_kills, af6_sanctum, af7_end, af8_full, af11_boss_kill,
  af12_skull_clock, n3_ancient_feud, af_lib.lua; playtest-command tests pg_setup/pg_check, pg2_setup/pg2_check; regression:
  storage-check 0, npc-shops 0, npc-regression.ps1, p3_moon_hunts.
- OWNER-TODO (open per OVERNIGHT-REPORT s.1 list) | playtest An Ancient Feud with deploy/LION-SANCTUM-PLAYTEST.md (needs a
  normal level 250+ character, not GOD: staff get no kill credit). Reset cannot undo bosstiary kills or exp.
- NOTE | Lines written by us approved by owner 2026-10-02 (11 lines + Quest Log texts). D-AF20: optional extra BR line in
  Domizian's ring speech not used.
- NOTE (open, other) | Halif, Mugluf and Asima (Darashia) also have a second spawn far outside the world (N2 follow-up (8)).
- NOTE | Level 8/9 engine quirk drifted Bot Tester 2: LevelStats guard (PATCHES row); p3_moon_hunts restores stats itself.

### Duelling Arenas (Brutus, Shadowpunch, Brom, Roughington; Thais)
- ARENA-CHAT-PROMPT | BUG-OPEN / DESIGN pending | supervisors have full CipSoft N3 dialogue but nothing happens on a fight
  request; Victor at the real Thais arena spot (32255,32216,8) is scripted as a potion seller (check: fifth supervisor);
  brutus.lua farewell ends in a stray "}}"; OTServBR's own Thais lever arena (scripts/actions/arena_pvp/arena_2x2.lua,
  arena_10x10.lua) is not real Tibia. PvP-zone flags only come from the .otbm; 7,643 PvP-zone tiles exist but none within
  25 squares of the supervisors -> needs an owner exception for a flags-only map edit or a small engine change (D65).
  Decisions D2, D13; tracker row "Duelling Arenas working in full". Not started (prompt for a future chat).
- NOTE | Svargrond Arena (Halvar) is not covered by this prompt; see LAUNCH-PLAN/AUDIT merges.

### The Cradle of Monsters (Vasko, Ingol)
- TASK-SYSTEM.md "The six lists" | OWNER-DECISION (2026-10-01) | Vasko opens only his laboratory; Ingol's deeper floors wait
  for the rest of The Cradle of Monsters (quest incomplete in datapack: open). Vasko's Quest Log texts exist (referenced by
  D-AF9 as a model).

### 20 Years a Cook
- TASK-SYSTEM.md | NOTE (missing quest) | not in this datapack; Nimmersatt's Dragons Moon Hunt closed because the breeding
  ground is only reached through it (closed reason in moon_hunts.lua).

### Cobra Bastion access
- TASK-SYSTEM.md | BUG-FIXED (2026-10-01) | hunt was closed until the boat existed (level 250+,
  cobra_bastion/actions_boat.lua); opened the same day.

### Killing in the Name of (Grizzly Adams tasks)
- TASK-SYSTEM.md | NOTE | one kill counts for Moon Hunt, Grizzly Adams task, prey and bestiary at once; Moon Hunts' death
  event registration copies Killing in the Name of's pattern.

### Quest/taming rewards not built (Glooth Glider, Shellodon, Giant Beaver, ...)
- TASK-SYSTEM.md "Orion's shop" | NOTE | quest and taming rewards we have not built yet stay reserved for their quests (not
  sold in Orion's shop).

### Soul War (Ebb and Flow)
- GM-HANDBOOK.md | NOTE | /changeflowmap empty|inundate|ebb loads a Soul War Ebb and Flow map variant; the quest swaps it
  again within 2 min.

### The Inquisition
- GM-HANDBOOK.md | NOTE | /getstorage example uses Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard (no bug stated).

## Section B: Generic / system-level quest issues (from the docs read so far)
- Door system (startup/tables/door_quest.lua): per-door keys and door item ids logged at startup (Lion Sanctum, D-AF12);
  Ravenous Madness build is editing door_quest.lua now (uncommitted).
- Reward chest system (data/scripts/systems/reward_chest.lua): quest hook for guaranteed boss items (AncientFeud.addBossItem).
- Quest Log catalog (lib/core/quests/catalog/NNN_*.lua): our own texts where CipSoft's are unknown (D-AF9 style: short
  paragraphs, one-line checklists); 054_grimvale_quest.lua added; 031_tibia_tales.lua being changed for Ravenous Madness.
- Storages: tools/storage-check.php must report 0 (rule for every quest change); storages.lua shared between Goblin Merchant
  and Venore Daily Tasks (U9_80).
- Map gaps are fixed from Lua at startup, never by .otbm edits (tibiaot_map_fixes.lua pattern; pagoda, stump). PvP-zone
  flags cannot be set from Lua (arena blocker).
- NPC dialogue system N3: deploy/n3/<city>.json -> tools/npc-audit/n3-apply.php -> generated NPC file (server + overrides)
  and test n3_<city>.lua; CipSoft lines copied by script, our own lines marked in "source".
- Quest bot testing: Bot Tester 1 never in hunting areas, NPCs moved next to the bot, one-tick visits, kills from Lua, GOD
  "@say" for spoken phrases; bot_snapshot.php added 2026-10-04 to compare the bot's DB rows before/after.
- Several NPCs wear the Noblewoman look; Seymour's placeholder line (OVERNIGHT-REPORT s.5; open).
- Rule: anything not fixed goes into LAUNCH-PLAN.md; designs' "Findings" sections say which ones each build closes.
- Pending merges: LAUNCH-PLAN generic rows (N3/N4/N2 rows, Blocked table), AUDIT-REPORT system findings (chest/lever/boss
  room/teleport/storage), PATCHES system rows.

## Section C: Tests list (from docs read so far; full scan pending in tests-quest-list.md)
- npc025_inigo_rookgaard.lua -> Inigo / Dawnport -> Rookgaard trip -> "not sure"/"leave later" do nothing; real path works;
  guarded engine calls (67 checks).
- bot_snapshot.php -> helper -> Bot Tester 1 database snapshot/compare.
- af1_start -> An Ancient Feud -> Daniel's question; Domizian before/after Daniel; plain topics (with n3_ancient_feud).
- af2_investigation -> AAF -> three places (zones, stage gate), pagoda exists, skull silent by day / talks at night,
  Domizian's report.
- af3_rhargu -> AAF -> demand + cask, lost cask, net caught/escaped, salt, five cask states, egg on campfire and oven, food
  handover, lost torch.
- af4_ritual -> AAF -> torch fails, destroy, phrase via GOD "@say", every chopping tool, petals right/wrong square, shrine
  burns.
- af5_kills -> AAF -> kill counter (bot, summon, party sharing, cap 300), ring speech, lost lion ring.
- af6_sanctum -> AAF -> column with/without ring, statue, boss door key, boss items in reward loot, hand-in, mosaics,
  Heliodor.
- af7_end -> AAF -> reward, trade window and prices, shortcuts, goblin cask.
- af8_full -> AAF -> whole quest in one run.
- af11_boss_kill -> AAF -> real boss kill (Yirkas via slab and room), egg via D-AF5 rule, statue takes it.
- af12_skull_clock -> AAF -> talking skulls at real night and day.
- af_lib.lua -> AAF test library (modified in working tree by the Ravenous Madness build).
- pg_setup / pg_check, pg2_setup / pg2_check -> AAF playtest guide -> every GM command in the guide.
- n3_ancient_feud -> AAF NPC plain topics.
- n3_isle_of_destiny -> Isle of Destiny masters' dialogue (439 tests at 2026-10-01; Narai right-answer path to be added).
- p3_moon_hunts -> Moon Hunts incl. Werelions hunt sanctum door keys.
- p3_hector_flow -> Hector the Mentor (modified in working tree).
- rm_lib, rm1_hector, rm2_kills, rm3_doors, rm4_rewards, rm5_benjamin, rm6_spawns, rm7_full -> Ravenous Madness (new,
  uncommitted, in progress 2026-10-04).
- n3_venore -> Venore NPCs (shared by Goblin Merchant / Venore Daily Tasks builds).
- npc-regression.ps1 (-Only n3), tools/storage-check.php, tools/npc-shops.php, mapaudit, luacheck -> regression gates.

## Section D: PATCHES.md quest rows
- Pending: patches-quest-rows.md (helper agent). Known from other docs: the Inigo row (2026-10-04, inigo.lua), the
  LevelStats guard row, the An Ancient Feud rows (Lion Sanctum chat 2026-10-02), Peter fix (chat 5, eb5e7c33), Isle of
  Destiny rows (chat 5, referenced by NARAI-CHAT-PROMPT).
