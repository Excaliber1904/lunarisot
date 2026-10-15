# Prompt: two-handed weapons the engine reads as one-handed (C4 finding (16))

Written 2026-10-14 by the C4b chat (the Phase Regalia's step 4) at the owner's request: "Craft a detailed prompt to
address this in a new chat". The bug: 40 stock two-handed weapons of our datapack are one-handed in the engine, so a
player can wear a shield beside them (29 monk weapons, the inferniarch greataxe and warhammer and their kinds, two
staffs, a warmace; the list is below). Recorded as finding (16) in the tracker row "Findings (C4 Phase Regalia chat)" (`deploy/LAUNCH-PLAN.md`), with
lesson L49's sweep. Everything below the line is the prompt.

- **Model and effort:** **Opus 5.5, extra effort.** A plan-driven data fix: this file maps the engine code, the 40
  ids, the trap to avoid and the tests, so no open research or C++ is needed. Extra covers the fail-first tests through
  a real client and the adversarial review (equip rules are item behaviour, so the review is not skipped).
- **Side by side:** yes, beside the other chats. It edits only the 40 entries of `data/items/items.xml` (both copies), a
  shared file that **quest lane 2 (P0-F Kilmaresh + Grave Danger)** also holds on its board row: message it first,
  stage only your own hunks. It needs **one Canary restart** (items.xml loads only at start-up) on server 1 or 2, agreed
  with the quest lanes, and no bot of theirs: its own throwaway test characters, made and removed by its runner.
- **Owner:** nothing to decide unless a weapon's hands differ between CipSoft's 15.11 client data and TibiaWiki (then
  🛑 one question with the evidence; the client's data is the default).
- **Estimated work:** about 3-5 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read CLAUDE.md, then deploy/TWO-HANDED-WEAPONS-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board and a message to quest lane 2, the reading list), then prove the bug with a test that fails, fix the 40 entries, and run the tests and regressions in its order. Quality over speed: nothing is done until its test passes on the new file and fails on the old one.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary v3.6.1 with our engine
diffs) with its own client. **This chat fixes two-handed weapons that the engine treats as one-handed** (C4 finding
(16)): a player can equip a shield beside them, which real Tibia never allows. Stability, accuracy and Tibia identity:
every weapon must take the hands CipSoft's 15.11 gives it, and nothing else about the items may change.

## What is known (verified 2026-10-07 and again 2026-10-14 by the C4b chat)

- **The cause** (read in `server/src/items/functions/item/item_parse.cpp`, `ItemParse::createAndRegisterScript`): an
  item's `script` block is parsed once per token. For the `weapon` token, a sub-attribute `slot` sets the item type's
  slot bits: "two-handed" keeps `SLOTP_TWO_HAND`, anything else (e.g. "hand") sets `it.slotPosition = SLOTP_HAND`
  **over** the top-level `slotType` ("two-handed" or "dualwielding", `ItemParse::parseSlotType`). So an entry with
  `<attribute key="slotType" value="two-handed"/>` (or "dualwielding") and, inside its `script` block,
  `<attribute key="slot" value="hand"/>` ends up one-handed. Keys are read in any case (`asLowerCaseString`): our file
  writes both `slotType` and `slottype`.
- **What the bit does** (`server/src/creatures/players/player.cpp`, `Player::queryAdd`, about lines 4465-4580): with
  `SLOTP_TWO_HAND` the hand slots refuse a weapon while the other hand is used ("Both hands need to be free." family,
  `RETURNVALUE_BOTHHANDSNEEDTOBEFREE` / `RETURNVALUE_PUTTHISOBJECTINBOTHHANDS`), and refuse a shield beside it. Without
  the bit the item is an ordinary one-hander.
