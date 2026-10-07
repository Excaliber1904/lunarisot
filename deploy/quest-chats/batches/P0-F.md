# Quest batch P0-F: Kilmaresh repair + Grave Danger

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 16 h (a research guess; 4 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E. Kilmaresh before Grave Danger (same batch; Grave Danger uses Kilmaresh's floors and storages).
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-F.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-F (Kilmaresh repair + Grave Danger)**:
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

- **Scope and order:** Saideh's part (The Revenge of the Ogres), the 16 dead aids/uids (find real positions), Crowned Tree gift, Empress audience, Aspiring Oracle/Wanted/A Shark in Need check, Quest Log, Citizen of Issavi outfit; then Grave Danger verify (King Zelos team check, dead aids 36568/36569/14561, QL states). Crystal 4.1.7 kilmaresh as a lead.
- **Map:** dead hooks need map positions (Lua map fixes; RME only if tiles are missing)
- **Shared files:** kilmaresh_quest/*, grave_danger_quest/*, Storage.Quest.U12_20.*, Issavi NPCs
- **Carried lower-tier quests** (done here because they share files): Hand of the Inquisition Outfits Quest (P1).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Citizen of Issavi Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Citizen_of_Issavi_Outfits_Quest (and `/Spoiler`); version 12.70, level 250 required / 350 recommended; region Kilmaresh.
- **Now:** BROKEN (register guess; medium match). Our parts: kilmaresh_quest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** FIX (with Kilmaresh), effort S.
- **Evidence:** outfit locked with no grant (F-balance s7); comes from the Kilmaresh Quest, which is broken in part
- **Gap / blocker:** Kilmaresh repair
- **Outside sources:** 4.1.7 kilmaresh (28 f/1190 l); main kilmaresh (28 f/1190 l); ours 29 f/1305 l
- **Rewards at stake:** Citizen of Issavi Outfits and addons, achievement Citizen of Issavi ; Citizen of Issavi Outfits Outfit Citizen of Issavi Male Addon 3 Citizen of Issavi Outfits Outfit Citizen of Issavi Female Addon 3

### 2. Grave Danger Quest

- **Also fix (the onHealthChange chat, 2026-10-07; tracker row "Findings (onHealthChange chat)" (1), (6)):** five handlers read damage as positive (Canary hands `onHealthChange` the damage negative), so these mechanics never run: Count Vlarkorth's Dark summons (`grave_danger_quest/creaturescripts_count_vlarkorth.lua:80`), Earl Osam's spheres (`creaturescripts_earl_osam.lua:136`), Rewar the Bloody's Fetters (`creaturescripts_king_zelos.lua:248`), Lord Azaram's teleport, soul and Tainted Splinters (`creaturescripts_lord_azaram.lua:55`), and the Ugly Monster never spawns from damage (`cobra_bastion/creaturescripts_ugly_monster.lua:28`). Scarlett's handler calls `attacker:getId()` without a nil check (`cobra_bastion/creaturescripts_scarlett.lua:130`). Fix it sign-safe (`math.abs` on the damage, healing branches as they are), prove it with a real hit through the engine (`deploy/tests/hc1_damage_sign.lua` shows how), then run `tools\quest-audit\quest-audit.php --write-baseline` (its check `pitfall-damage-sign` lists the line until it is fixed).
- TibiaWiki: https://tibia.fandom.com/wiki/Grave_Danger_Quest (and `/Spoiler`); version 12.20, level 250 required / 300 recommended; region Thais, Kilmaresh, Cobra Bastion and more..
- **Now:** PARTIAL (register guess; exact match). Our parts: Grave Danger. Our Quest Log: yes: Grave Danger (14 missions) (real Tibia: yes).
- **Next action:** VERIFY+FIX, effort M.
- **Evidence:** H2 partial: aids 36568/36569/14561 on no map item (AR "checked, not changed"); King Zelos finale needs a real team check (P open item 2); Quest Log: Lich Knights state 2 missing, Order of the Cobra empty state; Q2-014/024 fixed
- **Gap / blocker:** Kilmaresh floors (uses Kilmaresh puzzle floors)
- **Outside sources:** 4.1.7 grave_danger (19 f/856 l); main grave_danger (19 f/856 l); ours 25 f/1735 l Canary #3506 (bosses)
- **Rewards at stake:** Basic Hand of the Inquisition Outfits, Inquisition's Hand Achievement Access: Grave Danger crypts and bosses.
- **Notes:** top-40 #15; ours 25/1,735 vs Crystal 19/856 (ours larger)

### 3. Hand of the Inquisition Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Hand_of_the_Inquisition_Outfits_Quest (and `/Spoiler`); version 12.20, level 250 required / 300+ recommended; region All the locations of the Grave Danger Quest..
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U12_20.HandOfTheInquisitionOutfits. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + Jack Springer
- **Gap / blocker:** Grave Danger
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Hand of the Inquisition Outfits and addons, achievement Inquisition's Arm ; Hand of the Inquisition Outfits Outfit Hand of the Inquisition Male Addon 3 Hand of the Inquisition Outfits Outfit Hand of the Inquisition Fe...

### 4. Kilmaresh Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Kilmaresh_Quest (and `/Spoiler`); version 12.20, level 0 required / 250 recommended; region All the island of Kilmaresh..
- **Now:** BROKEN (register guess; exact match). Our parts: kilmaresh_quest. Our Quest Log: no (real Tibia: yes).
- **Next action:** FIX+BUILD+QL, effort L.
- **Evidence:** AR Q2-006/MAP-016 part: Saideh's part (The Revenge of the Ogres) not implemented; 16 registered aids/uids on no map item (aids 57531-57542, uids 57528/57530/57543/57544); Crowned Tree gift + Empress audience not built (LP N4); Aspiring Oracle, Wanted, A Shark in Need never checked; no Quest Log
- **Gap / blocker:** map positions for the dead hooks (Lua map fixes or RME); NPCs Taya + Rascacoon citizens (no file)
- **Outside sources:** 4.1.7 kilmaresh (28 f/1190 l); main kilmaresh (28 f/1190 l); ours 29 f/1305 l
- **Rewards at stake:** The four parts of The Regalia of Suon, Sun and Sea achievement, three parts of the Sun Mosaic, Citizen of Issavi Outfits and permission to use the shortcuts between Issavi and the southern parts of Kilmaresh. Access: Shortcuts between Issavi and southern Kilmaresh.
- **Notes:** top-40 #16; Citizen of Issavi outfit; Crystal 4.1.7 kilmaresh 28/1,190 vs ours 29/1,305 (similar size; compare per mission)

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
