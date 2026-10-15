# How CipSoft Designs Quests and Writes NPCs (research for LunarisOT's custom quests)

Research only, 2026-10-04. Nothing in the repo was changed. This file is the reference for anyone who designs or
reviews a custom quest, NPC or quest text for LunarisOT. The goal is content that a veteran Tibian would take for
CipSoft's own work.

**Copyright.** CipSoft's text is described in my own words. Direct quotes are marked, kept under 15 words and few
(about ten in the whole file, most in section 3.7), only where the exact wording teaches something. Never paste
CipSoft lines into our custom quests: write new ones in the same style.

## 0. Sources

- **CipSoft NPC transcripts** (github.com/s2ward/tibia, `data/npcs/text/<City>/<Name>.txt`, fetched 2026-10-04,
  30 files): Captain Bluebear, King Tibianus, Quentin, Henricus, Frodo, Grof the Guard, Partos (Thais); Uzgod, Kevin
  Postner, Emperor Kruzak, the Riddler, Grumpy Stone, Lokur (Kazordoon); Elathriel, Shiriel, Eroth (Ab'Dendriel);
  Rafzan, Norman the Foreman, Odemara (Venore); Spectulus, Telas (Edron); Palimuth (Yalahar); Captain Waverider,
  Theodore Loveless (Liberty Bay); Queen Eloise, Tired Tree (Carlin); Mazarius (Darashia); Tothdral (Ankrahmun);
  Captain Haba (Svargrond); Lorek (Port Hope). Saved in the scratch folder `research/npcs/`.
- **TibiaWiki** (MediaWiki API, 2026-10-04): the main pages and "/Spoiler" pages of Annihilator, Inquisition, Pits
  of Inferno, Demon Oak, Postman Missions, Wrath of the Emperor, In Service of Yalahar, Children of the Revolution,
  Hidden City of Beregar, Dream Courts, Soul War, Primal Ordeal, Rotten Blood, Paradox Tower, Desert Dungeon, Ape City,
  Explorer Society, Killing in the Name of..., Secret Library, Queen of the Banshees, Shattered Isles, Threatened
  Dreams, Unnatural Selection, Rookie Guard, Venore Daily Tasks, Kilmaresh, A Pirate's Tail, Twenty Miles Beneath the
  Sea; the pages Quest Log, Repeatable Tasks, Lever Bosses, Boss Cooldowns, Bosses, NPCs Channel, Transcripts,
  Keyword, Server Log Channel, World Changes, Gate of Expertise, Door (Sealed), Reward Chest, Cyclopedia (Titles),
  Mounts, 469, the transcripts of Zalamon, Tehlim, Benjamin, Hairycles, Oldrak, and item/achievement pages (Holy Icon,
  Marked Crate, Wrinkled Parchment, Old Parchment, Annihilation Bear, Hallowed Axe, Annihilator, Archpostman,
  Ruthless, Herbicide, Beware of the Bonelords). Saved in `research/wiki/`.
- **Player opinion** (firecrawl search excerpts; Reddit pages themselves are blocked): r/TibiaMMO threads on the
  most annoying quests and on access quests, a TibiaQA thread on the most emblematic quest.
- **Our repo**: `deploy/LION-SANCTUM-DESIGN.md` (An Ancient Feud), `deploy/quests/*.md`, the Quest Log catalog
  `server/data-otservbr-global/lib/core/quests/catalog/`, the NPC files (`MESSAGE_WALKAWAY` and friends), the boss
  lever library `server/data/libs/functions/boss_lever.lua`, the quest chest scripts.
- **Limits.** CipSoft's real Quest Log mission texts are almost never recorded anywhere (TibiaWiki has none; our
  catalog holds OTServBR's reconstructions). Section 4.1 therefore describes the pattern, not exact texts.

---

## 1. Quest Structure Taxonomy

Typical numbers are for real Tibia (rates 1x). "Length" is the time an informed player needs.

| # | Type | Canonical examples | Typical level | Length | Reward shape |
|---|---|---|---|---|---|
| 1 | Access quest | In Service of Yalahar (gates, inner city), Wrath of the Emperor (Razachai), Hidden City of Beregar (mines), Bigfoot's Burden (Warzones, gnome teleports) | 40-250 | 2 h to several days | A door, teleport, NPC or hunting ground opens for good |
| 2 | Mission chain (Quest Log missions) | Inquisition (7 missions), In Service of Yalahar (10), Wrath of the Emperor (8), Children of the Revolution (5), Primal Ordeal (8) | 60-250 | 1-5 evenings | Outfit or addon, choose-one item, access, achievement |
| 3 | Fetch and delivery | Postman Missions (10 missions, 5 ranks), Explorer Society (rank missions), outfit/addon item lists | 0-80 | 2-10 h, spread out | Ranks, convenience (cheaper parcels and boats, teleports), hat/horn, achievement |
| 4 | Kill task | Killing in the Name of... (Grizzly Adams), Rafzan's and Norman's dailies, An Ancient Feud (300 werehyaenas) | any | 1-20 h | Experience, gold, task points/ranks, a boss fight, a key item (Holy Icon for 6,666 demons) |
| 5 | Puzzle | Levers: Pits of Inferno; switchplates and statues: Paradox Tower treasure room, Desert Dungeon (one plate per vocation); riddles: the Riddler's three seals; item combination: An Ancient Feud (petals into the torch at the altar); the 469 language (Hellgate Library) | 20-150 | minutes to never | The way on; the 469 books reward nothing but bragging rights |
| 6 | Timed, stealth, escort, defense | Explorer Society Ice Delivery (the icicle melts), Shattered Isles (the sheep's body rots), Wrath of the Emperor (sneaking in a marked crate past observation slits), Yalahar Final Battle (waves), Annihilator (survive 6 angry demons) | 20-130 | 5-30 min per attempt | Progress; failure resets the step, rarely the quest |
| 7 | Exploration secret | Desert Dungeon (hidden platform), Demon Oak grave "Yesim Adeit", Measuring Tibia, 469, the Paradox Tower key guarded by a plant | any | open | Small treasure, achievement, lore, a story to tell |
| 8 | Boss room (lever + cooldown) | the Inquisition's Demon Forge bosses, Dream Courts bosses, Soul War shards, An Ancient Feud's four beasts | 100-800 | 10-30 min per fight | Reward Container per participant, quest items, Bosstiary |
| 9 | Reward chest, choose one | Annihilator (1 of 4), Demon Oak (1 of 4), Inquisition (1 of 10), Yalahar (1 of 4), Wrath of the Emperor (1 of 4), Pits of Inferno (1 of 3 + fixed chests), Paradox Tower (up to 2 of 4) | quest level | one visit | One item per character, forever |
| 10 | Daily/weekly repeatable | Goblin Merchant (6 tasks), Venore Daily Tasks, Children of the Revolution (2 daily + 1 weekly), Bigfoot's Burden, Unnatural Selection | any | 10-60 min | Experience, gold, tokens, slow achievements (500 tasks) |
| 11 | World change | Twenty Miles Beneath the Sea (3,000 sea serpent kills wake the Fire-Feathered Serpent), War Against the Hive, the Demon War, Mummy's Curse; Guide NPCs report progress | any | server-wide, hours to weeks | A new area, boss or bonus for everyone on the world |
| 12 | Cosmetic and title rewards | Demon outfit (Annihilator) and its addon (Demon Oak), Demon Hunter (Inquisition), Ripptor mount (Primal Ordeal hazard), achievements (Ruthless, Herbicide, Archpostman), Cyclopedia titles | any | follows the quest | Visible prestige; no economy impact |

### 1.1 Access quests

- **What:** a chain whose real prize is a place (Yalahar's quarters, Razachai, Beregar's mines, the Warzones).
- **Good:** the world grows; the area is worth returning to; the story explains why the door was shut.
- **Annoying:** per-character repetition on every alt (the top complaint on r/TibiaMMO: players ask for
  account-wide access), day/night gates (Drume's access is named as the most hated), access that depends on other
  players' progress (The Hive), long walks between NPCs with nothing to do on the way.
- **For us:** keep the chain short (2-4 hours), log every step, give a shortcut at the end. Consider letting a
  finished character skip the dialogue part on a second character (only if the owner wants it; CipSoft does not).

### 1.2 Mission chains with Quest Log missions

- **What:** an NPC "quest-giver" hands out numbered missions on the keyword "mission"; each has its own Quest Log
  entry and a short name ("Mission 03: The Keeper", "Watching the Watchmen", "Zze Way of Zztonezz").
- **Shape:** missions alternate their activity: talk/investigate, fetch, sneak or puzzle, kill, boss. The NPC reacts
  to news the player brings back and the story turns (Yalahar's mission 9 choice between Palimuth and Azerus decides
  the addon; An Ancient Feud reveals that the quest-giver himself is a werelion).
- **Good:** a voice the player gets to know; variety; a finale; mission names with humour.
- **Annoying:** "go back to the NPC" after every small step across the map; a mission with no new idea (pure
  collecting); credit only for the player with the most experience (Yalahar's mission 3 plague bearers: a team must
  repeat the fight for each member).

### 1.3 Fetch and delivery (Postman)

- **What:** carry or collect items between NPCs and places. The Postman Missions send you on boat routes with named
  captains, to fix a mailbox on Folda with a crowbar, to serve a bill on a stage magician hiding from creditors, to
  bring bones for aggressive dogs, a present to Fibula, uniforms (the tailor's dog ate the pattern), measurements of
  six NPCs, a missing courier, a letter to Santa, and Mintwallin.
- **Good:** it teaches geography; every delivery is a small joke with a different NPC; ranks give titles inside the
  guild; the reward is systemic (cheaper parcels and boat fares, locked mailboxes, hat and horn).
- **Annoying:** long item lists with random drops (addon quests that ask for 100 of a rare drop), handing in one item
  at a time, no Quest Log counter.

### 1.4 Kill tasks

- **What:** "kill N of X". Killing in the Name of... gives task points, ranks and a boss after the task; An Ancient
  Feud asks 300 werehyaenas; the Holy Icon for the Demon Oak needs 6,666 demons.
- **Good:** counts in the Quest Log, the boss as a finale, the right number for the creature (5 marsh stalkers in a
  goblin's daily, 300 in a mid-level quest).
- **Annoying:** absurd counts as gates (6,666 demons), kills that do not count for a party, kills before the task
  that do not count.
- **For us:** credit everyone in the damage map and the sharing party (the Moon Hunts rule already in our code),
  count kills from the moment the quest starts (D-AF11), show "Killed: n of N" and update the tracker per kill.

### 1.5 Puzzles

- **Levers:** Pits of Inferno has rooms of levers that turn off fire walls; some levers need oil first. Good when
  the room tells you what each lever did (a visible change); bad as blind trial and error ("lever spam").
- **Switchplates and statues:** the Desert Dungeon needs one character of each vocation on its own plate (a team
  composition puzzle); the Paradox Tower treasure room lets you take two prizes but destroys all of them if you step
  on every plate (a joke at the greedy player's expense, harsh but memorable).
- **Riddles by keyword:** the Riddler asks three seals of three questions: lore knowledge, classic riddles, and a
  "Seal of Madness" whose answers are personal: the colour you chose earlier (written into your Quest Log) and a
  number only a prisoner in Mintwallin can tell you. Wrong answers mean you start again.
- **Item combinations:** use item A on object B at place C (An Ancient Feud: lion's mane flower chopped with a
  knife, sprinkled into the torch at the altar; Demon Oak: an ordinary axe blessed by a priest).
- **469:** the bonelord language: books of numbers with no confirmed solution. Its value is pure mystery; it rewards
  nothing and needs nothing.
- **Good puzzles:** fair (the clue is in the world), short to retry, solved once per character, with a visible
  "click" (a sound, a light, a message).
- **Bad puzzles:** restart from the start after one mistake far into a long sequence (the Secret Library's musical
  notes), clues only on a wiki.

### 1.6 Timed, stealth, escort and defense missions

- Ice Delivery: carry an icicle before it melts. Shattered Isles: bring a sheep's body before it rots. Wrath of the
  Emperor: move only while the observation slit is closed, or be turned into a beetle and sent back (failure with a
  joke). Yalahar's final battle and the Annihilator: survive waves.
- **Good:** short attempts, clear fail feedback, instant retry nearby.
- **Annoying:** long walks back after failing, escorts that pathfind badly, timers too tight for slow characters.

### 1.7 Exploration secrets

- The Desert Dungeon's hidden platform, the Demon Oak's reward grave whose name is a pun ("Yesim Adeit"), secret
  rooms in old quests, the plant spirit guarding the Paradox key.
- **Good:** optional, rewarded with a story more than with power; found by curiosity (looking at things, using odd
  objects, asking NPCs about odd words).
- **Annoying:** when the main path hides behind one (old Tibia relied on players sharing spoilers; today every
  Tibian has TibiaWiki open). Our custom quests have no TibiaWiki: see rule R12.

### 1.8 Boss rooms (lever + cooldown)

- **Mechanics (TibiaWiki "Lever Bosses"):** a room before the boss with non-stackable tiles and a lever; pulling it
  moves everyone on the tiles in; nobody can pull while someone is inside; loot goes into per-player Reward
  Containers; cooldown usually 20 hours, some 14 days, the Soul War finale 68 hours (others 20). Special summons and
  some taunt spells do not work there.
- **Our engine:** `server/data/libs/functions/boss_lever.lua` already has the level check, minimum players,
  "someone is already fighting", per-player cooldown and the reward system.
- **Good:** a clear entry ritual, a fight with one or two readable mechanics, loot for everyone, the Bosstiary.
- **Annoying:** five levers in a row each with a different cooldown (Heart of Destruction style "lever spam"),
  long walks to the lever, cooldowns shown nowhere.

### 1.9 Reward chests (choose one)

- A row of chests or a room with items on pedestals; you open one and the others are closed to you (Annihilator,
  Demon Oak, Inquisition, Yalahar, Wrath of the Emperor). Some quests add fixed chests along the way (Pits of
  Inferno: soft boots, a backpack of holding with rune emblems, a stuffed dragon, and more).
- **Good:** a real choice by vocation; one joke option (the Annihilation Bear, whose look text is a quote below);
  the room itself is a sight.
- **Annoying:** one clearly best option (no real choice), a reward weaker than what the market sells.

### 1.10 Daily and weekly repeatables

- **Rhythm (TibiaWiki "Repeatable Tasks"):** daily = repeatable 20 hours after it was paid (four hours of slack),
  weekly = 6 days and 20 hours; some repeat at once; some actions are hourly (crates) or daily (Uzgod's obsidian
  knife, a Shimmer Swimmer).
- **Good:** a reason to visit a town every day; small and varied; a long-term secret achievement (500 Goblin
  Merchant tasks).
- **Annoying:** the same 30-minute chore for months; payment that ignores level; tasks that need a party.

### 1.11 World changes

- Server-wide state changed by players or by schedule: the Fire-Feathered Serpent wakes after 3,000 sea serpent
  kills; the Hive shrinks as players fight it; Guide NPCs answer how far each change is.
- **Good:** the whole world talks about it; a shared goal on an Optional-PvP server where players cannot fight each
  other.
- **Annoying:** when progress needs more players than the world has (The Hive on small worlds).

### 1.12 Achievements, outfits, addons, mounts, titles

- **Achievements:** grade 1-3, points, public or secret; the description is a short second-person story (see 4.6).
- **Outfits and addons:** the "big" quests give an outfit (Demon Hunter, Yalaharian, Wayfarer, Revenant), later
  quests its addons (the Demon Oak gives the second Demon addon).
- **Mounts:** from quests or taming (Primal Ordeal's Ripptor from the optional hazard levels).
- **Titles** (Cyclopedia, recent clients): shown when someone looks at you; earned by achievements, bosses,
  outfits, highscores.
- **Good:** visible prestige without economic weight. Ideal for custom quests (see R17).

---

## 2. What Makes Tibia Quests Memorable

### 2.1 The quests

| Quest | Hook | Signature moment | Why players remember it | Friction |
|---|---|---|---|---|
| Annihilator (7.24) | Demons guard a great treasure deep below Edron | 4 fresh level 100s pull one lever into 6 angry demons | The rite of passage of a generation; the joke bear | Needs 4 who have not done it; one bad combo kills a mage |
| Inquisition (8.20) | The Lord Inquisitor recruits you | Interrogating 5 Thais guards by dialogue; the Shadow Nexus and the demon lords of the Demon Forge (six rooms) | Detective work, then holy war; Demon Hunter outfit + 3 addons; choose 1 of 10 | Mission 5 "Essential Gathering" is a chore; long |
| Pits of Inferno (7.9) | Absorb the spirit of the Ruthless Seven | 7 throne rooms; the dead bureaucrats of Pumin's domain sending you from Form 356 to 145 to 411 | Dark humour inside hell; a big hub; many fixed chests | Lever rooms, mazes, 2-6 hours in one go |
| Demon Oak (8.20) | A demonic tree on the Plains of Havoc | Chopping its 4 weak points while it summons undead, the last hit a demon | A fight against a scenery object; a priest who "accepts a donation"; the "Yes I made it" grave | The 6,666-demon Holy Icon gate |
| Postman (7.24) | Kevin Postner's five-rank guild | Ten deliveries, each a small comedy | Teaches the whole map; useful lasting rewards; the hat | Long travel; bones and items to collect |
| Wrath of the Emperor (8.60) | Zalamon, last priest of the lizards, against an undead dragon emperor | Sneaking in a crate past observation slits | Stealth in a combat game; a lisping lizard narrator | The crate step frustrates; long |
| In Service of Yalahar (8.40) | A decaying city of quarters | Mission 9: side with Palimuth or with Azerus | A moral choice that changes your addon and achievements | Mission 3 credits only the player with the most experience from each plague bearer |
| Children of the Revolution (8.54) | Zalamon's lizard rebels | "Zze Way of Zztonezz" and other lisped mission names | Dialect and humour; leads into daily/weekly tasks | Dialect is hard to read at length |
| Hidden City of Beregar (8.40) | A dwarf poem about a lost tribe turns out true | Fixing ore wagon switches for the Royal Rescue | A legend from a city NPC becomes a place; cooking a cake for dwarves | Wagon maze is trial and error |
| Paradox Tower (6.6-6.9) | A madman's tower and his taunting guardian | The Riddler's Seal of Madness: your own colour, the prisoner's number | Personalised answers no one can copy; the greedy-plates trap | Long walks; the trap destroys rewards |
| Dream Courts (12.00) | Summer and Winter courts against a nightmare | Charging 8 ward stones, 7 keys, the Dream Labyrinth | Lore-rich (fae), big final boss | Level 250; very long; door requirements confuse |
| Soul War (12.40) | Help Goshnar destroy his own shards | Five shard bosses with their own area mechanics; taints that raise risk and reward | Each area has one strong idea | Grind between bosses; 68 h finale cooldown |
| Primal Ordeal (12.90) | Gnomes find a primal world | After the story, an optional hazard level raises danger and loot | Difficulty the player chooses; mount and set as stretch goals | High level |
| Rotten Blood (13.20) | Cleanse the blood god's realm | Bakragore's taints: a stacking risk-reward mechanic | Clear endgame loop | Level 250, recommended 800+; for the very top |
| An Ancient Feud (10.80, rebuilt by us) | The curse reaches the desert | Investigation at night, a goblin-zombie cask, the spoken phrase at the door, the reveal that Domizian is an exiled werelion | Many small mechanics in one chain; a twist; decorative rewards | 300 kills; the night window; many trips |

### 2.2 What players dislike

From the r/TibiaMMO excerpts and the friction column above:

1. **Repetition per character** (access quests on every alt).
2. **Day/night or real-time gates** that make the player wait without playing.
3. **Clues that exist only on a wiki** for required steps (old Tibia leaned on this; today it reads as unfair).
4. **Long fetch chains with random drops** and one-at-a-time hand-ins.
5. **RNG gates** on progress (a 1-in-5 net catch is fine; a 1% drop that blocks a mission is not).
6. **Lever spam**: pulling many levers without feedback, or several boss levers with separate cooldowns.
7. **Restart from zero** after one mistake late in a sequence.
8. **Credit for one player only** in a team fight.
9. **Unrewarding endings**: a long chain that ends with "thank you" and a small bag of gold.
10. **Back-and-forth walks** to the quest-giver after every small step.

### 2.3 Design rules for LunarisOT

- **R1 One hook, one sentence.** The legend fits on one line and names a place, a threat and a reason (the
  TibiaWiki "legend" field style). If it needs a paragraph, the quest is unclear.
- **R2 Build on existing lore.** Use real places, races, gods, conflicts and named NPCs; never invent a new god,
  continent or ancient empire. Our moon theme has a ready lore thread: Grimvale's full-moon curse, the werecreatures,
  The Curse Spreads, An Ancient Feud, the Moon Hunts.
- **R3 One signature moment per quest.** Every memorable quest has one: the lever into the demons, the crate, the
  Seal of Madness, the reveal. Design that first and build the chain around it.
- **R4 Vary the verbs.** In a chain no two missions in a row use the same activity (talk, fetch, kill, puzzle,
  sneak, boss).
- **R5 Let the story turn.** At least one NPC reaction, choice or twist the player did not see coming
  (Yalahar's sides, Domizian's secret, the Riddler losing his temper).
- **R6 Humour belongs.** Dry jokes in item looks, NPC asides, mission names and one joke reward option. Never
  slapstick, never pop culture, never meta.
- **R7 Fair secrecy.** Required steps can always be solved from in-game information (NPC speech, look texts, books,
  the Quest Log). Optional secrets may be obscure.
- **R8 Feedback for every action.** Every use, step or lever gives a message, sound or visible change. No silent
  failures.
- **R9 Short retries.** A failed timed or sneaky attempt restarts within a minute's walk, never the whole quest.
- **R10 Counts are fair.** Kill counts fit the creature and the level band (5, 20, 300; never thousands as a gate);
  party members and summons count; kills since the quest start count.
- **R11 RNG never blocks.** Random chances only on repeatable small actions (catching a rat) or on optional loot;
  a quest item from a boss always drops for a participant on that step (our D-AF5 rule).
- **R12 Plan for no wiki.** Our quests will have no TibiaWiki page. Put enough hints in-game, and decide with the
  owner when the website's guide pages publish spoilers (for example two weeks after a quest goes live).
- **R13 Fewer return trips.** Combine steps so the player goes back to the quest-giver only when the story needs a
  reaction. Allow reporting a step from the next location when it makes sense (Children of the Revolution lets you
  report mission 3 while doing mission 4).
- **R14 Respect the clock.** No real-time waiting gates; day/night only as flavour or with a window of at least
  half an hour every hour (Tibian night is 18:00-06:00 = real :45 to :15).
- **R15 Teams share.** Shared kill credit, per-participant reward containers, a quest item for each participant;
  never "top damage only".
- **R16 Rewards match the effort.** Short side quest: gold, a useful item, an achievement. Mid chain: an addon, a
  shortcut or access, a choose-one item. Long chain: an outfit or mount, a title, a decoration, a boss.
- **R17 Prefer non-economic prestige.** Outfits, addons, mounts, titles, achievements, decorations and access;
  tradeable power items only once per character and checked against the market.
- **R18 Repeatables at CipSoft's rhythm.** Daily = 20 hours after payment, weekly = 6 days 20 hours, boss
  cooldown 20 hours unless the boss is a finale.
- **R19 Log what matters.** Every mission step that changes what the player must do updates the Quest Log; side
  missions disappear when done; a finished chain shows as completed unless it has repeatables.
- **R20 Always a way back in.** Lost quest items can be asked for again (a "lost X" keyword); doors opened once stay
  open; a shortcut after the finale.
- **R21 Name things like CipSoft.** Mission titles are short, often a pun or a phrase ("Watching the Watchmen",
  "Catering the Lion's Den", "Fairy Trails!"); NPC and boss names follow the race's naming style.
- **R22 Test it like a player.** One bot test per step plus a full run, as we did for An Ancient Feud.

---

## 3. NPC Dialogue Conventions

### 3.1 How a conversation works

- **Greeting.** "hi" or "hello" starts it, said in the local chat; the talk then moves to the NPCs channel (since
  8.2). The player's lines show in blue, the NPC's in cyan, keywords in a deeper blue. Elves also accept "ashari",
  djinns expect "djanni'hah", rulers demand a respectful form: King Tibianus answers only "hail king" (or "hello
  king", "salutations king"), Queen Eloise "hail queen", Emperor Kruzak "hail emperor".
- **Highlighted keywords.** Words the NPC will answer are highlighted in the client and can be clicked. In saved
  logs and on TibiaWiki they are written in braces, which is also how our Canary files write them, for example
  `Ask me for a {trade} if you want to buy something.` Highlight only words the NPC really answers; usually one to
  three per message. *(2026-10-15, playtest chat A, D108: where our marks come from. CipSoft's where TibiaWiki records
  the line, from its NPC transcripts and quest spoilers, saved in `deploy/n3/src/tibiawiki/`; elsewhere the words the
  same NPC answers ("ours", listed in `OURS.tsv` for the owner to confirm), by the rules counted in CipSoft's recorded
  lines on 2026-10-14: the word the player just said is marked in 2 of 304 lines, so not again; small talk, yes/no and
  51 other words never; a word once an answer; never two marks side by side; "trade" only in "ask me for a trade".
  `tools/npc-audit/n3-marks.php` applies them.)*
- **Keyword matching.** NPCs react to a keyword anywhere inside what the player says; with several keywords in one
  line, the one highest on the NPC's own list wins (TibiaWiki "Transcripts"). So "yes" inside a long sentence can
  count: put guards on dangerous "yes" questions (the Inigo bug we fixed today came from this).
- **Long speeches.** A long answer is split into several messages; every message except the last ends with " ..."
  and the next comes after a short pause. Each message is one to three sentences. *(2026-10-15, playtest chat A,
  D107: our pause is a fixed 2 s, the owner's pick after trying 2 s, 3 s and a pause by length on Daniel Steelsoul;
  `NpcTalkPace` in `data/npclib/npc_system/npc_handler.lua`; upstream Canary had 300 ms.)*
- **"Your questlog has been updated."** comes right after the NPC's line that moved the quest (after its last part;
  at once when the player cuts the answer short), once a change. *(2026-10-15, playtest chat A, part A3: `NpcTalk`;
  Canary sent it the moment the storage changed, before the NPC's first part.)*
- **Yes/no questions.** The NPC asks a question ending with "?" and waits. "yes" does the thing; "no" or
  **anything else** gets one decline line and the topic closes (Captain Bluebear's rule is literally "anything but
  yes"). Purchase questions name the price in the question. *(2026-10-15, playtest chat A, part A5: our NPC library
  closes a keyword's question at any word no keyword takes, and a refused greeting starts no talk; an NPC's own
  questions in its code still stay open through a word a keyword answers: tracker "Findings (A: NPC talk, Quest Log,
  Curse Spreads)" (2).)*
- **Unknown words.** Most CipSoft NPCs say **nothing** to a word they do not know. A catch-all reply is rare and
  belongs to strong characters only (the Riddler shouting that you are wrong). Do not give every NPC a generic "I
  don't understand".
- **Farewell.** "bye" or "farewell" (elves also "asha thrazi") gets a farewell line, often with the player's name.
- **Walking away.** Leaving without a farewell gets a separate line, often a little offended (our datapack has
  CipSoft-style ones: an NPC remarking on the player's nerve, a dwarf shouting that he did not dismiss you);
  friendly NPCs just say goodbye.
- **Busy and queue lines.** Before the NPCs channel an NPC talked to one player and queued the rest. That is gone;
  "busy" survives only as character (Telas greets you with an apology that he is busy; guards are too busy for
  news).
- **Time.** "time" gets Tibian time (a Tibian day is one real hour) or a character joke instead (elves despise the
  concept, a prisoner had his watch stolen, the Riddler names an age).
- **Seasonal and state lines.** Kingsday greetings, different answers before and after a mission, different lines
  for male and female characters (Queen Eloise), for the player's vocation (Pumin's bureaucrats comment on it), or
  for where the NPC stands (Captain Waverider at sea or on Treasure Island).
- **Mission reminders.** Asking "mission" again during a step repeats or summarises the task, sometimes with
  impatience (Tehlim: quote 5 below). After the last mission the NPC says there is nothing left "for now".
- **Gates in-world.** Level and premium gates are phrased in the world (an NPC finds you not experienced enough; a
  gate of expertise answers with its look text, see 4.2). A rare parenthesised safety note is accepted (Rafzan warns
  that his cave tasks are not recommended below level 35).

### 3.2 Standard topics

| Topic | What CipSoft NPCs do |
|---|---|
| hi / hello (+ hail <title>, ashari, djanni'hah) | Greet in character, often with the player's name and a hook to their main keyword ("Are you looking for trade or want to help me?") |
| name | Full name, often with clan or epithet (dwarves: son of Fire/Earth, of a clan; elves: house name), sometimes a joke or refusal |
| job | One sentence on their role; a hook to their services |
| time | Tibian time or a character joke |
| news / rumours | Gossip that points to other places and quests (Frodo has a long rotating list); some refuse (elves keep secrets, guards are busy) |
| mission / quest | The quest-giver's offer, or a polite "not now" / "no more missions for you at this time" |
| trade / offer / buy / sell | Trade window and a one-line greeting to it; wrong item types get a short pointer elsewhere |
| how are you | One short line, in character |
| Other NPCs, city names, gods, races | A short opinion each: this is where personality and lore live |
| Running gags | Excalibug (everyone has a view), Ferumbras (fear, bravado), Noodles the royal poodle |
| bye / farewell | Farewell line in character |

### 3.3 How NPCs address the player

- **By name** in greetings and farewells (Canary: `|PLAYERNAME|`).
- **By role or status:** adventurer, traveller, stranger, outsider, visitor, pilgrim; "my loyal subject" (rulers),
  "fellow believer" (the Inquisitor), "my child" (old Emperor Kruzak), "landlubber" or "little worm" (Captain Haba).
- **By gender:** some lines switch ("Sir" in Captain Bluebear's welcome; Queen Eloise mocks male players).
- **By vocation:** rare, for flavour or guild matters.
- **Never:** "player", "user", "guys", "bro", character level as a number in small talk.

### 3.4 Personality archetypes

| Archetype | CipSoft examples | Recipe |
|---|---|---|
| Gruff dwarf | Uzgod, Emperor Kruzak, Lokur | "Hiho"; "jawoll"; short blunt lines; the lower classes speak broken grammar ("Me a blacksmith is"); fire and earth, clans, the Big Old One; distrust of elves; pride in craft |
| Haughty elf | Elathriel, Shiriel, Eroth | "Ashari" / "Asha Thrazi"; formal "I greet thee"; contempt for time, humans and "minor races"; caste politics (Kuridai, Cenath, Deraisim) |
| Greedy merchant | Rafzan (goblin), Venorean traders | Exaggerated poverty and flattery hiding greed; repeats a word ("no profit"); haggling jokes |
| Pompous noble | King Tibianus, Queen Eloise | Insists on titles; taxes and loyalty; feigned outrage; "thee/thou" only here |
| Mad scholar | Spectulus, Telas, the Riddler | Always busy; digressions into theory; lost notes; condescension to laymen; capitals and laughter for the truly mad |
| Humble priest | Quentin, Oldrak | Simple words, kindly advice, points newcomers to others, will not name the Evil One; Oldrak adds dry greed ("er... a donation") |
| Superstitious sailor | Captain Bluebear, Captain Haba | Refuses routes haunted by a ghost ship; obsessed with a sea monster; "Harrr", "ya", dropped letters; trades in passages |
| Dialect races | Zalamon (lizard: s becomes zz), Hairycles (ape pidgin), Rafzan (goblin pidgin), Tired Tree (fae) | One consistent sound rule, used in every line, kept readable |

### 3.5 Humour and archaic touches

- **Dry humour** carries Tibia: a priest's "donation" for blessing an axe, bureaucrats in hell demanding forms, a
  senile retired general working at the post office, the Annihilator's teddy bear, a grave whose name is a pun.
- **Archaic touches** are light: "Be greeted", "I greet thee", "Farewell", "Good bye" (two words), "Godspeed to ye".
  Full Early Modern English is not used; most NPCs speak plain, slightly formal English with British spelling
  (honour, armour, colour, travellers, rumours).
- **Capitals** for shouting (Thais guards greet and part with a shouted cheer for the king; the Riddler), "..."
  for hesitation, emotes in angle brackets (`<sighs>`, `<mumbles a prayer>`).
- **Typos:** CipSoft has some; do not copy them on purpose.

### 3.6 What never appears

Modern slang, internet speech, emojis or emoticons, "lol", "OK" as a verb, "player", "server", "client", "update",
"GM", "lag", "XP" or "exp" (say "experience" if at all), real-world brands or pop culture, the fourth wall, game
UI words in NPC speech (except service NPCs explaining a real system such as the bank, the mail or Travora's world
transfer). No "LunarisOT" in NPC speech.

**Decision for the owner:** our style rule says "no 'Tibia' in our own text" (system windows). CipSoft's NPCs call
the world "Tibia" in lore (Quentin, King Tibianus). Recommendation: NPCs may use it as the world's name where CipSoft
would; our own system windows keep the rule.

### 3.7 Short quotes that show the voice (CipSoft's, for reference only)

1. Gruff dwarf, greeting: "Hiho Player! Wanna weapon, eh?" (Uzgod)
2. Haughty elf, name: "Not that I like to talk to you, but I am Elathriel Shadowslayer."
3. Pompous noble, name: "Preposterous! You must know the name of your own king!" (King Tibianus)
4. Dry humour: "It will cost you... er... a donation of 1,000 gold." (Oldrak, Demon Oak)
5. Mission reminder: "Are you deaf or dumb? I already told you..." (Tehlim, Beregar)
6. Highlighted keywords in a log: "Ask me for a {trade} if you want to buy something." (Benjamin)

Without quoting: the Riddler greets visitors by laughing at another fool in his tower; Rafzan explains that his name
means honest and generous, and swears to it.

### 3.8 Canary implementation notes

- `npcHandler:setMessage(MESSAGE_GREET, ...)`, `MESSAGE_FAREWELL`, `MESSAGE_WALKAWAY`, `MESSAGE_SENDTRADE`;
  `|PLAYERNAME|` for the name; `{keyword}` for highlights; topics for yes/no questions; a table of messages for a
  long speech (each but the last ending in " ...").
- Guard every "yes" with the topic it answers; never let a bare word with side effects match outside its question.
- Repeat the current step's line between steps (D-AF4); add "lost <item>" keywords (R20).
- Write the N3 plain topics (name, job, time, news, cities, other NPCs) for every new NPC, as for Domizian.

---

## 4. Written-Text Conventions

### 4.1 Quest Log

- **Which quests:** only major quests and mission chains appear; single chests never do; side missions vanish when
  done; a quest shows as completed only when nothing is left (quests with repeatables never show completed).
- **Structure:** Quest name (the questline, e.g. "The Inquisition") > missions with short titles ("Mission 2:
  Eclipse") > a description that **changes with the step**.
- **Description pattern** (what CipSoft's and OTServBR's texts have in common):
  - Opening step: who asked what, in the past tense, with names and places ("Zalamon gave you a flask of plant
    poison..."). Then what to do and where, in plain present or imperative.
  - Middle steps: replace the text; keep it to what the player needs now; counters inline ("Killed: 120 of 300").
  - Done: one past-tense sentence, often with "Report back to <NPC>." Then, once reported, a short summary so the log
    still reads as the story.
  - Length: one to four sentences per step. No spoilers beyond what the NPC said. Personal data the player must
    remember goes in (the Paradox Tower stores your colour and the prisoner's number).
- **Our style** (D-AF9, owner-approved): short paragraphs with blank lines, one-line checklists ("Pool of blood:
  found"), our own plain words. The 30-letter limit is for pop-up windows only; the client wraps the Quest Log.
- **Quest Tracker:** missions can be tracked since 2017; keep descriptions short enough to read in the tracker.

### 4.2 Look descriptions of quest items

- One or two short sentences after the item name, present tense, factual, often with a quiet hint of use or story:
  the Holy Icon is said to break a mighty evil spell; the Marked Crate bears lizard symbols and is big enough for a
  person; the Wrinkled Parchment is covered with strange numbers; the Old Parchment with foreign symbols; a sealed
  door seems sealed against intruders; a gate of expertise says "Only the worthy may pass."
- Reward items get flavour lines (the magic sword names itself the Sword of Valor); the joke reward gets a joke:
  "I braved the Annihilator and all I got is this lousy teddy bear."
- Never game mechanics in a look text ("quest item", "use on X to get Y").

### 4.3 Books, scrolls and notes

- In-world documents with a title line and an author's voice: a scholar's warning (TibiaWiki "Beware of the
  bonelords!": expository, a little archaic, admits what is unknown), diaries, letters, ledgers, poems, 469 number
  blocks.
- They give **clues, not instructions**: a name, a place, a phrase, a date; the player connects them.
- Libraries hold many books with one or two that matter (the Isle of the Kings, the Hellgate Library).
- Torn or water-damaged pages may break off mid-sentence (a hint that another piece exists).
- Keep them short (a page or two in the client's book window), with paragraphs.

### 4.4 Server messages on quest events

| Kind | Colour / place | Use | CipSoft-style wording |
|---|---|---|---|
| Item found in a quest chest | White, centre (event) | Every quest container | "You have found a <item>." / a bag / a number of coins |
| Already taken | White, centre | Second use | "The <chest> is empty." |
| Too heavy / no room | White or cancel line | Capacity checks | "You have found a <item> weighing N oz. It is too heavy." / "...but you have no room to take it." |
| Quest progress | White, centre | A step done | One or two sentences in second person that say what you did and what you see (Dream Courts: you charge a ward stone and its engraved crystal glows blue) |
| Discovery | White, centre | Entering a special place | The Demon Oak area tells you that you seem to have discovered an "Ultimate Challenge" |
| Next-step nudge | White, centre | After a fight | "Tell Oldrak about your great victory against the demon oak." |
| Flavour action | Orange text over the player (said by the character) | Using odd objects | e.g. catching a rat with a net, holding up a skull to look over a town (Unnatural Selection) |
| Look | Green | Look and trade | Item and object descriptions |
| Warning | Red | Server and danger | Server save, idle kick; not for quest flavour |

Style: second person, simple past or present, sensory and specific, one or two sentences, a full stop (an
exclamation mark only for danger: Soul War warns in one short exclaimed line that a torment is killing you).

### 4.5 Boss room messages

- At the lever (our `boss_lever.lua` has them): cooldown ("You have to wait <time> to face <boss> again!" and "A
  member in your team has to wait ..."), "There's already someone fighting with <boss>.", "All players need to be
  level N or higher.", "You need N qualified players for this challenge."
- Inside: a time limit message before players are moved out; the Annihilator moves remaining players after 10
  minutes to the reward room.
- Reward chest look text: it holds your rewards earned in battles.
- Keep these plain and functional; boss personality goes into the boss's own shouts (orange monster speech).

### 4.6 Achievement descriptions

Second person, past or present perfect, two sentences, a wink at the end: Ruthless says you touched all seven
thrones and it may have changed you forever; Archpostman ends with a warning about dogs; Herbicide says no tree
dares stand in your way. Secret achievements hide their condition; public ones say it.

---

## 5. Tibia-Feel Checklist (review any custom quest)

Answer yes or no. Every "no" needs a reason or a fix.

**Lore**
1. Does the quest use real places, races, gods and named NPCs, inventing nothing that contradicts TibiaWiki lore?
2. Is the legend one sentence that names a place, a threat and a reason?
3. Do the NPCs in the area mention the problem (rumours, news, small talk) before and after?
4. Is the reward something this place and people would plausibly give?

**Dialogue**
5. Does every new NPC have greeting, farewell, walk-away, name, job, time and a few plain topics (cities, other
   NPCs, races) in character?
6. Are only answerable keywords in braces, one to three per message?
7. Do yes/no questions end with "?", name any price, and decline on anything but "yes"?
8. Are dangerous "yes" answers guarded by their topic (no side effect from a stray word)?
9. Does each NPC keep one consistent voice (archetype, dialect rule, British spelling)?
10. Is the text free of slang, emojis, meta words and "LunarisOT"?
11. Does asking "mission" mid-step repeat the task, and is there a "lost <item>" keyword?

**Structure and pacing**
12. Is there one signature moment, and do consecutive missions use different verbs?
13. Does the story turn at least once (reaction, choice or twist)?
14. Are return trips to the quest-giver limited to story beats?
15. Is there a shortcut or open door after the finale?

**Mechanics**
16. Does every action give feedback (message, sound, effect, visible change)?
17. Does a failed timed/stealth/puzzle attempt restart within about a minute?
18. Are kill counts sensible, party-shared, counted from the start, and shown in the Quest Log?
19. Is no required step blocked by RNG, real-time waiting or a narrow day/night window?
20. Does every step that changes the task update the Quest Log, in short text that fits the tracker?

**Rewards and economy**
21. Does the reward match the effort (R16) and include something visible (outfit, addon, title, achievement,
    decoration) for long chains?
22. Are tradeable power rewards once per character and checked against market and NPC prices?
23. Do repeatables follow 20 h daily / 6 d 20 h weekly / 20 h boss cooldown?
24. Is the gold and experience paid in line with an hour of hunting at that level on our rates?

**Secrecy and fairness**
25. Can every required step be solved from in-game information alone?
26. Is there at least one optional secret for the curious?
27. Is the website spoiler date decided?

**Optional-PvP, party and solo**
28. Can no player block progress for another (1-square chokepoints, shared levers, shared ground items, monster
    trains at a quest spot)? If a shared object exists, is its state per player or instanced?
29. Is it doable solo where the story is personal, and do team parts give every participant credit and loot?
30. If a team is required, can a late joiner still find a team (helpers who already finished allowed, without
    reward)?

---

## 6. Worked Example (OUR OWN SAMPLE, not CipSoft text)

**Setting:** Hedda, an old net-mender at the harbour of Liberty Bay (no NPC or TibiaWiki page uses the name).
Archetype: superstitious sailor folk with a gruff, dry voice. Quest hook: a pale light on the reef after dark.

```
Player: hi
Hedda: Mind my nets, Player. If you came for fish, you're too late. If you're after a {mission}, you're just in time.
Player: job
Hedda: I mend the nets of every fisherman in Liberty Bay. Forty years now. The sea tears them, I stitch them.
Player: name
Hedda: Hedda. Just Hedda. Long names are for people with time to waste.
Player: mission
Hedda: My grandson Tolvin rowed out past the reef three nights ago. His boat drifted back this morning. He did not. ...
Hedda: The sailors swear they saw a pale {light} on the water where no lantern should burn. I don't believe in ghosts, but I believe in rocks. ...
Hedda: Row out to the reef after nightfall and find out what lit that light. Will you do that for an old woman?
Player: yes
Hedda: Good. Take this lantern and keep it dry. Come back and tell me what you find out there.
Player: (anything but yes, while she waits for an answer)
Hedda: Then stop wasting my daylight.
Player: light
Hedda: Green and cold, they say, like a lamp seen through deep water. Sailors' talk. Mostly.
Player: weather
(no answer: Hedda, like most CipSoft NPCs, ignores words she does not know)
Player: bye
Hedda: Off with you, Player. And keep away from the reef after dark.
(walking away without a farewell)
Hedda: Hmpf. Not even a goodbye. The young ones never learn.
```

What it shows:

- The greeting uses the name and plants the one keyword that matters ({mission}; "help" and "quest" should work as
  silent aliases); the second keyword ({light}) appears only when it becomes relevant.
- "job" and "name" give character in one or two sentences each; the name answer carries her personality.
- The offer is a three-message speech: the last-but-one messages end with " ...", the last asks the yes/no question.
- "yes" gives the quest item and a clear next step without spoilers; "anything but yes" declines in character.
- Unknown words get silence (CipSoft's default). If an owner wants a catch-all for a strong character, keep it in
  voice and rare.
- The farewell and the walk-away line differ: polite versus mildly offended.
- No modern words; British spelling; a dry last word ("Mostly.").

**Quest Log for this step (our style):** "The Light on the Reef" / "Hedda's grandson Tolvin did not come back from
the reef. Sailors saw a pale light out there at night." / "Row out to the reef after nightfall and find the source
of the light."

**Canary sketch:** `MESSAGE_GREET` "Mind my nets, |PLAYERNAME|. If you came for fish, you're too late. If you're
after a {mission}, you're just in time."; "mission" (or "help", "quest") sets topic 1 and says the three messages; "yes" with topic 1 gives the lantern
and sets the storage; any other word with topic 1 says the decline line and resets the topic; `MESSAGE_FAREWELL` and
`MESSAGE_WALKAWAY` as above; "light" as a plain keyword.

---

## 7. Findings for the Tracker (not fixed: research only)

1. **Double full stop in a quest chest message.**
   `server/data-otservbr-global/scripts/actions/system/quest_reward_common.lua:178` builds `message .. ". Weighing"`
   where `message` already ends with "." (line 170), so players read "You have found a X.. Weighing ...". Line 174
   then reads "You have found a X. But you have no room to take it." (capital "But" after a full stop).
2. **Three wordings for one event.** "Too heavy" exists as "You have no capacity." (`quest_system1.lua:151`),
   "Weighing N oz, it is too heavy." (`quest_system2.lua:448`) and "...too heavy for you to carry."
   (`quest_reward_common.lua:178`); line 170 also always writes "a" before the item name (wrong before vowels).
   Suggest one shared helper with CipSoft's form ("You have found a <item> weighing N oz. It is too heavy." /
   "You have found a <item>, but you have no room to take it.") with the correct article. CipSoft's exact wording
   was not verified from a primary source tonight.
3. **Owner decision:** may NPCs say "Tibia" as the world's name (section 3.6)?
4. **Owner decision:** when may the website publish spoilers for our custom quests (R12)?
5. **Owner decision (optional):** access quests account-wide or per character; helpers without reward in team
   quests (checklist 30).
