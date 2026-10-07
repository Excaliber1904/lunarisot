# The Travelling Trader Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-C2 |
| Chat, date | quest lane 2, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems |
| Walkthrough test | `deploy/tests/tt_full.lua` (139 checks), `tt_places.lua`, the door chain `tt_door_setup` ... `tt_door_check` (through GOD's real client); in `deploy/tests/quest-regression.ps1` as `tt` |
| Commit | see the register row |

## The Quest in Short

Rashid, a travelling trader from Ankrahmun, stands in another city every day. He buys only from recognised traders,
and a week of missions makes the player one: each mission belongs to one day and city (you must start on a Monday,
after the server save), each delivery waits until his next day. At the end he declares the player a recognised
trader: his trade window opens for good and the achievement Recognised Trader. Premium; no level (50+ recommended).

## Missions

| # | Day, place (Rashid) | Starts with | Done when |
|---|---|---|---|
| 1 | Monday, Svargrond (Dankwart's tavern) | "mission", "yes", "yes" | a deer trophy delivered ("mission", "yes") |
| 2 | Tuesday, Liberty Bay (Lyonel's tavern) | "mission", "yes", "yes" | Willard (Edron) "package for Rashid", "yes"; Snake Eye (Outlaw Camp) "package for Rashid"; the heavy package (600 oz) from the box behind the sealed door; delivered |
| 3 | Wednesday, Port Hope (Clyde's tavern) | "mission", "yes", "yes" | scarab cheese from Miraia (Darashia, "scarab cheese", "yes", 100 gold), carried to Port Hope on foot within 30 minutes, delivered |
| 4 | Thursday, Ankrahmun (Arito's tavern, above the post office) | "mission", "yes", "yes" | the fine vase from Briasol (Ab'Dendriel, "fine vase", "yes", 1,000 gold), never moved, delivered |
| 5 | Friday, Darashia (Miraia's tavern) | "mission", "yes", "yes" | Uzgod (Kazordoon): "crimson sword", "forge", "no", "no", "no", "yes" with 3 iron ores and 250 gold: a good crimson sword, delivered |
| 6 | Saturday, Edron (Mirabell's tavern, above the depot) | "mission", "yes", "yes" | a goldfish bowl delivered |
| 7 | Sunday, Carlin (the depot, one floor up) | "mission" | declared a recognised trader |

## NPCs and Keywords

Rashid's lines: TibiaWiki "The Travelling Trader Quest/Spoiler" (revision 1113621, 2025-07-25: before 15.12) and
CipSoft's transcript (s2ward `Svargrond/Rashid.txt`). Copies of the transcripts used: scratch, not in git; every line in
`npc/rashid.lua` was copied from them.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Rashid | the day's place (lib/quests/the_travelling_trader.lua) | greeting "Ah, a customer! Be greeted, Player!"; "job"/"customer"; "name"; "trade"/"sell"/"offer(s)" -> "Of course, old friend. You can also browse only armor, legs, shields, helmets, boots, weapons, jewelry or miscellaneous stuff." (a recognised trader) or "Sorry, but you do not belong to my exclusive customers. ..."; "stuff"/"equipment"/"ware"/"quality"; "buy"; the cities (Ankrahmun "My beloved hometown! ..."; Senja, Folda, Vega, Greenshore, Northport "Um... I don't think so."); "king"; "time"; "mission" on a day with nothing to do -> "I'm not in the mood to talk about that right now. Come find me on another day." (CipSoft) | the missions' lines: TibiaWiki |
| Willard | 33214,31793,6 | "package for Rashid" -> "Oooh, damn, I completely forgot about that. ..." "yes" -> "Thank you, I appreciate it. Don't forget to mention the package to Snake." (TW) | mission 2 at 1 or 2 -> 2 |
| Snake Eye | 32657,32189,8 | "package for Rashid" -> "So you're the delivery boy? ..." (TW); afterwards "I've done my part in this business. Go away." (CipSoft) | mission 2 at 2 -> 3; the sealed door opens for the player |
| Miraia | 33238,32482,7 | "scarab cheese" -> "Let me cover my nose before I get this for you... Would you REALLY like to buy scarab cheese for 100 gold?" "yes" -> "Here it is." (TW) | mission 3 at 1 (or 2: another cheese) |
| Briasol | 32636,31667,8 | "fine vase" -> "Rashid sent you, I suppose. ..." (3 messages) "yes" -> "Here you are." (TW) | mission 4 at 1 (or 2: another vase) |
| Uzgod | 32664,31894,9 | "crimson sword" -> "Me don't sell crimson sword."; "forge"; "no" x3; "yes" (TW); "yes" at the 300-gold offer -> "Uhm. Ok, me do this... cheap just like you wanted it <ploing>... here you have it!" (TW) | mission 5 at 1 -> 2 (the cheap notchy sword 860 leaves it at 1) |

## Quest Log

Real Tibia lists this quest under **Friends and Traders** (TibiaWiki's infobox "log", and the "Friends and Traders"
article). CipSoft's texts are not known. Ours (owner, 2026-10-07: keep it a quest of its own until a source shows
CipSoft's texts and layout; LAUNCH-PLAN finding (72)): `catalog/027_the_travelling_trader_quest.lua`, rewritten in
CipSoft's style (what to do next, where, which day), marked ours.

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Deer trophy | 7397 | | | mission 1 |
| The Outlaw Camp's sealed door | 1642/1643 | 32660,32192,8 | quest door, action id = Storage TheTravellingTrader.OutlawCampDoor (41497), set at startup (`door_quest.lua`) | opens for the player Snake Eye sent; one square behind it |
| The box with the package | 2472 | 32661,32192,8 | aid 2001, uid 3020 (`quest_system2.lua`) | heavy package 145 (600 oz) at mission 2 = 3 -> 4 |
| Scarab cheese | 169 | | | rots in 30 minutes into mouldy cheese 3120 (items.xml); Miraia marks it for the buyer |
| Fine vase | 227 | | | breaks into broken pottery 3113 when moved (TibiaWiki "Fine Vase", "Trembling Effect" = effect 10) |
| Crimson sword | 7385 (good), 860 (Uzgod's cheap "notchy" one) | | | mission 5 |
| Goldfish bowl | 5929 | | | mission 6 |

## Creatures and Bosses

None to kill. On the way: smugglers (deer trophy), wild warriors and bandits (Outlaw Camp), nomads and Tiquanda's
creatures (the walk to Port Hope), dwarves/geo-elementals (iron ores), quara (a goldfish).

## Rewards

Rashid's trade (he buys about 150 kinds of rare wares) and the achievement Recognised Trader (grade 1, 3 points).
Just in Time (grade 1, 1 point) with The Explorer Society's Ice Delivery, in either order (lane 1's
`ExplorerSociety.checkJustInTime`, called at the cheese's delivery).

## Gates and Timers

Premium. Each mission only on its day; Rashid's day changes at the server save (06:05 here: globalServerSaveTime plus
5 minutes of warnings). The cheese rots in 30 minutes.

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Travelling Trader Quest/Spoiler" | 1113621, 2025-07-25 (the 2026-01-31 revision only rewords) | every mission line, places, rules |
| TibiaWiki "The Travelling Trader Quest" | 842933, 2021-05-26 | log (Friends and Traders), premium, rewards |
| TibiaWiki "Rashid", "Rashid/Transcripts" | 2025-04-04, 2013-06-16 | his places (two Edron squares given), his topics |
| CipSoft transcripts (s2ward: Rashid, Willard, Snake Eye, Miraia, Briasol, Uzgod) | HEAD 2026-10 (stale since 2024-10) | his topics, the wrong-day line, Snake Eye's after-line |
| TibiaWiki BR "The Travelling Trader Quest" | 2026-10-07 | second opinion: no ships, no parcel |
| TibiaWiki "Updates/9.86" | | the cheese may go through the terramite cave (a walking route) |
| TibiaWiki item pages (Fine Vase, Scarab Cheese, Heavy Package, Mouldy Cheese, Broken Pottery, Crimson Sword (Uzgod), Trembling Effect), achievements | 2021-2025 | ids, weights, the vase rule |
| Crystal Server 4.1.7 | | read only: its captains' cheese lines have no source we could find; not used |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| A player who took the package was shut in the one-square room for good: the custom door (aid 1108) opened only at mission 2 = 3 | `scripts/quests/the_travelling_trader/actions_outlaw_camp_door.lua`, `startup/tables/item.lua` | fixed: a quest door with its own key (Snake Eye), `tt_door_*` (failed on the old code) |
| Rashid's day changed at midnight (the spawn moved him at 00:01, the missions read `os.date("%A")`) | `scripts/globalevents/spawn/rashid.lua`, `npc/rashid.lua` | fixed: at the server save, `TravellingTrader.weekday` (`tt_places`) |
| Rashid gave 1,000 gold at the vase mission (no source) | `npc/rashid.lua` | removed |
| "mission" on a day with nothing to do: silence | `npc/rashid.lua` | CipSoft's line |
| Rashid lacked CipSoft's topics ("customer", wares, "buy", Ankrahmun (ours had "desert"), Folda), "sell"/"offer" opened nothing, the trade's line was OTServBR's | `npc/rashid.lua` | fixed |
| Typos in his lines ("tome", "cruicial", trailing spaces) and an addition to the declaration ("just ask me for a {trade}") | `npc/rashid.lua` | TibiaWiki's text |
| Willard: each "yes" added one, so asking him twice skipped Snake Eye | `npc/willard.lua` | fixed |
| Snake Eye answered before Willard and said nothing afterwards | `npc/snake_eye.lua` | fixed: after Willard; CipSoft's after-line |
| Miraia's "scarab cheese" question was set for everyone: "yes" sold the cheese and set mission 3 to 2 before Rashid asked or after it was done (the mission went backwards); the cheese was given before the payment | `npc/miraia.lua` | fixed |
| Briasol sold no second vase after the first broke; "Here it is."; the vase given before the payment | `npc/briasol.lua` | fixed |
| The fine vase never broke | | built: `scripts/quests/the_travelling_trader/moved_items.lua` (only Briasol's vases: The Thieves Guild Quest hands out the same item id) |
| Boats took the cheese; parcels and the Temple Teleport too | | built (owner, 2026-10-07: "Captains refuse"): `StdModule.travel` refuses (Karith, who has his own passages, with The Postman Missions' commit), Miraia's mark; a parcel (also a bag put into one), the Store's Temple Teleport, the temple teleport scroll and the Adventurers' Guild's way home remove it |
| The spawn's log and Discord text said "Svarground" | `scripts/globalevents/spawn/rashid.lua` | fixed |
| Quest Log texts with grammar errors ("Rashid have ordered", "has declare", "..") | catalog 027 | rewritten (ours) |
| Uzgod gives nothing for "yes" to his 300-gold offer (TW: the cheap one is the notchy sword 860) | `npc/uzgod.lua` | fixed after lane 1's P0-D commit 32d115f9 (agreed by message): 300 gold, the notchy sword, mission 5 stays open |
| Review (2026-10-07), fixed: the day turned an hour off on the two daylight-saving Sundays (seconds since midnight); Rashid took an unmarked vase (The Thieves Guild's) when the player carried both; a character that met Snake Eye before this fix had no door key; the spawn's move also ran on a save that shuts the server down | lib, `npc/rashid.lua`, `npc/snake_eye.lua`, the spawn | fixed: local clock time (`tt_places` checks 2027-03-14 and 2027-11-07), `TravellingTrader.carriedVase`, Snake Eye gives the key, the move skipped when `globalServerSaveShutdown` is on |

## Open Questions

- **Lines of ours** (approved by the owner, 2026-10-07: D-C2.3): every captain's "Phew! What is that stench? I won't take you anywhere with that
  cheese!"; Rashid's "This cheese didn't come here the way I asked. Get another one from Miraia and carry it here
  yourself."; the seven Quest Log missions' texts.
- Rashid's answer to "mission" after the quest (we give the wrong-day line) and to "yes" without the item (silence):
  no source.
- Miraia's "Oh the last cheese molded? ..." (her offer of a second cheese) is OTServBR's; no source.
- How CipSoft checks the cheese's route is unknown; the 9.86 note suggests checks along the walking route. Ours
  covers what TibiaWiki names (ships, parcels, the temple teleport).
- Rashid's Edron square: TibiaWiki gives two (33174,31801,6 by Mirabell's counter, 33170,31810,6 in the hall); ours
  33166,31810,6 in the hall.
- The Thieves Guild Quest's vase is the same item id (227); TibiaWiki says a "valuable vase" looks the same: its batch.
- Recorded, not fixed (LAUNCH-PLAN, P0-C2): the vase breaks when a move is tried and refused, and not when it moves
  inside a moved bag or by trade; A Ghostly Sage and Eremo (Eremo's file is another chat's work in progress) and the
  transports outside `StdModule.travel` (Appaloosa, Palomino, Iskan, Captain Haba, Jack Fate's Goroma route) still take
  the cheese; a character who dies and is sent to the temple keeps it good.
