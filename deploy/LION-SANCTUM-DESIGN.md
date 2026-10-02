# An Ancient Feud (Grimvale Quest) - the Lion Sanctum

Design for the Lion Sanctum chat (2026-10-02, owner asleep, decisions delegated: every choice made for the owner is
marked **(D-AFn, to confirm)** and listed at the end). Brief: `deploy/LION-SANCTUM-CHAT-PROMPT.md`,
`deploy/LION-SANCTUM-OVERNIGHT-PROMPT.md`.

## Sources

- **CipSoft transcripts** (github.com/s2ward/tibia): `Darashia/Domizian.txt` (every topic and quest step),
  `Edron/Daniel_Steelsoul.txt` ("Lion"). A Skull, Rhargu and Heliodor have empty files there.
- **TibiaWiki EN** "Grimvale Quest/Spoiler" (steps, transcripts of A Skull, Rhargu, Heliodor) and the item pages
  (ids, weights, look texts); its screenshots give five in-game messages word for word (net, shrine twice, petals).
- **TibiaWiki BR** "Grimvale Quest" (through firecrawl): exact places (Pool of Blood 33153,32436,11; Skulls on a
  Stonepile 33200,32443,11, the shrine 33201,32442,11; Blood-stained Pagoda 33204,32432,10; the statue
  33116,32308,12; the shortcut door 33159,32335,11/12), Rhargu's greeting "Grr. Intruder!", Heliodor's "Greetings!",
  the chopping message (its animated screenshot), a separate Quest Log mission "Rhargu's Demand", the night window
  (real time xx:45 to xx:15) and one more message at the end of Domizian's ring speech.
- **The 15.11 client** (CipSoft's own data): NPC places (Domizian 33262,32463,6; Rhargu 33171,32536,12; Heliodor
  33135,32326,12; two "a Skull" at 33164,32492,11 and 33165,32492,11) and Domizian's trade (he buys 18 items).
- **Our map** (`tools/mapaudit`, new `DUMPBOX` mode, renders and a walk check): every place below exists except the
  blood-stained pagoda (created from Lua, D-AF1).

## What the map holds (checked)

