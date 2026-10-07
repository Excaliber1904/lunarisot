# Prompt C4: build and test the Phase Regalia (the moon armor and weapons)

Written 2026-10-05/06 by the C2 map chat at the owner's request ("I'd also like the boss to drop in highest rarity drop
rate 1 piece of a new armor set ... We must add a special perk to each armor piece that sets it apart from other top
tier armor pieces in the game"; and "remember for knight we need all weapon types like sword axe etc.. same with
paladin crossbow and bow and wherever else appropriate"). **The plan is approved** (the owner, 2026-10-06, R1-R8):
`deploy/quests/phase-regalia.md` (D84, D-QC28, D-AL33); the research: `deploy/content-research/phase-regalia-research.md`;
board: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort. The plan is approved and every hook was found in our source; the
  work is building and proving it. Switch to max for one step only if a perk needs an engine change (it should not).
- **Order:** now, **beside C3** (the Almanac build; its step 8 is committed, e8bd0e8c): the perk engine, the drop roll
  and their tests first (stand-in item ids, no art needed); the real items when S2 has added the 26 placeholder objects.
  Ready before the beta (Sat 14 Nov).
- **Side by side:** uses a test server (server 1 or 2: agree with the quest lanes and C3; one `run.ps1` per server at a
  time, BATCH-RULES). Shares `items.xml` (both copies) with any chat that edits items that day, and
  `data/scripts/systems/reward_chest.lua` and Suhayla's NPC file with C3: say when you edit them.
