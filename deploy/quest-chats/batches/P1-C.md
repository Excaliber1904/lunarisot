# Quest batch P1-C: Svargrond (Ice Islands, arena, minis)

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P1, before the launch (Sat 12 Dec). **Estimated work:** about 14.7 h (a research guess; 15 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P1-C.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P1-C (Svargrond (Ice Islands, arena, minis))**:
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

- **Scope and order:** Barbarian Arena (3 modes, Hall of Fame Warlord), The Ice Islands (Hjaern shard sale, jug Canary #3770), Norseman, Hunt for the Sea Serpent (bait sale), Formorgar Mines Hoist, Svargrond-area chest minis (Berserk/Mastermind/Waterskin/Lion Trophy/Frost Dragon/Formorgar/Skeleton/Inukaya/Sinatuki/Fishing Box).
- **Map:** no
- **Shared files:** svargrond_arena, the_ice_islands_quest, formogar_mine_hoist; Hjaern, Captain Haba, Halvar
- **Carried lower-tier quests** (done here because they share files): Berserk Potion Quest (P2), Fishing Box Quest (P2), Formorgar Mines Quest (P2), Frost Dragon Quest (P2), Inukaya Quest (P2), Lion Trophy Quest (P2), Mastermind Potion Quest (P2), Sinatuki Quest (P2), Skeleton Decoration Quest (P2), Waterskin of Mead Quest (P2).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Barbarian Arena Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Barbarian_Arena_Quest (and `/Spoiler`); version 8.00, level 0 required / 30+ recommended; region Svargrond.
- **Now:** LIKELY OK (register guess; exact match). Our parts: The Ultimate Challenges. Our Quest Log: yes: The Ultimate Challenges (3 missions) (real Tibia: yes (The Ultimate Challenges)).
- **Next action:** VERIFY (bot run per mode), effort M.
- **Evidence:** H2 complete*; Quest Log 3 modes; Q2-018 fixed (test q2018); Hall of Fame classic (Warlord)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 svargrond_arena (5 f/210 l); main svargrond_arena (5 f/210 l); ours 5 f/216 l
- **Rewards at stake:** A choice out of 5 different rewards per difficulty, as well as a Bronze, Silver or Golden Goblet with inscribed text. The achievement Warlord of Svargrond.
- **Notes:** Hall of Fame classic quest (D25)

### 2. Berserk Potion Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Berserk_Potion_Quest (and `/Spoiler`); version 8.00, level 0 required / 50+ recommended; region Helheim, near Svargrond.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name; Helheim chest presumably a map chest (quest_system1 aid 2000) or part of Ice Islands chests
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Berserk Potion, 2 Platinum Coins, Shard, 3 Demonic Essence
- **Notes:** assumption: classic chest on the map

### 3. Fishing Box Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Fishing_Box_Quest (and `/Spoiler`); version 8.00, level 0 required / 40 recommended; region Krimhorn (near center).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U8_0.FishingBox. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 3 Green Perches, 3 Rainbow Trouts, 5 Platinum Coins

### 4. Formorgar Mines Hoist Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Formorgar_Mines_Hoist_Quest (and `/Spoiler`); version 8.00, level 0 required / 120 recommended; region Formorgar Mines, Near Svargrond.
- **Now:** LIKELY OK (register guess; exact match). Our parts: formogar_mine_hoist. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete* (3 uids)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 formogar_mine_hoist (1 f/31 l); main formogar_mine_hoist (1 f/31 l); ours 1 f/31 l
- **Rewards at stake:** Floor Plan of the Formorgar Mines (Book), Instructions to the Formorgar Mines Hoist (Book), and being able to use the Hoist at Formorgar Mines. Access: Floor Plan of the Formorgar Mines (Book), Instructions to the Formorgar Mines Hoist (Book), and being able to use the Hoist at Formorgar Mines.

### 5. Formorgar Mines Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Formorgar_Mines_Quest (and `/Spoiler`); version 8.00, level 0 required / 120 recommended; region Formorgar Mines, Near Svargrond.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name; Formorgar chests presumably map/chest.lua (Ice Islands groups)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Shard, 100 gp, Bullseye Potion, Crossbow, 20 Power Bolts

### 6. Frost Dragon Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Frost_Dragon_Quest (and `/Spoiler`); version 8.00, level 0 required / 50 recommended; region Okolnir, near Svargrond.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (Okolnir)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 1 Shard, 1 Bullseye Potion and 10 Platinum Coins.

### 7. Inukaya Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Inukaya_Quest (and `/Spoiler`); version 8.00, level 0 required / 35+ recommended; region Inukaya, the Chakoyas encampment near Svargrond.
- **Now:** LIKELY OK (register guess; medium match). Our parts: startup/tables/chest.lua (Inukaya mention). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** chest.lua mentions Inukaya
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Shard, 48 gold, 3 Rainbow Trout.

### 8. Lion Trophy Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Lion_Trophy_Quest (and `/Spoiler`); version 8.00, level 0 required / 45+ recommended; region Formorgar Mines.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (Formorgar Mines)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Lion Trophy, Shard, 2 Platinum Coins

### 9. Mastermind Potion Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Mastermind_Potion_Quest (and `/Spoiler`); version 8.00, level 0 required / 90 recommended; region Formorgar Mines..
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (Formorgar Mines)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 2 Mastermind Potions, 78 gp and 123 gp, 1 Green Perch, 2 Rainbow Trout

### 10. Norseman Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Norseman_Outfits_Quest (and `/Spoiler`); version 8.00, level 0 required / 100+ recommended; region Hjaern (Svargrond).
- **Now:** LIKELY OK (register guess; high match). Our parts: The Ice Islands Quest (Hjaern). Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** OAQ "Norseman Outfit Quest" mission; Hjaern
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 the_ice_islands_quest (8 f/268 l); main the_ice_islands_quest (8 f/268 l); ours 8 f/268 l
- **Rewards at stake:** Norseman Outfits and addons, achievement Out in the Snowstorm

### 11. Sinatuki Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Sinatuki_Quest (and `/Spoiler`); version 8.00, level 0 required / 8 recommended; region Nibelor, near Svargrond.
- **Now:** LIKELY OK (register guess; low match). Our parts: Sinatuki (npc). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Sinatuki NPC spawned (5 shards, Jamjam achievement); flow not traced
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 5 Shards, achievement Jamjam

### 12. Skeleton Decoration Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Skeleton_Decoration_Quest (and `/Spoiler`); version 8.00, level 0 required / 30+ recommended; region Tyrsung.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (Tyrsung)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Skeleton Decoration, 89gp, Shard

### 13. The Hunt for the Sea Serpent Quest

- TibiaWiki: https://tibia.fandom.com/wiki/The_Hunt_for_the_Sea_Serpent_Quest (and `/Spoiler`); version 8.20, level 61 required / 61 recommended; region Sea Serpent Area, Svargrond.
- **Now:** LIKELY OK (register guess; exact match). Our parts: the_hunt_for_the_sea_serpent. Our Quest Log: yes (Tibia Tales; one state empty) (real Tibia: yes (Tibia Tales)).
- **Next action:** FIX+VERIFY, effort S.
- **Evidence:** H2 complete*
- **Gap / blocker:** Captain Haba quest-gated bait sale missing (LP N1(4))
- **Outside sources:** 4.1.7 the_hunt_for_the_sea_serpent (2 f/133 l); main the_hunt_for_the_sea_serpent (2 f/133 l); ours 2 f/133 l
- **Rewards at stake:** Access to Sea Serpent Spawns. Access: Sea Serpent spawns.

### 14. The Ice Islands Quest

- TibiaWiki: https://tibia.fandom.com/wiki/The_Ice_Islands_Quest (and `/Spoiler`); version 8.00, level 0 required / 130+ recommended; region Svargrond.
- **Now:** LIKELY OK (register guess; exact match). Our parts: The Ice Islands Quest. Our Quest Log: yes: The Ice Islands Quest (16 missions) (real Tibia: yes).
- **Next action:** FIX+VERIFY, effort M.
- **Evidence:** H2 complete*; Quest Log 16; Q3-019 fixed
- **Gap / blocker:** Hjaern's quest-gated shard sale missing (LP N1(4))
- **Outside sources:** 4.1.7 the_ice_islands_quest (8 f/268 l); main the_ice_islands_quest (8 f/268 l); ours 8 f/268 l Canary #3770 (Nibelor 2 jug on the mast); Crystal #608, #635
- **Rewards at stake:** Norseman Outfit, access to the Formorgar Mines, Helheim, Tyrsung, ability to use the dogsleds from Nibelor to Inukaya, ability to become a citizen of Svargrond, including talking to the arena, boat and more NPCs. Access: Formorgar Mines, Helheim, Tyrsung; dogsleds; Svargrond citizenship.
- **Notes:** top-40 #22

### 15. Waterskin of Mead Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Waterskin_of_Mead_Quest (and `/Spoiler`); version 8.00, level 0 required / 40+ recommended; region Formorgar Mines.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (Formorgar Mines)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Berserk Potion, 82gp, Waterskin of Mead

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
