# Quest batch P3-B: Obscure minis

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`. **Draft:** P2/P3 batches run after the launch; re-read the live register first.

- **Tier:** P3, later. **Estimated work:** about 7 h (a research guess; 4 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P3-B.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P3-B (Obscure minis)**:
real Tibia quests that must work exactly as in real Tibia at version 15.11. The goal for every quest below is the
plan's Definition of Done (section 4.2): a truth sheet, a clean static check, a passing end-to-end walkthrough test,
NPC lines as in real Tibia, PATCHES/register/tracker updated. A quest that cannot be finished is left with its exact
remaining gap recorded, never half-built in `server/`.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with
AskUserQuestion: recommended option first, plain words.

## At the start

1. Read `deploy/quest-chats/BATCH-RULES.md` in full and do its "At the start" steps (my to-dos, ListAgents and
   messages, the reading list, open decisions).
2. Read the **live** register rows of the quests below (`deploy/quests/QUEST-REGISTER.md`): if a row changed since
   this prompt was generated (another chat verified or fixed it), the register wins.
3. Check `git status` and the other chats' work on the shared files listed below before touching them.

## The batch

- **Scope and order:** Asura Palace, Cartography 101, Hunting for Tokens, Treasure Island.
- **Map:** no
- **Shared files:** -

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Asura Palace Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Asura_Palace_Quest (and `/Spoiler`); version 10.80, level 0 required / 200+ recommended; region Asura Palace..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** BUILD, effort S.
- **Evidence:** storage U10_80.AsuraPalace defined empty; no chest.lua group or script by name
- **Gap / blocker:** Flaming Orchid boss path inside Asura Palace (monster exists)
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 3 Small Rubies, 3 Small Sapphires, loot of The Flaming Orchid, achievement Lost Palace Raider (if the further requirements are met).
- **Notes:** low impact; achievement Lost Palace Raider depends on it with The Lost Brother

### 2. Cartography 101 Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Cartography_101_Quest (and `/Spoiler`); version 10.80, level 0 required / 100 recommended; region Begin at Adventurers' Guild, then all over the Tibian lands..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: no (real Tibia: yes (Adventurers Guild (Quest))).
- **Next action:** BUILD, effort M.
- **Evidence:** storage U10_80.Cartography101 empty; not in our Adventurers Guild log (2 missions)
- **Gap / blocker:** Hive Outpost mini world change (part of it)
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Cartography 101.
- **Notes:** achievement-only

### 3. Hunting for Tokens Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Hunting_for_Tokens_Quest (and `/Spoiler`); version 10.10, level 0 required / 50+ recommended; region All over the Tibian lands..
- **Now:** PARTIAL (register guess; n/a match). Our parts: -. Our Quest Log: no (real Tibia: yes (Adventurers Guild (Quest))).
- **Next action:** VERIFY+QL, effort S.
- **Evidence:** storage U10_10.HuntingForTokens empty; not in our Adventurers Guild log; token trader NPC Jorge exists
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Trade unique items.
- **Notes:** uncertain: the trade may work without the quest

### 4. Treasure Island Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Treasure_Island_Quest (and `/Spoiler`); version 7.8, level 0 required / 40 recommended; region Treasure Island.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** no script/storage; N2 spawned Treasure Island's three NPCs (quest unknown, LP L344)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Unknown
- **Notes:** reward "Unknown" on the wiki

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
