# The Phase Regalia: LunarisOT's Moon Armor and Weapons

A new animated top-tier set for every vocation (armor and weapons), the rarest reward of Antirra Grayhound, the finale
of "The Almanac of the Dark Orders". Planned 2026-10-05/06 by the C2 map chat at the owner's request, from research
(section 3), and **approved by the owner on 2026-10-06** (section 16: every decision answered).

- **Research behind it:** `deploy/content-research/phase-regalia-research.md` (the summary with sources) and its raw
  notes in `deploy/content-research/phase-regalia/` (real Tibia's sets and Market; other servers' and games' chase
  items; our engine read in the code).
- **Who builds it:** C4 (`deploy/quest-chats/C4-PHASE-REGALIA.md`: the items, perks, drop and tests) and S2
  (`deploy/quest-chats/S2-PHASE-REGALIA-ART.md`: the 26 animated pictures in both clients), after S1's pipeline
  (`deploy/quest-chats/S1-BOSS-SPRITES.md`).
- **Related:** the Almanac's design `deploy/quests/almanac-of-the-dark-orders.md` (8.6, 9, D-AL33); the plan
  `deploy/QUESTS-AND-CONTENT-PLAN.md` 5.6 (D-QC28); the tracker's D84 and its "Phase Regalia" row.

---

## 1. What the Owner Asked For

> "I'd also like the boss to drop in highest rarity drop rate 1 piece of a new armor set I want to introduce in the
> game that will be inspired based off our identity. Armor can be similar to the soul set in tibia but not the same,
> has to be in our identity. Must be animated like that armor set is though. It must be an armor set for every
> vocation that fits the theme of each vocation appropriately. Must be high quality and provide stats that fit well
> with the difficulty of our boss. We must add a special perk to each armor piece that sets it apart from other top
> tier armor pieces in the game that way players will want to go for it."

And later the same day (given in the C3 chat, passed on by it): "remember for knight we need all weapon types like
sword axe etc.. same with paladin crossbow and bow and wherever else appropriate" (memory
vocation-gear-all-weapon-types).

| The owner's words | How the plan answers it |
|---|---|
| "1 piece", "highest rarity drop rate" | one piece at a time, Antirra's rarest reward by far, with a personal chance far below any real Tibia set's (section 10) |
| "similar to the soul set ... but not the same", "our identity" | the Soul set's shape (a set per vocation, animated, level-gated, a random piece of any vocation, tradeable), with our moon in every part, and nothing that looks or sounds like CipSoft's own moon set of 2026 (Moonsilver) (sections 3-5) |
| "animated like that armor set" | CipSoft's measured pattern: a 2-second still frame, then 100 ms frames of a moonlight gleam (section 12) |
| "for every vocation ... fits the theme" | five sets, one moon phase each: knight, paladin, sorcerer, druid, monk (section 5) |
| "all weapon types ... wherever else appropriate" | the knight's sword, axe and club (one- and two-handed), the paladin's bow and crossbow, the sorcerer's wand, the druid's rod, the monk's claws: 11 weapons beside the 15 armor pieces (section 6) |
| "stats that fit well with the difficulty of our boss" | Antirra sits between the Falcon Court's and Soul War's bosses, so the numbers sit between the Falcon set (300) and the Soul set (400) (sections 6, 9) |
| "a special perk to each armor piece ... players will want to go for it" | a perk on every piece (and on each vocation's weapons) that no 15.11 item has, written on the item, half again as strong under the full moon (section 7) |

---

## 2. The Short Version

- **26 pieces:** a helmet, an armor and legs for each vocation (15) and each vocation's weapons (11: six for knights,
  two for paladins, one each for sorcerers, druids and monks). Level 300, the standard imbuement slots, forgeable
  (classification 4).
- **Names:** the five sets are **zenith** (knight), **ascendant** (paladin), **moonless** (sorcerer), **waning**
  (druid) and **meridian** (monk), together the Phase Regalia. Not "Full Moon", "Crescent" or "Half Moon": those are
  our Founder packs, sold for money, and an armor with the same name would look bought.
