# S1 research notes: real Tibia relatives of Antirra Grayhound

Researched 2026-10-06/07 for the S1 chat (a research helper read web pages only: TibiaWiki through its MediaWiki API,
TibiaWiki BR, tibia.com news and manual; nothing downloaded). Facts only, each with its source. Visible sizes were
measured from our own 15.11 client files with `tools/npc-audit/outfitserver`. The summary is in
`deploy/content-research/S1-boss-research.md`.

**Sprite size:** TibiaWiki has no size field. All its creature GIFs are 64 x 64 canvases, even Rat.gif [S38]. The
15.11 client also stores every outfit on 64 x 64 frames. "2 x 2" can only be judged from the visible pixels: a rat
uses about 12 x 30, a Demon about 63 x 64, a citizen outfit about 33 x 33. One square is 32 pixels.

## 1. Feroxa (Grimvale)

| | |
|---|---|
| Update | Summer Update 2015 (10.80), 21 July 2015 [S1][S6] |
| Bosstiary | Nemesis; only the final Gloom Wolf form adds a kill [S1][S3] |
| Health / experience | killable werewolf form 150,000; other forms "?" on TibiaWiki [S2]. TibiaWiki BR estimates (all "?"): human ~25,000, immune ~40,000, mortal ~150,000, gloom wolf ~25,000 [S7] |
| Team / level | a server-wide event on the 13th of each month; the full moon runs from the 12th to the 15th; recommended level 100 [S3][S5]. Access: 3 Purple Nightshade Blossoms and 50 were-creatures killed [S3]; 30 minutes after the global message [S7] |
| Look | human 158 (about 37 x 40, one square); werewolf 731 (about 59 x 51, large); gloom wolf 716 (about 32 x 60, long) |

- Phase 1: a human archer; at about half health she turns into an immune werewolf [S1][S3].
- Phase 2: only Silvered Traps (1,000 damage each, about 20 per server) or life-drain summons hurt her; at half health
  she becomes the killable werewolf, at 0 a weak human or the Gloom Wolf [S2][S3].
- Remembered for two loot sets from two bodies; the mortal form can turn players into werewolves and summons up to 4
  werewolves [S7].
- Rare drops: Trophy of Feroxa, Werewolf Helmet, Wolf Backpack, Moonlight Crystals [S1][S7].
- Grimvale already has blue (speed) and green (heal) "Strangely Glowing Marks" on the floor [S3].

## 1b. The Curse Spreads leaders

Winter Update 2017 (11.50.6055), 5 December 2017 [S8]. All five are Archfoe with a 20-hour cooldown, fought alone,
"relatively easy"; access needs Blood Brothers to mission 3 [S9][S3].

| Boss | Health / experience | Summons and spells [S9] | Look, visible size |
|---|---|---|---|
| Bloodback (wereboar) | 5,200 / 4,000 | wereboar | 1039, about 59 x 49 |
| Darkfang (werewolf) | 4,800 / 4,000 | 2 gloom wolves | 308 (the normal werewolf look), about 50 x 38 |
| Sharpclaw (werebadger) | 3,300 / 3,000 | werebadger, mana drain, invisibility | 1031, about 42 x 27 |
| Shadowpelt (werebear) | 6,000 / 4,600 | werebear, self-heal | 1040, about 62 x 58 |
| Black Vixen (werefox) | 3,200 / 3,200 | werefox, death beam, paralysing stalagmite | 1038, about 42 x 33 |

Owin, a full-moon wereboar boss in Grimvale: Archfoe, 9,600 / 5,000, 10.80 [S10].

## 2. An Ancient Feud: the werehyaena and werelion update

Summer Update 2020 (12.40.9997), 13 July 2020: the Hyaena Lairs and the Lion Sanctum, with Soul War and the Order of
the Lion quest [S11][S14].

| Boss | Type | Health / experience | Bosstiary |
|---|---|---|---|
| Katex Blood Tongue | hyaenid / lycanthrope | 6,300 / 5,000 | Archfoe, 20 h |
| Srezz Yellow Eyes | serpent | 6,200 / 4,800 | Archfoe, 20 h |
| Utua Stone Sting | scorpion | 6,400 / 5,100 | Archfoe, 20 h |
| Yirkas Blue Scales | lizard | 6,300 / 4,900 | Archfoe, 20 h |

Values from [S12].

- Four floor slabs teleport players to each boss; each drops a token needed to meet Heliodor; "not much stronger than
  Werelions" [S3].
- Katex Blood Tongue: Death Bomb and Death Wave, a stone missile, one werehyaena summon; drops Werehyaena Talisman,
  Werehyaena Trophy, Magic Plate Armor [S12]. Its look is the werehyaena 1300 in other colours (76/57/113/113).
