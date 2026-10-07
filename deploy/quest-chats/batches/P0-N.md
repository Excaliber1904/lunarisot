# Quest batch P0-N: Primal Ordeal + Rotten Blood levers verify

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 5 h (a research guess; 2 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC21 (imbuements stay open) and D-QC22 (real entrance gates only together with a VERIFIED quest); also D-QC13 (access per character, helpers allowed).
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-N.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-N (Primal Ordeal + Rotten Blood levers verify)**:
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

- **Scope and order:** Primal Ordeal levers, hazard, Gnominer, QL; Rotten Blood boss levers (4 unscripted levers aid 54502-54505); Fire-Fighter outfit. Building the full Rotten Blood quest is P2-E.
- **Map:** no
- **Shared files:** primal_ordeal_quest/*, the_primal_ordeal/*, rotten_blood_quest/*
- **Carried lower-tier quests** (done here because they share files): Fire-Fighter Outfits Quest (P1).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Fire-Fighter Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Fire-Fighter_Outfits_Quest (and `/Spoiler`); version 12.90, level 250 required / - recommended; region Gnomprona.
- **Now:** LIKELY OK (register guess; medium match). Our parts: primal_ordeal_quest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** grant code in the_primal_ordeal/creaturescripts_magma_bubble_death.lua
- **Gap / blocker:** Primal Ordeal
- **Outside sources:** 4.1.7 primal_ordeal_quest+the_primal_ordeal (5 f/414 l); main primal_ordeal_quest+the_primal_ordeal (5 f/414 l); ours 7 f/462 l
- **Rewards at stake:** Fire-Fighter Outfits and addons, Friendly Fire Achievement; Fire-Fighter Outfits Outfit Fire-Fighter Male Addon 3 Fire-Fighter Outfits Outfit Fire-Fighter Female Addon 3

### 2. Primal Ordeal Quest

- **Also fix (the onHealthChange chat, 2026-10-07; tracker row "Findings (onHealthChange chat)" (1)):** The End of Days' switch at half health fires one hit late (`primal_ordeal_quest/magma_bubble_fight.lua:260`, `getHealth() - primaryDamage` with the negative damage). Fix it sign-safe (`math.abs` on the damage, healing branches as they are), prove it with a real hit through the engine (`deploy/tests/hc1_damage_sign.lua` shows how), then run `tools\quest-audit\quest-audit.php --write-baseline` (its check `pitfall-damage-sign` lists the line until it is fixed).
- TibiaWiki: https://tibia.fandom.com/wiki/Primal_Ordeal_Quest (and `/Spoiler`); version 12.90, level 250 required / 400 recommended; region Gnomprona, Monster Graveyard, Crystal Enigma and Sparkling Pools..
- **Now:** PARTIAL (register guess; exact match). Our parts: primal_ordeal_quest. Our Quest Log: no (real Tibia: yes).
- **Next action:** VERIFY+QL, effort M.
- **Evidence:** H2 partial: boss levers (Magma Bubble, Primal Menace) only, no Quest Log; Gnominer not spawned (LP N2(2)); Q2-022 fixed
- **Gap / blocker:** Gnomcruiter, Nagging Naga (no file); part needs Within the Tides
- **Key NPCs:** no file: Gnomcruiter, Nagging Naga; file but no static spawn (may be Lua-placed): Gnominer
- **Outside sources:** 4.1.7 primal_ordeal_quest+the_primal_ordeal (5 f/414 l); main primal_ordeal_quest+the_primal_ordeal (5 f/414 l); ours 7 f/462 l Canary #2553 (Primal Pods / Plunder Patriarch respawn)
- **Rewards at stake:** For finishing the main questline: * The base Fire-Fighter Outfits For optionally achieving higher hazard levels: * Ripptor The Ripptor mount * One random item from the Primal Set Access: Gnomprona hazard areas and Primal bosses.
- **Notes:** top-40 #12; post-15.11 hard mode (15.30) must not be copied

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