- **The trap: do not write `slot` "two-handed" in the script block.** The same `slot` line also sets the equip
  moveevent's slot (the `moveevent` token), and `MoveEvents::getEvent` (`server/src/lua/creature/movement.cpp`) finds an
  equip event only when `moveEvent->getSlot() & slotp` overlaps the slot being filled (`SLOTP_LEFT` or `SLOTP_RIGHT`).
  `SLOTP_TWO_HAND` (bit 11) overlaps neither, so the event would never be found: **the level and vocation checks and
  the item's abilities would silently stop working.** The fix is to **remove** the `slot` line from those script blocks:
  the moveevent then keeps its default slot, `SLOTP_WHEREEVER` (`server/src/lua/creature/movement.hpp:252`), which
  matches both hands. The stock `inferniarch slayer` (49530 and its three kinds) is written that way: `slotType`
  two-handed, a `moveevent;weapon` script block with level, vocation and `unproperly` but no `slot`. The wield checks
  are still tested after the fix (below).
- **The 40 entries** (the C4b chat's sweep of `server/data/items/items.xml`: `slottype` two-handed or dualwielding AND a
  `slot` "hand" inside a script block naming `weapon`): 3321 enchanted staff, 3341 arcane staff, 36660 gilded eldritch
  warmace, 49524 inferniarch greataxe, 49526 inferniarch warhammer, 49867-49869 rending/draining/siphoning inferniarch
  greataxe, 49873-49875 rending/draining/siphoning inferniarch warhammer, 50157 sanguine claws, 50158 grand sanguine
  claws, 50159 soulkamas, 50160 naga katar, 50161 falcon sai, 50162 lion claws, 50163 crude umbral katar, 50164 umbral
  katar, 50165 umbral master katar, 50166 light jo staff, 50167 cobra bo, 50168 nunchaku of destruction, 50169 eldritch
  crescent moon spade, 50170 gilded eldritch crescent moon spade, 50171 jo staff, 50176 depth claws, 50181 pair of monk
  fists, 50182 nunchaku, 50183 sais, 50239 amber kusarigama, 50250 inferniarch claws, 50251-50253 rending/draining/
  siphoning inferniarch claws, 50270 bambus jo, 50271 fists of enlightenment, 50272 sai of enlightenment, 50273 nunchaku
  of enlightenment, 51119 simple jo staff. Re-run the sweep yourself before editing: other chats change `items.xml`.
- **Already fixed elsewhere:** the Phase Regalia's three two-handers (64018, 64020, 64025) since aec9537e; the
  Phase Regalia is paused (owner D93/D102): do not touch its entries or its switches.
- **What the C4b chat proved on the server:** `ItemType(id):getSlotPosition()` returned 48 (left|right, no two-hand bit)
  for its three pieces before the fix and kept bit 11 after (`deploy/tests/pr1_items.lua`, the slot-bits check: copy
  its method). `SLOTP_HAND` is not a Lua global: use `bit.bor(SLOTP_LEFT, SLOTP_RIGHT)`.
- **CipSoft's client data says which weapons take two hands** (read 2026-10-14 by the C4b chat with a scratch reader of
  `client/assets/appearances-5997985a….dat`, the June file; the October file next to it is S2's build with our own
  objects added, `deploy/BOSS-SPRITES.md` explains the base files): the clothes flag (AppearanceFlags field 34) has
  `slot` 0 on two-handers and 6 on one-handed weapons. Measured: giant sword 3281, great axe 3303, war hammer 3279 and,
  of the 40, 3321, 3341, 36660, 49524, 50157, 50166 and 50181 carry 0; the sword 3264 carries 6, the steel shield 3409
  carries 5. 417 objects of that file carry slot 0.
- **An engine quirk this bug sits next to:** Canary adds the clothes slot to the item's bits as
  `1 << (slot - 1)` (`server/src/items/items.cpp:214-215`), so a slot of 0 makes `1 << -1`, which is undefined in C++.
  So the two-hand bit of every two-hander comes only from `items.xml`, never from the client data. Measure what the
  Windows build really produces (print `getSlotPosition()` of the giant sword in hex: a stray high bit?); your tests
  compare the hand bits through a mask (`bit.band`), never the whole number. Record it as a new finding with what you
  measured (Low unless it changes a rule; the next engine chat; no C++ here, D65).

