# Quest batch P0-G: Roshamuul repair (MAP-003)

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 5 h (a research guess; 2 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC3 (new tiles only as separate map files) and D-QC4 (the map editor download); also D-QC13 (access per character, helpers allowed).
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-G.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-G (Roshamuul repair (MAP-003))**:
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

- **Scope and order:** 36 ruined stairs destinations (TibiaMaps coordinates), resonance chamber positions, Upper Roshamuul floor-6 gap; then Roshamuul Quest + Dream Warden outfit verify.
- **Map:** yes: destinations + possibly the floor-6 piece (RME/map import or Lua teleports)
- **Shared files:** roshamuul_quest/*, movements/roshamuul, actions/roshamuul
- **Carried lower-tier quests** (done here because they share files): Dream Warden Outfits Quest (P1).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Dream Warden Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Dream_Warden_Outfits_Quest (and `/Spoiler`); version 10.30, level 0 required / 250 recommended; region Roshamuul.
- **Now:** LIKELY OK (register guess; low match). Our parts: roshamuul_quest (bosses). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** grant found (outfit not in no-grant list; kwscan hits Roshamuul boss files); flow unverified
- **Gap / blocker:** Roshamuul access (MAP-003)
- **Outside sources:** 4.1.7 roshamuul_quest (9 f/319 l); main roshamuul_quest (9 f/319 l); ours 9 f/320 l
- **Rewards at stake:** Dream Warden Outfits and addons:; and the Dream Warden achievement.

### 2. Roshamuul Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Roshamuul_Quest (and `/Spoiler`); version 10.30, level 0 required / 200 recommended; region Roshamuul.
- **Now:** PARTIAL (register guess; exact match). Our parts: roshamuul_quest. Our Quest Log: no (real Tibia: yes).
- **Next action:** FIX+MAP, effort M.
- **Evidence:** AR MAP-003 not fixed: 36 ruined stairs (20142/20143) have no destination (37 zero-destination stairs unhandled); resonance chamber positions on no tile; MON-010, Q2-025 fixed
- **Gap / blocker:** floor-6 Upper Roshamuul piece missing on our map (G-mapspace 33568-33655,32264-32327); real destinations needed (TibiaMaps)
- **Outside sources:** 4.1.7 roshamuul_quest (9 f/319 l); main roshamuul_quest (9 f/319 l); ours 9 f/320 l
- **Rewards at stake:** Clusters of Solace, Essences of Dread, Essences of Wishful Thinking, server-wide ability to access Guzzlemaw Valley and Upper Roshamuul, and create or refine Umbral Items. Access: Guzzlemaw Valley and Upper Roshamuul; Umbral item creation/refining.
- **Notes:** top-40 #25; Mend What's Broken part (15.23 fix not to copy)

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