- **Owner:** our lines at the end (the Look texts, the announcement, Suhayla's lines) and the balance table.
- **Estimated work:** about 20-30 h (one long session, or two with the same prompt: the tracker row says where it
  stopped).

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/C4-PHASE-REGALIA.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the checks), then build in its order, testing each step before the next, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: nothing is done until its test passes.
```

**Continued 2026-10-07 by the first C4 chat:** steps 1-3 are done (the numbers bc1f10fe; the perks and the drop
441f9327; the `items.xml` generator for step 4, 7eacf74d; records 6ec925c9). What differs from the steps below is in
the plan's section 13.1 "As built" (the library is `data/libs/systems/phase_regalia.lua`; the drop has its own hook,
puts the piece straight into the reward container and rolls by `PhaseRegalia.shareOf`; the regression row is `pr`).
**The next C4 chat starts at step 4, once S2 has committed `deploy/content-research/phase-regalia/ids.json`** (S2's
step 1: the 26 placeholder objects). Step 4 then means: the 26 entries from `tools\php\php.exe
deploy\content-research\phase-regalia\regalia-items.php <ids.json>` into both copies of `items.xml` (`--check`
afterwards), `PhaseRegalia.ITEM_IDS` filled, `pr1_items`, `pr9_trade`, and the real bow-and-quiver shot (a level-300
paladin test character: the tracker row "Findings (C4 Phase Regalia chat)" (2)). **A switch per art round** (S2's
proposal, 2026-10-07; the plan 12: "each set goes live once the owner approves it"): the drop rolls only pieces whose
set's art the owner has approved (each set's armor, then its weapons), off until then; the tests still use every id;
how a gamemaster turns a round on without a code change is yours to design (a `/regalia` verb and a value that
survives a restart). The owner decided (R11, 2026-10-07: "No"): every round stays off until the owner approves its pictures.
**A login hazard for the Market tests** (S2's review, 2026-10-07; server side checked in `protocolgame.cpp`
`sendItemsPrice`, 9496-9501): at every login Canary sends each item with Market offers or history, with a tier byte
for items of classification above 0 (ours are 4); a client without the objects 64000-64025 reads no such byte and
misreads the rest, so it fails at login. So `pr9_trade` (and any test that lists, buys or stows a piece through the
Market on a shared server) deletes its `market_offers` and `market_history` rows for those ids on every exit path, and
checks there are none left; and no round is switched on before the outdated-client check (S1's D-S1.3) refuses
clients without the objects. S2 records both in the tracker. The same row lists the rest: the
load test's part 2 (the owner), W1's parts, the owner's answer on the Supply Stash. Model and effort: Opus 5.5,
**extra** (plan-driven). The kickoff for it:

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read CLAUDE.md, then deploy/quest-chats/C4-PHASE-REGALIA.md in full and follow it exactly: everything below the "---" line is your prompt. Steps 1-3 are done (its header and the tracker row "Findings (C4 Phase Regalia chat)" say what is left). Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the checks), check that S2's deploy/content-research/phase-regalia/ids.json is committed (if not, stop and tell me), then do step 4 and the steps after it in order, testing each before the next, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: nothing is done until its test passes.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary) with its own client.
**This chat builds the Phase Regalia**: 26 new level-300 pieces in five sets (zenith for knights, ascendant for
paladins, moonless for sorcerers, waning for druids, meridian for monks): a helmet, an armor and legs per vocation, and
each vocation's weapons (the knight's sword, axe and club, one- and two-handed; the paladin's bow and crossbow; the
sorcerer's wand; the druid's rod; the monk's claws). Each has a perk no other item has; the numbers sit between the
Falcon and Soul sets; a piece is Antirra Grayhound's rarest reward, rolled by our own code with a personal chance that
grows, and it can be traded. The plan `deploy/quests/phase-regalia.md` is approved: follow it; where the code says
otherwise, the code wins and you record the change in the plan.

My words: "high quality", "stats that fit well with the difficulty of our boss", "a special perk ... that way players
will want to go for it", "in our identity", and all weapon types for every vocation. Stability, accuracy, quality,
player immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion: recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message C3 (Suhayla, `Almanac.onBossReward`, Antirra's files), S1 and S2 (the object ids and
   placeholders), the quest lane on your test server (restarts).
3. Read: `deploy/quest-chats/BATCH-RULES.md` and the memory files it lists; memory canary-engine-pitfalls,
   quest-bot-testing, ingame-text-style, data-pages-must-add-up, rankings-and-player-text,
   vocation-gear-all-weapon-types; the plan in full (section 16 holds my answers); the research file (and the raw notes
   it lists where you need a number); the Almanac's design 8.6 (Antirra, the full moon) and 10.6 (the reward chest
   hook); `data/scripts/systems/reward_chest.lua`, `data/libs/functions/monster.lua`,
   `data/libs/functions/monstertype.lua`; `data-otservbr-global/lib/quests/grimvale.lua` (`GrimvaleMoon`);
   `server/docs/systems/weapon-proficiency.md`; how the Hall of Fame records firsts
   (`data/libs/systems/hall_of_fame.lua`); how our Discord bridge posts events.

## The work (in this order; a commit per step, with its test)

1. **The numbers first** (no code): every reference of the plan's section 6 checked against its **15.11 values**
   (TibiaWiki's page revisions of about October 2025, as the research did: our `items.xml` still has some pre-15.10
   weapon values), each of our 26 rows set by the plan's rule (between the best level-300 piece and the level-400 piece
   of the slot, the moon's elements, never a negative protection, never above the 400 piece); a short damage and
   healing simulation per vocation at a level-300 hunt and at Antirra, with and without each perk (F-balance 6). Write
   both into the research file's section 5. If a number breaks a rule, change it in the plan and say why.
2. **The perk engine** `data-otservbr-global/lib/systems/phase_regalia.lua` (loaded like our other systems; both copies:
   `server/` and `deploy/server-overrides/`):
   - one table holds every piece (id -> set, slot, perk, numbers, full-moon numbers) so tuning is one file;
   - **the wearer list:** filled on equip and unequip (`playerOnInventoryUpdate`), login, logout and death; a player
     without a piece costs one table lookup in each hook;
   - **the hooks**, each checked in our source before use: `creatureOnCombat` (caster, target, damage with its origin)
     for offence and healing, `playerOnCombat` for weapon hits, a `HealthChange` creature event registered only on
     wearers for damage taken (with the origin; damage over time is ORIGIN_CONDITION), `playerOnWalk`, the serene
     condition and `getHarmony()` for the monk, the magic shield's Lua functions for Deep Reserve (if there are none:
     the closest Lua form and a word to me);
   - the 15 armor perks and the 5 weapon perks of the plan's section 7, the full moon from `GrimvaleMoon.isFull()` at
     the moment a perk works, effects (at most one a second per wearer), never chained, cooldowns in the player's KV
     (`player:kv():scoped("lunaris-regalia")`), **creatures only** (the other side a monster, not a player's summon);
   - Attunement: the three armor pieces of one phase give light 3 in the phase's colour (e.g. a light condition), the
     achievement the first time (secret; an id after the Almanac's 4001-4003), the Hall of Fame's first attuned.
   - Tests with **stand-in ids** first (a test-only hook maps an existing item id to a perk): `pr2_wearers`,
     `pr3_perks_offense`, `pr4_perks_defense`, `pr5_perks_support`, `pr6_full_moon` (the calendar mocked), `pr7_pvp`.
3. **The drop roll:** one hook line in `reward_chest.lua` after the Almanac's, passing the player's share
   (`if PhaseRegalia then pcall(PhaseRegalia.onBossReward, monsterType, player, playerLoot, con.score / expectedScore) end`),
   only for Antirra: a participant with a share of 0.5 or more rolls their personal chance (**0.2%, +0.01% after every
   fight without a piece, at most 3%, back to 0.2% after a piece**; doubled under the full moon; no boosted-boss,
   Bosstiary or event multiplier; the counter kept with the character). On a drop: any of the 26 pieces, equally likely,
   into `playerLoot`; its Look line "Found by Name on <date> (no. N)" (N counted per piece name; it must stay when the
   piece is traded, and the perk text must still show: if an item's own description replaces the type's, write both, or
   add the line in `playerOnLook`); a server-wide line and our Discord feed; the ledger log (when, who, which piece and
   number, team size, full moon). Suhayla's keyword "regalia" tells the player their current chance in plain numbers
   (C3's rule, 2026-10-06: while C3 runs, ask it first; once C3 is done, edit her file directly and run `n3_almanac`
   and `al2_reading` afterwards). Test `pr8_drop` (the hook called without a real kill, as C3's `al7c_reward_rule`:
   the share rule, growth, cap, reset, full moon, no multipliers, the 26 pieces equally often over many rolls, the Look
   line, the announcement and the log).
4. **The items** (when S2 has added the 26 placeholder objects to `server/data/items/appearances.dat` and given you the
   ids): 26 entries in `data/items/items.xml`, **both copies**, copied in form from their references (`primarytype`,
   `imbuementslot` lists, the `script` moveevent with `level=300`, `slot`, vocations with their promotions, the monk's
   `slot=body` and `unproperly=true` like soulgarb, the weapons' attack, element, range, hit chance, `slottype` and a
   level-300 reference's `proficiency`), the numbers of step 1, the reference's weight, a `description` with the perk
   (our lines; at most two short sentences). Tradeable; no NPC price. Then the stand-in ids go. Tests `pr1_items` (0
   startup warnings; every number, slot, vocation, level and proficiency; the Look lines; the forge classification read
   from the appearances) and `pr9_trade` (trade and Market keep the finder's line; the forge works on a piece).
5. **Around it:** Antirra's Bosstiary loot list shows the pieces if Canary can list items without rolling them (else the
   website and Suhayla say where they come from); the ledger's data in a form the website can read (a table or a file;
   totals that add up); the Hall of Fame's "first piece found".
6. **The load test** `pr10_load`: 100 bots wearing pieces in a fight, tick times with and without the system (the
   owner's side-project engine paused first: memory owner-engine-side-project).
7. **Records:** PATCHES rows; the plan's "as built" notes (ids, numbers that changed, hooks used); the research file's
   section 5; `tools\php\php.exe tools\quest-audit\quest-audit.php` 0 new problems; both startup logs 0 warnings; the
   regression tests the Almanac uses (`al7c_reward_rule`, `af11_boss_kill`) still pass.

## Rules

`deploy/quest-chats/BATCH-RULES.md` applies in full: both copies of every datapack file, a PATCHES row, stage only your
own files and hunks, secrets never printed or committed, no downloads without my OK, never the new server
135.148.136.8, no model ids in commits. The art is S2's: never draw or replace pictures here. The Almanac's code is
C3's: only agreed lines (the hook line after `Almanac.onBossReward` is agreed); Suhayla's file as in step 3. No C++: if a perk truly needs the engine, stop and 🛑 ask me with the
smallest diff and a Lua alternative.

## At the end

- The tracker: the D84 row (built, tests and their pass counts), the Phase Regalia work row, findings, a session-log row;
  the Owner to-do (our lines to confirm: the 26 Look texts, the announcement, Suhayla's lines; the balance table);
  `deploy/quest-chats/README.md` (C4's status).
- W1 (or a website chat): the item cards' facts (names, numbers, perks, "found in Antirra Grayhound's reward chest";
  never a drop rate) and the ledger's data.
- Memory: canary-engine-pitfalls and quest-bot-testing (new lessons), quests-and-content-plan.
- A short summary in plain words: what works, how to try it (a GM command or a test that gives a piece), what is left
  (the art, if S2 has not delivered).
