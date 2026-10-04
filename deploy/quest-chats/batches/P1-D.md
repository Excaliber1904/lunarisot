# Quest batch P1-D: Classic NPC addon quests I (Thais/Carlin/Venore NPCs)

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P1, before the launch (Sat 12 Dec). **Estimated work:** about 10 h (a research guess; 10 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** Not at the same time as P1-E (both edit the Outfit and Addon Quests catalog 012).
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P1-D.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P1-D (Classic NPC addon quests I (Thais/Carlin/Venore NPCs))**:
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

- **Scope and order:** Bot flows for Citizen, Hunter, Knight, Mage, Summoner, Warrior, Barbarian, Beggar, Nobleman, Wizard addons; OAQ log values (headgear value 11).
- **Map:** no
- **Shared files:** Outfit and Addon Quests catalog 012; NPCs Hanna, Lubo, Elane, Gregor, Morgan, Sam, Lynda, Myra, Zoltan, Trisha, Cornelia, Ajax, Bron, Hugo, Simon, Irmana, Lugri

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Barbarian Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Barbarian_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 70+ recommended; region Bron (Northport).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.BarbarianOutfits. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (40 refs; Ajax, Bron)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for the Barbarian Outfits; and the "Brutal Politeness" achievement.

### 2. Beggar Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Beggar_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 70+ recommended; region Hugo (Venore), Simon the Beggar (Fibula).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.BeggarOutfits. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (38 refs; Hugo, Simon the Beggar)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Beggar Outfits and addons, achievement Life on the Streets

### 3. Citizen Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Citizen_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 10+ recommended; region Hanna (Thais), Lubo (south of Mount Sternum).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.CitizenOutfits. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (16 refs; Hanna, Lubo)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for the Citizen Outfits and the achievement Exemplary Citizen

### 4. Hunter Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Hunter_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 50+ recommended; region Elane (Thais).
- **Now:** LIKELY OK (register guess; exact match). Our parts: hunter_outfits_quest. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 hunter_outfits_quest (2 f/45 l); main hunter_outfits_quest (2 f/45 l); ours 2 f/45 l
- **Rewards at stake:** Addons for the Hunter Outfits & the achievement Hunting with Style.

### 5. Knight Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Knight_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 60+ recommended; region Sabrehaven (NPC Morgan) and Thais (NPC Gregor)..
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.KnightOutfits. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (26 refs; Gregor, Morgan, Sam)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for the Knight Outfits & the achievement In Shining Armor.

### 6. Mage Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Mage_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 60-200 recommended; region Dark Cathedral, Edron.
- **Now:** LIKELY OK (register guess; high match). Our parts: Outfit and Addon Quests (MageAndSummonerOutfits). Our Quest Log: partial (OAQ; value 11 of the headgear mission has no text) (real Tibia: no).
- **Next action:** VERIFY+FIX(QL), effort S.
- **Evidence:** storage ns U7_8.MageAndSummonerOutfits; Zoltan/Myra fix (Canary #4060, taken)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for Mage Outfits and the achievement Alumni (if male) or Ritualist (if female)

### 7. Nobleman Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Nobleman_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 8 recommended; region Irmana (Venore).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.NoblemanOutfits. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (Irmana)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for the Nobleman and Noblewoman Outfits, Aristocrat Achievement

### 8. Summoner Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Summoner_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 60-200 recommended; region Myra (Port Hope), Sandra (Edron).
- **Now:** LIKELY OK (register guess; high match). Our parts: Outfit and Addon Quests (MageAndSummonerOutfits). Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns; Canary #4060 Zoltan fix taken (PATCHES row 22)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for the Summoner Outfits and the achievement Ritualist (if male) or Alumni (if female)

### 9. Warrior Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Warrior_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 100+ recommended; region Carlin Knight Guild, Sabrehaven Blacksmith.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.WarriorOutfits. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (Cornelia, Morgan, Trisha)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for the Warrior Outfits ; and the "Wild Warrior" achievement.

### 10. Wizard Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Wizard_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 100+ recommended; region Lugri (Thais), The Queen Of The Banshees (Ghostlands).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.WizardOutfits. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: yes (Outfit and Addon Quests)).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (Lugri, Queen of the Banshees)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Addons for the Wizard Outfits and the achievement Warlock

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
