# Quest batch P2-K: Classic chest sweep

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`. **Draft:** P2/P3 batches run after the launch; re-read the live register first.

- **Tier:** P2, the first months after the launch. **Estimated work:** about 10 h (a research guess; 86 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P2-K.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P2-K (Classic chest sweep)**:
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

- **Scope and order:** One automated audit of startup/tables/chest.lua (item at itemPos, uid/aid set at startup, reward once) plus bot visits of the map chests the table does not cover; ~80 classic chest quests.
- **Map:** no
- **Shared files:** startup/tables/chest.lua, quest_system1/2
- **Carried lower-tier quests** (done here because they share files): Braindeath Quest (P3), Kingdom of Kormarak Quest (P3), Nightmare Teddy Quest (P3), Small Ruby Quest (P3), Small Sapphire Quest (P3), Tinder Box Quest (P3), Voodoo Doll Quest (P3).
- **Estimate note:** row sum 25.8 h; batch estimate assumes one automated chest.lua audit plus visits

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Adorned UH Rune Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Adorned_UH_Rune_Quest (and `/Spoiler`); version 6.4, level 0 required / 40 recommended; region Edron Hero Cave..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Adorned UH rune quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group (Edron Hero Cave)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Silver Rune Emblem (Ultimate Healing).

### 2. Alawar's Vault Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Alawar's_Vault_Quest (and `/Spoiler`); version 6.5, level 0 required / 25 recommended; region Senja/Folda.
- **Now:** LIKELY OK (register guess; exact match). Our parts: alawars_vault. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete* (1 action)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 alawars_vault (1 f/21 l); main alawars_vault (1 f/21 l); ours 1 f/21 l
- **Rewards at stake:** 3 White Pearls, Broadsword, Dark Helmet, 4 Throwing Knives, Blank Rune, 33gp, Key 4501, Key 4502, Key 4503.

### 3. Barbarian Axe Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Barbarian_Axe_Quest (and `/Spoiler`); version 6.4, level 0 required / 40 recommended; region Edron Orc Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Barbarian axe quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Barbarian Axe, Scimitar

### 4. Battle Axe Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Battle_Axe_Quest (and `/Spoiler`); version ?, level 0 required / 8 recommended; region Thais sewers.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Battle Axe Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Battle Axe

### 5. Behemoth Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Behemoth_Quest (and `/Spoiler`); version 7.2, level 80 required / 80 recommended; region Edron (Cyclopolis).
- **Now:** LIKELY OK (register guess; exact match). Our parts: behemoth; Storage.Quest.U7_2.Behemoth. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua 'Behemoth quest'
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 behemoth (1 f/28 l); main behemoth (1 f/28 l); ours 1 f/28 l
- **Rewards at stake:** Demon Shield, Golden Armor, Guardian Halberd, Platinum Amulet, Life Ring, Crystal Ring, 3 Small Diamonds, 4 Small Sapphires

### 6. Berserker Treasure Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Berserker_Treasure_Quest (and `/Spoiler`); version 6.4, level 0 required / 40+ recommended; region Edron Orc Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U6_4.BerserkerTreasure. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua entry
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 3 White Pearls and 175 gp.

### 7. Black Knight Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Black_Knight_Quest (and `/Spoiler`); version 7.1, level 50 required / 50+ recommended; region Villa Scapula, north of Venore.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Black knight quest' (+ key 5010). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua groups
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Crown Armor, Crown Shield

### 8. Blood Herb Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Blood_Herb_Quest (and `/Spoiler`); version 6.1, level 0 required / 20+ recommended; region Greenclaw Swamp, Near Venore.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Blood Herb Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Blood Herb or Witchesbroom

### 9. Braindeath Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Braindeath_Quest (and `/Spoiler`); version 8.50, level 0 required / 70+ recommended; region Fenrock, near Beregar..
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (only the monster); presumably a map chest in Fenrock
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** A Red Backpack with 2 Great Health Potion, Mana Potion, Shovel, Rope, and 13 Platinum Coins

### 10. Circle Room Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Circle_Room_Quest (and `/Spoiler`); version ?, level 32 required / 40+ recommended; region Kazordoon, Western Mines.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Circle Room Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Dwarven Axe, War Hammer

### 11. Crusader Helmet Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Crusader_Helmet_Quest (and `/Spoiler`); version ?, level 35 required / 40+ recommended; region Dwarf Mines west of Kazordoon or north of Thais, 126.170 124.196 14 4..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Crusader Helmet Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Crusader Helmet

### 12. Crystal Wand Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Crystal_Wand_Quest (and `/Spoiler`); version ?, level 60 required / 70+ recommended; region Demona Warlock area..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Crystal Wand Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Crystal Wand, Silver Rune Emblem (SD), Twinkiller Rune (Book)

### 13. Darashia Dragon Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Darashia_Dragon_Quest (and `/Spoiler`); version 8.50, level 40 required / 60+ recommended; region Darashia Dragon Lair.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U8_5.DarashiaDragon. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Life Ring

### 14. Dark Armor Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Dark_Armor_Quest (and `/Spoiler`); version 6.4, level 0 required / 40+ recommended; region Edron Orc Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Dark armor quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Dark Armor

### 15. Dead Archer Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Dead_Archer_Quest (and `/Spoiler`); version ?, level 0 required / 15+ recommended; region Thais Troll Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Dead Archer Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Bow, 5 Poison Arrow, Mana Potion, Health Potion

### 16. Deeper Fibula Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Deeper_Fibula_Quest (and `/Spoiler`); version 5.0, level 50 required / 60+ recommended; region Fibula.
- **Now:** LIKELY OK (register guess; exact match). Our parts: deeper_fibula; Storage.Quest.U5_0.DeeperFibulaKey. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua 'Deeper fibula quest' + key 3496
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 deeper_fibula (1 f/9 l); main deeper_fibula (1 f/9 l); ours 1 f/9 l
- **Rewards at stake:** Knight Axe, Warrior Helmet, Elven Amulet, Tower Shield, Dwarven Ring

### 17. Demona Ring Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Demona_Ring_Quest (and `/Spoiler`); version ?, level 60 required / 70+ recommended; region Demona..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Demona Ring Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Energy Ring, Stealth Ring.

### 18. Devil Helmet Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Devil_Helmet_Quest (and `/Spoiler`); version 5.01, level 30 required / 40+ recommended; region Thais Ancient Temple.
- **Now:** LIKELY OK (register guess; exact match). Our parts: devil_helmet; mintwallin_quest (Devil Helmet lever aid 30008). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 devil_helmet+mintwallin_quest (2 f/64 l); main devil_helmet+mintwallin_quest (2 f/64 l); ours 2 f/64 l
- **Rewards at stake:** Devil Helmet, Halberd, 4 Small Sapphire

### 19. Double Hero Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Double_Hero_Quest (and `/Spoiler`); version 6.4, level 0 required / 70 recommended; region Edron Hero Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Double hero quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Club Ring, Red Gem

### 20. Draconia Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Draconia_Quest (and `/Spoiler`); version 6.2, level 25 required / 25+ recommended; region Draconia, through Hellgate, near Ab'Dendriel.
- **Now:** LIKELY OK (register guess; exact match). Our parts: draconia; Storage.Quest.U6_2.Draconia. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua 'Draconia quest' + key 3008
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 draconia (3 f/96 l); main draconia (3 f/96 l); ours 3 f/96 l
- **Rewards at stake:** Ice Rapier, Serpent Sword, Stone Skin Amulet and Energy Ring.

### 21. Dragon Tower Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Dragon_Tower_Quest (and `/Spoiler`); version 7.1, level 0 required / 25+ recommended; region Shadowthorn, Near Venore.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_1.DragonTower. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 2 Small Sapphires, 30 Burst Arrows, 60 Poison Arrows, Bow, 1 Health Potion, 1 Mana Potion

### 22. Edron Goblin Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Edron_Goblin_Quest (and `/Spoiler`); version 6.4, level 0 required / 15+ recommended; region Edron Goblin Cave, west of town.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Edron goblin quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Steel Shield, Silver Amulet

### 23. Elephant Tusk Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Elephant_Tusk_Quest (and `/Spoiler`); version 7.5, level 0 required / 28 recommended; region East of Port Hope in Tiquanda.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_5.ElephantTusk; startup/tables/chest.lua 'Elephant Tusk Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 2 Elephant Tusks

### 24. Elvenbane Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Elvenbane_Quest (and `/Spoiler`); version ?, level 0 required / 35+ recommended; region Elvenbane Castle, near Ab'Dendriel.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name; NPC Eroth present (To Blind the Enemy)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Morning Star, Dwarven Shield, Strong Mana Potion, Blank Rune, Spellbook, 2 Small Diamonds and 100 gp.

### 25. Emperor's Cookies Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Emperor's_Cookies_Quest (and `/Spoiler`); version 6.1, level 0 required / 20+ recommended; region Kazordoon.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U6_1.EmperorsCookies. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns; chest.lua 3 groups; keys 3800-3802
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Key 3800, a bag with 20+7 cookies & Key 3801 and Key 3802

### 26. Explorer Brooch Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Explorer_Brooch_Quest (and `/Spoiler`); version 6.1, level 0 required / 8 recommended; region North side of The Jolly Axeman Tavern in Kazordoon.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'The Explorer Society - Explorer brooch (kazordoon)'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Explorer Brooch

### 27. Fanfare Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Fanfare_Quest (and `/Spoiler`); version ?, level 0 required / 8 recommended; region Carlin Graveyard.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Fanfare Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Fanfare

### 28. Fire Axe Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Fire_Axe_Quest (and `/Spoiler`); version 6.4, level 60 required / 70+ recommended; region Edron Dragon Lair.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Fire axe quest' (2 groups). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua groups
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Fire Axe, Ring of Healing, Dragon Necklace, 7 Small Diamonds

### 29. Geomancer Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Geomancer_Quest (and `/Spoiler`); version ?, level 0 required / 45+ recommended; region Mount Sternum Undead Cave, vicinity of Thais.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Geomancer Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Small Sapphire, Small Diamond, Dwarven Ring

### 30. Ghoul Room Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Ghoul_Room_Quest (and `/Spoiler`); version 5.01, level 0 required / 20 recommended; region Thais Ancient Temple.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Ghoul Room Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Garlic Necklace, Club Ring

### 31. Giant Smithhammer Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Giant_Smithhammer_Quest (and `/Spoiler`); version 7.24, level 0 required / 40 recommended; region Plains of Havoc.
- **Now:** LIKELY OK (register guess; exact match). Our parts: giant_smithhammer. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua group; NPC-012 shop id
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 giant_smithhammer (1 f/18 l); main giant_smithhammer (1 f/18 l); ours 1 f/18 l
- **Rewards at stake:** Talon, Giant Smithhammer, 100 gp

### 32. Griffin Shield Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Griffin_Shield_Quest (and `/Spoiler`); version ?, level 30 required / 50 recommended; region Gates of Demona, deep inside the Maze of Lost Souls, Near Carlin and Ab'Dendriel.
- **Now:** LIKELY OK (register guess; medium match). Our parts: startup/tables/chest.lua (griffin shield item). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** chest.lua mentions the item; Maze of Lost Souls
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Griffin Shield, Dwarven Axe, Obsidian Lance

### 33. Heaven Blossom Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Heaven_Blossom_Quest (and `/Spoiler`); version ?, level 0 required / 15 recommended; region Shadowthorn, near Venore.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Heaven Blossom Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Heaven Blossom

### 34. Hydra Egg Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Hydra_Egg_Quest (and `/Spoiler`); version 7.6, level 0 required / 70+ recommended; region Port Hope.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_6.HydraEggQuest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (1 script)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Hydra Egg

### 35. Iron Hammer Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Iron_Hammer_Quest (and `/Spoiler`); version 6.61, level 0 required / 30+ recommended; region Minotaur caves near Kazordoon.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Iron Hammer Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Iron Hammer

### 36. Iron Helmet Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Iron_Helmet_Quest (and `/Spoiler`); version ?, level 0 required / 25 recommended; region Plains of Havoc.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Iron Helmet Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Iron Helmet, Sudden Death Rune, Leather Armor, Porgol's Strange Behaviour (Book), Worn Leather Boots, Longsword

### 37. Iron Ore Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Iron_Ore_Quest (and `/Spoiler`); version ?, level 0 required / 8 recommended; region Dwarf Mines.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Iron Ore Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Iron Ore

### 38. Isle of the Mists Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Isle_of_the_Mists_Quest (and `/Spoiler`); version ?, level 0 required / 40 recommended; region Isle of the Mists, Near Kazordoon and Venore.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Isle of the Mists Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 2 Small Emeralds, Book

### 39. Kingdom of Kormarak Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Kingdom_of_Kormarak_Quest (and `/Spoiler`); version ?, level 0 required / 15 recommended; region Thais Ancient Temple.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (Thais Ancient Temple)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Brass Armor, Brass Helmet, Hatchet and 13 Throwing Stars.

### 40. Life Ring Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Life_Ring_Quest (and `/Spoiler`); version ?, level 0 required / 35+ recommended; region Thais.
- **Now:** LIKELY OK (register guess; high match). Our parts: thais_quest; startup/tables/chest.lua 'Life Ring Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** thais_quest folder = life ring lever bridge; named chest group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 thais_quest (1 f/37 l); main thais_quest (1 f/37 l); ours 1 f/37 l
- **Rewards at stake:** Life Ring, Dragon Necklace

### 41. Lone Medusa Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Lone_Medusa_Quest (and `/Spoiler`); version 8.50, level 0 required / 70+ recommended; region Vandura Mountain.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U8_5.LoneMedusa. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 4 Black Pearls

### 42. Longsword Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Longsword_Quest (and `/Spoiler`); version ?, level 0 required / 30 recommended; region Dusalk's Troll Clan Cave, near Dwarf Bridge.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Longsword Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Longsword, Mirror, 3 Blank Runes, Wooden Doll, Wedding Ring, 76 gp

### 43. Mad Mage Room Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Mad_Mage_Room_Quest (and `/Spoiler`); version 7.24, level 40 required / 50+ recommended; region Thais Ancient Temple.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_24.MadMageRoom. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + A Prisoner + chest.lua 'Mad Mage room quest'
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Hat of the Mad, Stone Skin Amulet and Star Amulet in Quest boxes. Silver Dagger and some Mana Potions spawn in another chest in this room.

### 44. Marlin Trophy Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Marlin_Trophy_Quest (and `/Spoiler`); version 7.8, level 0 required / 8+ recommended; region Goroma.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.MarlinTrophy. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + Pemaret
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Marlin Trophy

### 45. Medusa Shield Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Medusa_Shield_Quest (and `/Spoiler`); version 7.3, level 60 required / 70 recommended; region Drefia west of Darashia.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_3.TheMedusaQuest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua 'The Medusa Quest'
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Medusa Shield, Skull Staff, Blue Robe

### 46. Minotaur Leather Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Minotaur_Leather_Quest (and `/Spoiler`); version ?, level 0 required / 10+ recommended; region South of Thais..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Minotaur Leather Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Minotaur Leather

### 47. Mintwallin Cyclops Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Mintwallin_Cyclops_Quest (and `/Spoiler`); version ?, level 0 required / 25+ recommended; region Thais Ancient Temple.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Mintwallin Cyclops Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Small Diamond, two Strong Health Potions, Hatchet, Chain Helmet and a Chain Armor.

### 48. Naginata Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Naginata_Quest (and `/Spoiler`); version ?, level 40 required / 50+ recommended; region Thais Dragon Lair.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Naginata Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Naginata

### 49. Nightmare Teddy Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Nightmare_Teddy_Quest (and `/Spoiler`); version 10.80, level 0 required / 250+ recommended; region Nightmare Isles..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Nightmare Teddy Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** Nightmare Isles world change (runs)
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Nightmare Teddy.

### 50. Noble Armor Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Noble_Armor_Quest (and `/Spoiler`); version ?, level 35 required / 35+ recommended; region Deep in a hidden cave below Mt. Sternum..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Noble Armor Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Noble Armor and Crown Helmet

### 51. Obsidian Knife Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Obsidian_Knife_Quest (and `/Spoiler`); version 7.8, level 0 required / 8 recommended; region Ab'Dendriel and Kazordoon.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.ObsidianKnife. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + Uzgod
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Obsidian Knife

### 52. Orc Fortress Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Orc_Fortress_Quest (and `/Spoiler`); version 6.1, level 40 required / 50+ recommended; region Orc Fortress, near Ab'Dendriel.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U6_1.OrcFortress. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua 'Orc fortress quest'
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Knight Armor, Knight Axe, Fire Sword

### 53. Orc Shaman Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Orc_Shaman_Quest (and `/Spoiler`); version ?, level 0 required / 20 recommended; region Venore Orc Cave, east of Venore.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Orc Shaman Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Magic Light Wand, Axe Ring and Blank Rune

### 54. Ornamented Shield Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Ornamented_Shield_Quest (and `/Spoiler`); version 5.1, level 0 required / 70 recommended; region Plains of Havoc Dragon Lair.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.PreU6_0.OrnamentedShield. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage + chest.lua 'Ornamented shield quest'
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Brown Bag containing Key 3702, Might Ring, Dragon Necklace, Spike Sword, Devious Dragons (Book), Ornamented Shield, Steel Helmet, Inkwell.; Red Bag containing Time Ring, 5 Platinum Coins, Garlic Necklace, Spellbook, L...

### 55. Panpipe Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Panpipe_Quest (and `/Spoiler`); version 6.1, level 0 required / 35+ recommended; region Jakundaf Desert.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U6_1.Panpipe. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** chest.lua key 3791 group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Panpipes, 2 Small Amethysts, Power Ring

### 56. Parchment Room Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Parchment_Room_Quest (and `/Spoiler`); version 7.2, level 0 required / 120 recommended; region Edron Hero Cave.
- **Now:** LIKELY OK (register guess; exact match). Our parts: parchment_room; Storage.Quest.U7_2.ParchmentRoom. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 parchment_room (1 f/34 l); main parchment_room (1 f/34 l); ours 1 f/34 l
- **Rewards at stake:** Brown Bag containing Key 6010, Bone, Stealth Ring, 2 Talons, Skull.

### 57. Plate Armor Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Plate_Armor_Quest (and `/Spoiler`); version 6.61, level 0 required / 40 recommended; region Ghostship.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Plate Armor quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Plate Armor

### 58. Poison Daggers Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Poison_Daggers_Quest (and `/Spoiler`); version 6.4, level 0 required / 40 recommended; region Edron Orc Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Poison daggers quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 2 Poison Daggers, 30 Poison Arrows

### 59. Power Bolts Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Power_Bolts_Quest (and `/Spoiler`); version ?, level 0 required / 40+ recommended; region Plains of Havoc.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Power Bolts Quest (book)' + 'Power Bolt Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua groups
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 5 Power Bolts, 12 Burst Arrows, Two Handed Sword, The Dreammaster (Book), 6 Throwing Stars, Talon.

### 60. Power Ring Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Power_Ring_Quest (and `/Spoiler`); version ?, level 0 required / 15 recommended; region Femor Hills.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Power Ring Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** a Power Ring and a Bronze Amulet

### 61. Purple Tome Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Purple_Tome_Quest (and `/Spoiler`); version ?, level 60 required / 70+ recommended; region Demona.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Purple Tome Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Tibia Map (Book), Fields of Glory Map (Book) and Purple Tome.

### 62. Realm of Dreams Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Realm_of_Dreams_Quest (and `/Spoiler`); version 9.44, level 40 required / 60 recommended; region Northern Ankrahmun Dragon Lair..
- **Now:** LIKELY OK (register guess; high match). Our parts: chayenne_realm. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; Q1-029 fixed (test q1029)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 chayenne_realm (3 f/81 l); main chayenne_realm (3 f/81 l); ours 3 f/82 l
- **Rewards at stake:** Beach Backpack containing: Music Box, Blue Rose, Dracoyle Statue, Black Pearl, Red Dragon Scale, Stuffed Dragon, Piggy Bank and Surprise Bag (Blue).
- **Notes:** aka Chayenne's Key Quest

### 63. Ring Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Ring_Quest (and `/Spoiler`); version 7.1, level 0 required / 60 recommended; region Edron Hero Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Ring Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Time Ring, Sword Ring.

### 64. Scale Armor Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Scale_Armor_Quest (and `/Spoiler`); version ?, level 0 required / 10 recommended; region Near Thais.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Scale Armor Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Scale Armor

### 65. Serpentine Tower Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Serpentine_Tower_Quest (and `/Spoiler`); version 7.3, level 0 required / 8 recommended; region Serpentine Tower in Ankrahmun.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_3.SerpentineTower; white_pearl; others (serpentine tower lever/torch). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** chest.lua group + lever/torch scripts + white pearl teleport
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 white_pearl+others (13 f/686 l); main white_pearl+others (13 f/686 l); ours 13 f/648 l
- **Rewards at stake:** White Pearl

### 66. Shaman Treasure Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Shaman_Treasure_Quest (and `/Spoiler`); version 6.4, level 0 required / 30 recommended; region Edron Orc Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Shaman treasure quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 3 Blank Runes

### 67. Silver Amulet Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Silver_Amulet_Quest (and `/Spoiler`); version 5.2, level 0 required / 10 recommended; region Thais Troll Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Silver Amulet Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Silver Amulet

### 68. Silver Brooch Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Silver_Brooch_Quest (and `/Spoiler`); version ?, level 0 required / 40+ recommended; region Greenclaw Swamp.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Silver Brooch Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Silver Brooch, 2 Small Rubies, 3 Small Diamonds

### 69. Six Rubies Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Six_Rubies_Quest (and `/Spoiler`); version ?, level 0 required / 50 recommended; region Thais Ancient Temple.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Six Rubies Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Six Small Rubies

### 70. Skull of Ratha Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Skull_of_Ratha_Quest (and `/Spoiler`); version 7.24, level 0 required / 25+ recommended; region Venore Amazon Camp..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Skull of ratha quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** White Pearl, 2 Black Pearls, Skull of Ratha, Wolf Tooth Chain, Dwarven Ring, 100 gp, Crystal Necklace.

### 71. Small Ruby Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Small_Ruby_Quest (and `/Spoiler`); version ?, level 0 required / 40 recommended; region Mintwallin.
- **Now:** LIKELY OK (register guess; low match). Our parts: map chest (assumed). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** not found by name (Mintwallin)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 1 Small Ruby

### 72. Small Sapphire Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Small_Sapphire_Quest (and `/Spoiler`); version 10.10, level 0 required / 50 recommended; region Drefia..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY then BUILD, effort S.
- **Evidence:** storage U10_10.SmallSapphire defined empty; no chest group by name (Drefia)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Small Sapphire, 50 Gold Coins, Women Seduced (Book), Travel Expenses (Book). Access: Small Sapphire, 50 Gold Coins, Women Seduced (Book), Travel Expenses (Book).
- **Notes:** may be a map chest despite the empty table

### 73. Spike Sword Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Spike_Sword_Quest (and `/Spoiler`); version ?, level 0 required / 40+ recommended; region A few steps north east of Triangle Tower.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Spike Sword Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Spike Sword

### 74. Stealth Ring Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Stealth_Ring_Quest (and `/Spoiler`); version 6.61, level 0 required / 40 recommended; region Minotaur Pyramid north-east of Darashia..
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Stealth Ring Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Stealth Ring and Protection Amulet.

### 75. Steel Helmet Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Steel_Helmet_Quest (and `/Spoiler`); version 6.61, level 0 required / 35 recommended; region Minotaur Tower west of Kazordoon.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Steel Helmet Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Steel Helmet, 47 gp, 56 gp, The Fox Is Out (Book)

### 76. Strong Potions Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Strong_Potions_Quest (and `/Spoiler`); version 8.10, level 0 required / 60 recommended; region Edron Hero Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U8_1.StrongPotions. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + chest.lua 'Strong potions quest'
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 5 Strong Mana Potions.

### 77. Thais Lighthouse Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Thais_Lighthouse_Quest (and `/Spoiler`); version 3.0, level 0 required / 25 recommended; region Thais.
- **Now:** LIKELY OK (register guess; exact match). Our parts: thais_lighthouse. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua 'Thais lighthouse quest'
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 thais_lighthouse (2 f/78 l); main thais_lighthouse (2 f/78 l); ours 2 f/78 l
- **Rewards at stake:** Dark Shield and Battle Hammer

### 78. Throwing Star Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Throwing_Star_Quest (and `/Spoiler`); version ?, level 0 required / 30+ recommended; region Thais Ancient Temple.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Throwing Star Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** 10 Throwing Stars

### 79. Time Ring Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Time_Ring_Quest (and `/Spoiler`); version 7.1, level 0 required / 40 recommended; region Venore, Shadowthorn.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Time Ring Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Time Ring, Elven Amulet, Crystal Ball

### 80. Tinder Box Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Tinder_Box_Quest (and `/Spoiler`); version 10.37, level 0 required / 25 recommended; region Chyllfroest..
- **Now:** LIKELY OK (register guess; exact match). Our parts: tinder_box_quest_chyllfroest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 tinder_box_quest_chyllfroest (4 f/128 l); main tinder_box_quest_chyllfroest (4 f/128 l); ours 4 f/128 l
- **Rewards at stake:** Tinder Box.

### 81. Triangle Tower Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Triangle_Tower_Quest (and `/Spoiler`); version ?, level 0 required / 40 recommended; region Triangle Tower.
- **Now:** LIKELY OK (register guess; exact match). Our parts: triangle_tower_quest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 triangle_tower_quest (1 f/19 l); main triangle_tower_quest (1 f/19 l); ours 1 f/19 l
- **Rewards at stake:** Garlic Necklace, Dwarven Ring and 2 Small Sapphires

### 82. Troll Cave Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Troll_Cave_Quest (and `/Spoiler`); version 6.4, level 0 required / 12 recommended; region Edron Troll Cave, west of town.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Troll cave quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Brass Legs, Garlic Necklace

### 83. Vampire Shield Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Vampire_Shield_Quest (and `/Spoiler`); version 6.4, level 70 required / 80 recommended; region Edron Hero Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Vampire shield quest' (2 groups). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua groups
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Vampire Shield, Dragon Lance, Strange Symbol, Black Pearl, Mysterious Fetish

### 84. Voodoo Doll Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Voodoo_Doll_Quest (and `/Spoiler`); version 7.24, level 0 required / 35+ recommended; region Green Claw Swamp..
- **Now:** MISSING (register guess; n/a match). Our parts: -. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY then BUILD, effort S.
- **Evidence:** storage U7_24.VoodooDoll defined empty; no chest group by name
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Voodoo Doll (King), Magic Light Wand.
- **Notes:** may be a map chest despite the empty table

### 85. Waterfall Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Waterfall_Quest (and `/Spoiler`); version 8.10, level 0 required / 35+ recommended; region Near Forbidden Lands in Tiquanda.
- **Now:** LIKELY OK (register guess; exact match). Our parts: waterfall; Storage.Quest.U8_1.WaterfallQuest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; chest.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 waterfall (1 f/36 l); main waterfall (1 f/36 l); ours 1 f/36 l
- **Rewards at stake:** Pirate Backpack, Pirate Hat, Dwarven Ring

### 86. Wedding Ring Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Wedding_Ring_Quest (and `/Spoiler`); version 6.4, level 0 required / 70+ recommended; region Edron Hero Cave.
- **Now:** LIKELY OK (register guess; high match). Our parts: startup/tables/chest.lua 'Wedding Ring Quest'. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** named chest.lua group
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Wedding Ring, Dragon Necklace.

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
