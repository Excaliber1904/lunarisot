# Quest batch P2-E: Rotten Blood full quest

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`. **Draft:** P2/P3 batches run after the launch; re-read the live register first.

- **Tier:** P2, the first months after the launch. **Estimated work:** about 21 h (a research guess; 2 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P2-E.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P2-E (Rotten Blood full quest)**:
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

- **Scope and order:** PORT from Crystal 4.1.7 rotten_blood_quest (main uses 15.2x ids), Pale Worm (Canary #3875), A Bloodshade/Altar NPCs, Quest Log, Decaying Defender; Bakragore's Final Taint stays out (D38/D55).
- **Map:** no
- **Shared files:** rotten_blood_quest/*

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Decaying Defender Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Decaying_Defender_Outfits_Quest (and `/Spoiler`); version 13.20, level 250 required / 700+ recommended; region All the locations of the Rotten Blood Quest..
- **Now:** PARTIAL (register guess; medium match). Our parts: rotten_blood_quest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** BUILD (with Rotten Blood), effort S.
- **Evidence:** grant code in rotten_blood_quest/creaturescripts_bosses_killed.lua; the Rotten Blood Quest around it is a stub
- **Gap / blocker:** Rotten Blood Quest
- **Outside sources:** 4.1.7 rotten_blood_quest (12 f/802 l); main rotten_blood_quest (26 f/2159 l); ours 9 f/358 l (Crystal clearly larger: a lead)
- **Rewards at stake:** Decaying Defender Outfits and addons, achievement Fully Decayed ; Decaying Defender Outfits Outfit Decaying Defender Male Addon 3 Decaying Defender Outfits Outfit Decaying Defender Female Addon 3

### 2. Rotten Blood Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Rotten_Blood_Quest (and `/Spoiler`); version 13.20, level 250 required / 800+ recommended; region Blood Vestibule, Jaded Roots, Putrefactory, Gloom Pillars, Darklight Core.
- **Now:** STUB (register guess; exact match). Our parts: rotten_blood_quest; Storage.Quest.U13_20.RottenBlood. Our Quest Log: no (real Tibia: yes).
- **Next action:** PORT+BUILD, effort XL.
- **Evidence:** boss levers only (Bakragore + 4 jaded roots), no Quest Log; Bakragore's Final Taint absent (owner D38/D55); 4 levers aid 54502-54505 nearby with no script
- **Gap / blocker:** A Bloodshade + Altar NPCs (no file); Pale Worm mechanics (Canary #3875)
- **Key NPCs:** no file: A Bloodshade
- **Outside sources:** 4.1.7 rotten_blood_quest (12 f/802 l); main rotten_blood_quest (26 f/2159 l); ours 9 f/358 l (Crystal clearly larger: a lead) Crystal #712 (loot); Canary #3875
- **Rewards at stake:** Permission to make Crimson Offerings. Base Decaying Defender Outfits Access: Rotten Blood areas and bosses; permission to make Crimson Offerings.
- **Notes:** top-40 #11; bosses already reachable by lever (easier than real Tibia); Crystal main folder 26/2,159 vs ours 9/358 (main may use 15.2x ids; prefer 4.1.7 12/802); verify levers in P0-N

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