| Place | Our map |
|---|---|
| Hyaena Lairs entrance | north of Darashia (33212,32359,7), ramp down at 33222,32353,10 |
| Campfire (pot) for the egg | item 2003 at 33160,32394,11 (TibiaWiki: "Campfire (Pot)"); ovens work too (TibiaWiki item page) |
| Pool of Blood | blood pool with floating bones, 33144-33155,32428-32438,11 |
| Skulls on a Stonepile = the bone shrine | stones 1783-1786 at 33200-33201,32440-32441,11 with a skull (10876) and candles, beside the dragon skeleton (10434-10437) |
| Blood-stained Pagoda | the debris room 33199-33211,32426-32437,10 matches the wiki screenshot, but **the pagoda is missing**: item 34227 "blood pagoda" created at 33204,32431,10 at startup (D-AF1) |
| A Skull | the skull on a stone column (33998) at 33164,32493,11; the two NPC places north of it are free |
| Rhargu | her own cave, 124 squares, z=12, through the hole at 33168,32537,11 (rope back) |
| Phrase door | quest door 5122 at 33124,32261,10 (Lion's Rock side south, the sanctum north) |
| Altar of the ritual | book on the altar 33097,32266,11; the north-east mosaic square 33097,32267,11 in front of it |
| Lion columns | item 33085 at 33092,32314,11 (down) and 33090,32279,12 (up) |
| Statue | "sandstone statue" 34110 at 33116,32307,12 (a lion warrior: TibiaWiki's "Slightly Feline Statue") |
| Boss door | quest door 31570 at 33123,32230,12; the four slabs and boss rooms behind it work already |
| Mosaic to Heliodor | 33120-33121,32310-32311,12 (ringed by flames, next to the statue) |
| Heliodor's room | closed off: 269 squares, no monsters, reached only by the mosaic; its own mosaic 33129-33130,32320-32321,12 |
| Lairs door (shortcut) | quest door 31570 at 33159,32322,12; the Lairs side drops in through a hole at 33159,32335,11 |
| Top of Lion's Rock | lion statue 33085 at 33137,32352,5 -> sanctum ante-room 33117,32252,10 (and back) |
| The stump (TibiaWiki EN spoiler) | missing; dry grass 9821 at 33136,32353,5: tree stump 7958 created there at startup (D-AF15, built 2026-10-02) |

Monsters stand at almost every quest place (werehyaenas in the Lairs, werelions in the sanctum), none in Heliodor's
room, Rhargu's cave or Domizian's house.

## The steps

Stage = `GrimvaleQuest.AncientFeud.Questline` (45154). Lines in quotes are CipSoft's/TibiaWiki's unless marked *ours*.

| Stage | How you get there | What players do next |
|---|---|---|
| 1 | Daniel Steelsoul, Edron: "lion" -> his question -> "yes": "Then please travel to Darashia and search for a man called Domizian..." | go to Domizian |
| 2 | Domizian: "curse" / "were" / "mission" (CipSoft) or "lion" (TibiaWiki): the six-part speech about the werehyaenas | investigate the Hyaena Lairs |
| (2) | walking into the three places sets `PoolOfBlood`, `Stonepile`, `Pagoda` (each a message, *ours*, D-AF2); a Skull, only at night (Tibian 18:00-06:00 = real xx:45-xx:15): "undead" sets `Skull`, "leader" names Rhargu | report to Domizian |
| 3 | Domizian, all four done: "mission" (+ curse, were, lion, undead): "So, the werehyaenas are indeed working together with Drefia's undead..." | find Rhargu |
| (3) | Rhargu: "curse" (EN) / "undead" (BR): her three-part demand and the **empty cask** 33917; Quest Log mission "Rhargu's Demand" (`RhargusDemand` 45159 = 1) | bring the food |
| (3) | **Food**: a haunch of boar 12310; a hard-boiled hydra egg 33947 (hydra egg 4839 used on the pot campfire 2003 or an oven, message *ours*); five lion's manes 9691; the cask with five salted cave rats: a **net** 31489 (Halif, 50 gold) used on a cave rat catches it 1 time in 5 ("You have caught a cave rat." / "The rat slips through the net's holes and escapes.", said by the player, TibiaWiki screenshots), **salt** 33930 (Mugluf, 5 gold) on the cave rat 33946 -> salted cave rat 33916, used on the cask: 33917 -> 33931 -> 33939 -> 33940 -> 33941 -> 33942 (full) | Rhargu |
| 4 | Rhargu: "curse" -> "Do you have my food?" -> "yes": takes the food, gives the **lit torch** 34017 and the **cask with a goblin zombie** 33948 (`RhargusDemand` = 2) | burn the bone shrine |
| 5 | the torch used on the shrine: "You try to burn down the bone shrine but it doesn't catch fire. Maybe holy fire is needed here." (screenshot) | ask Domizian |
| 6 | Domizian: "destroy" / "shrine": the ritual and the phrase | the Lion Sanctum |
| (6) | saying "The sun guides our hearts. The moon guards our dreams" in normal chat next to the sanctum door opens it for good (`AncientFeudDoors` 45150, D-AF10); a lion's mane flower 21389 (picked on Lion's Rock) chopped with a kitchen knife, cleaver, small axe, obsidian knife or a secret agent tool: "You chop the lion mane flower into small pieces." (screenshot) -> chopped petals 34077; the petals used on the torch on the north-east mosaic square in front of the book altar: "You sprinkle the chopped petals into the flame. The torch begins to sparkle." (screenshot) -> **sparkling torch** 34016; anywhere else the petals are lost (message *ours*) | the shrine again |
| 7 | the sparkling torch used on the shrine: "The bone shrine catches fire and you burn it down." (screenshot; CipSoft wrote "und", D-AF8) | Domizian |
| 8 | Domizian: "mission" (+ curse, destroyed): "You destroyed the pact... Please, kill three hundred of those ferocious werehyaenas and their shamans." | kill 300 werehyaenas / shamans; kills since stage 1 count (D-AF11) |
| 9 | Domizian, 300 killed: "kill" / "mission" (+ curse): the reveal, the **Lion Ring** 34080 | the lower sanctum |
| (9) | the lion column, wearing the ring, takes you down (refused without: "You are not worthy to travel by the lion's roar.", the line already in our datapack) | the statue |
| 10 | the statue, first use: message *ours* (BR describes it) and the boss door opens for the character (`BossDoor` 45161) | the four bosses |
| (10) | the four bosses behind the door: a participant on this step always finds the boss's item in the reward chest (D-AF5) | the statue |
| 11 | the statue with Katex' blood 34100, Utua's poison 34101, Yirkas' egg 34102 and Srezz' eye 34103: the items vanish (message *ours*, D-AF6) | the mosaic -> Heliodor |
| 12 | Heliodor: "curse": "Alas, this is a very interesting story..." + achievement **Drama in Darama** | Domizian |
| 13 | Domizian: "mission" (+ curse, lion): "You found Heliodor and told him...": **Lion Mosaic (Mane)** 34217 and **(Head)** 34218; `AncientFeudShortcut` (45151) = 1: the statue on top of Lion's Rock, the Lairs door, the column without the ring; Domizian trades | done |

Between the steps the NPCs repeat the current step's line (D-AF4). After the end Domizian answers "curse" / "king" /
"sanctum" (and "mission") with "My king will consider to pardon me! Thank you again!" (CipSoft).

Lost items: "lost lion ring" (Domizian, from stage 9, when the character has none: the last part of his ring speech,
D-AF3), "lost cask" (Rhargu, while her demand is open and the character has no cask: the third part of her demand),
"lost torch" (Rhargu, after the food, when the character has no lit torch: *ours*). The sparkling torch and the goblin
zombie cask are rewards (TibiaWiki) and stay; the cask animates when used (D-AF16).

## NPCs

| NPC | File | Place | Look | Talk |
|---|---|---|---|---|
| Daniel Steelsoul | `npc/daniel_steelsoul.lua` (+ "lion") | as is | as is | CipSoft's "Lion" question; "yes" starts the quest (no other condition: TibiaWiki's requirements are map-enforced) |
| Domizian | `npc/domizian.lua` (new) | 33262,32463,6 | Sun Priest with its first addon, colours 95/94/0/40 (TibiaWiki's sprite; owner 2026-10-02, was a Citizen: D-AF7) | greeting "Greetings, traveller!", farewell "Farewell.", name, job, daniel, leader, rhargu, special, therianthropes (N3 block, `deploy/n3/ancient_feud.json`), the quest steps and trade in the file |
| Rhargu | `npc/rhargu.lua` (new) | 33171,32536,12 | werehyaena 1300 (dark mane, green skin) | "Grr. Intruder!"; curse / undead, yes, lost cask, lost torch |
| Heliodor | `npc/heliodor.lua` (new) | 33135,32326,12 | werelion 1301, white mane, red cape | "Greetings!"; curse |
| a Skull (two) | `npc/a_skull.lua` (new) | 33164,32492,11 and 33165,32492,11 | invisible (the map's skull column is the look) | only at night: "Greetings, traveller!"; undead; leader |

Farewells nobody recorded stay the engine's default. Domizian buys (client data, `sell` prices): lion's mane 60,
werewolf fur 380, werebadger claws 160, werewolf fangs 180, wereboar hooves 175, wereboar tusks 165, werebadger skull
185, werebear skull 195, werebear fur 185, werewolf amulet 3,000, fur armor 5,000, badger boots 7,500, wereboar
loincloth 1,500, fox paw 100, werefox tail 200, werehyaena nose 220, werehyaena talisman 350, ivory carving 300.

## Storages (free range 45154-45179)

`Storage.Quest.U10_80.GrimvaleQuest`: `AncientFeudDoors` 45150 (now only the sanctum's phrase door),
`AncientFeudShortcut` 45151 (the Lairs door, the top statue, the column without the ring) and the new
`AncientFeud = { Questline 45154, PoolOfBlood 45155, Stonepile 45156, Pagoda 45157, Skull 45158, RhargusDemand 45159,
Kills 45160, BossDoor 45161, Stump 45162 }`. 45163-45179 stay free. Nobody holds 45150/45151 today (no script set them).

## Doors (`startup/tables/door_quest.lua`)

One key per door instead of one key for all three (D-AF12): 33124,32261,10 -> `AncientFeudDoors`; 33123,32230,12 ->
`AncientFeud.BossDoor`; 33159,32322,12 -> `AncientFeudShortcut`. Each entry names its door item (5122, 31570), so a
moved door is logged at startup.

## Kill counter

Werehyaena and werehyaena shaman deaths (death event registered on both types at startup), credited by the Moon
Hunts rule (`MoonHunts.creditedPlayers`: everyone in the damage map, a summon's damage for its master, a party
that really shares experience; staff never). Counts from stage 1 to stage 8, up to 300 (`Kills` 45160). The Quest
Log shows "Killed: n of 300" and the tracker refreshes on each kill.

## Quest Log (`lib/core/quests/catalog/054_grimvale_quest.lua`)

Quest **"Grimvale Quest"** with missions **"An Ancient Feud"** (stage text, the three places and the skull found or
not, the kills, the four boss items) and **"Rhargu's Demand"** (the food list, then done). CipSoft's log text is not
known anywhere: our own plain words (D-AF9).

## Code

- `data-otservbr-global/lib/quests/ancient_feud.lua` (new, `AncientFeud`): ids, stages, night check, chopping,
  kill credit, the boss-item hook, the phrase check, the Quest Log texts.
- `data-otservbr-global/scripts/quests/grimvale/ancient_feud_*.lua` (new): items (net, salt, cask, egg, torches,
  petals, cleaver/small axe, statue, goblin cask), places (investigation zones, mosaics), the phrase, the kill
  counter, the startup (pagoda, death events); `actions_ancient_feud_entrances.lua` rewritten (column with the ring,
  top statue, ways back always open).
- `scripts/lib/register_actions.lua` (kitchen knife and agent tools) and `scripts/actions/tools/skinning.lua`
  (obsidian knife): a lion's mane flower is chopped.
- `data/scripts/systems/reward_chest.lua`: one call to `AncientFeud.addBossItem`.
- `data/items/items.xml`: 34078 (the cask's active state) turns back into 33948 after 3 seconds.
- NPC files, spawns (`world/otservbr-npc.xml`), storages, door table, quest catalog.

## Tests (one bot test per stage, Bot Tester 1)

The bot (level 48 knight, 1,035 health) never stands in a hunting area: the Lairs and sanctum NPCs (a Skull, Rhargu)
are moved for the talk to a quiet square next to the bot and back; places are entered and left within one server
tick (teleport, check, teleport back); kills are made from Lua with the bot as the killer on a creature created next
to it. Heliodor's room has no monsters and is used as it is.

| Test | Covers |
|---|---|
| `af1_start` | Daniel's question; Domizian before/after Daniel, his plain topics (N3 test `n3_ancient_feud`) |
| `af2_investigation` | the three places (zones, stage gate), the pagoda exists, a Skull by day (silent) and night, Domizian's report |
| `af3_rhargu` | demand and cask, lost cask, net (caught/escaped), salt, the five cask states, egg on campfire and oven, food handover, lost torch |
| `af4_ritual` | torch fails, destroy, the phrase (said by GOD's client in chat: `run.ps1 "@say ..."`), every chopping tool, petals right and wrong square, the shrine burns |
| `af5_kills` | the kill counter (bot kills, summon kills, party sharing, cap 300), the ring speech, lost lion ring |
| `af6_sanctum` | the column with and without the ring, the statue, the boss door key, the boss items in the reward loot, hand-in, mosaics, Heliodor |
| `af7_end` | Domizian's reward, trade window and prices, the shortcuts, the goblin cask |
| `af8_full` | the whole quest in one run |

Then: startup 0 warnings, `tools/storage-check.php` 0 missing, `tools/npc-shops.php` 0, `npc-regression.ps1`,
`p3_moon_hunts` (the Werelions hunt's sanctum now opens: door keys checked).

## Decisions made for the owner (delegated 2026-10-01; confirmed by the owner 2026-10-02)

- **D-AF1** The blood-stained pagoda is missing on our map: created from Lua at startup (item 34227 "blood pagoda" at
  33204,32431,10, one square north of TibiaWiki BR's spot, as on TibiaWiki's screenshot).
- **D-AF2** Messages nobody recorded, written short and plain (*ours*, listed below): the three investigation places,
  boiling the egg, petals at the wrong place, the statue (first use, items accepted).
- **D-AF3** NPC lines nobody recorded: Rhargu's answer to "yes" without all the food and her "lost torch" are *ours*;
  "lost cask" reuses her own third demand message, "lost lion ring" the last message of Domizian's ring speech.
- **D-AF4** Between steps the NPCs repeat the current step's CipSoft line; from the ring until Heliodor Domizian
  repeats one message of his ring speech ("This is the reason why I live here in Darashia... Please find Heliodor
  and tell him about the werehyaenas' pact with the undead.").
- **D-AF5** Each boss's item always drops for a participant on the boss step (TibiaWiki: each boss drops it and you
  must take it; its statistics show 4-8% because most kills are repeats); everyone else keeps the 3.9-8.2% chance.
- **D-AF6** The statue takes the four items together (as TibiaWiki describes), not one at a time.
- **D-AF7** Looks: Domizian's picture (a red and white striped shirt) matches no outfit we could find: Citizen in
  white and red; Rhargu a werehyaena, Heliodor a werelion in TibiaWiki's colours; a Skull invisible. **Changed
  2026-10-02 (follow-up chat, owner's pick):** every look type drawn from the 15.11 client and matched against the
  TibiaWiki sprite: it is the Sun Priest (1023) with its first addon (the striped mantle), head 95, body 94, legs 0,
  feet 40 (almost pixel for pixel).
- **D-AF8** CipSoft's "The bone shrine catches fire und you burn it down." is written with "and".
- **D-AF9** Quest Log: "Grimvale Quest" with "An Ancient Feud" and "Rhargu's Demand", our own words, written as
  short paragraphs with blank lines and one-line checklists, like the Moon Hunts' and Vasko's Quest Log texts (the
  client wraps them); the 30-letter lines are for our pop-up windows, and this quest has none.
- **D-AF10** The phrase opens the sanctum door for good, only after Domizian told it (stage 6 on), said in normal chat
  within two squares of the door.
- **D-AF11** Werehyaena kills count from Daniel's "yes" (TibiaWiki: kills before the task count).
- **D-AF12** Three door keys (sanctum door by the phrase, boss door by the statue, Lairs door only at the end).
- **D-AF13** The lion column needs the worn ring during the quest, not after (TibiaWiki BR); the way back up and the
  ante-room statue back to the top of Lion's Rock always work.
- **D-AF14** Domizian trades only after the quest (TibiaWiki); before, "trade" gets no answer.
- **D-AF15** Not built: a "stump" TibiaWiki mentions that gives 5 lion's manes. Its spoiler places it on top of the
  Lion's Rock entrance (about 33136,32353,5), but our map has dry grass there and no page describes it (no "Stump"
  page: no message, no rule for how often).
  **Built our way 2026-10-02 (owner, follow-up chat):** a tree stump (7958, owner's pick) is created at startup on the
  dry grass at 33136,32353,5, west of the arrival square (it blocks only its own square; the way up to the lion statue
  stays open). Using it gives five lion's manes (9691) once per character (`AncientFeud.Stump` 45162), only while
  Rhargu's demand is open; otherwise "The stump is empty." (ours); without the capacity the engine's own refusal.
- **D-AF16** The goblin zombie cask animates when used (TibiaWiki) and turns back after 3 seconds.
- **D-AF17** Domizian's "special" and "therianthropes" answer at any time (CipSoft's list has no stage).
- **D-AF18** A Skull's "undead" line from TibiaWiki EN ("the werehyaena leader"; BR has "a werehyaena shaman"),
  because the EN chain goes on with "leader".
- **D-AF19** Keywords: CipSoft's per step, plus TibiaWiki's ("lion" at Domizian, "undead" at Rhargu, "destroyed").
- **D-AF20** Domizian's ring speech ends where CipSoft's file ends ("...Then you will reach the lower part."); TibiaWiki
  BR's version adds "Be warned, though. My brothers and sisters will attack you as they don't tolerate anyone inside
  the sanctum who is not a werelion and thus worthy to dwell there." (not used; one line to add if the owner wants it).

## Lines written by us (approved by the owner 2026-10-02)

| Where | Line |
|---|---|
| Pool of Blood (walking in) | "You found the pool of blood." |
| Skulls on a Stonepile | "You found the skulls on a stonepile." |
| Blood-stained Pagoda | "You found the blood-stained pagoda." |
| Hydra egg on the campfire/oven | "You boil the hydra egg." |
| Petals anywhere but the altar | "This is not the right place. The petals are lost." |
| Statue, first use (and without the four items) | "You have to prove that you are worthy of an audience with Heliodor." |
| Statue, the four items | "The items vanish. Walk over the mosaic to meet Heliodor." |
| Rhargu, "yes" without all the food | "Grr. That's not all my food!" |
| Rhargu, "lost torch" | "Grr. Here, another torch." |
| The stump, five lion's manes (2026-10-02, owner) | "You find five lion's manes." |
| The stump, otherwise | "The stump is empty." |

The Quest Log texts are ours too (D-AF9; "/" = a new paragraph, `ancient_feud.lua` `questLog`/`demandLog`):

| Step | "An Ancient Feud" |
|---|---|
| 1 | Daniel Steelsoul heard that the curse has spread to the Darama Desert. / Find his friend Domizian. He lives in a house at the harbour of Darashia. |
| 2 | Domizian fears that the werehyaenas made a pact with the undead of Drefia. / Investigate their lairs north of Darashia, at a large standing stone. A talking skull there speaks only at night. / Pool of blood, Skulls on a stonepile, Blood-stained pagoda: found or not yet; Talking skull: heard or not yet / (all four:) Tell Domizian what you found. |
| 3 | The werehyaenas work together with the undead. Domizian asks you to find a way to stop this. / Their leader Rhargu lives in her own cave deep down in the lairs. |
| 4 | Rhargu gave you a torch made of sandalwood. / Burn down the bone shrine at the dragon skeleton in the lairs with it. |
| 5 | The bone shrine did not catch fire. Maybe holy fire is needed. / Ask Domizian how to destroy it. |
| 6 | Bless the torch's fire in the werelions' sanctum below the Lion's Rock. Its door opens with the phrase: 'The sun guides our hearts. The moon guards our dreams.' / Chop a lion's mane flower into petals and sprinkle them into the flame, standing at the altar in the room with the mosaic of a sun and a moon. / Then burn down the bone shrine. |
| 7 | You burnt down the bone shrine. The pact with the undead is broken. / Tell Domizian. |
| 8 | Domizian asks you to kill three hundred werehyaenas and werehyaena shamans. / Killed: n of 300. / (at 300:) Tell Domizian. |
| 9 | Domizian is a werelion. Heliodor, the werelions' king, exiled him. Find Heliodor in the lower part of the sanctum and tell him about the werehyaenas' pact with the undead. / Wear the Lion Ring and use the lion column in the south-west of the sanctum's upper floor. Down there, use the lion statue in the south-east. |
| 10 | Prove that you are worthy of an audience with Heliodor: defeat the four beasts behind the door in the north of the lower sanctum and bring their items to the statue. / Katex' blood, Srezz' eye, Utua's poison, Yirkas' egg: yes or no |
| 11 | The statue took the four items. / Walk over the mosaic next to it to meet Heliodor and tell him about the pact. |
| 12 | Heliodor will consider pardoning Domizian. / Tell Domizian in Darashia. |
| 13 | Heliodor will consider pardoning Domizian. / Domizian trades with you now. The statue on top of the Lion's Rock and the door from the Hyaena Lairs lead to the sanctum. |
| "Rhargu's Demand" | Rhargu wants food: / A haunch of boar, A hard-boiled hydra egg, Five lion's manes, The cask with five salted cave rats: yes or no / Boil a hydra egg on a campfire or an oven. Catch cave rats with a net, salt them and put them into the cask. Halif sells nets and Mugluf salt, both in Darashia. (done:) You brought Rhargu her food. |

## Findings (to the tracker)

- Daniel Steelsoul lacks the rest of his CipSoft talk and The Curse Spreads missions ("curse", "moon", "were",
  Maeryn, Grimvale...): N4. **Follow-up chat 2026-10-02:** his 42 plain topics added (N3 block, CipSoft's
  transcript, his greeting as CipSoft's); The Curse Spreads stays N4.
- The four bosses: 10 hours between fights here, TibiaWiki BR says 20 hours: check. **Done 2026-10-02 (owner): 20
  hours** (TibiaWiki EN and BR; Canary and Crystal Server had 10).
- Halif, Mugluf and Asima also have a second spawn far outside the world (N2 follow-up (8)).

## Follow-up chat (2026-10-02)

- The level 8/9 engine quirk that drifted Bot Tester 2: `LevelStats` guard (PATCHES row), `p3_moon_hunts` restores
  the stats itself.
- One real boss kill end to end (`af11_boss_kill`): Yirkas through its slab and room, the egg added by the D-AF5
  rule in the reward chest, the statue takes it.
- The talking skulls at the real night and day (`af12_skull_clock`).
- Domizian's look (D-AF7 changed) and the stump (D-AF15 built).
- The owner's playtest guide: `deploy/LION-SANCTUM-PLAYTEST.md`.
