# Quest batch P3-A: World changes and mini world changes

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`. **Draft:** P2/P3 batches run after the launch; re-read the live register first.

- **Tier:** P3, later. **Estimated work:** about 20 h (a research guess; 38 quests).
- **Model and effort:** Opus 5.5, **max** effort (building, porting or map questions with unknowns).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC23 (which world changes and events run); also D-QC13 (access per character, helpers allowed).
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P3-A.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P3-A (World changes and mini world changes)**:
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

- **Scope and order:** Decide which to run; verify the four that run (Fury Gates, Nightmare Isles, Oriental Trader, Their Master's Voice) and Mage's Tower/Horse Station/Mummy's Curse; fix Deeplings (Q1-020).
- **Map:** Dark Void (Devovorga) missing
- **Shared files:** scripts/world_changes/*

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Awash World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Awash_World_Change (and `/Spoiler`); version 9.10, level None required / 25 recommended; region Kazordoon.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort L.
- **Evidence:** storage empty; no world_changes script; Junkar not spawned
- **Gap / blocker:** world-change system; Deepling Scout mines; Groam boss
- **Key NPCs:** file but no static spawn (may be Lua-placed): Junkar
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Until the next server save, for all players on the server: access to Deepling Scout mines; ability to travel from Kazordoon to Thais and Robson's Isle. Possibility to kill Groam and get the Eye of the Deep achievement. Access: Until the next server save, for all players on the server: access to Deepling Scout mines; ability to travel from Kazordoon to Thais and Robson's Isle; Possibility to kill Groam and get the Eye of the Deep achievement.
- **Notes:** world change not running on our server

### 2. Bank Robbery Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Bank_Robbery_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 25 recommended; region Ab'Dendriel (Dwarf Mines), Carlin (Ghostlands), Thais (Ancient Temple) or Venore (Shadowthorn)..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty; no script
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievements Honest Finder and Goldhunter, 10 Platinum Coins.
- **Notes:** not running

### 3. Bored Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Bored_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 8 recommended; region Green Claw Swamp.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty; AR MON-021 open: Giant Spider Wyda never spawned, "Someone's Bored" has no source
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievements Torn Treasures and Someone's Bored, Ability to obtain a Torn Teddy. Access: Ability to obtain a Torn Teddy.

### 4. Chakoya Iceberg Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Chakoya_Iceberg_Mini_World_Change (and `/Spoiler`); version 10.80, level 0 required / 15 recommended; region Northern Tiquanda.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** None

### 5. Chyllfroest Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Chyllfroest_Mini_World_Change (and `/Spoiler`); version 10.37, level 0 required / 25 recommended; region Chyllfroest.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Ability to obtain a Ursagrodon. Access: Ability to obtain a Ursagrodon.

### 6. Deeplings World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Deeplings_World_Change (and `/Spoiler`); version 9.40, level 0 required / 130 recommended; region Quirefang.
- **Now:** BROKEN (register guess; exact match). Our parts: deeplings_worldchange. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** FIX, effort L.
- **Evidence:** AR Q1-020 not fixed: crystal chain never starts / stuck at 6 and 8; boss teleport uids 28574-28576 on no map item
- **Gap / blocker:** new content + map ids
- **Outside sources:** 4.1.7 deeplings_worldchange (8 f/151 l); main deeplings_worldchange (8 f/151 l); ours 8 f/151 l
- **Rewards at stake:** Access to more areas. Access: Access to more areas.
- **Notes:** world change; access to more Quirefang areas

### 7. Demon Wars World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Demon_Wars_World_Change (and `/Spoiler`); version 9.10, level 0 required / 100 recommended; region Edron (Hero Cave).
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Chance to obtain the achievements Shaburak Nemesis and Askarak Nemesis

### 8. Devovorga's Essence Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Devovorga's_Essence_Mini_World_Change (and `/Spoiler`); version 9.60, level 0 required / - recommended; region Vengoth.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort L.
- **Evidence:** storage empty; Dread Guardian no file
- **Gap / blocker:** The Dark Void (G-mapspace 32888,31534,10 missing tile)
- **Key NPCs:** no file: Dread Guardian
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievements Slayer of Anmothra, Slayer of Chikhaton, Slayer of Irahsae, Slayer of Phrodomo and Slayer of Teneshpar. Ability to kill Devovorga's incarnations. Access: Ability to kill Devovorga's incarnations.

### 9. Down the Drain Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Down_the_Drain_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 40 recommended; region Outlaw Camp/Water Elemental Dungeon (Outlaw Camp).
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Down the Drain

### 10. Fire from the Earth Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Fire_from_the_Earth_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 80 recommended; region Goroma.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Fire from the Earth, stronger creatures inside Hellgore, opportunity to tame a Dragonling.
- **Notes:** Dragonling taming

### 11. Fury Gates Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Fury_Gates_Mini_World_Change (and `/Spoiler`); version 10.10, level 60 required / 140 recommended; region Fury Dungeon.
- **Now:** LIKELY OK (register guess; exact match). Our parts: scripts/world_changes/fury_gates.lua. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** world change script + 10 town gate maps; Furyosa raid
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** -
- **Notes:** runs on our server

### 12. Hive Born World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Hive_Born_World_Change (and `/Spoiler`); version 9.40, level 0 required / 150 recommended; region Quirefang..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort L.
- **Evidence:** storage empty
- **Gap / blocker:** gates the inner Hive and Insectoid outfit/Ladybug
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Access to the inner Hive Born, possibility to complete the Insectoid Outfits Quest and also to tame a Ladybug. Access: Access to the inner Hive Born; possibility to complete the Insectoid Outfits Quest and also to tame a Ladybug.

### 13. Hive Outpost Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Hive_Outpost_Mini_World_Change (and `/Spoiler`); version 10.80, level 0 required / 140 recommended; region Hive Outpost (Vandura).
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty; Hive Outpost monsters exist
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** The ability to do a part of the Cartography 101 Quest, and the chance to meet the rare bosses The Manhunter, The Mean Masher, and the The Hungerer. Access: The ability to do a part of the Cartography 101 Quest, and the chance to meet the rare bosses The Manhunter, The Mean Masher, and the The Hungerer.

### 14. Horse Station World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Horse_Station_World_Change (and `/Spoiler`); version 9.10, level 0 required / 8 recommended; region East of Thais, West of Venore..
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U9_1.HorseStationWorldChange. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + Appaloosa/Palomino NPCs; rented mounts global event (check_mount.lua)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Ability to rent Horses (applies to entire server, even free account players). Also during the world change, War Horses may be tamed. Access: Ability to rent Horses (applies to entire server, even free account players).
- **Notes:** horse rental appears always available (not a world change trigger) - verify intent

### 15. Insectoid Invasion World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Insectoid_Invasion_World_Change (and `/Spoiler`); version 9.10, level 0 required / 20 recommended; region Greenshore.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Ability to kill Insectoid Scouts for 15 charm points. Access: Ability to kill Insectoid Scouts for 15 charm points.

### 16. Jungle Camp Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Jungle_Camp_Mini_World_Change (and `/Spoiler`); version 10.80, level 0 required / 25 recommended; region Hunter Camp / Dworc Camp (Tiquanda).
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** -
- **Notes:** H4: the version Crystal has is 15.2x content

### 17. Kingsday Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Kingsday_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 8 recommended; region Thais.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Loyal Subject, fight against the raids in the Knights Arena.

### 18. Lumberjack Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Lumberjack_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 15 recommended; region Fields of Glory.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty; Chip no file
- **Gap / blocker:** none known (static scan only): walk it through
- **Key NPCs:** no file: Chip
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Whistle-Blower, Ability to sell Wood. Access: Ability to sell Wood.

### 19. Nightmare Isles Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Nightmare_Isles_Mini_World_Change (and `/Spoiler`); version 10.80, level 0 required / 250 recommended; region Nightmare Isles (via Kha'labal or Devourer).
- **Now:** LIKELY OK (register guess; exact match). Our parts: scripts/world_changes/nightmare_isles.lua. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** world change script + 3 maps
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Ability to obtain a Nightmare Teddy. Access: Ability to obtain a Nightmare Teddy.
- **Notes:** runs on our server

### 20. Nomads Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Nomads_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 15 recommended; region Kha'labal (north of Ankrahmun).
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Chest Robber, 10 Ham, 50 Fishes, 3 Small Emeralds, Black Pearl, Small Topaz and Silver Amulet.

### 21. Noodles is Gone Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Noodles_is_Gone_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 8 recommended; region Thais and its surroundings.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Key NPCs:** no file: Dog Lady
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Dog Sitter, 1,000 experience points and 500 gp, Fan Doll of Queen Eloise or a Basket (Puppies).

### 22. Oriental Trader Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Oriental_Trader_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 8 recommended; region Ankrahmun, Carlin or Liberty Bay.
- **Now:** LIKELY OK (register guess; exact match). Our parts: scripts/world_changes/oriental_trader.lua. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** world change script + 3 maps
- **Gap / blocker:** none known (static scan only): walk it through
- **Key NPCs:** file but no static spawn (may be Lua-placed): Yasir
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Si, Ariki!, ability to sell many Creature Products. Access: ability to sell many Creature Products.
- **Notes:** runs on our server

### 23. Overhunting World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Overhunting_World_Change (and `/Spoiler`); version 9.10, level 0 required / 20 recommended; region Forests around Ab'Dendriel and near Carlin and the Orc Fortress.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** White Deer can be mounted when they are not overhunted.

### 24. Poacher Caves Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Poacher_Caves_Mini_World_Change (and `/Spoiler`); version 10.80, level 0 required / 20 recommended; region Poacher Caves (Ferngrims Gate).
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Hunting various creatures.

### 25. River Runs Deep Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/River_Runs_Deep_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 20 recommended; region Zao Steppe.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Desert Fisher, Sandfishes.

### 26. Spider Nest Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Spider_Nest_Mini_World_Change (and `/Spoiler`); version 9.60, level 0 required / 75 recommended; region At the Thaian-Venorean Road, close to Venore..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty; Mamma Longlegs spell exists
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievements Nestling, ability to kill Mamma Longlegs. Access: ability to kill Mamma Longlegs.

### 27. Spirit Grounds Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Spirit_Grounds_Mini_World_Change (and `/Spoiler`); version 10.20, level 0 required / - recommended; region Spirit Grounds (via Darama, Ghostlands or Vengoth).
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** ?

### 28. Stampede Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Stampede_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 30 recommended; region Tiquanda.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Trail of the Ape God, chance to loot Elephant Tusks.

### 29. Steamship World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Steamship_World_Change (and `/Spoiler`); version 9.10, level 0 required / 60 recommended; region Thais.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty; Junkar not spawned
- **Gap / blocker:** none known (static scan only): walk it through
- **Key NPCs:** file but no static spawn (may be Lua-placed): Junkar
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Until the next server save: ability to travel from Thais to Kazordoon; access to Robson's Isle. Access: Until the next server save: ability to travel from Thais to Kazordoon; access to Robson's Isle.

### 30. Swamp Fever World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Swamp_Fever_World_Change (and `/Spoiler`); version 9.10, level 0 required / 8 recommended; region Venore..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Potential to obtain Slug Drug and some strange pieces of cloth

### 31. Thawing Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Thawing_Mini_World_Change (and `/Spoiler`); version 9.40, level 0 required / 8 recommended; region Svargrond.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Ice Harvester, Ice Flower Seeds.

### 32. The Fire-Feathered Serpent World Change

- TibiaWiki: https://tibia.fandom.com/wiki/The_Fire-Feathered_Serpent_World_Change (and `/Spoiler`); version 10.70, level 0 required / 100 recommended; region Seacrest Grounds.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty
- **Gap / blocker:** Twenty Miles Beneath the Sea
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Chance to complete the Twenty Miles Beneath the Sea Quest and get the achievements Mind the Step! and Snake Charmer, ability to fight Renegade Quaras. Access: ability to fight Renegade Quaras.

### 33. The Mage's Tower World Change

- TibiaWiki: https://tibia.fandom.com/wiki/The_Mage's_Tower_World_Change (and `/Spoiler`); version 9.10, level 0 required / 100 recommended; region Zao Steppe, another dimension.
- **Now:** LIKELY OK (register guess; high match). Our parts: raging_mage_tower. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete* (5 scripts, Raging Mage bosses)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 raging_mage_tower (5 f/111 l); main raging_mage_tower (5 f/111 l); ours 5 f/111 l
- **Rewards at stake:** Raging Mage, Yielothax loot. Access to Uniwheel (Mount). Access: Access to Uniwheel (Mount).
- **Notes:** runs? (verify trigger)

### 34. The Mummy's Curse World Change

- TibiaWiki: https://tibia.fandom.com/wiki/The_Mummy's_Curse_World_Change (and `/Spoiler`); version 9.10, level None required / 100 recommended; region Horestis Tomb near Ankrahmun..
- **Now:** PARTIAL (register guess; low match). Our parts: - (horestis_jars.lua). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort M.
- **Evidence:** storage empty; actions/worldchanges/horestis_jars.lua + bosses_reward.lua exist
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Access to Sandstone Scorpion for mounting. Access: Access to Sandstone Scorpion for mounting.

### 35. Their Master's Voice World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Their_Master's_Voice_World_Change (and `/Spoiler`); version 9.10, level 8+ required / 80+ recommended; region Edrons - Mad Mage Dungeon, 130.33 124.95 7 8..
- **Now:** LIKELY OK (register guess; exact match). Our parts: their_masters_voice; Storage.Quest.U9_1.TheirMastersVoiceWorldChange; scripts/world_changes/their_masters_voice.lua. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; Q3-012, Q3-015 part 4, Q3-022 fixed
- **Gap / blocker:** entrance aid 47710 dead (AR "not changed")
- **Outside sources:** 4.1.7 their_masters_voice (5 f/53 l); main their_masters_voice (5 f/53 l); ours 5 f/60 l
- **Rewards at stake:** Potential to loot items for Elementalist Outfit, and a Golden Can of Oil.
- **Notes:** runs on our server; feeds Elementalist outfit items

### 36. Thornfire World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Thornfire_World_Change (and `/Spoiler`); version 9.10, level None required / 30 recommended; region Shadowthorn.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort M.
- **Evidence:** storage empty; Thornfire wolf/firestarter monsters exist
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Crystal Wolf (Mount), achievement Firefighter, Firestarter loot: Coal, Flintstone
- **Notes:** Crystal Wolf mount

### 37. Twisted Waters World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Twisted_Waters_World_Change (and `/Spoiler`); version 9.10, level 0 required / 20 recommended; region Lake Equivocolao in Tiquanda, north of Port Hope..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Potential to catch Shimmer Swimmer, Biodegradable achievement.

### 38. Warpath Mini World Change

- TibiaWiki: https://tibia.fandom.com/wiki/Warpath_Mini_World_Change (and `/Spoiler`); version 9.60, level 0 required / 60 recommended; region Jakundaf Desert, Carlin or Femor Hills.
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** DEFER, effort S.
- **Evidence:** storage empty; Bibby Bloodbath monster exists
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Achievement Bibby's Bloodbath, ability to kill Bibby Bloodbath. Access: ability to kill Bibby Bloodbath.

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
