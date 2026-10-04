# Quest batch P2-F: 20 Years a Cook

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`. **Draft:** P2/P3 batches run after the launch; re-read the live register first.

- **Tier:** P2, the first months after the launch. **Estimated work:** about 21 h (a research guess; 2 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC3 (new tiles only as separate map files) and D-QC4 (the map editor download); also D-QC13 (access per character, helpers allowed).
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P2-F.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P2-F (20 Years a Cook)**:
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

- **Scope and order:** BUILD with NPCs The Draccoon, Cheaty, Secretive Rascoohan (no source anywhere), Nimmersatt's Breeding Ground entry, Draccoon Herald outfit; reopen the Moon Hunt. 2-3 chats.
- **Map:** entry room 33259,31421,15 unreachable; Boss Lairs z15
- **Shared files:** new folder; Venore/Kazordoon NPCs

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. 20 Years a Cook Quest

- TibiaWiki: https://tibia.fandom.com/wiki/20_Years_a_Cook_Quest (and `/Spoiler`); version 13.30, level - required / 350+ recommended; region Venore, Kazordoon, Ghostlands, Edron, Gray Beach, Plains of Havoc, Ankrahmun, Meriana, Muggy Plains.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: no (real Tibia: yes).
- **Next action:** BUILD+NPC, effort XL.
- **Evidence:** no storage namespace, no script, no Quest Log; only boss monster files (monster/quests/twenty_years_a_cook); LP L315(2): Nimmersatt's Breeding Ground unreachable (trashcan 44563 at 33187,31190,7 no script; entry room 33259,31421,15 unreachable); Moon Hunt "Nimmersatt's Dragons" closed
- **Gap / blocker:** NPCs missing with no file (also none in Crystal): The Draccoon, Cheaty, Secretive Rascoohan; Boss Lairs z15 (Cheaty) and Venore Southern Swamp spots; Draccoon Herald outfit locked (F-balance s7)
- **Key NPCs:** no file: The Draccoon, Cheaty, Secretive Rascoohan
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Access to Bulltaur Lair and Nimmersatt's Breeding Ground, and the base Draccoon Herald Outfits. Access: Bulltaur Lair, Nimmersatt's Breeding Ground.
- **Notes:** top-40 #30; LP estimate 2-3 chats; 350+ content, players reach it weeks after launch; reopens a Moon Hunt

### 2. Draccoon Herald Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Draccoon_Herald_Outfits_Quest (and `/Spoiler`); version 13.30, level - required / - recommended; region All the locations of the 20 Years a Cook Quest..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** BUILD (with 20 Years a Cook), effort S.
- **Evidence:** outfit locked with no grant (F-balance s7)
- **Gap / blocker:** 20 Years a Cook
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Draccoon Herald Outfits and addons ; Draccoon Herald Outfits Outfit Draccoon Herald Male Addon 3 Draccoon Herald Outfits Outfit Draccoon Herald Female Addon 3; and the achievement The Rule of Raccool

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
