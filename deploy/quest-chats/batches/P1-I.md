# Quest batch P1-I: A Pirate's Tail bosses port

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
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P1-I.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P1-I (A Pirate's Tail bosses port)**:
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

- **Scope and order:** Port Tentugly/Ratmiral mechanics from Crystal 4.1.7 a_pirates_tail_quest + Canary PR #4135 (fix its phase-1 reward bug first); Krakoloss mount + familiar rewards; Rascoohan outfit. Rascacoon village NPCs stay P2.
- **Map:** no
- **Shared files:** a_pirates_tail/*

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. A Pirate's Tail Quest

- TibiaWiki: https://tibia.fandom.com/wiki/A_Pirate's_Tail_Quest (and `/Spoiler`); version 12.60, level 0 required / 250 recommended; region Venore, Rascacoon, The Wreckoning.
- **Now:** PARTIAL (register guess; exact match). Our parts: a_pirates_tail. Our Quest Log: no (real Tibia: yes).
- **Next action:** PORT (boss mechanics) then NPC+BUILD (P2), effort L.
- **Evidence:** H2: only 2 boss levers (Tentugly's Head, Ratmiral) + 2 actions, no Quest Log; q1019 test (Release the Kraken); Rascoohan outfit grant in creaturescripts_ratmiral_death.lua
- **Gap / blocker:** Rascacoon NPCs missing (Captain Coohan, Tik'hi Tak'he, Om'Wake Naha, Eustacio's Spy Rat, Taya; none in Crystal); Krakoloss mount/familiar rewards unverified
- **Key NPCs:** no file: Tik'hi Tak'he, Ra'Clette, Sniff, Om'Wake Naha
- **Outside sources:** 4.1.7 a_pirates_tail_quest (23 f/1934 l); main a_pirates_tail_quest (23 f/1933 l); ours 7 f/160 l (Crystal clearly larger: a lead) Canary PR #4135 (Tentugly 2 phases; reward bug to fix first); Crystal #711
- **Rewards at stake:** Krakoloss mount, Snowbash, Mossmasher, Sandscourge, Bladespark or Moonhunter Familiar (depending on the vocation) and its respective figurine, basic Rascoohan Outfits and the achievements Pied Piper and Release the Kr... Access: Rascacoon and The Wreckoning areas/bosses.
- **Notes:** top-40 #32; Crystal 4.1.7 folder 23 files/1,934 lines vs ours 7/160

### 2. Rascoohan Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Rascoohan_Outfits_Quest (and `/Spoiler`); version 12.60, level ? required / 250 recommended; region Venore, Rascacoon, The Wreckoning.
- **Now:** PARTIAL (register guess; medium match). Our parts: a_pirates_tail. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY (with the port), effort S.
- **Evidence:** grant in a_pirates_tail/creaturescripts_ratmiral_death.lua; addons path unverified
- **Gap / blocker:** A Pirate's Tail (Rascacoon NPCs)
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Rascoohan Outfits and addons, achievement Honorary Rascoohan; Rascoohan Outfits Outfit Rascoohan Male Addon 3 Rascoohan Outfits Outfit Rascoohan Female Addon 3

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