- **Numbers:** between the Falcon set (level 300) and the Soul set (level 400), in the moon's elements: above the best
  level-300 gear, below the level-400 gear (the owner's choice, an exception to D-QC8 for this set).
- **A perk on every piece** (section 7): the knight's plate heals you once every two minutes when a hit leaves you below
  25% health, the paladin's legs save ammunition, the druid's mantle softens poison and burning, the monk's tanko
  rewards standing your ground. Every perk counts only against creatures, so fights between players stay as they are.
  Under the full moon every perk is half again as strong.
- **The drop:** after each kill, our own code rolls for each player who did at least half their share of the fight.
  The chance is personal: **0.2%, growing by 0.01% with every fight without a piece, at most 3%**, back to 0.2% after a
  piece, doubled under the full moon; Suhayla tells each player theirs. A piece is any of the 26, equally likely, and
  can be traded and sold on the Market. About one a week on the whole server at first, three or four a week later.
- **Prestige:** a server-wide message and a Discord post for every piece, its Look naming who found it and when
  ("Found by Name on 13 Jan 2027, no. 3"), a ledger page on the website, the Hall of Fame's firsts.
- **The whole set** of one phase gives a pale moonlight glow, an achievement and the Hall of Fame's first per phase; no
  extra numbers.
- **The pictures:** 26 animated objects in both clients and the server's item data, through the boss sprite pipeline;
  placeholders first, the 15 armor pieces for the beta, the 11 weapons by the freeze or with the first full moon after
  the launch; the owner approves each set.
- **The work:** C4 builds and tests the server side (about 20-30 h, beside C3); S2 makes the art (about 30-40 h) after
  S1's pipeline.

---

## 3. What the Research Found

Full summary with sources: `deploy/content-research/phase-regalia-research.md`. What shaped the plan:

1. **CipSoft released its own moon set in June 2026: Moonsilver** (level 800-1000, helmets and weapons, a five-player
   team boss with difficulty levels, a visible chance that grows after every fight without a piece). Our 15.11 client
   does not have it, but players know it: our names avoid "Moonsilver", "Stellar", "Auric" and "silver", our look is
   not silver, and its growing chance is the model for ours.
2. **How CipSoft hands out top sets:** a sealed bag (the Bag You Desire, the Bag You Covet) turns into a random piece of
   any vocation; Goshnar's Megalomania and Bakragore raise the chance every kill without one and reset after a drop;
   bosses are capped at five players and each player rolls their own; the pieces are tradeable.
3. **How rare real sets are** (TibiaWiki's loot statistics, per player per kill, any piece): Falcon 1.2%, Lion 1.0%,
   Cobra 0.5%, Soul bags about 1.3%, Bakragore 4.5%. Ours starts at 0.2% (section 10), because the owner asked for the
   highest rarity and our world is smaller.
4. **Their prices** (Antica, October 2025): Soul pieces 9-370 million gold, Sanguine 30-375 million, Falcon 1-51
   million; one Grand Sanguine Razor sold for 2.8 billion. Power, "best in slot" and rarity set the price.
5. **What players chase on other servers and games:** a tiny base chance with a growing, visible bonus against bad
   luck, announcements, named or numbered items; perks that are conditional, capped, shown exactly and work against
   monsters. What went wrong elsewhere: perks that decide player fights (paralysis or fear immunity, invisibility),
   party-wide buffs that make one vocation mandatory, on-kill effects that grow with the pull (bots love them), hidden
   numbers, stat bonuses for a full set (painful to retune), custom gear far above the real ceiling (Gunzodus,
   Kingsvale, Mythibia: nerfs and one economy reset). The research's own advice was a sealed reliquary bound on
   opening; the owner chose pieces that drop directly and trade (R3), as CipSoft's sets do.
6. **Our engine** (read in the code): every perk can be built without C++ (`creatureOnCombat` with the damage's
   origin, a `HealthChange` event on wearers only, walking, equip and kill events; the monk's harmony can be read, not
   written). Its loot traps for a very rare item: the boosted boss (+250% rolls), Bosstiary slots (+25% to +150%),
   event loot rates, and helpers with almost no contribution still roll at about 0.6 times; so the piece is rolled by
   our own code after the chest, not as a loot line.
7. **Our own top weapons are out of date:** our `items.xml` still has the Soul and Sanguine weapons' values from before
   15.10 (skill +5, critical hits, higher leech), which 15.11 lowered (the tracker's "Item data audit" row: every item
   against 15.11, for later).

---

## 4. Design Principles

1. **Identity first.** Every set is a face of the moon, every perk has a moon idea behind it (moonlight, the tide, the
   dark of the new moon, the balance of the half moon), every picture is moonlight on night-blue metal and cloth with
   gold, the colours of LunarisOT. Nothing like CipSoft's Moonsilver (silver) or the Soul set (black-grey smoke).
2. **Placed between Falcon and Soul.** Above the best level-300 gear, below the level-400 gear: the 400, 500 and 600
   sets keep their place for raw numbers; the perk is what makes a piece wanted.
3. **One perk per piece, exact and visible.** The Look text gives the rule and the numbers; a small moonlight effect
   shows when it works; the same every time.
4. **The moon matters, predictably.** Every perk is half again as strong under the full moon (the server-save days 12,
   13 and 14 of every month: Antirra's own calendar); always useful, a little better then.
5. **Creatures only.** Every perk counts only against creatures; nothing changes a fight between players.
6. **Bot-safe.** No on-kill chains, no timing windows; the life-saving perks have two-minute cooldowns.
7. **Light on the server.** Code runs only for wearers (a wearer list updated on equip, login, logout and death).
8. **Earned and fair.** Never in the Store; a personal, visible chance that grows; after the launch the rates may only
   go up, the perks are tuned but never taken away (said up front).

---

## 5. The Five Sets

| Vocation | Phase (in the story) | Set name | Why it fits | Pieces |
|---|---|---|---|---|
| Knight | the full moon at its height | **zenith** | the moon at its strongest: the wall that never breaks | zenith helm, zenith plate, zenith greaves; zenith blade, zenith longsword, zenith hatchet, zenith greataxe, zenith mace, zenith warhammer |
| Paladin | the waxing crescent | **ascendant** | the rising moon like a drawn bow; power that grows shot after shot | ascendant coif, ascendant mail, ascendant leggings; ascendant bow, ascendant crossbow |
| Sorcerer | the new moon | **moonless** | the moonless night: unseen, final, deep | moonless cowl, moonless robe, moonless leggings; moonless wand |
| Druid | the waning moon | **waning** | the tide going out: wounds recede, the healer's calm | waning circlet, waning mantle, waning sarong; waning rod |
| Monk | the half moon | **meridian** | the line between light and shadow; the monk's balance (and the body's meridians) | meridian mengu, meridian tanko, meridian hakama; meridian claws |

**Names checked:** none is taken in our 15.11 `items.xml`; none is a Founder pack (Crescent, Half Moon, Full Moon), a
loyalty title (Moonlit Wanderer ... Crescent Guardian, Silver Sentinel ... Luminary of Lunaris), a world name (Lunara,
Nocturne, Selene, Eclipse), our Moon Marks or CipSoft's 2026 moon set (Moonsilver, Stellar, Auric). Lower case and plain
words as CipSoft names items; "mengu", "tanko" and "hakama" like the 15.11 monk pieces.

**Why helmet, armor and legs:** the same three slots for every vocation make each phase a set you can see (CipSoft
spreads a set over chosen slots; ours is a full matching suit on purpose, for the story and the glow of section 8);
boots and shields keep their own top pieces; it keeps the art achievable.

**The story** (our lines, for the Look texts, Suhayla and the website; the owner confirms the wording): the Dark Orders'
moon-priests kept a regalia for each face of the moon and wore it in the Hall of Phases. When Antirra bound the moon,
the regalia were bound with it. When she falls in the binding circle, the moonlight sometimes lets one piece go.

**How they look** (S2's brief, section 12): night-blue metal and moon-cloth with gold trim and a pale moonlight glow,
the phase as an emblem; each set an accent: **zenith** a full white-gold disc; **ascendant** a pale blue rising
crescent like a bow; **moonless** deep violet-black with starlight pinpoints; **waning** sea-teal light fading to one
side; **meridian** split down the middle, one half lit, one half shadow.

---

## 6. The Pieces and Their Stats

Every piece: level 300; its vocation only (promoted too); weight like its level-300 reference; no NPC buyer; forge
classification 4; imbuement slots as its references (helmets 2, armors 2, legs none, weapons 2 or 3; the monk's
helmet and body life leech and protections, as the monk pieces). **The rule:** between the best level-300 piece and
the level-400 piece of the same slot and vocation (500 where no 400 piece exists), with the moon's elements (ice,
death, holy) instead of fire, energy and earth; never a negative protection. The weapons keep a level-300 reference's
proficiency tree, so both clients show it as it is.

**C4 checks every reference against its 15.11 values before building** (TibiaWiki's page revisions of about October
2025, as the research did): our `items.xml` still carries some weapon values from before 15.10 (section 3, point 7),
and our pieces follow 15.11. **Checked (C4, 2026-10-06):** the references below carry their 15.11 values; the rows C4 changed say why, and the full checked table is in the research file's section 5.

### 6.1 The armor (15)

| Piece | Stats | Level-300 reference | Level-400/500 reference |
|---|---|---|---|
| zenith helm | armor 11, physical +5%, ice +6%, sword/axe/club +2 | maliceforged helmet: armor 10, physical +3%, death +6%, sword/axe/club +2 | spiritthorn helmet (400): armor 12, physical +6%, energy +10%, sword/axe/club +3, reflect 13 |
| zenith plate | armor 19, physical +10%, ice +3% (C4: v1 ice +5% passed the spiritthorn armor's 13% in all), sword/axe/club +3 | falcon plate: armor 18, physical +12%, shielding +4; dauntless dragon scale armor: armor 18, physical +8%, sword/axe/club +3 | spiritthorn armor (400): armor 20, physical +13%, sword/axe/club +4, reflect 19 |
| zenith greaves | armor 11, physical +8%, death +6% (C4: v1 death +7% passed the sanguine legs' 6%), sword/axe/club +3 | falcon greaves: armor 10, physical +7%, ice +7%, sword/axe/club/distance +3 | sanguine legs (500): armor 12, physical +9%, death +6%, sword/axe/club +4 |
| ascendant coif | armor 10, physical +4%, death +6%, distance +2 | hellstalker visor: armor 10, physical +3%, death +6%, distance +2 | alicorn headguard (400): armor 11, physical and every element +5%, distance +3 |
| ascendant mail | armor 18, physical +3% (C4: v1 +4% passed the soulshell's 3%), ice +8%, distance +4 | unerring dragon scale armor: armor 17, distance +3, holy magic level +1, energy +10%, earth -5% | soulshell (400): armor 18, physical +3%, fire +15%, distance +4 |
| ascendant leggings | armor 11, physical +7%, death +7%, distance +3 | falcon greaves (above) | sanguine greaves (500): armor 11, physical +7%, energy +9%, distance +4, holy magic level +1 |
| moonless cowl | armor 8, physical +3%, death +6%, magic level +2 | dreadfire headpiece: armor 8, physical +2%, death +6%, magic level +2 | arcanomancer regalia (400): armor 9, physical +3%, earth +7%, magic level +3 |
| moonless robe | armor 16, physical +3%, ice +6%, magic level +3, death magic level +1 | arcane dragon robe: armor 15, magic level +3, energy magic level +1, ice +12%, fire -6% | soulmantle (400): armor 17, physical +4%, magic level +4 |
| moonless leggings | armor 9, physical +2%, death +6%, magic level +2, death magic level +1 | dawnfire pantaloons: armor 8, physical +3%, magic level +2 | soulshanks (400): armor 10, death +10%, magic level +3 |
| waning circlet | armor 8, physical +2%, ice +6%, magic level +2, healing magic level +1 | demonfang mask: armor 8, physical +2%, death +5%, magic level +2, healing magic level +1 | arboreal crown (400): armor 9, physical +2%, ice +9%, magic level +3 |
| waning mantle | armor 16, physical +3%, death +6%, magic level +4 (C4: v1 +3 and ice +1 was below the level-300 midnight tunic's +4) | mystical dragon robe: armor 15, magic level +3, earth magic level +1, fire +12%, ice -6% | soulshroud (400): armor 17, death +10%, magic level +4 |
| waning sarong | armor 9, physical +2%, ice +6%, magic level +2, ice magic level +1 | mutant bone kilt: armor 8, physical +3%, magic level +2 | soulstrider (400): armor 10, fire +10%, magic level +3 |
| meridian mengu | armor 6, mantra 11 (C4: the hat has 12 at 15.11), fist fighting +2, magic level +1, physical +3%, ice +6% | demon mengu: armor 6, mantra 10, fist +2, magic level +1, physical +2%, death +6% | ethereal coned hat (400): armor 7, mantra 12, fist +3, magic level +2, physical +4%, fire +8% |
| meridian tanko | armor 10, mantra 17 (C4: v1 18 passed the soulgarb's 17 at 15.11), fist fighting +4, magic level +1, physical +3%, death +7% | merudri battle mail: armor 10, mantra 16, fist +4, magic level +1, earth +10%, energy -5% | soulgarb (400): armor 11, mantra 17, fist +4, magic level +2, physical +4%, ice +8% |
| meridian hakama | armor 6, mantra 9, fist fighting +3, magic level +1, physical +3%, ice +5% | mutant hide trousers: armor 6, mantra 8, fist +2, magic level +1, physical +2%, earth +5% | sanguine trousers (500): armor 6, mantra 10, fist +4, magic level +2, physical +4%, energy +8% |

| The whole set | Knight | Paladin | Sorcerer | Druid | Monk |
|---|---|---|---|---|---|
| Totals (as built, C4) | physical +23%, ice +9%, death +6%, sword/axe/club +8 | physical +14%, death +13%, ice +8%, distance +9 | physical +8%, death +12%, ice +6%, magic level +7, death magic level +2 | physical +7%, ice +12%, death +6%, magic level +8, ice magic level +1, healing magic level +1 | physical +9%, ice +11%, death +7%, mantra 37, fist fighting +9, magic level +3 |

### 6.2 The weapons (11)

**As built (C4, 2026-10-06):** every reference checked against its 15.11 values and the rule applied; the checked
table, with each change and why, is in the research file's section 5. One-handed knight weapons 52 attack, two-handed
57 (the falcon battleaxe has 57 at level 300); imbuement slots: one- and two-handed knight weapons, the wand, rod and
claws 2, the bow and crossbow 3.

The Soul weapons' 15.11 values (the research): a one-handed knight weapon attack 6-7 plus 45-46 elemental, defence
32-33 +3, skill +4, 1% mana and 2% life leech; a two-handed one attack 10 plus 47, defence 34-35, skill +4; the bow and
crossbow attack 8-9, distance +3, a 7% protection; the wand and rod magic level +4, range 6, a 12% protection; the
kamas attack 46, fist +4, magic level +1. Ours sit just below them:

| Weapon | Stats | Level-300 reference (our `items.xml`) |
|---|---|---|
| zenith blade (sword, one-handed) | attack 8 + ice 44, defense 32 +3, sword +3 | inferniarch blade: 8 + fire 44, 31, +3 |
| zenith longsword (sword, two-handed) | attack 10 + holy 47, defense 34, sword +4 | inferniarch slayer: 8 + energy 48, 33, +4 |
| zenith hatchet (axe, one-handed) | attack 8 + death 44, defense 32 +3, axe +3 | inferniarch battleaxe: 8 + fire 44, 31, +3 |
| zenith greataxe (axe, two-handed) | attack 10 + ice 47, defense 34, axe +4 | inferniarch greataxe: 8 + fire 48, 33, +4 |
| zenith mace (club, one-handed) | attack 8 + holy 44, defense 33 +3, club +3 | inferniarch flail: 8 + death 44, 31, +3 |
| zenith warhammer (club, two-handed) | attack 10 + death 47, defense 34, club +4 | inferniarch warhammer: 8 + ice 48, 33, +4 |
| ascendant bow | attack 8, distance +2, range 6, hit chance +5, ice +6% | inferniarch bow: 7, +2, range 6, hit +5, earth +5% (falcon bow: 6) |
| ascendant crossbow | attack 9, distance +2, range 6, hit chance +6, death +5% | naga crossbow: 8, +2, range 6, hit +6 |
| moonless wand | magic level +3, death magic level +1, range 6, death 100-118 (22 mana), death +8% | inferniarch wand: magic level +3, range 5, earth +5% |
| waning rod | magic level +3, ice magic level +1, range 6, ice 96-116 (21 mana), ice +8% | inferniarch rod: magic level +3, range 5, death +5% |
| meridian claws (fist, both hands) | attack 46, defense 21, fist fighting +4, elemental bond physical (C4b, 2026-10-07: see 13.1) | inferniarch claws: 45, 21, +4, bond energy |

---

## 7. The Perks

Written on the item ("Lunar perk: ..."). The second number is the **full moon**. **Every perk counts only against
creatures**: hits on creatures, hits from creatures. Cooldowns survive a relog.

### 7.1 The armor perks (15)

| Piece | Perk | What it does | Full moon | Why players want it |
|---|---|---|---|---|
| zenith helm | **Moonfall** | your attacks and attack spells have a 10% chance to call down moonlight: 40% of that hit again as holy damage (the undead fear it most) | 15% | a little more damage, more against the dead |
| zenith plate | **Last Light** | when a creature's hit leaves you below 25% health, moonlight heals 12% of your maximum health; once every 2 minutes | 18%, every 90 s | a last stand: fewer deaths |
| zenith greaves | **Moonward** | 1% less damage from creatures for each creature next to you, up to 5% | 1.5% each, up to 7.5% | the more you are surrounded, the harder you are to break |
| ascendant coif | **Rising Focus** | each hit on the same creature: +1% damage against it, up to +6%; a new target or 5 s without a hit starts over | up to +9% | single-target power: bosses |
| ascendant mail | **Hunter's Calm** | the first creature hit after 3 s without being hit is 30% weaker (C4: v1 4 s and 25%) | 45% | rewards good kiting; softens the hit that opens a fight |
| ascendant leggings | **Endless Quiver** | 10% chance a shot uses no ammunition | 15% | saves gold every hour |
| moonless cowl | **Final Dark** | your attack spells deal 10% more to creatures below 30% health | 15% | finishes pulls and bosses faster |
| moonless robe | **Starless Veil** | when a creature's hit leaves you below 30% health, you take 20% less damage from creatures for 4 s; once every 2 minutes | 30%, every 90 s | a last stand for the glass cannon |
| moonless leggings | **Deep Reserve** | when a creature breaks your magic shield, it refills with 10% of your maximum mana; once every 2 minutes | 15%, every 90 s | the sorcerer's own shield, deeper when it counts |
| waning circlet | **Ebb Tide** | your healing spells heal 10% more on targets below 50% health | 15% | stronger emergency heals, for you and your team |
| waning mantle | **Receding Wounds** | damage over time from creatures on you (poison, burning, bleeding, electrification, curse, freezing, dazzle) is 30% lower | 45% | the long fights where poison and fire wear you down |
| waning sarong | **Low Tide** | when a creature's hit leaves you below 30% health, your next healing spell within 4 s heals double; once every 2 minutes | every 90 s | a last stand you make yourself |
| meridian mengu | **Balance of Light** | spells you cast with full harmony (5) deal 8% more to creatures | 12% | the monk's own rhythm: the spender lands harder |
| meridian tanko | **Still Water** | after 2 s without moving, you take 5% less damage from creatures | 7.5% | rewards standing your ground |
| meridian hakama | **Tidal Step** | every 3 squares you walk charge your next attack on a creature: +12% damage | +18% | rewards moving between targets; with Still Water, the half moon's balance of motion and stillness |

### 7.2 The weapon perks (one per vocation)

| Weapons | Perk | What it does | Full moon |
|---|---|---|---|
| the six zenith weapons | **Moon's Rhythm** | every 5th weapon attack on the same creature lands with the moon's weight: +20% damage | +30% |
| ascendant bow and crossbow | **Long Light** | your shots at creatures 5 or more squares away deal 5% more damage | 7.5% |
| moonless wand | **Shadowmark** | your wand's hits mark the creature for 4 s: your attack spells deal 4% more to it | 6% |
| waning rod | **Undertow** | your rod's hits make the creature deal 5% less damage to you for 3 s | 7.5% |
| meridian claws | **Twin Moons** | every 5th attack on the same creature strikes twice: the second hit 40% of the first | 60% |

### 7.3 Why these, and the rules

- **None exists in 15.11** (no item gives a holy second strike, a two-minute last stand, damage cut by the number of
  attackers, stacks on one target, a first-hit guard, ammunition saving, an execute bonus, a shield refill, healing by
  the target's health, damage-over-time cut, a self-made double heal, the monk's harmony, stillness or stride rules,
  a rhythm strike, a long-range bonus, a spell mark or a weakening hit). Each vocation gets offence (the helmet and its
  weapons), a perk that keeps it alive (the armor) and one for sustain or movement (the legs).
- **Sized against CipSoft:** the forge's best tier gives about 9% fatal hits (Onslaught) or 7.5% dodge (Ruse); a
  level-800 Moonsilver helmet gives +8-12% critical damage on one spell. Our perks are a few percent each, conditional
  and capped, so a level-300 piece stays below the real 400-600 sets in total.
- **Avoided on purpose** (the research): no experience or loot bonus, no flat damage against everything, no on-kill
  chains, no party-wide buffs (no vocation becomes mandatory), nothing about paralysis, fear, haste or invisibility,
  no timing windows, no random 50/50.
- **Shown plainly:** the Look line names the perk and its numbers in one or two short sentences (the owner confirms
  the wording; memory ingame-text-style); a small moonlight effect when it works, at most one a second per wearer.
- **Never chained:** a perk's own hit or heal never triggers another perk. Area spells count each creature hit.
- **Deep Reserve** needs Lua to read and refill the magic shield; if our Canary has no way, C4 builds the closest Lua
  form (a short damage cut when the shield breaks) and tells the owner.

---

## 8. The Whole Set: Attunement

Wearing **the helmet, armor and legs of one phase** attunes you: a **pale moonlight glow** around you (light 3 in the
phase's colour, as two Soul armors glow), **an achievement** the first time (secret, so both clients show it; C4 picks
the id), and the Hall of Fame's **first character attuned to each phase** (five entries). No extra numbers (the owner,
R5): full-set stat bonuses lock players into every piece and are hard to retune, and worn gear is not drawn on a Tibia
character, so the glow is how others see a whole regalia.

---

## 9. Balance

- **Placement:** between the Falcon and Soul pieces of each slot (section 6): the best choice at 300-399 on raw numbers
  and the perk; at 400 and above, Soul, Primal and Sanguine keep the higher numbers and ours compete through their
  perks. **The owner's exception to D-QC8** (R3): these tradeable pieces may pass the level-300 ceiling, never the
  level-400 pieces of their slot.
- **Player fights:** no perk counts against or from players; the healing perks work on players hurt by creatures only.
- **Bots:** life-saving perks only every two minutes; no on-kill effects; no timing windows.
- **Stacking:** each perk once; the full moon is the only multiplier.
- **C4's checks before it builds:** the stat tables against the 15.11 values; a damage and healing simulation per
  vocation (with and without the perks, at a level-300 hunt and at Antirra) against F-balance 6
  (`deploy/content-research/F-balance.md`); a load test (100 bots with pieces: no measurable tick cost). **The beta
  (T1)** measures the perks in real hunts; one tuning pass before the freeze.

---

## 10. The Drop

### 10.1 How it works

1. **After each kill of Antirra, our own code rolls for every participant** (one hook line in `reward_chest.lua` after
   the Almanac's, with the player's share of the fight), so the boosted boss, the Bosstiary slots and event loot rates
   do not multiply it (CipSoft treats unique boss items the same way).
2. **Who rolls:** a participant with at least half of the expected share of the fight (damage dealt, damage taken and
   healing: the chest's own score), so a helper who did almost nothing does not.
3. **The chance is personal and grows** (the owner, R4; CipSoft's Moonsilver and Megalomania): **0.2% at the first
   fight, +0.01% after every fight without a piece, at most 3%**, back to 0.2% after a piece; doubled under the full
   moon (her full-moon power); kept with the character. **Suhayla tells each player their current chance** (keyword
   "regalia"), in plain numbers.
4. **The piece:** any of the 26, equally likely (as the Soul bag gives any Soul item), straight into the player's reward
   container; **tradeable** (the Market and trades), never in the Store, no NPC buyer. Its Look names who found it:
   "Found by Name on 13 Jan 2027 (no. 3)" (the number counted per piece), and the name stays when it is traded.

### 10.2 How often

| | The owner's choice: 0.2%, +0.01% a fight, at most 3% |
|---|---|
| Fights to a first piece | median 100; 90% of players within 196; 99% within 284 (a flat 0.2% would leave the unluckiest 1% at about 2,300) |
| A player fighting her about 5-6 times a week | about half find a piece within 4-5 months |
| The whole server (the design's 100-150 fights a week, about 3 players rolling per fight) | about one a week at first (everyone's chance starts at the bottom), three or four a week after some months, more as the server grows |
| One given piece of the 26 | at three or four pieces a week, about every 7-9 weeks |
| Against real Tibia | Falcon 1.2%, Soul bags about 1.3% per player per kill: ours starts at a sixth of that |

### 10.3 Around the drop (the owner, R6: all of them)

- **The announcement:** a server-wide line for every piece ("Moonlight gathers on the binding circle: Name has found a
  zenith plate.") and the same in our Discord feed; our lines, the owner confirms.
- **The ledger:** every piece found is logged (when, who, which piece and number, team size, full moon); a page on the
  website lists them with totals that add up and a "snapshot as of" time (memory data-pages-must-add-up).
- **The Hall of Fame:** the first piece found; the first attuned of each phase.
- **The tuning rule, said up front:** after the launch the rates can only go up; perks are tuned, never taken away.
- **The website (W1):** the pieces with their pictures, numbers and perks, "found in Antirra Grayhound's reward chest";
  never a drop rate as a promise (D80); the ledger page.
- **Antirra's Bosstiary loot list** shows the pieces if Canary can list items without rolling them; otherwise Suhayla,
  the website and the almanac of the moon say where they come from (C4 checks).

---

## 11. Where the Pieces Stand Against the Rest

| Who | Best choice today (15.11) | A Phase Regalia piece |
|---|---|---|
| A character at 300-399 | the Falcon, dragon scale, maliceforged and inferniarch pieces | **better numbers and a perk none has**: the best choice at its level |
| A character at 400+ | Soul, Primal, Sanguine (500-600) | lower numbers, a unique perk: a real choice for some slots and fights (the last stands, Rising Focus at bosses, Receding Wounds in poison-heavy hunts, Endless Quiver for a paladin's gold) |

---

## 12. The Art and Both Clients (S2)

**26 new objects:** 15 armor pieces and 11 weapons. Per object:

| Part | What |
|---|---|
| The picture | 32 x 32, CipSoft's style (dark outline, light from the top left, the 15.11 palette), one square, readable at 1x |
| The animation | CipSoft's measured pattern: **one still frame of 2,000 ms, then 12-16 frames of 100 ms** in which a moonlight gleam runs over the piece (about every 3.5 s); robes and mantles may loop all the time (the Soul robes do); one layer, looping forever |
| The light | the armors and the two-handed weapons give light 3 in the phase's pale colour (Soul pieces use 2-3 with a colour index); helmets and legs none |
| The object data | a new id in the LunarisOT range (S1 records it; recommended 64000-64999, far above 15.11's last item id, 51,747), market data (category, vocation, minimum level 300, trade as itself), forge classification 4, the client name, wearable on its slot |
| Where | the Lunaris Client's assets (the client chat's build), our Standard Client copy (S1's route), and **`server/data/items/appearances.dat`** (the server reads classification and market data from it; in git; `deploy/server-overrides` has no copy, so the VPS deploy must carry it) |
| For us | animated GIFs at 1x and 4x beside a Soul piece for the owner's approval and the website |

**The order (the owner, R7):** the 26 placeholders first (C4 can build and test everything), then the 15 armor pieces
for the beta, then the 11 weapons by the freeze or with the first full moon after the launch; each set goes live once
the owner approves it. The route (as Antirra's): a style brief per set with renders, AI drafts (each paid run quoted
first; only our own pictures as references; never "Tibia" or an artist's name in a prompt), cleaned frame by frame, the
animation script, the owner's approval per set.

**The Standard Client must know an object before the server sends it.** S1 proves that route with Antirra first
(D-QC27); without it these items cannot ship to Standard Client players, and the owner decides (section 14).

---

## 13. How It Is Built

| Step | Who | What | When |
|---|---|---|---|
| 1 | owner | approved the plan (section 16) | done, 2026-10-06 |
| 2 | **C4** (Opus 5.5, extra) | the perk engine `data-otservbr-global/lib/systems/phase_regalia.lua` (wearers, 20 perks, the full moon, Attunement, effects, cooldowns) tested first with stand-in item ids; the drop roll in `reward_chest.lua`'s hook (share, the growing chance, the full moon, announcements, the log, the finder's Look line); then the 26 `items.xml` entries (both copies) on S2's placeholder ids; Suhayla's "regalia" lines with C3; the Hall of Fame entries, the achievement; tests and the balance table; PATCHES rows | now, beside C3 (C3's step 8 is committed: e8bd0e8c) |
| 3 | **S1** | the pipeline (its phases 1-2), including item objects | its own prompt |
| 4 | **S2** (Opus 5.5, max) | the 26 placeholders first, then the pictures in the order of section 12 | after S1's phase 2 |
| 5 | W1 or a website chat | the item cards and the ledger page | with W1 stage B, or after the launch |
| 6 | T1 (the beta) | the perks and the drop rate measured; one tuning pass | 14-30 Nov |
| 7 | R1 (the freeze) | the approved pictures in both clients; the server's appearances in the VPS bundle | by Thu 10 Dec |

**Tests C4 writes** (`deploy/tests/run.ps1`, the GOD bot and Bot Testers):

| Test | Proves |
|---|---|
| `pr1_items` | the 26 items load (0 startup warnings): stats, slots, vocations, level 300, imbuement slots, proficiency, Look lines |
| `pr2_wearers` | the wearer list on equip, unequip, login, logout and death; Attunement's glow, achievement and Hall of Fame entry |
| `pr3_perks_offense` | Moonfall, Rising Focus, Final Dark, Balance of Light, Tidal Step and the five weapon perks: triggers, numbers, no chaining, creatures only |
| `pr4_perks_defense` | Last Light, Moonward, Hunter's Calm, Starless Veil, Deep Reserve, Receding Wounds, Low Tide, Still Water: triggers, numbers, cooldowns across a relog |
| `pr5_perks_support` | Endless Quiver, Ebb Tide |
| `pr6_full_moon` | every perk's full-moon value on days 12-14 (the calendar mocked) |
| `pr7_pvp` | no perk works against or from a player |
| `pr8_drop` | the share rule, the growing chance with its cap and reset, the full moon, no bonus rolls, any of the 26 equally often, the finder's Look line and number, the announcement and the log (the hook without a real kill, as C3's `al7c_reward_rule`); Suhayla's numbers |
| `pr9_trade` | a piece trades and sells on the Market with its finder's line kept; the forge works on it |
| `pr10_load` | 100 bots with pieces in a fight: tick times before and after |

### 13.1 As built (C4, 2026-10-07)

Where the code said otherwise than this plan, the code won; each change is listed here.

| Part | As built | Different from the plan, and why |
|---|---|---|
| The numbers | section 6 checked against 15.11 (research file 5.1); six armor rows, the knight weapons, the wand and rod changed | rules broken by v1 (research file 5.1) |
| Where it lives | `data/libs/systems/phase_regalia.lua` (beside the Hall of Fame and Moon Hunts), hooks in `data/scripts/systems/phase_regalia.lua` | the plan named `data-otservbr-global/lib/systems/`, which does not exist; our systems live in `data/libs/systems/` |
| Offence and healing | `playerOnCombat` (every hit and heal a player makes, with the weapon) | the plan named `creatureOnCombat` too: `playerOnCombat` is the same call site for player casters and is not called for creatures' hits |
| Damage taken | the creature event "PhaseRegaliaHealth" on wearers with a defensive perk | as planned |
| Hunter's Calm | 3 s quiet, 30% (45%); damage over time is no hit (neither cut nor starting the quiet time again) | tuned within R8 (the simulation: research file 5.2) |
| Endless Quiver | the shot that hits gets its arrow back (one is put on the shot's own stack before the engine takes one; the diamond, burst and poison arrows shoot through `PhaseRegalia.shoot`, so their hits count) | "10% of shots" became "10% of shots that hit": a miss gives no combat event, and the engine has no hook that could skip the ammunition. Only the shot's own ammunition (Canary's bows shoot only from the quiver): a spear, a star or a beginner's arrow that is never taken gets nothing (the adversarial review found that an ammo-slot fallback made arrows from nothing) |
| Deep Reserve | a new magic shield of 10% of the maximum mana after a creature broke the old one | as planned; Lua can add a shield, not read or refill one, so it is a new shield |
| Moonfall, Twin Moons | the extra strike one tick later; Moonfall holy damage of 40% of the hit before armor (holy is not blocked by armor), Twin Moons' second hit physical, through armor and shield like a weapon's hit | not inside the hit: a strike inside a hit could kill the creature before the first hit lands |
| The full moon | the Almanac's moon (a gamemaster's tester moon first, then the server-save days 12-14) | the plan named `GrimvaleMoon.isFull()`: the Almanac's moon falls back to it and lets testers see the full moon |
| The drop hook | `PhaseRegalia.onBossReward(monsterType, player, reward, share, participants)`: the piece goes straight into the reward container | the plan said into `playerLoot`: the loot table cannot carry the finder's line |
| Who rolls | `PhaseRegalia.shareOf`: the largest of the participant's damage dealt, damage taken and healing of others that landed (no overhealing; the chest records it as `healed`), each taken as a size, times the team (everyone whose largest part is at least 5%); damage taken and healing count once the team's total of that part reaches 5% of her health; a share of 0.5 or more rolls; staff never roll | the plan said the chest's own score: the second adversarial review (2026-10-07) found that its thirds give a duo's helper who healed 1 point half of the expected share, and the third found that damage taken reaches the event negative (Canary turns it positive later), so it never counted. With the new rule that helper has 0 and is no member, a fifth character who took one hit makes the team no bigger, and a tank, a healer and each of four damage dealers in a team of five still roll |
| Damage dealt across relogs | `logout.lua` (override new) banks only the damage since the last logout, and the chest adds only what is left | Canary's own bug (the third review): the boss's damage map keeps one total per player id, and `logout.lua` added all of it at every logout before the chest added it again, so a relog counted the earlier damage twice (in the share and in the loot's score). Left: when the boss goes idle (its map starts again) after a relog, damage from before the relog can be undercounted |
| The ledger's row first | the row with its number, then the piece (its line set before it is put in, `FLAG_NOLIMIT` like the chest's loot); a refused row gives no piece, a piece that cannot be given takes its row back, the counter stays either way | the third review: written after the piece, a failed row left a piece without a row and its number given twice. Left: a crash in the one tick before an online finder's save leaves a row whose piece is gone |
| The finder's line | custom attributes on the item; the Look adds "Found by Name on 7 Oct 2026 (no. 3)." under the item's own text; the number counts per piece, the beta's and the launch's apart | as planned. It travels with trades, depots and parcels; **the Market and the forge make a new item** (Canary's `processItemInsertion`, `forgeFuseItems`; a cancelled or expired offer too), so there the line stays behind and the ledger keeps the finder for good (the owner, R9). The Supply Stash is the same case: it keeps only an id and a count (`Player::stowItem`), and in Canary any item that can be listed on the Market can be stowed (`Item::isStowable`: the Market row, no tier), so a stowed piece comes back without its line. Recorded under R9 and put to the owner as "to confirm" (2026-10-07): the other way, pieces off the Market, would undo R3 |
| The ledger | the table `lunaris_regalia_ledger` (made at startup) | as planned; the website page and **the Discord post are the website's** (the owner, R10): a feed in the bridge that reads the table |
| Attunement | light 3 in the set's colour (`Creature:setLight`), achievement 4004 "In Full Regalia" (secret), the Hall of Fame's `regalia:attuned-<set>` | as planned; S2 should give the armors a weaker light of their own (2), or the whole set glows no brighter than one armor. **C4b, 2026-10-07:** zenith's colour is 214, a pale warm white (the owner's D-S2.1: 213 is CipSoft's Moonsilver light) |
| The Hall of Fame | six subjects (`regalia:first-piece`, `regalia:attuned-<set>`) written for the website at startup | the website's sentence for them is W1's (its `HallOfFame::verb` reads them as "complete ...") |
| Tidal Step, Still Water | squares really walked (a step a wall stops does not count); a push or a teleport starts Still Water over | `playerOnWalk` fires before the move (Creature::getNextStep), also for a blocked step |
| Healing perks | potions never count: `potions.lua` marks its heal | a potion heals with the spell origin too (Canary's `doTargetCombatHealth` default) |
| `/regalia` (god) | list, chance <name>, give <piece> (no finder's line: its Look says "Given by a gamemaster.") | new: how to try it |
| Antirra's Bosstiary loot list | not possible: Canary's Bosstiary packet (0x73) sends no loot list | as the plan foresaw: Suhayla and the website say where the pieces come from |
| The items (C4b, 2026-10-07, step 4) | S2's ids 64000-64025 (`deploy/content-research/phase-regalia/ids.json`) in both copies of `items.xml`, one block between two marker comments written by `regalia-items.php <ids.json> --write` (a rerun replaces the block; `--check` compares both copies); `PhaseRegalia.ITEM_IDS` | as planned (section 6). Two things the rows lacked: the **meridian claws' elemental bond** is physical (every 15.11 fist weapon has one, the element of a monk's spells, `Combat::getCombatDamage`; Canary reads physical, energy and earth, and the rule keeps energy and earth off the set; the falcon sai's), and the claws use **both hands** (`dualwielding`, as the inferniarch claws: the first generator read keys case-sensitively and lost it). The references' spell augments (some level-300 helmets and armors) are not given: the level-400 pieces have none, and the perk takes their place |
| The art rounds (the owner's R11) | ten switches (each set's armor, then its weapons) and the client check: a piece drops only while its round and the client check are on; `/regalia round <set> <armor\|weapons> <on\|off>`, `/regalia clientcheck <on\|off>`, `/regalia rounds`; the table `lunaris_regalia_switches` (written first, read at startup: a restart keeps them; a missing row or an unreadable table counts as off); a round cannot go on while the client check is off | new (R11): placeholders never drop; turning a round on is one command once the owner approves its pictures. The client check stands for S1's outdated-client check (D-S1.3): a client without the 26 objects misreads Canary's login price list once a piece has a Market price (`sendItemsPrice`) |
| Suhayla while nothing can drop | "The moon still holds fast to the regalia Antirra's priests wore. No piece of it has come loose yet." (our line); nobody rolls and the counter waits | new: her chance would be no true answer while no round can drop |
| Tests of step 4 | `pr1_items`, `pr11_rounds` (the regression's row "pr"); `pr9_trade` and `pr12_bow_shot` with their own runners (`pr9_trade.ps1`, `pr12_bow_shot.ps1`: real game clients through `deploy/tests/pr_client.php`; pr12 makes a throwaway level-300 paladin and removes it); `pr8_drop` uses the real ids | the stand-in ids of `pr8_drop` are gone. The perk tests (`pr2`-`pr7`) keep Bot Tester 1's own gear as stand-ins: a level-48 bot cannot wear level-300 pieces through the engine, and real pieces on it could be left behind; the real items' path is proven by `pr1_items`, `pr9_trade` and `pr12_bow_shot` (the stand-in hook is inert in play: `PhaseRegalia.standIns` is empty outside a test) |
| The Market in tests | `pr9_trade` deletes the Market rows of 64000-64025 at its start, right after the sale's checks and on every exit path, and checks none are left; `pr9_trade.ps1` starts only 4-25 minutes into Canary's half hour | Canary refreshes its login price list every 30 minutes and never drops an id from it until a restart (`Game::loadItemsPrice`) |
| The Market for players (the owner's R12) | no Market rows for the pieces in the server's appearances until the outdated-client check (S2 takes them out, then puts them back before `/regalia clientcheck on`; Lua cannot read a Market row, so `/regalia clientcheck on` reminds the gamemaster) | new: a player's buy offer for a piece would otherwise put its price into every login (the review's finding). **As installed by S2 (2026-10-07, tool 2dfbd9b1, install ce98ebe7):** the server's copy keeps each piece's Market row but drops its trade id (Canary's ware id 0: no offer, sale or Supply Stash; the row's category keeps the item type, which a whole-row removal would lose); they come back with the key, a build and an install with `-allow-server-market` (`deploy/BOSS-SPRITES.md` section 4) |

---

## 14. Risks

| Risk | What we do |
|---|---|
| The Standard Client cannot be patched safely | S1 decides the route with Antirra first; if there is none, the owner decides (the Lunaris Client only, or wait) before any piece goes live |
| The art's volume (26 animated pictures) | placeholders let everything else ship; armor first, weapons after; what is approved goes live |
| Perks feel weak or strong | the simulation, the beta, one tuning pass; every number in one table in `phase_regalia.lua` |
| The drop feels out of reach, or floods the Market | the visible growing chance, the ledger, the month's review; rates may only go up |
| Tradeable top pieces draw gold selling for real money | the log and the ledger show every piece's path; staff watch the Market (the anti-bot flags, D22) |
| A perk slows the server | wearer-only code, the load test, counts cached |
| Exploits (helpers, relogs, summons) | the share rule, cooldowns and the chance kept with the character, creatures only |
| A later CipSoft update reuses our ids | the LunarisOT range far above 15.11's last item; S1 records it |

---

## 15. What This Changes in Our Rules

- **D-QC28 (plan 5.6):** a LunarisOT boss may drop new top-tier items of our own (new objects with Market data), the
  owner's exception to "loot from existing item ids" (5.6) and "custom-named items use base objects with no Market
  entry" (5.5); and for the Phase Regalia **an exception to D-QC8's "tradeable gear one step below the ceiling"** (the
  owner, R3): tradeable, between the level-300 and level-400 pieces, never above the 400 pieces of their slot.
- **D-AL33 (the Almanac's design):** Antirra's rarest reward is a Phase Regalia piece, rolled by our code after the
  chest.

---

## 16. Decisions (the owner, 2026-10-06, in the C2 map chat; R9-R11 2026-10-07, in the C4 chat; R12 2026-10-07, in the C4b chat)

| # | Decision | The owner's answer |
|---|---|---|
| R1 | The sets and names: zenith, ascendant, moonless, waning, meridian (not Full Moon, Crescent, Half Moon: our Founder packs) | **"Yes, the new names"** |
| R2 | The weapons (the owner's note) | **"All 11, as the Soul set"**: the knight's sword, axe and club, each one- and two-handed; the bow and the crossbow; the wand; the rod; the claws |
| R3 | How it drops | **"Pieces drop directly"**: a random piece of any vocation, tradeable, numbers between the Falcon and Soul sets (the research's sealed reliquary, bound on opening, was the recommendation; the owner chose CipSoft's tradeable way) |
| R4 | The rate | **"0.2% +0.01%/fight, max 3%"** (a personal chance that grows after every fight without a piece and resets after one) |
| R5 | The whole set | **"Glow, achievement, Hall of Fame"** (no extra numbers) |
| R6 | Prestige | **"All of them"**: the announcement and Discord post, the ledger page, the finder's name on the piece, the Hall of Fame firsts |
| R7 | The art's order | **"Armor first, weapons after"**: placeholders, the armor for the beta, the weapons by the freeze or the first full moon after the launch |
| R8 | The perks | **"As written, C4 tunes numbers"** |
| R9 | The finder's line and the Market (asked by C4, 2026-10-07: Canary's Market and forge hand over a newly made item) | **"Ledger keeps it"**: trades, depots and parcels keep the line; a Market sale or a forge fusion starts the piece fresh, the ledger keeps every finder for good; the website's item cards say so (no engine change) |
| R10 | Who builds the Discord post (asked by C4, 2026-10-07) | **"W1/website chat"**: a feed in the bridge reading `lunaris_regalia_ledger` (C4 hands over the spec) |
| R11 | May a piece drop while its picture is still a placeholder? (asked by S2 through C4, 2026-10-07) | **"No"**: each art round (a set's armor, then its weapons) goes live only once the owner approves its pictures; C4's step 4 builds a switch per round, off until then (the tests still use every id) |
| R12 | How to close the Market hole C4b's review found (asked 2026-10-07): since S2's objects carry Market rows on the server, any player can post a buy offer for a piece; Canary's half-hourly price refresh (`Game::loadItemsPrice`) then sends its price at every login, which a client without the 26 objects cannot read (it fails to log in until a restart and a database clean-up); Lua has no hook on Market offers | **"Server Market rows off"**: S2 takes the pieces' Market rows out of the server's copy of the appearances until the outdated-client check (D-S1.3) is live (the clients keep theirs; no C++); then S2 puts them back before a gamemaster turns on `/regalia clientcheck`. Nothing is lost meanwhile: no player can own a piece before the client check. C4b's Market and Supply Stash tests ran first; afterwards `pr9_trade.ps1 -NoMarket` |
