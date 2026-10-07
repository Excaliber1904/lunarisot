# Quest batch P0-M: Feyrist: Threatened Dreams + The Dream Courts

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 15 h (a research guess; 3 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P0-E. Threatened Dreams before The Dream Courts (Feyrist access).
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC21 (imbuements stay open) and D-QC22 (real entrance gates only together with a VERIFIED quest); also D-QC13 (access per character, helpers allowed).
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-M.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-M (Feyrist: Threatened Dreams + The Dream Courts)**:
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

- **Scope and order:** Dream Courts verify (+Crystal #749, Canary PR #4127 teleport test); Threatened Dreams side missions (Tooth Fairy, Grumpy Stone; Crystal #744/#595); Dream Warrior outfit. Sweet Dreams/Candia (13.40) stays P2 (no NPC files).
- **Map:** no
- **Shared files:** threatened_dreams/*, the_dream_courts_quest/*, Feyrist NPCs
- **Carried lower-tier quests** (done here because they share files): Dream Warrior Outfits Quest (P1), Threatened Dreams Quest (P1).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Dream Warrior Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Dream_Warrior_Outfits_Quest (and `/Spoiler`); version 12.00, level 250 required / 300+ recommended; region -.
- **Now:** LIKELY OK (register guess; medium match). Our parts: The Dream Courts (Undal, Vanys). Our Quest Log: n/a in real Tibia (ours has: The Dream Courts (4 missions)) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Undal/Vanys NPCs grant (kwscan)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Dream Warrior Outfits and addons, achievement Dream Warrior. ; Dream Warrior Outfits Outfit Dream Warrior Male Addon 3 Dream Warrior Outfits Outfit Dream Warrior Female Addon 3

### 2. The Dream Courts Quest

- **Also fix (the onHealthChange chat, 2026-10-07; tracker row "Findings (onHealthChange chat)" (1)):** Alptramun and Plagueroot take their own element's hit as typeless damage instead of being healed by it (`the_dream_courts_quest/creaturescripts_facelessBane.lua:45-57`, `addHealth(primaryDamage)` with the negative damage). Fix it sign-safe (`math.abs` on the damage, healing branches as they are), prove it with a real hit through the engine (`deploy/tests/hc1_damage_sign.lua` shows how), then run `tools\quest-audit\quest-audit.php --write-baseline` (its check `pitfall-damage-sign` lists the line until it is fixed).
- TibiaWiki: https://tibia.fandom.com/wiki/The_Dream_Courts_Quest (and `/Spoiler`); version 12.00, level 250 required / 250 recommended; region Edron, Feyrist, Tyrsung, Tiquanda, Outlaw Camp, Darama, Court of Summer, Court of Winter and the Dream Labyrinth..
- **Now:** LIKELY OK (register guess; exact match). Our parts: The Dream Courts. Our Quest Log: yes: The Dream Courts (4 missions) (real Tibia: yes).
- **Next action:** VERIFY+FIX(QL), effort M.
- **Evidence:** H2 complete*; Quest Log 4 (3 empty states); Q2-010/011/023, MON-020 fixed
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 the_dream_courts (7 f/380 l); main the_dream_courts (35 f/2248 l); ours 36 f/2302 l Crystal #749, #951; Canary PR #4127 (teleport authorization + 151-case test)
- **Rewards at stake:** Access to the Court of Summer, to the Court of Winter and to the Dream Labyrinth, ability to imbue Boots with Powerful Vibrancy, Achievements Tied the Knot, Keeper of the 7 Keys, Dream Catcher, Champion of Summer and ... Access: Court of Summer, Court of Winter, Dream Labyrinth; Powerful Vibrancy imbuement.
- **Notes:** top-40 #17

### 3. Threatened Dreams Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Threatened_Dreams_Quest (and `/Spoiler`); version 11.40, level 30 required / 100 recommended; region Fields of Glory, Poacher Caves, Edron, Cormaya, Ulderek's Rock, Venore, Darashia, the Devourer, Feyrist, Candia, and more..
- **Now:** PARTIAL (register guess; exact match). Our parts: Threatened Dreams. Our Quest Log: yes: Threatened Dreams (3 missions) (real Tibia: yes).
- **Next action:** BUILD+VERIFY, effort L.
- **Evidence:** H2 partial: side missions not built (Tooth Fairy presents/map parts/tooth collection, Grumpy Stone) (LP N4); Q3-017 fixed
- **Gap / blocker:** Sweet Dreams (13.40) part: Candia NPCs (Sugar Plum Fairy, Candis, Jelly...) and Dream Labyrinth NPCs have no files
- **Key NPCs:** no file: Sugar Plum Fairy, Candis; file but no static spawn (may be Lua-placed): Ghostly Wolf
- **Outside sources:** 4.1.7 threatened_dreams+the_swan_feather_cloak_quest (17 f/784 l); main threatened_dreams_quest (17 f/773 l); ours 12 f/658 l Crystal #744 (incl. Fairy Treasure #595)
- **Rewards at stake:** Access to Feyrist, Butterfly Ring, 5 Ancient Coins, 5 Rainbow Quartzes, Blossom Bag, Sun Catcher, Moon Mirror, Starlight Vial and Swan Feather Cloak. Access: Feyrist.
- **Notes:** Feyrist access (30+), needed for The Dream Courts; Crystal 4.1.7 16/749 vs ours 12/658

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
