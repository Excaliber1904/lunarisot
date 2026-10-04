# Quest batch P0-E: Known-bug sweep

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 10 h (a research guess; 2 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** Run **first** among the Track A batches, after the Q0 foundation chat. It fixes the missing creature types and the Quest Log "nil" states that the later batches would trip on.
- **Side by side:** Run it **alone** among the quest chats: it touches every Quest Log catalog and several monster and spell files. A desk chat (C1 design, C2 map, W1 website) can run beside it.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-E.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-E (Known-bug sweep)**:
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

- **Scope and order:** Missing monster types (Spark of Destruction2 - HoD, Slime Summon - Ancient Tombs, Lizard Dragon Priest2 - WotE, Death Reaper - Dark Trails); Quest Log lint over all 54 catalogs (the 22 nil values: Bigfoot, Explorer Society, Shattered Isles, Postman, Factions, Dream Courts, White Raven, Spirithunters, OAQ, Lion's Rock, To Appease the Mighty, Grave Danger...); In Service of Yalahar 4th chest uid 30091 + demon teleports 4244/4245; Elemental Spheres aid 9029; Koshei bag aid 40532; Cults placeholders (Q1-024). Static checks first, then targeted bot checks.
- **Map:** ISoY 4th chest position needs real coordinates (TibiaMaps) - Lua map fix
- **Shared files:** monster/*, scripts/spells/monster/*, lib/core/quests/catalog/*
- **Carried lower-tier quests** (done here because they share files): The Ancient Tombs Quest (P1).
- **Estimate note:** row sum 8 h; batch estimate includes the Quest Log lint and the 4 monster types done for other rows
- Also in this batch (tracker findings of the research chat): (5) one shared helper for the quest chest messages in CipSoft's form with the right article (`scripts/actions/system/quest_reward_common.lua` lines 170/174/178 give "You have found a X.. Weighing", `quest_system1.lua:151` and `quest_system2.lua:448` word "too heavy" differently); (6) the items.xml slot bugs: stoic iks casque (44636) wearable on the feet, enchanted werewolf helmet (22132) in the necklace slot (check the client's slot and fix the server's).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. In Service of Yalahar Quest

- TibiaWiki: https://tibia.fandom.com/wiki/In_Service_of_Yalahar_Quest (and `/Spoiler`); version 8.40, level 80 required / 120+ recommended; region Edron, Liberty Bay, Yalahar..
- **Now:** PARTIAL (register guess; exact match). Our parts: In Service of Yalahar. Our Quest Log: yes: In Service of Yalahar (10 missions) (real Tibia: yes).
- **Next action:** FIX+VERIFY, effort M.
- **Evidence:** AR Q2-027 not fixed: 4th reward chest uid 30091 (Yalahari footwraps) not on the map; demon teleport uids 4244/4245 on no map item (not in the audit); Q2-008 fixed; Hall of Fame classic
- **Gap / blocker:** map position of the 4th chest (Lua map fix)
- **Outside sources:** 4.1.7 in_service_of_yalahar (18 f/637 l); main in_service_of_yalahar (18 f/637 l); ours 18 f/643 l Crystal #616 (Mission 08), #793
- **Rewards at stake:** Passage into the innermost area and through the gates to the city quarters; 5 Platinum Coins, choice between Yalahari Mask, Yalahari Armor, Yalahari Leg Piece and Yalahari Footwraps and base Yalaharian Outfits . Access: Passage into the innermost area and through the gates to the Yalahar city quarters.
- **Notes:** top-40 #5; Hall of Fame classic quest

### 2. The Ancient Tombs Quest

- TibiaWiki: https://tibia.fandom.com/wiki/The_Ancient_Tombs_Quest (and `/Spoiler`); version 7.4, level 75 required / 120+ recommended; region Ankrahmun Tombs.
- **Now:** LIKELY OK (register guess; exact match). Our parts: The Ancient Tombs. Our Quest Log: yes: The Ancient Tombs (7 missions) (real Tibia: yes).
- **Next action:** FIX+VERIFY, effort M.
- **Evidence:** H2 complete*; Quest Log 7; Q2-012/013 fixed
- **Gap / blocker:** Thalas summon creates "Slime Summon", a monster type that does not exist (scripts/spells/monster/thalas_summon.lua)
- **Outside sources:** 4.1.7 the_ancient_tombs (24 f/833 l); main the_ancient_tombs (24 f/833 l); ours 23 f/834 l Crystal #707
- **Rewards at stake:** Helmet of the Ancients

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