## At the start

1. Briefly list the owner's open to-dos (memory `owner-reminders`; the tracker's "Owner to-do").
2. Title your session "LunarisOT two-handed weapons (C4 finding 16)", run `ListAgents`, read `deploy/TEAM-BOARD.md`,
   add your row (files: the 40 entries in both `items.xml` copies, your new tests and their runner lines, your records
   rows; servers: one restart of the server you agree on; characters: your own throwaway testers). **Message quest lane
   2** (it holds `items.xml`) and the chat on the server you will restart (CLAUDE.md section 2's format).
3. Read: `CLAUDE.md` (sections 2-5), `deploy/LESSONS.md`'s index and L49 (this bug's lesson), L06 and L10; memory
   `canary-engine-pitfalls` (the C4b paragraph of 2026-10-07: items.xml and container facts), `quest-bot-testing` (the
   C4b paragraph: real game clients on cue), `tibiaot-project-basics` (git staging of shared files, PowerShell traps);
   `deploy/quest-chats/BATCH-RULES.md` (servers, bots, shared files); the tracker row "Findings (C4 Phase Regalia
   chat)" finding (16) and the row "Item data audit"; the code named above.

## The work (in this order; a commit per step where it says so)

1. **The truth per weapon** (no code yet). For each of the 40, and for every other weapon in `items.xml` (the sweep
   below), the hands CipSoft's 15.11 gives it:
   - the 15.11 client's data: the clothes `slot` of CipSoft's base appearances file (above: 0 = two hands, 6 = a
     one-handed weapon, 5 = a shield; `tools/boss-sprites/spec.go` lists the other slot numbers).
     `tools/rme-bridge/appflags.php` has a working protobuf reader but no clothes column: write your own small reader
     for your test (do not change that tool's output: other chats use it). Confirm which file is CipSoft's base before
     you rely on it (`deploy/BOSS-SPRITES.md`);
   - TibiaWiki as a second opinion: the item page's "hands" in its infobox, from the page revision before
     14 Oct 2025 if the page changed later (`deploy/quest-chats/BATCH-RULES.md` step 1: the MediaWiki API with
     `rvstart`); Crystal Server's `items.xml` (`reference/crystalserver/`, tag 4.1.7) as a third; free sources only, no
     paid tools;
   - write the table (id, name, client hands, TibiaWiki hands, our engine's bits) into your test's output and the
     tracker. If client and TibiaWiki disagree for any weapon: 🛑 one AskUserQuestion with the evidence (recommended:
     the client's data).
2. **The failing test first** (CLAUDE.md section 4, L10), in a runner in the same commit as the fix:
   - `deploy/tests/th1_two_hands.lua` (in-server, no bot): for every weapon whose client data says two hands, its
     `ItemType:getSlotPosition()` has the two-hand bit; for every one-handed weapon, it has not; and every one of the 40
     has its equip moveevent still found for both hands (a real equip below proves it). Run it on the **old** file
     first: it must fail (40 or more), and the output names them.
   - `deploy/tests/th2_equip.lua` + its runner `deploy/tests/th2_equip.ps1` (real game clients, as
     `deploy/tests/pr12_bow_shot.ps1` does: `deploy/tests/pr_client.php`'s `use` and `move` ops; **do not edit
     `pr_client.php` while another chat has uncommitted changes in it**: on 2026-10-14 it holds playtest chat C's
     uncommitted `equip` op, so check `git status` and the board first): a throwaway level-300
     knight and a throwaway level-300 monk (model your maker on `deploy/tests/pr12_tester.php`, `eq_tester.php` or
     `em_tester.php`: a players row copied from a test bot, removed afterwards with its `kv_store` keys. Each of those
     serves only its own names, so write `th_tester.php` with your own two names that no other runner uses; never the
     owner's characters, never Bot Tester 1's items).
     With a shield in the other hand, the inferniarch greataxe (knight) and the inferniarch claws (monk) are refused,
     with the engine's message; without the shield they go on; a shield is refused beside them; the wrong vocation
     (the monk tries the greataxe) and a level below the weapon's are refused (the moveevent's checks still work after
     the `slot` line goes); one attack with each lands (the weapon still works). Fails on the old file (the shield goes
     on beside both), passes on the new.
3. **The fix:** remove `<attribute key="slot" value="hand"/>` from the `script` block of exactly the entries the truth
   table marks two-handed and the test lists; nothing else in those entries changes (no other attribute, no
   reordering). Both copies (`server/data/items/items.xml`, `deploy/server-overrides/data/items/items.xml`) identical;
   LF line endings; `git diff --stat` shows only those lines (L11). If the sweep finds the opposite case (a one-handed
   weapon the engine reads as two-handed, or a two-hander without `slotType`), fix it the same careful way and test it,
   or record it if it needs a decision.
4. **Existing characters:** on both test databases, list every character wearing one of these weapons together with an
   item in the other hand (`player_items`, slots 5 and 6). Find out in the code what Canary does when such a character
   logs in after the fix (whether it loads both items or moves one), test it with a throwaway character, and record the
   answer. No players exist before the launch (14 Nov beta, 12 Dec launch), but the owner's test character (memory
   `owner-test-character`, id 1724) and the bots may: never move the owner's items without asking (🛑 if one is
   affected).
