# Quest batch P1-H: Vengoth: Blood Brothers port

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P1, before the launch (Sat 12 Dec). **Estimated work:** about 11 h (a research guess; 2 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P1-H.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P1-H (Vengoth: Blood Brothers port)**:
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

- **Scope and order:** Port Crystal #642/#652 (all missions, Arthei, Armenius), check Vengoth castle objects on OUR map first, spawn A Fading Memory/Garzon/A Wandering Soul; Yalaharian outfits.
- **Map:** Vengoth castle map check (Crystal #642 needed a map update)
- **Shared files:** new blood_brothers folder, catalog 046, Yalahar/Vengoth NPCs

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Blood Brothers Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Blood_Brothers_Quest (and `/Spoiler`); version 8.40, level 40 required / 70+ recommended; region Yalahar, Vengoth..
- **Now:** PARTIAL (register guess; exact match). Our parts: Blood Brothers. Our Quest Log: yes: Blood Brothers (4 missions) (real Tibia: yes).
- **Next action:** PORT, effort L.
- **Evidence:** NPCs + Quest Log (4 missions) only, no quest scripts (H4); A Fading Memory not spawned (LP N2(2)); QL missions 1/3 empty states
- **Gap / blocker:** Vengoth castle objects on our map (Crystal #642 warned a map update); NPCs Garzon, A Wandering Soul (Crystal has file) unspawned
- **Key NPCs:** no file: A Wandering Soul (Crystal has: A Wandering Soul); file but no static spawn (may be Lua-placed): A Fading Memory
- **Outside sources:** 4.1.7 blood_brothers_quest (10 f/602 l); main blood_brothers_quest (10 f/602 l); ours none (Crystal clearly larger: a lead) Crystal #642 + #652 (+2,385 lines: all missions, Arthei, Armenius)
- **Rewards at stake:** Access to Vengoth including the castle, Vampiric Crest or Yalaharian Outfits addon, 13200 exp (5 times 1000 exp, 1200 exp, 2400 exp and 3600 exp) also a Blood Goblet. Access: Vengoth and Vengoth Castle.
- **Notes:** top-40 #34; Vengoth + castle access; Crystal 4.1.7 folder 10/602 vs ours none

### 2. Yalaharian Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Yalaharian_Outfits_Quest (and `/Spoiler`); version 8.40, level 80 required / 120+ recommended; region Yalahar/Vengoth.
- **Now:** LIKELY OK (register guess; medium match). Our parts: In Service of Yalahar (Palimuth). Our Quest Log: n/a in real Tibia (ours has: In Service of Yalahar (10 missions)) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Palimuth etc. grant (kwscan); depends on In Service of Yalahar
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 in_service_of_yalahar (18 f/637 l); main in_service_of_yalahar (18 f/637 l); ours 18 f/643 l
- **Rewards at stake:** Yalaharian Outfits and only one of two addons, with their respective achievement: Yalahari of Wisdom or Yalahari of Power

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
