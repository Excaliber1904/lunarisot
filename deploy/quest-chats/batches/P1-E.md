# Quest batch P1-E: Classic and later NPC outfits II

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P1, before the launch (Sat 12 Dec). **Estimated work:** about 17 h (a research guess; 17 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P1-D (same catalog 012).
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P1-E.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P1-E (Classic and later NPC outfits II)**:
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

- **Scope and order:** Druid, Oriental, Pirate, Shaman (QL value 2), Assassin, Afflicted, Elementalist (FIX: no grant found), Brotherhood, Nightmare, Crystal Warlord, Soil Guardian, Cave Explorer, Festive, Battle Mage, Falconer, Golden, Royal Costume.
- **Map:** no
- **Shared files:** catalog 012, storages U7_8.* / U9_1 / U11_x; NPCs Ceiron, Chondur, Hairycles, Duncan, Habdel, Gnomally, Gnommander, Dedoras, Walter Jaeger, Percybald
- **Carried lower-tier quests** (done here because they share files): Battle Mage Outfits Quest (P2), Falconer Outfits Quest (P2), Festive Outfits Quest (P2), Golden Outfits Quest (P2), Royal Costume Outfits Quest (P2).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Afflicted Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Afflicted_Outfits_Quest (and `/Spoiler`); version 9.10, level 0 required / 25+ recommended; region Venore.
- **Now:** LIKELY OK (register guess; low match). Our parts: Outfit and Addon Quests (assumed). Our Quest Log: n/a in real Tibia (ours has: Outfit and Addon Quests (19 missions)) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** F-balance s7 code search found an outfit grant (Afflicted not in the no-grant list); flow not traced (Ottokar)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Afflicted Outfits and addons, achievement Beak Doctor
- **Notes:** addon chase (top-40 #40 group)

### 2. Assassin Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Assassin_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 100+ recommended; region Samir (Plague Spike).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.AssassinOutfits; assassin_outfit. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (18 refs; Atrad, Erayo, Vescu); access tile folder; OAQ mission
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 assassin_outfit (1 f/18 l); main assassin_outfit (1 f/18 l); ours 1 f/18 l Crystal #726
- **Rewards at stake:** Assassin Outfits and addons, achievement Swift Death

### 3. Battle Mage Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Battle_Mage_Outfits_Quest (and `/Spoiler`); version 11.80, level - required / 300+ recommended; region Several locations..
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U11_80.BattleMageOutfits. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + NPC Dedoras; outfit grant found (F-balance)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Battle Mage Outfits and addons:; Battle Mage Outfits Outfit Battle Mage Male Addon 3 Battle Mage Outfits Outfit Battle Mage Female Addon 3 and the achievements Battle Mage and Exalted Battle Mage.

### 4. Brotherhood Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Brotherhood_Outfits_Quest (and `/Spoiler`); version 8.10, level 0 required / 40-70+ recommended; region Plains of Havoc.
- **Now:** LIKELY OK (register guess; high match). Our parts: dreamers_challenge_quest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage U7_9.BrotherhoodOutfits in Dreamer's Challenge unit (H2 complete*)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 dreamers_challenge_quest (21 f/950 l); main dreamers_challenge_quest (21 f/950 l); ours 21 f/951 l
- **Rewards at stake:** Brotherhood Outfits and addons, achievement Skull and Bones

### 5. Cave Explorer Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Cave_Explorer_Outfits_Quest (and `/Spoiler`); version 10.20, level 80 required / - recommended; region The Spike..
- **Now:** LIKELY OK (register guess; medium match). Our parts: Spike Task. Our Quest Log: n/a in real Tibia (ours has: Spike Task (1 missions)) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Gnommander NPC grants (kwscan); Spike tasks complete*
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 spike_tasks+the_spike_tasks (12 f/518 l); main spike_tasks+the_spike_tasks (12 f/518 l); ours 12 f/550 l
- **Rewards at stake:** Cave Explorer Outfits and addons:; and the Cave Completionist achievement.

### 6. Crystal Warlord Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Crystal_Warlord_Outfits_Quest (and `/Spoiler`); version 9.60, level 0 required / 120 recommended; region Gnomegate.
- **Now:** LIKELY OK (register guess; medium match). Our parts: Bigfoot's Burden (Gnomally). Our Quest Log: n/a in real Tibia (ours has: Bigfoot's Burden (22 missions)) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Gnomally NPC grants (kwscan); outfit not in the no-grant list
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 bigfoot_burden (29 f/1225 l); main bigfoot_burden (29 f/1225 l); ours 29 f/1225 l
- **Rewards at stake:** Crystal Warlord Outfits and addons, achievement Crystal Clear

### 7. Druid Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Druid_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 100+ recommended; region Ceiron (Ab'Dendriel), Ustan (Port Hope), A Majestic Warwolf (Cormaya).
- **Now:** LIKELY OK (register guess; exact match). Our parts: druid_outfits_quest. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 druid_outfits_quest (2 f/55 l); main druid_outfits_quest (2 f/55 l); ours 2 f/55 l
- **Rewards at stake:** Addons for the Druid Outfits and the achievement Of Wolves and Bears

### 8. Elementalist Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Elementalist_Outfits_Quest (and `/Spoiler`); version 9.10, level 8 required / 70+ recommended; region Edron, Farmine and Zao.
- **Now:** BROKEN (register guess; high match). Our parts: Storage.Quest.U9_1.ElementalistOutfits. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** FIX, effort S.
- **Evidence:** storage ns (13 refs) + Broken Servant Sentry NPC, but the outfit is locked with no grant found (F-balance s7)
- **Gap / blocker:** no addOutfit grant found; outfit items come from the Their Master's Voice world change (runs)
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Elementalist Outfits and addons, achievement Mystic Fabric Magic

### 9. Falconer Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Falconer_Outfits_Quest (and `/Spoiler`); version 12.30, level - required / - recommended; region Several locations..
- **Now:** LIKELY OK (register guess; medium match). Our parts: Walter Jaeger (npc). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Walter Jaeger sells it; buying fixed (p4_walter_flow 10/10)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Falconer Outfits and addons, and the achievement Falconer.; Falconer Outfits Outfit Falconer Male Addon 3 Falconer Outfits Outfit Falconer Female Addon 3

### 10. Festive Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Festive_Outfits_Quest (and `/Spoiler`); version 11.02, level 40 required / 200 recommended; region Muriel (Thais).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U11_02.FestiveOutfits. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns + Muriel/Kendra
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Festive Outfits and addons, Reason to Celebrate achievement

### 11. Golden Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Golden_Outfits_Quest (and `/Spoiler`); version 12.15, level 0 required / 8 recommended; region King Tibianus (Thais) or Queen Eloise (Carlin) or Emperor Kruzak (Kazordoon)..
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U12_15.GoldenOutfits. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (26 refs), King Tibianus/Queen Eloise/Emperor Kruzak, golden_outfit_display.lua, outfit_memorial.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Golden Outfits and addons as well as the respective The Golden Outfit Display. Additionally, your character name will be listed on Memorials. A list of all confirmed owners can be found 4739113 here.; Outfits Outfits ...
- **Notes:** gold sink

### 12. Nightmare Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Nightmare_Outfits_Quest (and `/Spoiler`); version 8.10, level 0 required / 40-70+ recommended; region Plains of Havoc.
- **Now:** LIKELY OK (register guess; high match). Our parts: dreamers_challenge_quest. Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage U7_9.NightmareOutfits in the Dreamer's Challenge unit
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 dreamers_challenge_quest (21 f/950 l); main dreamers_challenge_quest (21 f/950 l); ours 21 f/951 l
- **Rewards at stake:** Nightmare Outfits and addons, achievement Nightmare Walker

### 13. Oriental Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Oriental_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 70+ recommended; region Razan, Habdel(male)/Ishina, Miraia(female), (Darashia).
- **Now:** LIKELY OK (register guess; high match). Our parts: others (OrientalOutfits). Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns U7_8.OrientalOutfits (Habdel, Ishina, Miraia, Razan)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 others (12 f/640 l); main others (12 f/640 l); ours 12 f/602 l
- **Rewards at stake:** Addons for the Oriental Outfits and the achievement One Thousand and One

### 14. Pirate Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Pirate_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 70+ recommended; region Meriana.
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.PirateOutfits. Our Quest Log: yes (Outfit and Addon Quests) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** storage ns (Ariella, Duncan, Morgan, Raymond Striker); NPC-017 Duncan fix
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Pirate Outfits, addons, & achievement Swashbuckler.

### 15. Royal Costume Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Royal_Costume_Outfits_Quest (and `/Spoiler`); version 12.80, level 0 required / 8 recommended; region Percybald (Carlin) or Alyxo (Issavi)..
- **Now:** LIKELY OK (register guess; medium match). Our parts: Percybald (npc). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Percybald + outfit_memorial.lua
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Royal Costume Outfits and addons. Additionally, your character name will be listed on Memorials.; Costume Outfits Costume Outfits

### 16. Shaman Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Shaman_Outfits_Quest (and `/Spoiler`); version 7.8, level 0 required / 80+ recommended; region Hairycles (Banuta), Chondur (Sabrehaven).
- **Now:** LIKELY OK (register guess; high match). Our parts: Storage.Quest.U7_8.ShamanOutfits. Our Quest Log: partial (OAQ; value 2 of staff/mask missions has no text) (real Tibia: no).
- **Next action:** VERIFY+FIX(QL), effort S.
- **Evidence:** storage ns (Chondur, Hairycles)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** no Crystal folder
- **Rewards at stake:** Shaman Outfits and addons ; , achievement Way of the Shaman.

### 17. Soil Guardian Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Soil_Guardian_Outfits_Quest (and `/Spoiler`); version 9.60, level 0 required / 120 recommended; region Gnomegate.
- **Now:** LIKELY OK (register guess; medium match). Our parts: Bigfoot's Burden (Gnomally). Our Quest Log: n/a in real Tibia (ours has: Bigfoot's Burden (22 missions)) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Gnomally grants (kwscan)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 bigfoot_burden (29 f/1225 l); main bigfoot_burden (29 f/1225 l); ours 29 f/1225 l
- **Rewards at stake:** Soil Guardian Outfits and addons, achievement Funghitastic

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