- No werelion boss exists; Heliodor is an NPC [S14].
- Canon to build on: werehyaena shamans use bone talismans for spells tied to undead powers [S13]; Domizian's Lion
  Ring opens the Sanctum's lower floor [S3].
- Later relatives: Ayana the Crimson Curse (werecrocodile) and Tamru the Black, Archfoe, full moon only, 13.20
  (10 July 2023) [S16]; Rakesh Moonfang, Bane, Summer Update 2026 [S17].

## 3. Drefia

| Boss | Update | Bosstiary | Health / experience |
|---|---|---|---|
| The Pale Count | 10.20, 18 Sep 2013 [S19] | Nemesis | 50,000 / 28,000 [S19] |
| Arachir the Ancient One | 8.20 | Nemesis | 1,600 / 1,800 [S20] |
| Gravelord Oshuran | 8.20 | Nemesis | 3,100 / 2,400 [S20] |
| Tyrn (Drefia Wyrm Lair) | 10.20 | Nemesis | 12,000 / 6,900 [S20] |
| Necropharus | 7.5 | not listed (uncertain) | 750 / 1,050 [S20] |

- The Pale Count: a raid boss of the Vampire Crypts; at yellow health he teleports to his sanctuary below and returns
  at full health **in front of a mirror**; his lines speak of mirrors; signature drop: the Haunted Mirror Piece
  [S19].
- Bakragore's quest also starts in Drefia [S24].

## 4. Goshnar's six bosses (Soul War)

Summer Update 2020 (12.40.9997), 13 July 2020 [S11]. Up to 5 players each [S22].

| Boss | Bosstiary | Health / experience |
|---|---|---|
| Malice, Greed, Spite, Cruelty, Hatred | Archfoe, 20 h | 550,000 / 75,000 (Greed 150,000 experience) [S21][S23] |
| Megalomania | Nemesis, 68 h | not confirmed |

- Malice: reflects damage; kill a Soul Cage within 14 s; white tiles to stand on [S22][S21].
- Greed: immune until 5 Greedbeasts die; Mirror Images become vocation apparitions [S22].
- Spite: players take turns stomping soulfire [S22]. Cruelty: escort souls to a beam [S22]. Hatred: feed corpses to
  a fire [S22]. Megalomania: colour-coded forms [S22].
- **Gap in our datapack:** our OTServBR files give the five access bosses 300,000 health; both wikis say 550,000.

## 5. Bakragore (Rotten Blood)

Summer Update 2023 (13.20.13560), 10 July 2023 [S16]. Nemesis, 68 h, 25-minute limit; 660,000 / 15,000,000; 5
players, level 250 (800+ recommended) [S24]. Every 90 s a Rotten Charge: lure a Bloodjaw onto it or everyone takes
80% of their health [S24]. Signature drop: Bag You Covet (Sanguine set) with a chance that grows until it drops
[S24].

## 6. The Moonlight Aster

An asura boss on the Asura Palace roof, Summer Update 2022 (12.90.12182), 18 July 2022; Archfoe, 20 h; 4,500 / 9,250
[S25][S26].

## 7. CipSoft's 2026 moon content

Summer Update 2026 (15.30.a30dad), 13 July 2026 [S27].

- Shards of a Broken Moon (Marapur, Oskayaat, level 400+): a fallen moon fragment that "freezes instead of burning";
  silver "for binding and shaping"; bosses Rakesh Moonfang and The Moonsnow Magnolia [S28][S30].
- Make Believe (Thalassara, level 800+): the Radiant cult of the fallen Moonstone; a palace of light; Phosphorus;
  moonsilver weapons and helmets; a new boss difficulty system [S28][S29][S32].
- Motifs and colours: gleaming moonsilver, holy light, silver and gold, translucent ice constructs; moonsilver items
  glow with light colour 213 (pale yellow-white) [S29][S31][S32].
- Names taken: Moonsilver, Stellar Moonsilver, Auric Moon Sigil, Moonstone..., Moonspawn..., Radiant..., Moonfang,
  Moonsnow Magnolia; earlier Moonlight Aster, Crystals and Rod, Silver Moon Coin, Moon Compass, Moon Pin [S25][S28][S29][S16].

## 8. The Bosstiary (Tibia 15.x)

| Category | Prowess / Expertise / Mastery kills | Points per tier |
|---|---|---|
| Bane | 25 / 100 / 300 | 5 / 15 / 30 |
| Archfoe | 5 / 20 / 60 | 10 / 30 / 60 |
| Nemesis | 1 / 3 / 5 | 10 / 30 / 60 |

From [S34]; Canary sends the same numbers (`protocolgame.cpp`, around line 9776).

- Introduced with the Summer Update 2022 [S26]. Categories by how often a boss can be killed: Bane more than once per
  20 h, Archfoe once per 20-48 h, Nemesis rarer [S34][S35].
