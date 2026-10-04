# Wheel of Destiny for the Lunaris Client: research (2026-10-03)

Gathered in the Helper 2 chat for the chat that builds the wheel (D52, prompt `deploy/WHEEL-AND-LOGIN-ART-PROMPT.md`).
Six read-only research passes:
- real Tibia (TibiaWiki, tibia.com);
- our server's own code (Canary v3.6.1 in `server/src`, read, never run);
- OTClient 4.1's code (GitHub, tag 4.1 and main);
- the Standard Client 15.11 in `client\` and RubinOT's client, looked at only;
- Aurera, Gunzodus and other servers' public pages.

Nothing was copied from CipSoft, RubinOT or OTClient's proprietary wheel module.

**How to use this file:** the numbers that matter for our players are the ones **our server computes**. Section 2 holds them, from Canary's source with file and line. Real Tibia's numbers (section 1) explain the names and the expected behaviour, but real Tibia changed the wheel after 15.11 (the "Vocation Adjustments 2026", version 15.25, June 2026). So where the two differ, **our server wins**, and the window must show what our server does.

Every fact here was read, not run: check each one against the source and in the game before relying on it. Line numbers are for the files as they were on 2026-10-03.

Path keys (under `server\src` unless the path starts otherwise):

| Key | Path |
|---|---|
| PW | `creatures\players\components\wheel\player_wheel.cpp` |
| PWH | `creatures\players\components\wheel\player_wheel.hpp` |
| WDEF | `creatures\players\components\wheel\wheel_definitions.hpp` |
| WG | `creatures\players\components\wheel\wheel_gems.cpp` |
| EN | `enums\player_wheel.hpp` |
| IOW | `io\io_wheel.cpp` |
| PG | `server\network\protocol\protocolgame.cpp` |
| GM | `game\game.cpp` |
| PL | `creatures\players\player.cpp` |
| DP | `server\data` (relative to the repo root) |

---

## 1. What players expect (real Tibia)

**Who can use it**
- A promoted character on a Premium account, level 51 or higher.
- A free account can look at the wheel, but it does nothing for them.
- Our server: `freePremium = true`, so every account counts as Premium.

**Points**
- One promotion point per level above 50.
- Extra points:
  - five promotion scrolls, worth 3, 5, 9, 13 and 20 (50 in total);
  - The Way of the Monk quest, 10, for **every** vocation in real Tibia; our server gives it to monks only (2.12
    row 20a);
  - one point for every mod brought to its highest grade, up to 69 (46 basic and 23 supreme mods);
  - the Hunting Task Shop, up to 50. It is not in the 15.11 client, and our server does not send it.

**Layout**
- 36 slices in four domains of nine slices.
- Each domain holds 1,000 points: one slice of 50, two of 75, three of 100, two of 150 and one of 200.
- A slice can take points only if it connects to the centre through full slices.
- Each domain's points (plus some extras) unlock its **Revelation** perk in three stages, at 250, 500 and 1,000 points.

**Perks**
- **Dedication:** every point gives a small bonus (hit points, mana, capacity or mitigation), by vocation.
- **Conviction:** a full slice gives its perk. These are spell augments in two grades, leech, +1 skill, vessel resonance, and the 200-slices' special perks.
- **Revelation:**
  - Gift of Life (top left, every vocation);
  - a vocation spell (top right);
  - the vocation's Avatar (bottom right);
  - a vocation perk (bottom left).

**Gem Atelier (December 2023)**
- Gems:
  - Gems come in lesser, regular and greater, one kind per vocation.
  - Revealing a gem gives it a random domain and mods: lesser has 1 basic mod, regular 2 basic mods, greater 2 basic plus 1 supreme.
- Vessels:
  - Each domain has one vessel; a gem goes into the vessel of its own domain.
  - The vessel's resonance (how many of the domain's 3 vessel slices are full) decides which of the gem's mods work.
- Actions:
  - Gems can be locked, moved one domain on (for gold), and dismantled into fragments. The last gem of a domain can never be dismantled.
  - Every change needs a temple.

**Fragment Workshop (summer 2024)**
- Lesser and greater fragments raise a mod from grade I to II, III and IV.
- A grade belongs to the mod, not to one gem: every gem with that mod gains.
- A mod at grade IV gives one more promotion point.

**Presets (June 2023)**
- Several presets per character, switched in a temple.
- Each preset has a name and can be imported and exported as a code.
- The tibia.com planner reads and writes the same codes.

**Rules shown in the Standard Client's help texts**
- Right-click fills or empties a slice; modifier keys change the step.
- A spell's cooldown never drops below half of its base cooldown.

**Sources:** TibiaWiki (https://tibia.fandom.com/wiki/Wheel_of_Destiny and its sub-pages), tibia.com news (https://www.tibia.com/news/?subtopic=newsarchive&id=7336 and the update articles), and the Standard Client's own texts. Section 6 says how to check the 15.11-era numbers.

### 1.1 The 15.11-era details

**Source:** CipSoft's own planner data as it stood during 15.11 (its strings and values file, archived 12 August
2025), the live planner's code, the manual and the update news. That file is CipSoft's: read it for facts, never ship
it.

**Timeline**

| Version | Date | What came |
|---|---|---|
| 13.10 | 28 Nov 2022 | the wheel |
| 13.20 | 10 Jul 2023 | presets in the client, the website planner, promotion scrolls (Bakragore; from 25 Jul 2023 only under the Final Taint) |
| 13.30 | 4 Dec 2023 | the Gem Atelier (see below) |
| 13.40 | 1 Jul 2024 | the Fragment Workshop (see below) |
| 15.00 | 8 Apr 2025 | the monk's wheel and Spiritualist gems; **The Way of the Monk quest gives +10 points to every vocation** |
| 15.10 / 15.11 | 21 Jul / 5 Aug 2025 | the crit rework: the "+10% crit chance" removed from Great Fire Wave I, Sweeping Takedown II and every supreme crit mod; Chained Penance II → +18% base damage; Flurry II → +15% |
| after 15.11 | | 15.20: the Hunting Task Shop's points. 15.25: mitigation 0.075% per point, and perks reworked **and moved** |

What 13.30 and 13.40 brought:
- **13.30:**
  - 3 vessel-resonance perks per domain replaced the old resistance perks;
  - 8 free gems (one lesser and one regular per domain) with resistance mods;
  - reveal 125k / 1M / 6M and switch domain 125k / 250k / 500k;
  - gems can be locked.
- **13.40:**
  - "Dismantle";
  - the gem limit went from 225 to **600**;
  - cooldowns never below 50%;
  - +1 point per mod at grade IV.

**Points**
- 1 per level from 51.
- Scrolls 3 / 5 / 9 / 13 / 20, each used once. The scroll message reads like "You have successfully used the item and
  received bonus promotion points."
- The Way of the Monk quest: 10, for every vocation.
- Grade IV mods: up to 69.
- **In 15.11 the extras top out at 129**, and the wheel holds 4,000 points.
- When Premium ends, all wheel bonuses wait until it returns; our server has free Premium.

**The unlock rule** (checked in the live planner):
- The four 50s are always open.
- Any other slice opens when **any neighbouring slice is completely full**: on its own ring, inward, or across a domain
  border on rings 1-2. A slice with 49 of 50 points opens nothing.
- A full slice can't be lowered while a slice that depends on it alone has points.
- Canary's neighbour lists match this geometry, except slot 3 (bug 10).

**Revelation progress**
- It counts every point in the domain, partly filled slices too, plus revelation mastery.
- The corner's progress ring runs from one threshold to the next (550 points = stage 2 at 10%).

**Where the spell augments sit** (15.11 = Canary's layout; tile names from the planner, see "Build codes"):

| Pair | Slices | Knight | Paladin | Sorcerer | Druid | Monk |
|---|---|---|---|---|---|---|
| A | 13 + 29 | Intense Wound Cleansing | Swift Foot | Energy Wave | Terra Wave | Chained Penance |
| B | 8 + 24 | Groundshaker | Strong Ethereal Spear | Magic Shield | Mass Healing | Mass Spirit Mend |
| C | 16 (50) + 31 (200) | Fierce Berserk | Divine Caldera | Great Fire Wave | Heal Friend ✱ | Flurry of Blows ✱ |
| D | 11 + 26 | Chivalrous Challenge | Divine Dazzle | Sap Strength | Nature's Embrace | Mystic Repulse |
| E | 6 (200) + 21 (50) | Front Sweep | Sharpshooter | Focus Spells | Strong Ice Wave ✱ | Sweeping Takedown ✱ |

- The 200-slice perks are Battle Instinct / Battle Healing (knight), Positional Tactics / Ballistic Mastery (paladin),
  Runic Mastery / Focus Mastery (sorcerer), Healing Link / Runic Mastery (druid) and Guiding Presence / Sanctuary
  (monk).
- **✱ The druid's and monk's C/E split is unresolved.** Canary puts Heal Friend and Flurry in C; today's official
  layout has them the other way round. Decode the Standard Client's own slice table (`client.exe` at 0x18CA240, 36
  records, a conviction id per vocation; WHEEL-RESEARCH section 4) to settle it.

**Augment unlock levels** (pre-2026 TibiaWiki BR):
- A, B and D: grades I/II at level 275/500.
- C and E: 100/675.
- The 200-slice perks: 625.

**The official window** (CipSoft's screenshots and planner; look only):

*Wheel tab*
- **Left:**
  - **Selection:** a bar "x / max", the dedication and conviction text. For a vessel: the gem's name, active mods in
    white and inactive in grey, the vessel state, "+N Damage and Healing", and "Change Gem".
  - "Available Promotion Points 1500 / 1950".
  - **Information:** the hovered slice, and the control hint.
- **Centre:** the wheel in a gold frame. Each corner has its revelation icon with a progress ring, and its vessel
  socket.
- **Right:**
  - Dedication Perks (hit points, mana, capacity, mitigation);
  - Conviction Perks ("Aug. Great Fire Wave I", "VR Top Right II");
  - Vessels;
  - Revelation Perks (Locked or Stage N, and the damage and healing).
- **Bottom:** gold, the current preset, and Ok / Apply / Reset / Cancel. Later versions have Close; Ok and Apply stay
  grey until something changes.

*Slice looks*
- locked: no tint;
- open: a faint domain tint;
- points: a stronger tint filling outward from the inner edge, in proportion to the points;
- hovered: grey;
- selected: a 2 px white outline.

Each slice shows its perk icon, with a small dedication icon below it. A full vessel slice with a matching gem shows
the gem's mod icon.

*Gem Atelier tab*
- **Left:** a vessels mini-wheel, and Gem Revelation (each size with its count, Reveal and the price).
- **Top:** the selected gem's three mods, its domain, "Place in Vessel" or "Remove from Vessel", "Switch Domain
  [price]" and "Dismantle".
- **Filters:** search, affinity, quality, locked only, and pages ("Page 1 / 1 (11 Gems)").
- **Cards:** a lock icon, the gem, its domain and its mod icons.
- **Bottom:** gold, lesser and greater fragments, the preset.

*Fragment Workshop tab*
- **Left:** "Enhance Mod Grade", with grades IV down to I and their values, and Enhance with its cost.
- **Right:** all 69 mods, 30 per page, "×N" for how many gems carry each, search and filter.

*Presets*
- From level 50 with Premium; switching only in a temple.
- Manage Presets has New (empty, a copy, or an import), Rename, Delete, Apply, Import and Export.
- The list shows the name and points.
- The maximum isn't documented.

**Gems and fragments**
- **Gem names** per vocation: Guardian, Marksman, Sage, Mystic, Spiritualist (Lesser / plain / Greater).
- **Drops:** lesser mostly from influenced creatures; regular mostly from archfoe bosses with co-op loot; greater mostly
  from fiendish creatures.
- **Unrevealed gems are tradeable;** revealing binds them.
- **The vessel match bonus:** +1 damage and healing when the resonance equals the gem size (lesser I, regular II), +2
  for a greater gem at III.
- **Fragment costs:**

  | Grade | Fragments | Basic mod gold | Supreme mod gold |
  |---|---|---|---|
  | II | 5 | 2,000,000 | 5,000,000 |
  | III | 15 | 5,000,000 | **12,500,000** |
  | IV | 30 | 30,000,000 | 75,000,000 |

- **The grade cap:** a mod on a gem is capped at the grade of the mods before it, with a "limited" icon.
- **Fragment yields:**

  | Gem | Unrevealed, crushed | Revealed, dismantled |
  |---|---|---|
  | Lesser | 1-4 lesser fragments | 1-5 lesser |
  | Regular | 2-8 lesser | 2-10 lesser |
  | Greater | 1-4 greater | 1-5 greater |

- **Getting fragments:**
  - The **Crusher** costs 500 gold at equipment NPCs and has 10 charges. The **Amber Crusher** is a quest reward with
    no limit, up to 10 gems at once.
  - **Fragments are tradeable:** jewel NPCs sell lesser at 750,000 and greater at 2,250,000, and buy them for 500 and
    2,500.

**RubinOT extras:**
- They hand out promotion scrolls through their drop and roulette system (season 5 lists an Advanced scroll) and event
  bosses (Birthday 2025: a very rare Extended scroll).
- Their FAQ says perks regress when levels are lost.
- Their planner was a copy at `rubinot.net/?subtopic=wheelofdestinyplanner`.

**Wiki errors against CipSoft's data:**
- Nature's Embrace supreme mod: −10 s, not −5 s.
- The fragment numbers and gem limit in the manual and on TibiaWiki are stale; news 7944 has the current ones.

---

## 2. Our server (Canary v3.6.1): the numbers and the protocol

`server\src` is the v3.6.1 release (`core.hpp:17-18`: release 3.6.1, client 1511), shipped with `server\canary.exe` (only strings compared).
- **History and our changes:**
  - `server\src` is not in git.
  - No wheel file exists in `deploy\server-overrides`.
  - The wheel datapack files (`wheel_scrolls.lua`, `gematelier.lua`, `ondroploot_gem_atelier.lua`) are unchanged since the baseline.
- **Config** (`server\config.lua` 248-264):

  | Key | Value |
  |---|---|
  | `wheelSystemEnabled` | true |
  | `wheelPointsPerLevel` | 1 |
  | `monkQuestTotalShrines` | 11 |
  | `wheelMonkQuestBonus` | 10 |
  | Rotate cost, lesser / regular / greater | 125,000 / 250,000 / 500,000 |
  | Reveal cost, lesser / regular / greater | 125,000 / 1,000,000 / 6,000,000 |

  `deploy\config-settings.lua` overrides none of these.

### 2.1 Packets (15.11 has one layout; all little-endian)

#### Client to server

**0x61, open the wheel:** u32 ownerId.
- It must be **the player's own creature id** (`g_game.getLocalPlayer():getId()`). Anything else only logs a server error.
- Clicks within 250 ms of another UI action get "You are exhausted." (GM 11199-11217).

**0xE5, Cyclopedia character info, type 12:** u32 0 (self), u8 12.
- Opens the wheel the same way (GM 9557-9559).
- Another character's id gets an error: nobody can view someone else's wheel.

**0x62, save:** 36 × u16 (slices 1-36), then for each vessel in the order Green, Red, Blue, Purple: u8 hasGem, plus u16 gem index if 1.
- Refused within **1,000 ms** of any UI action ("You are exhausted.", nothing sent back). Silently ignored if the wheel can't be used.
- How it is checked: section 2.3.

**0xE7, gem action:** u8 action, u8 param, plus u8 pos for action 4 only.

| Action | What | param |
|---|---|---|
| 0 | Destroy (dismantle) | gem index |
| 1 | Reveal | quality: 0 lesser, 1 regular, 2 greater |
| 2 | Switch domain (rotate) | gem index |
| 3 | Toggle lock | gem index |
| 4 | Improve grade | fragment type: **0 = greater** (supreme mod), **1 = lesser** (basic mod). pos = the mod id |

- Gem actions have a 250 ms exhaustion.
- They have no level, promotion or premium check (GM 11234-11271).

#### Server to client: 0x5F, the whole wheel (PW 1503-1547)

| # | Type | Field | Notes |
|---|---|---|---|
| 1 | u32 | ownerId | |
| 2 | u8 | canUse | **0 ends the packet here** |
| 3 | u8 | options | 0 = not the owner; 1 = may add and remove (in a protection zone near a temple); 2 = may only add. See bug 11 |
| 4 | u8 | vocation | 1 knight, 2 paladin, 3 sorcerer, 4 druid, 5 monk |
| 5 | u16 | points | (level − 50) × `wheelPointsPerLevel` |
| 6 | u16 | extraPoints | Scrolls used plus the monk bonus |
| 7 | 36 × u16 | slice points | Slices 1-36 |
| 8 | u16 n, then n × (u16 itemId, u8 points) | scrolls used | |
| 9 | u8 | monk bonus | **Already inside extraPoints: don't add it twice** |
| 10 | u8 n, then n × u16 | socketed gems | Revealed-gem indexes, in vessel order Green, Red, Blue, Purple, empty vessels skipped. The vessel isn't sent: take it from the gem's domain. 0x00FF means the gem is gone (bug 6) |
| 11 | u16 n, then n gems | revealed gems | Each: u16 index (always 0..n-1), u8 locked, u8 domain (0 Green, 1 Red, 2 Blue, 3 Purple), u8 quality (0/1/2), u8 basic mod 1, [u8 basic mod 2 if quality ≥ 1], [u8 supreme mod if quality = 2] |
| 12 | u8 46, then 46 × (u8 modId, u8 grade) | basic mod grades | |
| 13 | u8 23, then 23 × (u8 modId, u8 grade) | supreme mod grades | The vocation's own 23 mods |

- **Gem indexes are positions.** They change after a reveal or a destroy, so always redraw from the latest 0x5F.
- **Resource balances (0xEE):** every 0x5F comes after seven 0xEE packets: u8 type, u64 value.

  | Type | Value |
  |---|---|
  | 0x00 | bank |
  | 0x01 | carried money |
  | 0x51 / 0x52 / 0x53 | lesser / regular / greater gems of the player's vocation, carried only |
  | 0x54 / 0x55 | lesser / greater fragments, carried plus stash |

  OTClient keeps them: `g_game.getLocalPlayer():getResourceBalance(type)` and the signal `g_game.onResourcesBalanceChange`.
- **0x5E, Gift of Life cooldown:** u8 1, u8 0, u32 remaining seconds, u32 total, u8 running. It is sent at login, on a zone change and after it fires; OTClient fires `g_game.onPassiveData(current, max, canDecay)`.
- **What the server sends after each event:**

  | Event | Server sends |
  |---|---|
  | Open | 0xEE ×7, then 0x5F (or only 0x5F with canUse 0) |
  | Save | An optional error text; the player's new stats, skills and spells; 0x5E; then 0xEE ×7 and 0x5F |
  | Reveal, rotate, lock | 0xEE ×7, 0x5F, with no bonus change |
  | Destroy | 0xEE (fragments) ×2, then as reveal |
  | Improve grade | As save |
  | Any Gem Atelier failure | **Nothing** (a server log line only) |
  | A promotion scroll used, a level gained, gold or gems gained | **Nothing about the wheel.** Ask again (0x61) |

- **Wheel effects inside other packets** (to check results):
  - Stats (0xA0): max health, max mana and capacity include the wheel.
  - Skills (0xA1): skills and magic level include it, and so do leech, crit, mitigation and resistances.
  - Basic data (0x9F): a wheel or revelation spell is listed only once it is usable.
  - Cyclopedia 0xDA, types 13 / 14 / 15 (offence, defence, misc): they carry the wheel's crit, leech, dodge, defence, mitigation and momentum, and the list of wheel spell augments.

### 2.2 The 36 slices (WDEF 19-67; PW 370-889, 2032-2064; IOW 199-222, 433-1045)

**Placement (inferred, check in the Standard Client on our server):** Green top left, Red top right, Blue bottom left, Purple bottom right.
- The Standard Client's names (TOPLEFT, TOPRIGHT, BOTTOMLEFT, BOTTOMRIGHT) agree.
- So does the rotate order, Green → Red → Purple → Blue → Green (`utils\tools.cpp` 2190-2204).
- Rings from the centre: the four 50s, eight 75s, twelve 100s, eight 150s, four 200s.

**Column meanings**
- **Min total:** the slice takes points only if the player's total points (level plus extras, not counting grade-3 mod points) are at least this.
- **Opened by:** the slice takes points only if one of these slices is **full**. The 50-slices are always open.
- **Per point / when full:** see 2.4 and 2.5.

| Id | Name | Domain | Max | Min total | Opened by (full) | Per point | When full |
|---|---|---|---|---|---|---|---|
| 1 | GREEN_200 | Green | 200 | 375 | 2, 7 | HP+MP | Green 200 perk |
| 2 | GREEN_TOP_150 | Green | 150 | 225 | 3, 8, 7 | MIT | mana leech +0.25% |
| 3 | GREEN_TOP_100 | Green | 100 | 125 | 4, 9, 8 (bug 10: 8 twice, 2 missing) | HP | vessel (Green) |
| 4 | RED_TOP_100 | Red | 100 | 125 | 10, 3, 11, 5 | MP | +1 skill |
| 5 | RED_TOP_150 | Red | 150 | 225 | 4, 11, 12 | HP | vessel (Red) |
| 6 | RED_200 | Red | 200 | 375 | 5, 12 | HP+MP | spell pair A |
| 7 | GREEN_BOTTOM_150 | Green | 150 | 225 | 8, 13, 2 | MIT | vessel (Green) |
| 8 | GREEN_MIDDLE_100 | Green | 100 | 125 | 3, 9, 14, 13 | HP | spell pair B |
| 9 | GREEN_TOP_75 | Green | 75 | 50 | 15, 10, 14, 8, 3 | MP | life leech +0.75% |
| 10 | RED_TOP_75 | Red | 75 | 50 | 16, 9, 4, 11, 17 | CAP | vessel (Red) |
| 11 | RED_MIDDLE_100 | Red | 100 | 125 | 10, 17, 18, 4 | MP | spell pair C |
| 12 | RED_BOTTOM_150 | Red | 150 | 225 | 11, 18, 5 | HP | mana leech +0.25% |
| 13 | GREEN_BOTTOM_100 | Green | 100 | 125 | 8, 14, 19, 7 | HP | spell pair D |
| 14 | GREEN_BOTTOM_75 | Green | 75 | 50 | 15, 20, 8, 13, 9 | MP | +1 skill |
| 15 | GREEN_50 | Green | 50 | - | always | CAP | vessel (Green) |
| 16 | RED_50 | Red | 50 | - | always | MIT | spell pair E |
| 17 | RED_BOTTOM_75 | Red | 75 | 50 | 16, 23, 18, 11, 10 | CAP | life leech +0.75% |
| 18 | RED_BOTTOM_100 | Red | 100 | 125 | 17, 24, 11, 12 | MP | vessel (Red) |
| 19 | BLUE_TOP_100 | Blue | 100 | 125 | 20, 13, 26, 25 | MIT | vessel (Blue) |
| 20 | BLUE_TOP_75 | Blue | 75 | 50 | 21, 14, 27, 26, 19 | HP | mana leech +0.25% |
| 21 | BLUE_50 | Blue | 50 | - | always | MP | spell pair A |
| 22 | PURPLE_50 | Purple | 50 | - | always | HP | vessel (Purple) |
| 23 | PURPLE_TOP_75 | Purple | 75 | 50 | 22, 17, 28, 29, 24 | MIT | +1 skill |
| 24 | PURPLE_TOP_100 | Purple | 100 | 125 | 23, 18, 29, 30 | CAP | spell pair B |
| 25 | BLUE_TOP_150 | Blue | 150 | 225 | 26, 19, 32 | CAP | life leech +0.75% |
| 26 | BLUE_MIDDLE_100 | Blue | 100 | 125 | 20, 27, 33, 19 | MIT | spell pair C |
| 27 | BLUE_BOTTOM_75 | Blue | 75 | 50 | 21, 28, 20, 26, 33 | HP | vessel (Blue) |
| 28 | PURPLE_BOTTOM_75 | Purple | 75 | 50 | 22, 27, 23, 29, 34 | MIT | mana leech +0.25% |
| 29 | PURPLE_MIDDLE_100 | Purple | 100 | 125 | 23, 28, 34, 24 | CAP | spell pair D |
| 30 | PURPLE_TOP_150 | Purple | 150 | 225 | 29, 24, 35 | MP | vessel (Purple) |
| 31 | BLUE_200 | Blue | 200 | 375 | 25, 32 | HP+MP | spell pair E |
| 32 | BLUE_BOTTOM_150 | Blue | 150 | 225 | 26, 33, 25 | CAP | vessel (Blue) |
| 33 | BLUE_BOTTOM_100 | Blue | 100 | 125 | 27, 34, 26, 32 | MIT | +1 skill |
| 34 | PURPLE_BOTTOM_100 | Purple | 100 | 125 | 28, 33, 29, 35 | CAP | vessel (Purple) |
| 35 | PURPLE_BOTTOM_150 | Purple | 150 | 225 | 29, 34, 30 | MP | life leech +0.75% |
| 36 | PURPLE_200 | Purple | 200 | 375 | 30, 35 | HP+MP | Purple 200 perk |

The Standard Client keeps the same 36 slices with the same capacities and per-vocation perks in its own table. Its layout matches Canary's slot ids exactly: the Standard Client survey checked it on slots 1-5, 9, 10 and 36.

### 2.3 How the server checks a save (PW 1600-1683)

**Steps**
1. **Any slice over its maximum** rejects the whole save. The player gets "Something went wrong, try relogging and try again or contact and adminstrator" [sic], nothing changes, and nothing is sent back.
2. The slices are taken ring by ring from the centre (in no fixed order inside a ring). Each non-zero slice must meet "opened by" and "min total" (2.2), and fit in the points still unused.
3. A slice that fails is retried, up to 6 more passes. Slices that still fail are set to 0, the player gets "Something went wrong, try relogging and try again", and the window is sent again.
4. The vessels are read. A gem whose domain doesn't match the vessel is refused, and the old gem stays.
5. All bonuses are worked out again, and 0x5F is sent.

**Points**
- unused = available − (sum of the 36 slices)
- available = points + extraPoints + **the number of mods at grade 3**
- The client counts grade-3 mods from the two grade lists, because the server doesn't send that number.

**A client rule that always passes:**
- Keep every slice at or under its maximum, and the total at or under the points available.
- In the final state, every non-zero slice other than the 50s must have a **full** neighbour from the server's list, linked back to a 50-slice.
- Removing points never needs a check.

**Note:** the `options` byte is **never enforced** on save. The client should still keep real Tibia's rule: only adding points outside a temple; moving or removing them only in a temple.

### 2.4 Points per invested point, by vocation (IOW 433-1045)

| Per point | Knight | Paladin | Sorcerer | Druid | Monk |
|---|---|---|---|---|---|
| HP slices | 3 HP | 2 | 1 | 1 | 2 |
| MP slices | 1 mana | 3 | 6 | 6 | 2 |
| CAP slices | 5 oz | 4 | 2 | 2 | 5 |
| 200-slices | 3 HP + 1 MP | 2 + 3 | 1 + 6 | 1 + 6 | 2 + 2 |
| MIT slices | +0.03% mitigation per point (all vocations) | | | | |

Partly filled slices count too.

### 2.5 Full-slice perks

**Leech:**
- mana leech +0.25% on slices 2, 12, 20 and 28;
- life leech +0.75% on 9, 17, 25 and 35.

**+1 skill** on slices 4, 14, 23 and 33:
- knight: club, sword and axe;
- paladin: distance;
- sorcerer and druid: magic level;
- monk: fist.

**Vessel slices** (3 per domain):

| Domain | Slices |
|---|---|
| Green | 3, 7, 15 |
| Red | 5, 10, 18 |
| Blue | 19, 27, 32 |
| Purple | 22, 30, 34 |

**Spells:** each spell has two slices. One of them full gives grade 1; both full gives grade 2. The effects add up (IOW 234-350, `combat\spells.cpp` 708-720).

| Pair (slices) | Knight | Paladin | Sorcerer | Druid | Monk |
|---|---|---|---|---|---|
| A (6, 21) | Front Sweep. G1: life leech 5%. G2: damage +14% | Sharpshooter. G1: secondary group cooldown −8 s. G2: cooldown −6 s | The focus spells. G1: damage +5%. G2: cooldown and secondary cooldown −4 s | Strong Ice Wave. G1: mana leech 3%. G2: damage +10% | Sweeping Takedown. G1: mana leech 3%. G2: crit damage +25%, crit chance +10% |
| B (8, 24) | Groundshaker. G1: damage +13%. G2: cooldown −2 s | Strong Ethereal Spear. G1: cooldown −2 s. G2: damage +380% (real Tibia's value too; section 2.12) | Magic Shield. G1: shield ×1.25. G2: cooldown −6 s | Mass Healing. G1: healing +4%. G2: larger area | Mass Spirit Mend. G1: healing +8%. G2: larger area |
| C (11, 26) | Chivalrous Challenge. G1: mana −20. G2: +1 target | Divine Dazzle. G1: +1 target. G2: duration +4 s, cooldown −4 s | Sap Strength. G1: larger area. G2: damage reduction +1 | Nature's Embrace. G1: healing +11%. G2: cooldown −10 s | Mystic Repulse. G1: cooldown −4 s. G2: damage +40% |
| D (13, 29) | Intense Wound Cleansing. G1: healing +125%. G2: cooldown −300 s | Swift Foot. G1: secondary cooldown −8 s. G2: cooldown −6 s | Energy Wave. G1: damage +5%. G2: larger area | Terra Wave. G1: damage +7%. G2: life leech 5% | Chained Penance. G1: +1 target. G2: +2 targets |
| E (16, 31) | Fierce Berserk. G1: mana −30. G2: damage +10% | Divine Caldera. G1: mana −20. G2: damage +9% | Great Fire Wave. G1: crit damage +15%, crit chance +10%. G2: damage +5% | Heal Friend. G1: mana −10. G2: healing +6% | Flurry of Blows. G1: life leech 5%. G2: damage +12% |

Notes:
- The sorcerer's "focus spells" are Eternal Winter, Hell's Core, Rage of the Skies and Wrath of Nature (IOW 32-37). Two of them are druid spells: bug 23.
- Spell scripts add their own effects (`DP\scripts\spells\...`).

**The 200-slices' perks:**

| Vocation | Green 200 (slice 1) | Purple 200 (slice 36) |
|---|---|---|
| Knight | **Battle Instinct**: with 5 or more monsters next to you, shielding goes up (its melee part never applies: bug 18) | **Battle Healing**: heals you for each monster you challenge (Challenge, Chivalrous Challenge; `Monster::challengeCreature`), by your shielding, more at low health (corrected in the wheel review, 2026-10-04: it read "when a monster targets you") |
| Paladin | **Positional Tactics**: no monster next to you gives distance +3; otherwise holy and healing magic +3 | **Ballistic Mastery**: bolts give crit damage +10%; arrows ignore 2% of the monster's physical and holy resistance |
| Sorcerer | **Runic Mastery**: 25% chance a rune uses magic level +20% | **Focus Mastery**: after a focus spell, the next damage within 12 s is +35% |
| Druid | **Healing Link**: Nature's Embrace and Heal Friend also heal you for 10% | **Runic Mastery** (as the sorcerer's) |
| Monk | **Guiding Presence**: party mantra sharing | **Sanctuary**: harmony spenders give +2% damage and healing per harmony for 5 s |

### 2.6 Revelation (PW 2676-2864; WDEF 76-80)

**Domain total** = the domain's 9 slices + revelation-mastery points from socketed supreme mods + the number of grade-3 mods.

**Stages**
- 250 points = stage 1, 500 = stage 2, 1,000 = stage 3.
- Each domain at stage 1/2/3 also adds +4/+9/+20 flat damage **and** healing. This adds up across domains and is not shown in any packet.

| Domain | Knight | Paladin | Sorcerer | Druid | Monk |
|---|---|---|---|---|---|
| Green (every vocation) | **Gift of Life**: a killing blow is survived if the overkill is at most 20/25/30% of max HP; you are healed by that %, spell cooldowns drop by 60 s; it can fire again after 30/20/10 h. Bug 2: it never fires again after the first time | same | same | same | same |
| Red | **Executioner's Throw**: +100/125/150% damage on targets at 30% HP or less, bounces 2/3/4 | **Divine Grenade** (bug 21: maybe boosted twice) | **Beam Mastery** (Great Death Beam unlocked) | **Blessing of the Grove**: more healing on hurt targets | **Spiritual Outburst** |
| Purple | **Avatar of Steel** | **Avatar of Light** | **Avatar of Storm** | **Avatar of Nature** | **Avatar of Balance** |
| Blue | **Combat Mastery** (bug 4: the stage counts twice) | **Divine Empowerment** | **Drain Body** (bug 5: one stage high) | **Twin Bursts** (Terra and Ice Burst unlocked) | **Ascetic** |

- **Avatars:** 15 s, cooldown 2 h (−30 min at stage 2 and again at stage 3), damage reduction 5/10/15%, crit chance 100%, crit damage +5/10/15%.
- **Exact numbers per stage:** read PW 2112-2395, 2994-3296 and the spell scripts.

### 2.7 Gems (PW 1121-1501, WG, `DP\libs\functions\gematelier.lua`)

**Items:**

| Vocation | Lesser | Regular | Greater |
|---|---|---|---|
| Knight (guardian) | 44602 | 44603 | 44604 |
| Paladin (marksman) | 44605 | 44606 | 44607 |
| Sorcerer (sage) | 44608 | 44609 | 44610 |
| Druid (mystic) | 44611 | 44612 | 44613 |
| Monk (spiritualist) | 49371 | 49372 | 49373 |

- Lesser fragment 46625; greater fragment 46626.
- OTClient tells gems apart by the appearance flag:
  - `g_things.getThingType(id, ThingCategoryItem):hasSkillWheelGem()`;
  - its quality and vocation ids;
  - the gem's vocation id is the wheel's vocation minus 1.

**Reveal**
- Costs one **carried** gem of that quality (the stash doesn't count) plus gold (the bank is allowed): 125k / 1M / 6M.
- Rolls:
  - the domain at random;
  - mod 1 from 20 basic mods;
  - mod 2 (regular and greater) from 30, never the same as mod 1;
  - the supreme mod (greater) from the vocation's 23.
- The first time a usable wheel opens, the server gives **8 starter gems** (each domain × lesser and regular). They only appear after the next login: bug 7.

**Vessels**
- One per domain. A gem goes only into the vessel of its own domain, with no other unlock rule.
- Resonance = how many of the domain's 3 vessel slices are full:
  - 1 or more: mod 1 works;
  - 2 or more: mod 2 works;
  - 3: the supreme mod works.
- The Standard Client names the stages Sealed (0), Dormant (I), Awakened (II) and Radiant (III).

**Basic mods** (WG 34-226, 710-948; 100 = 1% less damage of that element; grade 0 values):

| Id | Mod | Value |
|---|---|---|
| 0, 1, 2 | Physical / holy / death resistance | +1% |
| 3-6 | Fire / earth / ice / energy resistance | +2% |
| 7 | Holy resistance + death weakness | +1.5% / −1% |
| 8 | Death resistance + holy weakness | +1.5% / −1% |
| 9-14 | Two elements at once | +1% each |
| 15-26 | Element A resistance + element B weakness | +3% / −2% |
| 27, 28, 29 | Mana drain, life drain, both | +3% / +3% / +1.5% each |
| 30 | Mitigation | +5% |
| 31 | Health | K300 / P200 / S100 / D100 / M200 |
| 33-36 | Mana + one element | mana K50 / P150 / S300 / D300 / M100, +1% |
| 37 | Mana | K100 / P300 / S600 / D600 / M200 |
| 38-41 | Health + one element | HP K150 / P100 / S50 / D50 / M100, +1% |
| 44-47 | Capacity + one element | K250 / P200 / S100 / D100 / **M0**, +1% |
| 48 | Capacity | K500 / P400 / S200 / D200 / **M0** |

- Ids 32, 42 and 43 never appear.
- K, P, S, D, M = knight, paladin, sorcerer, druid, monk.

**Supreme mods** (WG 228-702; EN 104-204):
- **For every vocation:**
  - 0: dodge 0.28%;
  - 1: crit damage +2%;
  - 2: life leech +2%;
  - 3: mana leech +0.8%;
  - 4: Ultimate Healing +5% (sorcerer and druid);
  - 5: Gift of Life revelation mastery +150 (Green). Bug 3: it counts twice.
- **Per vocation,** 23 each:
  - avatar cooldown −900 s;
  - spell damage and crit;
  - cooldowns;
  - healing;
  - revelation mastery for Purple, Red and Blue.
- The full list with values is in the server research notes (EN 104-204, WG 228-702). Generate it from the source; don't type it.

**Grades (Fragment Workshop):**
- Canary's grades are 0-3; **show them as I-IV**.
- The value is multiplied by 1.0 / 1.1 / 1.2 / 1.5 and cut to a whole number.
- Cooldown mods don't scale; they add momentum instead (0 / 0.33 / 0.66 / 1).
- A grade belongs to the mod id, for every gem with it.
- Each mod at grade 3 adds 1 point to the wheel **and** to every domain's revelation total.

| Upgrade to | Lesser fragments (basic mods) | Greater fragments (supreme mods) |
|---|---|---|
| II (grade 1) | 2,000,000 gold + 5 | 5,000,000 gold + 5 |
| III (grade 2) | 5,000,000 + 15 | 12,000,000 + 15 |
| IV (grade 3) | 30,000,000 + 30 | 75,000,000 + 30 |

The costs are fixed in code (PW 1477-1501), not in config. The gold may come from the bank; fragments count from inventory plus stash.

**Rotate, lock, destroy:**
- **Rotate:** moves the gem one domain on, for 125k / 250k / 500k by quality.
- **Lock:** free. A locked gem can't be rotated or destroyed (refused silently).
- **Destroy:** free.
  - A lesser gem gives 1-5 lesser fragments, a regular gem 2-10 lesser fragments, a greater gem 1-5 greater fragments.
  - If the player can't carry the fragments: "An error has occurred, please contact your administrator." and the gem stays.
  - After a destroy, later gems' indexes shift down by one.

**Limits:**
- Revealed gems: no limit.
- Gem actions address a gem by a u8, so only the first 256 can be acted on.

**Where gems come from:** a random vocation's gem drops from monsters (`gematelier.lua`, `ondroploot_gem_atelier.lua`) and from boss reward chests (`DP\scripts\systems\reward_chest.lua:125`). Chances per 100,000:

| Gem | Influenced | Fiendish | Archfoe |
|---|---|---|---|
| Lesser | 9,000 | 3,000 | - |
| Regular | - | 3,000 | 9,000 |
| Greater | - | 9,000 | 3,000 |

**Promotion scrolls on our server:**
- **The five scrolls** (43946-43950: abridged +3, basic +5, revised +9, extended +13, advanced +20):
  - Each needs level 51 and can be read once (`DP\scripts\actions\items\wheel_scrolls.lua`; KV `player.<guid>.wheel-of-destiny.scrolls.<name>`).
  - **Nothing drops them yet:** they come from Bakragore's Final Taint, left out until the taint system exists (owner D38).
- **The monk bonus:** monks only, once all 11 shrines are done (storage 49102).

### 2.8 Where it is saved

- **Slices:** table `player_wheeldata`, one blob per player.
- **Everything else:** KV `player.<guid>.wheel-of-destiny.*`: scrolls, starter gems, revealed gems, the socketed gem per domain, mod grades.
- **Presets:** the server keeps none. The Standard Client stores them locally per character (`client\characterdata\<id>\wheelOfDestiny.json`); RubinOT's client does the same. Ours stores them in `g_settings`, like the Helper.

### 2.9 Refusals the player must understand

The server explains almost nothing, so **the window must**.

| Case | What the server does |
|---|---|
| Below level 51, not promoted, no vocation | 0x5F with canUse 0, no text: the window says why, plainly |
| Too fast | "You are exhausted.": wait 1 s after any UI action before saving, 250 ms between gem actions |
| Every Gem Atelier failure (no gem, no gold, locked, no fragments, grade already IV, a full backpack on destroy) | **Silent**: check everything first and say why |
| Bad save | One of the two "Something went wrong" texts above |
| Scroll | "Only a hero of level 51 or above can decipher this scroll." / "You have already deciphered this scroll." / "You have gained N promotion points..." |
| Gift of Life | "That was close! Fortunately, your were saved by the Gift of Life." [sic] |

### 2.10 Bugs in our server's wheel code (read, not run; the engine is off-limits without the owner)

**Fixed 2026-10-03** by our own engine build and datapack overrides (D54, D55): `deploy/canary/fixes/` and
`deploy/server-overrides/`, every row in `deploy/PATCHES.md` "Our own engine build", status in
`deploy/WHEEL-ENGINE-PLAN.md` section 0. This section and 2.1 to 2.9 describe v3.6.1 as released.

| # | Bug | Where | The client's part |
|---|---|---|---|
| 1 | **Security:** Fragment Workshop upgrades use the mod id from the client as an array index without a bounds check, so a modified client can read and write past the arrays (it costs gold and fragments) | PW 1417-1469; arrays PWH 504-505 | Send only mod ids from the grade lists. The engine fix needs the owner |
| 2 | Gift of Life never fires again after the first time | PW 3933-3941; GM 8039 | Show its cooldown from 0x5E |
| 3 | Revelation-mastery supreme mods count twice | WG 254-327 | |
| 4 | Combat Mastery's stage counts twice | PW 2142-2148, 2363-2369 | |
| 5 | Drain Body acts one stage high | PW 2759-2761 | |
| 6 | Destroying a socketed gem keeps its bonus | PW 1196-1254 | Fixed upstream (Canary #4118). The client refuses to dismantle a socketed gem |
| 7 | The 8 starter gems appear only after a relog | PW 1950-1977 | Say so on the first open |
| 8 | Rotating a socketed gem leaves a stale copy | PW 1256-1275, 1286-1297 | The client takes the gem out (save) before rotating |
| 9 | Spells lose their grade-1 effect at grade 2 (Sap Strength loses its area, Divine Dazzle its extra target) | PW 305-352, 907-980 | Fixed upstream (Canary #4117) |
| 10 | Slice 3's neighbour list is wrong | PW 412-428 | Follow the server's list, or saves fail |
| 11 | "Near a temple" means x ±1, y ±10 on any floor; the `options` byte is never enforced | PW 2010-2030 | Keep the add-only rule outside temples |
| 12 | Save checks depend on order; at most 7 passes | PW 1611-1664 | Always send a valid wheel |
| 13 | Losing levels never takes points back: spent points over the available ones wrap around (uint16) and the bonuses stay | PW 891-905 | Show "over the limit" and ask the player to remove points in a temple |
| 14 | Gem actions use a u8 index; socketing uses a u16 | GM 11246; PW 1673 | |
| 15 | Reveal and upgrade take the gold first, so a failed step can lose it; Atelier failures are silent | PW 1131-1139, 1455-1463 | Check everything first |
| 16 | The monk bonus is sent twice (in extraPoints and its own byte) | PW 1521, 1526-1527 | Count it once |
| 17 | A net weakness never adds damage but shows in the absorb lists | PW 4009-4016 | |
| 18 | Battle Instinct's melee part never applies | PL 7317-7318; PW 2895-2899 | |
| 19 | Monk capacity mods are worth 0 but can be rolled | WG 876-938 | Show 0 honestly |
| 20 | The Gift of Life countdown runs outside fights too | PW 3319-3321 | |
| 21 | **Divine Grenade is boosted twice** (confirmed): ×1.3/1.6/2.0 in Lua and +30/60/100% in C++, so ×1.69/2.56/4.00 against real Tibia's ×1.00/1.16/1.32. Its −2 s supreme mod does nothing (the script sets its own cooldown). (Strong Ethereal Spear's +380% is real Tibia's value: not a bug) | `divine_grenade.lua` 10-16, 78-88; GM 8024-8030; PW 3082-3099 | Lua half fixable in the datapack |
| 22 | Cyclopedia units look mixed (wheel dodge, augment cooldowns) | PG 4680-4685; PWH 213; IOW 245 | |
| 23 | Minor | | See below |
| 24 | No server push after a scroll, a level-up, or gold or gems gained | | The window asks again (0x61) when these happen while it is open |

Bug 23, minor issues:
- The sorcerer's focus spells include two druid spells.
- No monk branch for spell durations.
- Points underflow below level 50 (harmless).
- The grade header is sent with no supreme list.
- The drop loop stops early.
- Fragments have no `items.xml` entry.
- The scrolls drop from nothing.

The tracker has the finding (LAUNCH-PLAN.md, "Canary v3.6.1's own Wheel of Destiny code has bugs"). An engine fix or a Canary update is the owner's decision.

### 2.11 Aids for tests (server Lua, `lua\functions\creatures\player\player_functions.cpp`)

**What exists in Lua**
- `player:wheelUnlockScroll(name)`: unlocks a scroll's points.
- `player:revelationStageWOD([name[, set]])`: a revelation perk's stage.
- `player:upgradeSpellsWOD([name[, add]])`: a spell's wheel grade.
- `player:instantSkillWOD(name[, value])`: the 200-slices' perks.
- `player:avatarTimer`, `player:onThinkWheelOfDestiny([force])`.
- `player:getWheelSpellAdditionalArea/Target/Duration(name)`.
- `player:reloadData()`.

**What doesn't:** no Lua sets slice points or gems. So a test sets the wheel up **through the client** (which is what we test anyway), gives gem and fragment items and gold on the server, and reads back:
- stages and spell grades through the functions above;
- max health, mana and capacity;
- item counts;
- `player_wheeldata` after the character logs out.

**Gems live in KV,** and KV is cached while the server runs and written at the server save. A run can't put it back the way it does the database rows (memory otclient-ltc). Use a dedicated test character whose wheel KV may change (the owner is not worried about test characters' progress).

### 2.12 Our server against real Tibia (the 15.11 era)

**Brought to 15.11 on 2026-10-03** by the same build and overrides (plan lists C and D), except the decimals of row 19
and what `deploy/WHEEL-ENGINE-PLAN.md` section E leaves out; the gem limit is 600 (7.1).

A separate research pass checked every number against TibiaWiki's revisions from before the "Vocation Adjustments
2026" (15.25, 16 June 2026) and tibia.com's news. 15.11 was live from 5 August to 21 October 2025. Between 15.11 and
15.25 only three wheel-related things changed:
- 15.12: the monks' Harmony base went from 8% to 7%.
- 15.20: Ballistic Mastery's bow part, and the Task Board shop's 50 points.
- 15.24: a fix to the Task Board points.

**What matches:**
- dedication per point (all five vocations);
- leech, +1 skill and vessel resonance;
- most spell augments, including Strong Ethereal Spear's +380%;
- the 200-slice perks;
- the thresholds 250/500/1,000 and the flat +4/+9/+20;
- Gift of Life's, Executioner's Throw's, the Avatars' and most revelation perks' values;
- reveal and rotate costs;
- the general basic mods;
- 22 of every vocation's 23 supreme mods;
- the grade multipliers;
- the scroll and monk-quest points.

**Differences, most important first** (sources: TibiaWiki oldids and tibia.com news 7071, 7101, 7625, 7913, 7944, 8833):

| # | Difference | Ours | Real (15.11 era) | Where | Fixable in |
|---|---|---|---|---|---|
| 1 | Gift of Life | fires once ever (bug 2); its timer runs outside battle; agony damage triggers it | re-arms; the timer only runs in battle; agony doesn't trigger it | PW 3933-3941, 3319-3321; GM 8037-8049 | C++ |
| 2 | Divine Grenade damage | ×1.69 / 2.56 / 4.00 | ×1.00 / 1.16 / 1.32 | `divine_grenade.lua` 10-16 + GM 8024-8030 | Lua (the script can make up the difference) |
| 3 | Great Fire Wave I crit chance, and Sweeping Takedown's extra | +0.10% (missing ×100) | +10% (Sweeping Takedown has none in real Tibia) | PW 3467, 3478 → `combat.cpp` 2510 | C++ |
| 4 | Combat Mastery | the stage counts twice | stages 1/2/3 | PW 2142-2148, 2363-2369 | C++ |
| 5 | Revelation progress | supreme mastery mods count twice; every grade IV mod adds 1 to **every** domain | mastery once; grade IV only adds a point to spend | WG 254-327; PW 2851 | C++ |
| 6 | Monks | Chained Penance II +1 target; Flurry of Blows II +12%; capacity gem mods 0 | Chained Penance II +18% base damage (since 22 July 2025); Flurry II +15%; capacity mods 250 oz +1% and 500 oz | `chained_penance.lua` 28-35; IOW; WG 876-938 | Chained Penance in Lua; the rest C++ |
| 7 | Sap Strength II | monsters deal −20%; and the larger area is lost at II (bug 9) | −11%, keeping the area | `sap_strength.lua` 11-16; PW 305-352 | the −20% in Lua; the area C++ |
| 8 | Drain Body | mana leech 2/3/4%, and acts one stage high | mana leech 1/2/3%, life leech 3/4/5% | PW 2757-2761; `expose_weakness.lua` 15-19 | partly Lua |
| 9 | Magic Shield augment I | the whole shield ×1.25 | the formula's factors rise (8×magic level + 8.6×level instead of 7× and 7.6×) | `magic_shield.lua` 11-15 | Lua |
| 10 | Vessel matching gem size | missing | +1 damage and healing (lesser in 1 vessel, regular in 2), +2 (greater in 3) | PW 2635-2667 | C++ |
| 11 | Grade cap | missing | a mod can't be upgraded above the grade of the mods before it on the gem | PW 1417-1475 | C++ |
| 12 | Supreme upgrade to grade III | 12,000,000 gold | 12,500,000 | PW 1490-1501 | C++ |
| 13 | Focus Serenity supreme mod | −300 s | −150 s | WG | C++ |
| 14 | Spirit Mend supreme mod | a flat +6% at every grade | 6 / 6.6 / 7.2 / 9% | WG | C++ |
| 15 | Second basic mod pool | includes mitigation, lacks plain death resistance | resistance mods only | PW 56-87 | C++ |
| 16 | Starter gems | 8 with random first mods, visible after a relog | 8 with elemental-resistance mods | PW 1950-1977 | C++ |
| 17 | Revealed gems | no limit (actions reach the first 256) | at most 225 | PW, GM 11246 | C++ (the client can warn at 225) |
| 18 | Net weakness | never raises damage taken | it does | PW 4009-4016 | C++ |
| 19 | Rounding | Groundshaker 13%, Divine Caldera 9%, Terra Wave 7%, Heal Friend 6% (`std::round` of 12.5, 8.5, 6.5, 5.5); supreme grades truncated (5% → 5/5/6/7) | 12.5%, 8.5%, 6.5%, 5.5%; 5/5.5/6/7.5% | IOW 248, 253, 262, 298; WG | C++ |
| 20a | The Way of the Monk quest's 10 points | monks only (`hasCompletedMonkQuest`, PW 2001-2008) | every vocation that completes it (15.00) | PW 2001-2008 | C++ |
| 20 | Small ones | Battle Instinct's melee part never applies; Runic Mastery's level-formula runes get no bonus; Spiritual Outburst chains 6 (real 7); Executioner's Throw may chain one too many (check in game); the dodge mod 0.30/0.33% at II/III (real 0.31/0.34%); momentum mods need a tiered helmet | | PL 7312-7318; `combat.cpp` 39-49; scripts | mixed |

**Still to check in the Standard Client or in game:**
- the monk spells' slice layout after CipSoft moved Chained Penance on 11 June 2025;
- the chain counts of Executioner's Throw and Spiritual Outburst;
- Divine Grenade's exact damage per stage in 15.11;
- Battle Healing's factor;
- the vessel bonus for a regular gem (+1 or +2).

**What this means for the window:**
- It shows what our server **does**; where that differs from real Tibia, nothing claims otherwise.
- The values that come from datapack Lua (rows 2, 6, 7, 8, 9) can be brought to real Tibia's without engine C++, as `deploy/server-overrides` changes with tests.
- The C++ rows need the owner's decision.

### 2.13 Spell icons
OTClient's `modules\gamelib\spells.lua` already lists the wheel and revelation spells with their icon ids (`clientId`) in the spell icon sheet the Helper uses (`/images/game/spells/spell-icons-32x32`):

| Spell | Icon id |
|---|---|
| Avatar of Steel / Nature / Light / Storm / Balance | 148 / 149 / 150 / 151 / 171 |
| Executioner's Throw | 152 |
| Ice Burst / Terra Burst | 153 / 154 |
| Divine Grenade | 155 |
| Great Death Beam | 157 |
| Divine Empowerment | 158 |
| Spiritual Outburst | 183 |

Other perks (dedication, leech, skills, vessels, revelation without a spell) need our own glyphs.

---

## 3. Our client (OTClient 4.1 exe): what Lua can use

The C++ is byte-identical between 4.1 and main for all of this. So a wheel written in Lua alone is possible, and no C++ change is needed.

### Receiving
- **`g_game.onDestinyWheel(...)`** gets 13 arguments: playerId, canView, changeState, vocationId, points, extraPoints, pointInvested[36], usedPromotionScrolls, equipedGems, atelierGems, basicUpgraded, supremeUpgraded, 0.
  - Each atelier gem is `{gemID, locked, gemDomain, gemType, lesserBonus, regularBonus, supremeBonus}`.
  - The grade tables map position to grade.
- **4.1's parser has a bug: write our own (finding in the tracker).**
  - For protocol 1510 and up, it reads one byte our server never sends, then throws away **the rest of the network packet**. Canary batches messages every 10 ms, so a message right after a 0x5F can be lost.
  - It also drops the scrolls' points and the monk byte.
  - Fix: `ProtocolGame.registerOpcode(0x5F, parser)` (`gamelib\protocolgame.lua` 7-15, 49-59). C++ calls Lua's opcode handler first and skips its own when Lua returns true.
    - Read exactly the 2.1 layout with `msg:getU8/16/32`.
    - Then handle the UI in `addEvent`, so a UI error can't make C++ parse the packet a second time.
    - Never read "until empty": `getUnreadSize()` counts the whole network packet, not just this message.
  - `Controller:registerOpcode` unregisters on module unload.
- **Resources:** `g_game.getLocalPlayer():getResourceBalance(type)` and `g_game.onResourcesBalanceChange(value, old, type)`, using `ResourceTypes.*` in `gamelib\const.lua` 440-467.
- **Gift of Life:** `g_game.onPassiveData(current, max, canDecay)`.
- **Wheel stats:** `g_game.requestCharacterInfo(0, 13|14|15)`, answered by `onCyclopediaCharacterOffenceStats`, `...DefenceStats` and `...MiscStats`.
  - Fields: `critChanceWheel`, `critDamageWheel`, `lifeLeechWheel`, `manaLeechWheel`, `flatDamageWheel`, `dodgeWheel`, `defenseWheel`, `mitigationWheel`, `momentumWheel`, `wheelAugments`.
  - Use the defence `dodgeWheel`: the misc one is a fixed 0.09.

### Sending
- **`g_game.openWheel(playerId)`** writes 0x61 with your own creature id.
- **`g_game.sendApplyWheelPoints(slots, green, red, blue, purple)`** writes 0x62 plus one extra 0 byte, which the server ignores.
  - Pass a **dense array 1..36**: holes shift the slots.
  - Pass **65535 for "no gem"**: a missing argument becomes 0, which means gem 0.
- **`g_game.gemAction(action, param, pos)`** writes 0xE7. The param is written as a u16 for actions 0, 2 and 3, while the server reads a u8. That works for indexes up to 255, or send raw.
- **Raw sending:** `OutputMessage.create()` with `addU8/16/32`, then `g_game.getProtocolGame():send(msg)`. Check `g_game.isOnline()` yourself.
- **Never call `g_game.reportRuleViolation`:** it also writes 0xE7, which our server would read as a gem action.

### Building the window in OTClient 4.1 (UI research, from its C++ at tag 4.1 and the release's modules)

**What OTUI and Lua can do**

Images:
- clip (sprite sheets), tint (`image-color`), opacity, rect and offset;
- fixed ratio, smooth, auto-resize, 9-slice, tiling, APNG.
- Tint only multiplies, so it darkens and never brightens.
- `image-smooth` is chosen when the texture **loads**, and it is shared by every widget using that file. Call
  `setImageSmooth` before `setImageSource`, and use one setting per file.

Rotation:
- `rotation:` / `setRotation(deg)` turns the widget and its children around its centre. There is no scale, flip or
  skew.
- The hit test stays the unrotated rectangle.
- The pivot is 0.5-1 px off centre (odd sizes are better).
- Which way positive degrees turn wasn't checked.

**What it can't do**
- **No drawing primitives or draw callbacks.** Every arc and ring is an image.
- **Shaders on widgets exist but don't fit the wheel:** atlas texture coordinates, no custom uniforms, a forced redraw
  20 times a second, and raw-pointer timing.

**Input**
- **Mouse handlers:** `onMousePress/Release(self, pos, button)`, `onMouseMove(self, pos, moved)` and
  `onHoverChange`, all in UI pixels.
- **Hit tests are rectangles only.** Use one transparent hit layer and work out the slice from the angle and radius
  in Lua (`math.atan2`, as the release's joystick does).
- **Hover goes to only the topmost non-phantom widget,** so per-slice hover is worked out in `onMouseMove`.
- **Modifier keys:** `g_keyboard.isShiftPressed/isCtrlPressed/isAltPressed`, always false on phones.

**Android touch** (`androidwindow.cpp`, read from source; test on the emulator)
- A touch is the left button, and there is **no hover**.
- A press held over 500 ms comes back as a **right** release. This is unreliable: finger jitter over 15 px between
  moves counts as a drag. A slow drag can end as a right release, which loses the drop.
- After a long press the pressed widget stays set, so the next tap fires `onClick` twice. **Do actions in
  `onMouseRelease`, with your own record of the press.**
- A second finger makes the pointer jump.
- Tooltips never show while a button is down.
- Double-tap is impractical (a 200 ms window).
- A drag starts after 4 px.

**Scaling**
- The whole UI is drawn into a framebuffer of window size ÷ HUD scale, then stretched with bilinear filtering. So at
  the phones' 1.5x everything is equally soft, and 2x art gains nothing.
- **Draw the art 1:1 at the size it is shown**, with bold shapes (strokes of 2 px or more, no text baked in).
- **Ship 2-3 sizes**, for example about 523, 431 and 361 px, picked from the root's height and again on
  `onGeometryChange`.
- A phone at 1.5x is about 1066x480 UI pixels, so a 522 px wheel doesn't fit; about 360 does.
- `g_ui.displayUI('wheel')` also looks for `wheel.mobile.otui` and `wheel.android.otui` for a phone layout.
- Read the scale with `g_window.getDisplayDensity()`.
- Phone buttons should be at least 36-40 UI pixels.

**Performance**
- **Redraws:** the UI redraws about 10 times a second when idle, and at once after `repaint()`.
- **Image setters** (`setImageSource/Clip/Color/Rect`) **don't** repaint: end each batch with a setter that does
  (opacity, icon, rotation).
- **About 150 widgets is cheap:** create them once on the first open, change only what changed, and use
  `disableUpdateTemporarily()` for bulk work.
- **Keep animations short** (`g_effects.fadeIn/fadeOut/startBlink`, or `scheduleEvent` steps). Avoid APNG, particles
  and shaders on phones.
- **Sheets:** keep them at 2,048 px or less (the atlas size), with 2 px gaps.
- **Debug info:** Ctrl+Alt+D shows the UI's draw time.

**Tooltips**
- The corelib tooltip shows text only (coloured, with `[color=...]`), and only for the hovered widget, never on touch.
- **It can run off the screen at a HUD scale over 1:** it compares UI pixels with physical ones.
- Build our own tooltip card (a phantom panel moved in `onMouseMove`, kept inside `rootWidget:getSize()`), and a fixed
  details card on phones.

**Lists**
- Tabs (`UITabBar`): only the open tab's panel is in the tree, so build the Atelier and Workshop panels on their
  first `onTabChange`.
- Scroll areas scroll with the mouse wheel only: add drag-to-scroll for touch, and ignore the click that ends a drag.
- Reuse rows (`ObjectPool`), page long lists, and debounce filters (`game_stash.lua` shows all three).
- For gems, offer **tap-to-socket as well as drag**.

**The recommended build** (B + A, with C for partly filled slices):
1. `base`: one static picture, S×S.
2. `fill[36]`: one trimmed sprite per slice from a single sheet, coloured by state with `image-color`.
3. `part[36]`: for a partly filled slice, its ring's one sprite rotated into place and clipped from the inner edge.
   An area-to-height table per ring keeps the filled area true to the points.
4. `edge[36]`: an outline or glow sprite. Opacity shows the state: none, "can take points", or hovered/selected.
5. `icon[36]`: a 32 px glyph at the slice's centre point; spell icons come from `spell-icons-32x32` (2.13).
6. `hit`: one transparent layer that works out the slice from the angle and radius.
7. `vessel[4]` and `centre`: real widgets above `hit`.

That is about 150 widgets. All are anchored to the top left of the parent; never anchor two widgets to each other (a
crash).

**The art script** makes, for each size S:
- `base_S.png`;
- `sheet_S.png`;
- `wheel_geometry_S.lua`:
  - per slice: id, ring, quarter, rects, clips, centre point, angles and radii;
  - per ring: the area-to-height table.

**Prototype first, on PC and the emulator:**
- which way rotation turns, and the pivot error;
- how late image changes show without a repaint;
- long press and slow drag on Android;
- how soft 1.5x looks;
- the frame time.

### Keep working
- **The module name `game_wheel` and its `toggle()`.** `game_cyclopedia\tab\character\character.otui:182` calls `modules.game_wheel.toggle()`, and `game_interface\interface.otmod:59` loads it.
- **"Show Wheel" in Inspect:** hide it for other players, since the server refuses (`game_inspect\inspect.lua` 556-562).

### Licence: never use OTClient's own wheel
- `modules/game_wheel` in the OTClient release is under "JP CLIENT — EULA (JP Proprietary License) v1.0" (JP / Elemental, 2025). It forbids sharing, changing and competing products, and covers "assets". The build removes it (`build-ltc.ps1` step 2), and we never open, read or copy it.
- The same commit (OTClient PR #1578) brought images our build still ships, unused: `data/images/game/wheel/*` (607 files) and `data/images/options/button_skillwheeldialog.png`.
- `data/json/SkillwheelStringsJsonLibrary.json` (187 KB, PR #1593, unclear origin) is also unused.
- Remove all three in `build-ltc.ps1` and draw our own art (finding in the tracker).
- Other research may call the OTClient wheel "MIT" or suggest starting from it. That is wrong for the module: only the C++ and the shared Lua are MIT.

---

## 4. How others show it (look, never copy)

### The Standard Client 15.11 (CipSoft, `client\`)

**Window:** one dialog with three tabs: Wheel, Gem Atelier, Fragment Workshop.

**Presets manager:**
- new empty, copy, import from a code or a planner link;
- rename;
- delete (never the last one);
- a maximum count;
- a check that the preset's vocation matches.

**Other parts:**
- a "Copy URL" button that opens the tibia.com planner;
- a hotkey (open own wheel);
- a link from the Cyclopedia character page.

**Texts:** about 305 wheel texts in `bin\client.en.qm`. Their rules are in section 1.

**Art:** `bin\graphics_resources.rcc` has 79 wheel pictures. They show the look but must never be used:
- a 522 px wheel backdrop per vocation;
- revelation art per corner for each stage;
- sockets and markers;
- icon strips for small, medium and large perks and for basic and supreme mods;
- gem pictures for 5 vocations × 4 domains × 3 qualities;
- mod-grade art.

**Data:**
- The slice table (36 × capacity, dedication type, conviction perk per vocation) and the mod values for grades I-IV are inside `client.exe`, and they match Canary.
- **Use the Standard Client as the reference for look and behaviour:** log in on our server with a test account at level 51 or more, promoted, and compare.

### The Standard Client's controls and flows (paraphrased)

Sources: its text file `client\bin\client.en.qm`, read only; the step sizes come from the script of CipSoft's
tibia.com planner (`static.tibia.com/javascripts/wheelofdestiny/wheelofdestinyplanner.min.js`). Check these in the
client itself.

**Opening**
- **Button:** an optional button that lights up while there are unspent points.
- **Hotkey:** a key binding exists, with no default.
- **Inspect:** shows another player's wheel read-only; our server refuses this.
- **Not yet eligible** (below level 51, not promoted, or no Premium): a notice says what is missing and offers a
  **Preview** of the vocation's wheel.

**Layout**
- Tabs: Wheel of Destiny, Gem Atelier, Fragment Workshop.
- **Available Promotion Points**, with a tooltip breaking them down by source.
- A **Selection** panel (the slice clicked) and a separate **Information** panel (the slice under the mouse).
- A **Summary** that shows either all of it added up or grouped by source.
- The **preset bar**: a Current Preset list, Manage Presets, and copy as **Code** or **URL** (a tibia.com planner
  link).
- **Fixed notes:**
  - spell cooldowns never go below half their base;
  - mitigation multiplies, it doesn't add;
  - dedication shows its gain per point.

**Spending points**

| Input | Effect |
|---|---|
| Left click | Selects a slice and shows its details. **It adds no points** |
| Hover | Fills the Information panel |
| +1 / −1 | One point; Shift 10, Ctrl 100, Ctrl+Shift 1,000. Holding repeats after about 0.45 s, then fast |
| +Max / −Max | Fills the slice as far as the points reach, or empties it |
| Right click | Fills the slice. If it is full or there are no points left, it empties it instead (where removing is allowed). Alt 1, Shift 10, Ctrl 100, Ctrl+Shift 1,000 |
| Touch (planner) | Tap selects. A press of 0.5 s or more acts as a right click |

**Rules the texts explain**
- You start from the four centre slices, and a slice takes points only through a full chain to the centre.
- **Adding works anywhere; removing or resetting only in a temple.**
- You can't remove points if that would cut off a filled slice further out.
- Every spell augment appears twice on the wheel: either slice gives bonus I, both give bonus II, shown as two small
  icons.
- The vessels are Sealed, Dormant, Awakened and Radiant (resonance 0-3). Each level turns on one more gem mod.

**Saving**
- Changes wait until saved. Closing with unsaved changes asks first, and so does switching presets.

**Presets**
- New (empty, a copy, or an imported code or planner link), rename, and delete with a confirmation (never the last).
- The list shows each preset's points.
- Switching and editing only for your own wheel, in a temple.
- An import is refused if the code is invalid or for another vocation.
- There is a maximum number of presets; the text file doesn't give it.

**Gem Atelier**
- **Revelation:** shows the gems carried by size. Reveal costs gold and binds the gem.
- **The gem list:**
  - filters by domain (named by position: Top Left, Top Right, Bottom Left, Bottom Right), size and locked;
  - split into pages;
  - clicking a vessel filters the list by its domain.
- **Place in or remove from a vessel:** only in its own domain's vessel.
- **Switch Domain** (a fee, one domain clockwise) and **Dismantle** (asks first, gives fragments) need the gem to be:
  - unlocked;
  - not in a vessel;
  - not the last gem of its domain.
  Vessel changes must be saved first.
- **Mods past the vessel's resonance** show as inactive, with a hint to put more points in.
- **The gem limit:** 90 at the first preview, 225 in 13.30, and **600 since 13.40** (news 7944; TibiaWiki's 225 is
  stale).

**Fragment Workshop**
- The mod list, split into pages, with filters (all, basic, supreme, grade I-IV, in a vessel). Each mod shows how many
  gems carry it.
- Select a mod to see its grades and effects, then Enhance (needs a temple).
- A grade upgrades the mod on every gem. In real Tibia a mod on a gem can't go above the grade of the mods before it
  on that gem (marked with an icon). **Our server has no such cap** (2.12 row 11): show what our server does.

### What players struggle with (forums, Reddit, tibia.com comments)

**1. "Why can't I spend here?" and "why no stage II?"**
- The connected-path rule.
- Paired augment slices sit on opposite sides of the wheel.
- The answers hide in small tooltips.

**2. Not knowing what a build costs.** Players measured the slice sizes themselves, and asked for a level or points
budget and "points needed".

**3. The temple rule:** the top complaint, 2023-2024.
- Some cities have no temple.
- People set the wheel once and never touch it again.

**4. Vessels, resonance and domains.**
- Gems "not working" because their domain has no resonance yet.
- Players needed step-by-step help to socket one.
- CipSoft added, during testing:
  - resonance perks showing their bonus;
  - a locked filter;
  - a clearer selected vessel;
  - click-to-filter vessels.

**5. Paying for nothing:** Fragment Workshop upgrades that never applied because of the grade cap, which players
didn't understand.

**6. Resistances and mitigation multiply,** while players expect them to add.

**7. Presets:** players asked how new level points reach each preset.

**8. Clicks:** players asked for +10/+20, the mouse wheel, and click-and-hold.

**9. Phones:** planners failed; there is no hover and no Shift or Ctrl; and rim slices are too thin for touch.

**10. Learning:** "not very intuitive at first glance". There are no good guides, and even video makers were confused.

**11. Colour:**
- Green and red sit side by side; red-green colour blindness affects about 1 in 12 men.
- Blue against purple is hard too.
- Stages, active and inactive icons, and the grade-cap marker are told apart by colour alone.

**Planners do better with:**
- the build always as a shareable code or link;
- a points-needed and level-budget display;
- separate pinned and hover panels;
- totals with a by-source switch;
- revelation progress in points ("412 of 500 for Stage 2");
- galleries filtered by goal;
- side-by-side comparison;
- long-press on touch.

**None has search or automatic path filling.** That is ours to win.

### Build codes: the official format (decoded and tested on tibia.com's live planner)

**The current "v0" code** (since about December 2023): `<V>0<base64url(raw DEFLATE(48 bytes))>`.

**Its parts:**
- **V** is the vocation letter: K, P, S, D or M.
- **0** is the format version. A code with 1 there is refused.
- **base64url:** `A-Z a-z 0-9 - _`, no `=` padding, **no checksum**.
- **The deflate stream:** raw, with no zlib or gzip header. **Any** valid stream is accepted: a single stored block
  works too (73 characters). CipSoft's tools make 13-62 characters.
- The web planner accepts 3-90 characters of `-_.~a-zA-Z0-9`.

**The 48 bytes:**
- **Bytes 0-35:** the points of each slice, **byte i = our server's slot i+1** (2.2), as u8.
- **Bytes 36-47:** the four vessels in the order Green (top left), Red (top right), Blue (bottom left), Purple
  (bottom right), 3 bytes each: `[basic mod 1, basic mod 2, supreme mod]`.
  - `FF` means none.
  - The quality follows from how many mods there are: `[b1,FF,FF]` lesser, `[b1,b2,FF]` regular, `[b1,b2,s]` greater.
  - The mod ids are **Canary's own enum values**.
- **Not in the code:** grades, locks, which gem it is, level or points, scrolls, the preset name.

**The legacy code** (2023, still accepted):
- 2 letters (`EK`, `RP`, `MS`, `ED`, `EM`) plus 48 base64 characters = the 36 slice bytes, with no gems.
- The planner turns it into v0.
- The 15.11 client's import hint shows one.

**The planner link:** `https://www.tibia.com/community/?subtopic=wheelofdestinyplanner&code=<code>`. This is exactly
the Standard Client's built-in `wheelOfDestinyPlannerDirectUrl`.

**The Standard Client's presets** (`characterdata\<id>\wheelOfDestiny.json`): `{"presets": [{"name": "...",
"exportString": "<code>"}]}`. So a preset is a code: points plus each vessel's mods.

**How the official decoder checks a code** (observed):
- **The whole code is refused** if any slice is over its capacity or can't be reached. It is all or nothing.
- **Bad gems are dropped quietly** (a mod id out of range, or mod 2 without mod 1).
- **A short payload** read the missing gem bytes as 0 (physical resistance gems): always write all 48 bytes.

**Our server is stricter in one place:** slot 3 has no slot 2 among its neighbours (bug 10). So a code the official
planner accepts (`K0Y5iWwsDAMI0BBFK8jRiwgf9IAAA`) would be emptied by our server. **The import must check
reachability with the server's own neighbour lists**, and warn or fix.

**Codes from today's tibia.com planner:**
- They carry over (the capacities haven't changed), but tibia.com shows today's perk values, which differ from our
  15.11-era server.
- Mod ids added after 15.11 should be dropped, as the planner does.

**Building it in our client:**
- **base64url:** OTClient's corelib `base64` takes a custom alphabet (`makeencoder('-','_','=')`). Pad to a multiple
  of 4 before decoding, and strip `=` after encoding.
- **No zlib for Lua:** write our own small inflate (stored, fixed and dynamic blocks) and deflate. A stored block is
  valid; fixed Huffman gives CipSoft-like lengths.
- **Tests compare the decoded bytes, not the strings.**
- **Never reuse CipSoft's compiled codec** (`skillgrid.js` and its WASM, which TibiaPal, TibiaForge and TibiaTrade
  embed). The format is documented here; the code is ours.

**Test codes with known results:**

| Code | Holds |
|---|---|
| `K0Y2AgDP4jAQA` | an empty knight wheel (the same payload with D/P/S/M) |
| `K0Y2BABlwiIFJOA0WQ4T8SAAA` | slots 15=10, 16=20, 21=30, 22=40; on a knight: HP +120, mana +30, cap +50, mitigation 1.50% |
| `K0OzEthYGBYVqKN5BM8TZiwAb-IwEA` | slots 1, 2, 3, 7, 8, 9, 13, 14 and 15 full: Gift of Life stage 3, Top Left vessel resonance III |
| `K0Y2BABkYM2ID8fwQAAA` | slot 15 plus a lesser gem (mod 31) in vessel 0: active |
| `K0Y2BABkYM2MD____l_0MBAA` | the same gem in vessel 1: inactive |
| `D0Y2BAAUbeDEYMIMSQwuCdAqKAxH8kAAA` | a druid with 700 points (slots 16=50, 17=75, 19=50, 22=50, 26=100, 28=75, 29=100, 33=100, 34=100) |
| `EDAAAAAAAAAAAAAAAAAAAAMksAMgAAMgAAAGQAS2QAAABkZAAA` | the same druid build as a legacy code |
| `K0Y2BgYJhmDSS8U4AEgxEDkDIyYkAB8v__q3OI____X_7_fwA` | a knight with 634 points and gems [31], [39,8,23], none, [31] |
| `D0OzEtJWXaiWkp3t4pQMLIyDsFQkJEToBlmRmYmFmYmGUZmFkYAQ` | a full wheel, 4,000 points |
| `K0Y2BABjYM2MB_JAAA` | slot 15 = 60, over capacity: refused |
| `K0O8FAGPxHAgA` | a slice that can't be reached: refused |

**`data/json/SkillwheelStringsJsonLibrary.json`** in our build has the same 10 top-level keys as tibia.com's planner
string file, so it is almost certainly CipSoft's: one more reason to remove it.

### RubinOT ("RTC", their own heavily changed OTClient, `C:\Program Files (x86)\RubinOT 2.0`)

- **A wheel window written in C++,** with presets: manage, rename, delete, import and export codes, and a default preset, saved per character.
- **The other parts:** Gem Atelier, Fragment Workshop, vessel resonance, revelation mastery, a hotkey, and "show wheel" in the Cyclopedia.
- **Extra art:** a menu for wheel, gems and fragments, a summary and progress bars, lock icons, per-vocation backgrounds, and colour-themed revelation backgrounds.
- **Texts:** mostly CipSoft's English texts, with the numbers filled in (250/500/1,000, level 51).
- **Their only wheel rule change found:** VIP gives a 30% shorter cooldown on Gift of Life and the Avatar spell (https://rubinot.com.br/vip).
- **Planner and news:** they had a planner (`rubinot.net/?subtopic=wheelofdestinyplanner`), and their news says the Fragment Workshop and presets work.

### Aurera Global

- **No wheel window in their clients.** Players plan on a website planner (Kylh's open-source planner, LGPL-3, data CC BY-SA, images from CipSoft's files), copy a `!wheel ...` chat command, and paste it in a temple.
- **Pay-for-power extras:** a store "wheel card" (+25 points, up to +300) and roulette gem chests.
- **Player confusion:**
  - gem resistances don't show in the character's stats;
  - resistances stack by multiplying (5% + 5% shows 9.75%) and nothing explains it.

### Gunzodus

- **They use CipSoft's own window** in their repackaged 15.30 Standard Client. Players on their older client swap clients to change the wheel.
- **Complaints:**
  - "Only in a temple" is the most requested change; players want any protection zone.
  - The wheel button was hidden by default in one client.
  - Crashes when opening it.
  - Points that "didn't apply" because the player wasn't in a temple.
  - Nothing explains that wheel life leech only adds to imbuement leech.
- **Liked:** DPS dummies in the temple, to test a build.

### Other planners and wikis worth a look

| Site | What it has |
|---|---|
| TibiaPal planner (https://tibiapal.com/wheel-planner) | Gems and mods; imports official codes |
| Giveria wiki planner (https://wiki.giveria.com/wheel-of-destiny/) | Vessel tiers, hover tooltips, URL sharing |
| IGLA wiki (https://wiki.iglaots.net/categories/wheel-of-destiny) | A clear "changes compared to real Tibia" page |
| TibiaTrade (https://tibiatrade.gg/wheel-of-destiny) | Community presets by vocation, level and hunting ground |
| Tibia Watch | Named saved builds and rule checks |

### Lessons for ours

**For the first release (the UX research's priorities):**

1. **The Standard Client's controls,** for veterans:
   - left click selects;
   - right click fills or empties;
   - +1/−1/+Max/−Max with hold-to-repeat;
   - Alt 1, Shift 10, Ctrl 100, Ctrl+Shift 1,000.

   For touch:
   - tap selects;
   - a 0.5 s long-press acts as the right click;
   - a visible step choice (1 / 10 / 100 / Max) instead of modifier keys;
   - details in a panel, never only on hover.
2. **Draft and Apply:**
   - "unspent X of Y" always shown;
   - a list of pending changes;
   - Apply and Discard, and a question on close;
   - which changes need a temple (removals) and which work anywhere (additions).
3. **Reasons shown in the window, not only in tooltips:**
   - not connected (highlight the missing path);
   - temple needed;
   - slice full;
   - no points left;
   - the vessel too weak.
4. **Path and cost preview:** pick a locked slice to see the cheapest path, the points it needs and the level that
   gives them. Revelation progress reads "412 of 500 for Stage 2".
5. **Paired augments linked:**
   - selecting one slice highlights its twin;
   - say that bonus I needs either slice and bonus II both;
   - a list of the spell augments that highlights their slices.
6. **Search** by spell, perk or stat, highlighting slices, gems and mods.
7. **The summary** shows totals and a by-source view. Every inactive item says why.
8. **Vessels and gems made clear:**
   - each vessel's resonance and how many mods it switches on;
   - each gem's mods as active or inactive.
9. **Domains told apart without colour:**
   - the position name and a glyph each;
   - neighbours of clearly different lightness;
   - a colour-blind palette option (Okabe-Ito: #009E73, #D55E00, #56B4E9, #CC79A7);
   - "Stage 2 of 3" in words.
10. **Presets:**
    - points shown per preset;
    - codes **checked against our 15.11 wheel**: tibia.com's planner follows the live game, which changed the wheel in
      June 2026, so show what doesn't fit instead of failing silently.
11. **The Gem Atelier:**
    - a gem counter;
    - costs on the buttons;
    - the last-gem rule said up front;
    - a confirmation only for dismantling.
12. **The Fragment Workshop:**
    - how many gems carry each mod and how many sit in vessels;
    - the cost against the fragments owned;
    - the next grade's value;
    - the +1 point at grade IV.
13. **Easy to find:**
    - a menu entry;
    - a default key;
    - a badge for unspent points;
    - a three-step first-time tour;
    - "?" help on each tab.
14. **A Preview** for characters who can't use the wheel yet.
15. **Phone layout:**
    - one panel at a time;
    - targets of 44-48 px;
    - a quadrant zoom or a list view for the thin rim slices.

**Later** (tracker ideas):
- a build gallery on our website that opens in the client;
- comparing two presets;
- planning for a target level;
- spending new level points along a saved plan;
- undo and redo.

**Avoid:**
- colour-only, hover-only or modifier-only controls;
- tiny targets;
- purchases that silently do nothing;
- hidden two-step commits;
- walls of text and unexplained short forms.

**From the other servers' players:**

1. **The wheel works in our client itself, on PC and phone.** Both Aurera and Gunzodus frustrate players with clients that can't do it.
2. **Every lock is explained:**
   - not promoted;
   - below level 51;
   - not in a temple (removing points), with real Tibia's rule: outside a temple you may only add new points;
   - a gem that needs a vessel slice;
   - too little gold or too few fragments;
   - a locked gem.
   The wheel button is visible by default.
3. **Points are quick to enter:**
   - left click +1;
   - right click fills or empties;
   - +1 / +10 / max and −1 / −10 / −max with modifier keys or buttons, and on a phone by press-and-hold;
   - "fill the path to here";
   - "show this spell's two slices".
4. **The sources and totals are shown:**
   - Points by source: level, scrolls, monk quest, grade IV mods.
   - Unused points.
   - The summary: dedication totals, conviction perks, each revelation stage with points to the next, vessel resonance and gem bonuses.
   - A tooltip on how resistances stack.
5. **Presets with codes,** ideally the same code format as the Standard Client and tibia.com's planner (check whether it is documented; see section 6).
6. **The data comes from our server's source, generated by a script** like `helper_data.lua`, never typed by hand. A test fails when client and server disagree.
7. **Ship it whole:** the wheel, presets, Gem Atelier and Fragment Workshop together. Gunzodus added parts over two years and players chased every missing one.
8. **Later, for the website:** a planner, the wheel on the character page, and a "differences from real Tibia" table. These are tracker ideas, not part of this chat.

---

## 5. What our build has today

- **The stub:** `deploy/ltc/client/modules/game_wheel/wheel.lua` shows a note, "set your wheel in the Standard Client". The proprietary module is removed in `build-ltc.ps1` step 2.
- **Texts that say the wheel is missing:**
  - `build-ltc.ps1` `default_info` (the login hint "Wheel of Destiny");
  - `deploy/ltc/LICENSES.txt` 36-38;
  - `deploy/ltc/ANDROID.md` 44;
  - the website's Downloads page (`website/plugins/lunaris-client/pages/downloads.php` 91, 98; the website chat owns it);
  - `deploy/CLIENT-PLAN.md` (rows 77-78, section 4 item 1, section 5).
- **Tests that check the stub:**
  - `deploy/ltc/feasibility/feasibility.lua` 149-160 (step "wheel");
  - `deploy/tests/p4_android_apk.ps1` 77-79.
- **D31 and D44:** "Recommended" on the Downloads page moves to the Lunaris Client once the wheel and the self-update pass their tests. Ask the owner when the wheel is done.

---

## 6. Still open (to settle in the chat)

1. **Domain placement and colours on screen.** Check in the Standard Client on our server (inferred: Green top left, Red top right, Blue bottom left, Purple bottom right).
2. **The exact 15.11-era names and descriptions of every perk.**
   - Sources: the Standard Client's texts (look only, write our own words), TibiaWiki's page history from before 15.25, and Canary's own names.
   - **The values always come from our server's source.**
3. **The official preset code format:** decoded and tested (section 4, "Build codes"). Still unknown:
   - what the Standard Client does with a preset whose gems the player doesn't own, or whose points exceed the level
     (check in that client);
   - its maximum number of presets.
4. **The vessel match bonus:** settled. It is +1 damage and healing for lesser in I and regular in II, and +2 for
   greater in III (section 1.1). Canary lacks it (2.12 row 10).
5. **The druid's and monk's C/E augment placement** (section 1.1 ✱): decode the Standard Client's slice table to
   settle it.
6. **On our server, check:**
   - that crushers (`crushers.lua`) turn unrevealed gems into fragments as in real Tibia;
   - whether the jewel NPCs trade fragments (real Tibia sells them at 750,000 and 2,250,000 and buys them at 500 and
     2,500);
   - whether non-monks can do The Way of the Monk quest's shrines.
7. **The owner's decisions:**
   - engine fixes: decided (D54, "Yes, for the wheel"). The chat shows the list and the build plan first;
   - how players get promotion scrolls before the taint system;
   - the temple rule;
   - presets' maximum.

---

## 7. Settled in the wheel chat (2026-10-03)

Checked in this chat: three read-only passes (the Standard Client's own data, every bug in our source, the C++
toolchain) and a prototype run on PC and on the Android emulator. These replace the open points of section 6 where
they differ.

### 7.1 The Standard Client's own wheel data (client 15.11.c9d1cf, read only, nothing copied)

- **The slice table** (`client.exe`, file offset 0x18CA240, 36 records of 11 numbers: capacity, 5 dedications, 5
  convictions in the order knight, paladin, sorcerer, druid, monk) **matches Canary on every capacity, dedication,
  leech, skill, vessel and 200-slice perk, and on every knight, paladin, sorcerer and druid spell pair.** The druid's
  pairs are Canary's (Heal Friend on 16 + 31, Strong Ice Wave on 6 + 21): today's planner layout is 15.25's.
- **The monk's spell pairs are rotated on our server:**

  | Slices | 15.11 client | Canary v3.6.1 |
  |---|---|---|
  | 13 + 29 | Flurry of Blows | Chained Penance |
  | 16 + 31 | Sweeping Takedown | Flurry of Blows |
  | 6 + 21 | Chained Penance | Sweeping Takedown |

  Slices 8 + 24 (Mass Spirit Mend) and 11 + 26 (Mystic Repulse) match. A C++ fix (D54 list).
- **Presets: at most 10** (the client allows a new one below 10; the last one can never be deleted).
- **Placement:** Green top left, Red top right, Blue bottom left, Purple bottom right, confirmed (the vessel perks
  named by position sit on those slices). Revelation thresholds 250 / 500 / 1,000; vessel stages Sealed, Dormant,
  Awakened, Radiant.
- **The ring layout:** five rings of equal width; ring 0 is the whole quarter (one slice), ring 1 two 45° slices, ring
  2 three 30° slices, and **rings 3 and 4 cover only the middle 60° of each quarter** (two 30° slices, then one 60°
  slice). Our window uses this layout (it is how players know the wheel), drawn in our own art.
- **Critical hit chance (settles 2.12 row 3 against 1.1):** the 15.11 client has no "critical hit chance" text for
  spell augments, only "critical extra damage", and Canary's supreme mods already have no crit chance. So in 15.11
  Great Fire Wave I and Sweeping Takedown II give critical extra damage only: the fix removes Canary's stray "+10"
  crit chance (IOW 315, 349; applied as 0.10% and shown as +10% in the Cyclopedia), it does not multiply it.
- **The gem limit is 600** (13.40, news 7944; 2.12 row 17's 225 is stale).

### 7.2 Our source, every bug checked (read only)

Every item of 2.10 and 2.12 is confirmed. New:
- **Bug 12 is exploitable:** a crafted save can keep slices that are not connected, and a slice that fails keeps its
  old points (not 0).
- **Bug 13 is exploitable:** after a level loss the unused points wrap (uint16), so a crafted save can fill the wheel
  past the points available; the bonuses are never recalculated on a level change (`loadPlayerBonusData` returns early
  without resetting when the wheel can't be used).
- **The last gem of a domain can be dismantled** (no check), and gem actions never check level, promotion or Premium.
- **Sorcerers learn Eternal Winter and Wrath of Nature** through the focus spell list (IOW 32-37).
- **Runic Mastery fires about 15% of the time, not 25%** (`normal_random(0, 100) <= 25`).
- **Fragment yields follow a bell curve** (`normal_random`), not an even spread.
- **Gem actions:** our server reads the gem index as one byte; OTClient sends two (its comment says Canary reads two),
  so a gem past the 256th would be the wrong gem. The engine fix reads two bytes when two are sent, one otherwise.
- **The Way of the Monk:** non-monks cannot do the shrines in our datapack (`data-otservbr-global`: only Ambassador
  Manop starts the counter, inside monk-only answers); the 10 points for every vocation need the C++ change and a
  datapack change (the shrine count may start for anyone).
- **Upstream:** Canary #4117 (lower-grade spell effects kept) and #4118 (a dismantled socketed gem leaves its vessel)
  both apply cleanly to our v3.6.1.

### 7.3 The prototype (test only: `deploy/ltc/feasibility/wheel_proto/`)

| Question | Answer (PC and phone alike unless said) |
|---|---|
| Which way does `setRotation` turn? | **Positive degrees turn clockwise.** |
| Where is the pivot? | **The corner of the centre pixel:** `(x + floor((w-1)/2), y + floor((h-1)/2))`, so odd sizes sit 0.5 px off the true centre and even sizes 1 px. Placement formula: want the sprite's centre at C, then pivot P = C - R(θ)·(0.5, 0.5) for odd sizes. Rings assembled from one rotated sprite per ring close seamlessly |
| Rects | `setRect` takes **window coordinates**, not the parent's: the real window anchors its parts to their parent |
| Image changes without a repaint | Shown within 22-41 ms either way, because the screen redraws at 60 fps (login particles, the game map). Still end each batch with a repainting setter (opacity, icon, rotation), as the research says, for a still screen |
| Frame time | 150 extra rotated widgets: about +0.03 ms a frame on PC (0.16-0.2 ms for the whole interface); on the emulator the interface takes about 1.4 ms a frame with 190 widgets, 60 fps |
| 1.5x on the phone | UI 1509 x 720 at 1.5x (Pixel 7 profile, the camera cut-out takes 136 px). 1 px lines look soft but readable: draw 2 px strokes |
| Long press | A still press of 0.8 s (or with under 10 px of jitter) comes back as a **right-button release, no click**; with 20 px of jitter it is an ordinary click. Usable as an extra shortcut (when it fails it only selects); visible step buttons stay the main touch control |
| Click after a long press | **The next tap fires `onClick` twice** (a stale one first): act on `onMouseRelease` with our own press record, never `onClick` |
| Double tap | fires `onDoubleClick` |
| Drag and drop | fast (0.3 s) and slow (2.5 s) drags both dropped on their target (adb swipes; a real finger may pause: keep tap-to-socket) |

**Android updates never refresh the game files:** OTClient 4.1's `AndroidManager::unZipAssetData` unpacks `data.zip`
into `files/game_data` only when `game_data/init.lua` does not exist yet, so an updated APK keeps running the first
install's Lua and data (seen on the emulator: two newer test builds still ran the first one's files). Tracker finding.