5. **Restart and regressions:** after the restart (announced), read the startup log (0 new warnings or errors), run
   `th1_two_hands`, `th2_equip.ps1`, and the quest regression rows that use these weapons (grep the quest scripts and
   `deploy/tests/` for the 40 ids: e.g. The Way of the Monk's rewards, `-Only wotm`, and the row "pr" for the
   Phase Regalia's three) plus any other test that names them (if one is a Lunaris Client suite, ask the chat that
   holds those suites on the board first). The bots end as they started (`deploy/tests/bot_snapshot.php compare`), the
   log stays clean.
6. **Adversarial review before the commit** (CLAUDE.md section 5): a reviewer subagent with section 3, this file and the
   diff, asked to break it (a wield check lost, a weapon that must stay one-handed made two-handed, a login with both
   hands full, the Lunaris Client's own drag rules, both copies identical). Fix or record what it finds.
7. **Records** (in the fix's commit or a records commit after it): a `deploy/PATCHES.md` row; the tracker: C4's finding
   (16) struck through and "fixed by <your chat> in <commit>, test th1_two_hands/th2_equip, <date>" (CLAUDE.md's
   standing OK), the "Item data audit" row told what was done, your session-log row, any new finding with owner and
   severity; lesson L49's sweep line gets a dated "fixed" note (add, don't rewrite); memory `canary-engine-pitfalls`
   if you learn something new about the engine; `tools\php\php.exe tools\records-check.php` before and after;
   `tools\quest-audit\quest-audit.php` "0 new problems"; the storage check 0.

## Rules

- CLAUDE.md applies in full; BATCH-RULES for servers, bots and shared files. `items.xml` is shared: re-read it right
  before your edit, change only the 40 (or the list your test proves), and stage only your own hunks (memory
  `tibiaot-project-basics`: the hash-object method, or `tools/git-stage-hunks.php`); before every commit
  `git diff --cached --name-only` lists only your files; the message from a file (`git commit -F`).
- No C++, no change to the Phase Regalia (owner D93/D102), no change to `tools/rme-bridge/appflags.php`'s output, no
  paid tools, no downloads without the owner's OK. Never print a password or a bot's command line.
- Information is accurate: write only what you verified (a commit, a test that passed, a number you measured).

## At the end

- Move your board row to "Finished"; tell quest lane 2 and the C4b records' readers through the tracker (the finding
  marked fixed).
- A short summary in plain words for the owner: what was wrong, which weapons changed, how it was proven (the failing
  test, the real equips), what is left.
- Name the follow-up chats the work needs (CLAUDE.md section 2, owner D103): model, effort, a prompt file with a
  kickoff, what runs side by side. If nothing follows, say so.