- Prowess allows a boss slot (+25% chance of an extra equipment roll); Expertise allows the Podium of Vigour; Mastery
  adds another +25% [S34][S35].
- Boosted boss: one Archfoe per server save; counts as 3 kills, 250% loot, cooldown reset [S34].
- The card: a silhouette until the first kill, then the sprite and name, the category icon, a three-part kill bar and
  bronze, silver and gold progress stars; no difficulty stars [S36] and our client's copy of the window.

## Sources

- S1 https://tibia.fandom.com/wiki/Feroxa
- S2 https://tibia.fandom.com/wiki/Feroxa_(Werewolf), /Feroxa_(Killable_Werewolf), /Feroxa_(Gloom_Wolf)
- S3 https://tibia.fandom.com/wiki/Grimvale_Quest/Spoiler
- S4 https://tibia.fandom.com/wiki/Grimvale_Quest
- S5 https://tibia.fandom.com/wiki/Grimvale, /Grimvale_Mini_World_Change
- S6 https://tibia.fandom.com/wiki/Updates/10.80
- S7 https://www.tibiawiki.com.br/wiki/Feroxa (and its form pages)
- S8 https://tibia.fandom.com/wiki/Updates/11.50.6055
- S9 https://tibia.fandom.com/wiki/Bloodback, /Darkfang, /Sharpclaw, /Shadowpelt, /Black_Vixen
- S10 https://tibia.fandom.com/wiki/Owin_(Creature)
- S11 https://tibia.fandom.com/wiki/Updates/12.40.9997
- S12 https://tibia.fandom.com/wiki/Katex_Blood_Tongue, /Srezz_Yellow_Eyes, /Utua_Stone_Sting, /Yirkas_Blue_Scales
- S13 https://tibia.fandom.com/wiki/Werehyaena, /Werehyaena_Shaman, /Werelion, /Werelioness
- S14 https://tibia.fandom.com/wiki/Lion_Sanctum, /Hyaena_Lairs, /Heliodor, /Drume
- S15 https://tibia.fandom.com/wiki/Category:Lycanthropes, /Memory_of_a_Werelion, /Updates/12.85.11485
- S16 https://tibia.fandom.com/wiki/Ayana_the_Crimson_Curse, /Tamru_the_Black, /Updates/13.20.13560
- S17 https://tibia.fandom.com/wiki/Rakesh_Moonfang, https://www.tibiawiki.com.br/wiki/Rakesh_Moonfang
- S18 https://tibia.fandom.com/wiki/Drefia, /Vampire_Crypts
- S19 https://tibia.fandom.com/wiki/The_Pale_Count, /Updates/10.20, /Haunted_Mirror_Piece, /Nightfiend
- S20 https://tibia.fandom.com/wiki/Arachir_the_Ancient_One, /Gravelord_Oshuran, /Tyrn, /Sun_Mirror, /Necropharus
- S21 https://tibia.fandom.com/wiki/Goshnar%27s_Malice (and the other five)
- S22 https://tibia.fandom.com/wiki/Soul_War_Quest, /Soul_War_Quest/Spoiler
- S23 https://www.tibiawiki.com.br/wiki/Goshnar%27s_Malice (and the other five)
- S24 https://tibia.fandom.com/wiki/Bakragore, /Rotten_Blood_Quest, /Rotten_Blood_Quest/Spoiler
- S25 https://tibia.fandom.com/wiki/The_Moonlight_Aster, /Asura_Palace_Quest/Spoiler
- S26 https://tibia.fandom.com/wiki/Updates/12.90.12182
- S27 https://tibia.fandom.com/wiki/Updates/15.30.a30dad
- S28 https://tibia.fandom.com/wiki/Shards_of_a_Broken_Moon_Quest, /The_Moonsnow_Magnolia, /Make_Believe_Quest, /Phosphorus
- S29 https://tibia.fandom.com/wiki/Moonsilver_Set, /Auric_Moon_Sigil, /Silverfrost_Sentinel, /Iceplume_Strider, /Radiants
- S30 https://www.tibia.com/news/?subtopic=newsarchive&id=8816 (9 Jun 2026)
- S31 https://www.tibia.com/news/?subtopic=newsarchive&id=8843 (15 Jun 2026)
- S32 https://www.tibia.com/news/?subtopic=newsarchive&id=8847 (18 Jun 2026)
- S34 https://tibia.fandom.com/wiki/Cyclopedia (Bosstiary), /Bosstiary/Categories
- S35 https://www.tibia.com/news/?subtopic=newsarchive&id=6733 ("Boss Up", 17 Jun 2022)
- S36 https://www.tibia.com/gameguides/?subtopic=manual&section=interface
- S38 https://tibia.fandom.com/api.php?action=query&prop=imageinfo&iiprop=size&titles=File:Rat.gif|File:Demon.gif|File:Feroxa.gif
