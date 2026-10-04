# Quest batch P2-A: Yalahar missing quests

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`. **Draft:** P2/P3 batches run after the launch; re-read the live register first.

- **Tier:** P2, the first months after the launch. **Estimated work:** about 18 h (a research guess; 3 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P2-A.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P2-A (Yalahar missing quests)**:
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

- **Scope and order:** PORT Shadows of Yalahar (Crystal main #906) and The Isle of Evil (Crystal #919; Lua timer instead of C++ #915), BUILD Top of the City (Jimmy).
- **Map:** Isle of Evil area presence to check
- **Shared files:** new folders; Milos/Boveas/Dreadeye/Scutty/Telas/Rapanaio/Jimmy NPCs

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Shadows of Yalahar Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Shadows_of_Yalahar_Quest (and `/Spoiler`); version 8.50, level 75 required / 100+ recommended; region Various, starts in Edron.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: no (real Tibia: yes).
- **Next action:** PORT, effort L.
- **Evidence:** storage table empty (U8_5.ShadowsOfYalahar); Milos lacks "research notes" (LP L359(3)); Milos, Boveas, Dreadeye, Scutty spawned by N2 without quest parts
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** main shadows_of_yalahar_quest (9 f/667 l); ours none (Crystal clearly larger: a lead) Crystal #906 (main: all missions, 100% questlog, map changes by script)
- **Rewards at stake:** Golem Wrench, access to Modified Gnarlhound, Golem Disassembler, 5 Platinum Coins, ability to trade with Telas, 25,000 experience, achievement Golem in the Gears. Access: Trade with Telas; Modified Gnarlhound.
- **Notes:** Telas trade + Golem Wrench; Crystal main folder 9/667

### 2. The Isle of Evil Quest

- TibiaWiki: https://tibia.fandom.com/wiki/The_Isle_of_Evil_Quest (and `/Spoiler`); version 8.50, level 35 required / 50 recommended; region Kazordoon, Yalahar, Liberty Bay, Northport, Isle of Evil, Thais.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: no (real Tibia: yes).
- **Next action:** PORT, effort M.
- **Evidence:** empty TheIsleOfEvil storage table; Rapanaio NPC only; Isle of Evil monsters exist (monster/quests/isle_of_evil)
- **Gap / blocker:** Mission 4 needs a C++ change in Crystal (#915: map items decay on load) - Lua timer workaround (D65)
- **Outside sources:** main the_isle_of_evil_quest (6 f/242 l); ours none (Crystal clearly larger: a lead) Crystal #919 (+154/-48 Lua), #915 (C++)
- **Rewards at stake:** Access to the Isle of Evil, Isle of Evil (Book), Mechanical Fishing Rod, Fan Doll of King Tibianus, 6666 Experience Points, achievements Worm Whacker and King Tibianus Fan. Access: Isle of Evil.
- **Notes:** Crystal main folder 6/242

### 3. Top of the City Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Top_of_the_City_Quest (and `/Spoiler`); version 8.40, level 0 required / 40 recommended; region Yalahar, Former Trade Quarter..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: no (real Tibia: yes (Tibia Tales)).
- **Next action:** BUILD, effort M.
- **Evidence:** storage U8_4.TopOfTheCity empty; Jimmy not spawned (LP N2(2))
- **Gap / blocker:** none known (static scan only): walk it through
- **Key NPCs:** file but no static spawn (may be Lua-placed): Jimmy
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 10 Heaven Blossoms.

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
