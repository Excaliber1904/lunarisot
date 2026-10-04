# Quest batch P0-B: Monk path: The Way of the Monk + Blue Valley

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 4 h (a research guess; 1 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC3 (new tiles only as separate map files) and D-QC4 (the map editor download); also D-QC13 (access per character, helpers allowed).
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-B.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-B (Monk path: The Way of the Monk + Blue Valley)**:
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

- **Scope and order:** Walk all 10 shrines on OUR map (Canary #4057: 3 unreachable), use the 15.11 shrine 6 place; diff Crystal 4.1.7 the_way_of_the_monk (blue valley teleports, dawnport shrines); check the 33% of Blue Valley that is missing and the floor-6 part.
- **Map:** mapaudit first; RME or a map import if Blue Valley pieces a monk needs are missing
- **Shared files:** the_way_of_the_monk/shrines.lua, scripts/blue_valley, Blue Valley NPCs
- Also: Blue Valley is only about two thirds present on our map and its floor 6 is missing, and no Crystal map has it better: if a shrine or path a Monk needs lies in the missing part, record exactly what (squares, items) for a map chat instead of improvising tiles.

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. The Way of the Monk Quest

- TibiaWiki: https://tibia.fandom.com/wiki/The_Way_of_the_Monk_Quest (and `/Spoiler`); version 15.00, level 275 required / - recommended; region Blue Valley, Targuna, Thais, Tyrsung, Ab'dendriel, Maze of the Lost Souls, Port Hope, Pits of Inferno, Zao, Corruption Hole, Kilmaresh.
- **Now:** LIKELY OK (register guess; exact match). Our parts: The Way of the Monk. Our Quest Log: yes: The Way of the Monk (1 missions) (real Tibia: yes).
- **Next action:** VERIFY+MAP, effort M.
- **Evidence:** H2 complete*; Canary #4063 ported; shrines Empathy/Power floor fix (PATCHES L24); engine c09 (10 wheel points for all vocations); NPC-002/018; test p4_wheel_shrines 11/11 (registration, order, levels - not a walk of the map)
- **Gap / blocker:** Canary #4057: 3 of 10 shrines unreachable on the map + 2 wrong floors (we fixed 2 floors; reachability unchecked); Blue Valley only 67% present + floor-6 part missing (G-mapspace); shrine 6 Guidance must use the 15.11 Thais Peninsula place (H1 cache WayOfTheMonk_Spoiler_2025-10-14.txt)
- **Outside sources:** 4.1.7 the_way_of_the_monk (4 f/177 l); main the_way_of_the_monk (4 f/177 l); ours 3 f/150 l Canary #4057; Crystal 4.1.7 folder 4/177 vs ours 3/150 (blue valley teleports, dawnport shrines)
- **Rewards at stake:** 10 Promotion Points and the achievement Hope of the Merudri for all vocations. It will also reward 847.8k Experience Points in total, once all 10 Shrines have been touched. For Monks, it also rewards auto attack damag...
- **Notes:** top-40 #37; Monk-critical (auto-attack bonus + spells); post-15.11 shrine changes (15.24/15.25) not to copy

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
