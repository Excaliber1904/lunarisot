# LunarisOT GM Handbook

For the LunarisOT team (gamemasters and gods). Started 2026-10-01 from the owner's document "LunarisOT God Commands"
(https://claude.ai/artifact/NkRripMTm3UrQBKktYV7wV), updated with the staff-command fixes of the same day (A5,
`deploy/PATCHES.md`). Everything here was checked against the server's scripts. Keep it up to date when a command
changes.

Contents: [How commands work](#how-commands-work) · [Daily jobs](#daily-jobs) · [Server control](#server-control) ·
[Items, money and rewards](#items-money-and-rewards) · [Characters](#characters) ·
[Monsters, NPCs and the world](#monsters-npcs-and-the-world) · [Houses and hirelings](#houses-and-hirelings) ·
[Moderation](#moderation) · [Movement and visuals](#movement-and-visuals-gm-and-up) ·
[Test and debug tools](#test-and-debug-tools) · [Player commands](#player-commands-everyone-gods-included) ·
[Known limits](#known-limits-what-stays-as-it-is) · [Helping players](#helping-players)

## How commands work

Type a command in the Default chat. Staff commands start with `/`, player commands with `!`. Put the parameters after
one space and separate them with commas, for example `/i crystal coin, 100`.

The **account type** (`accounts.type` in the database) decides who may use a command, not the character's group. A God
account can use every command here; any other account can use the commands at or below its rank.

| Rank | Account type | Commands it can use |
| --- | --- | --- |
| Player | 1 | `!` commands |
| Tutor | 2 | `!` commands |
| Senior tutor | 3 | adds `!position` |
| Gamemaster (GM) | 4 | adds every GM command |
| Community manager | 5 | same as Gamemaster (no command needs rank 5) |
| God | 6 | everything |

Most staff commands also write a line to `data/logs/<character name> commands.log` on the server.

## Daily jobs

On the website a GM's account has **Admin** access (the owner sets it: Admin > Editor > Accounts > Website Access >
Admin). It opens only Admin > Anti-Bot, Economy and Hall of Fame; every other admin page (accounts, players, payments,
settings, logs) is the owner's (Super Admin) (D-A03).

1. **Anti-Bot review** (website, Admin > Anti-Bot; decisions D22/D23): read the new flags. For a "watch", keep an eye on
   the character; for a "review", go and look (`/goto <name>`), ask for `!here` with `/botcheck <name>`, and only ban
   (`/ban`) when the evidence is clear. Mark known homes and cafés on the IP view so families are not flagged again.
   Write a note on every decision.
2. **Economy** (Admin > Economy, D24): read the alerts (world gold +20% in a day, an account gaining 5% of all gold,
   a rare item multiplying, a low-level character with 10kk+, market sales at 10x the price). `/economy` takes a fresh
   snapshot (once a minute server-wide).
3. **House bids**: the engine lets one account bid on several houses (Blocked table in LAUNCH-PLAN.md). Check with
   `SELECT bidder, COUNT(*) FROM houses WHERE bidder > 0 GROUP BY bidder HAVING COUNT(*) > 1` and cancel the extra bids.
4. **Hall of Fame** (Admin > Hall of Fame): void a first that came from a bug or a staff/test character, with a reason.

## The Lunaris Client's Helper (D43, D46, D47, D48)

The Lunaris Client has a Helper that the rules allow. Players turn each part on themselves; everything is off at first.

**It may:** heal with spells, potions (spirit potions too) and healing runes in the player's order, drink mana potions,
cure paralysis, poison, burning, electrification, bleeding and curses with the player's spell or rune, keep haste and
magic shield up, keep a ring and an amulet on, eat when hungry, change stacks of exactly 100 coins in open backpacks,
skin and stake corpses next to the player of monsters the player attacked, start the next exercise weapon, cast a light
or healing spell while mana is high to train magic level (out of fights only; nothing is made, no runes), reconnect
after a lost connection, and, **while the player is at the keyboard**, attack monsters (auto-target) and cast attack
spells and runes at them (the Caster). Players can turn attacking off with a key (Alt+A) without stopping the rest.

**It tells the player** (it never acts on these): a sound and a flashing status when a team check arrives, supplies
running low, and, if the player turned it on, a bell when another player comes on screen.

**It never:** walks (no cavebot: walking from spawn to spawn by itself is another program), attacks players, NPCs or
summons, says anything but a listed spell (so never `!here`), attacks or casts haste in a protection zone, or acts in an
arena (it waits there, healing too).

**Its limits:** after 5 minutes without keyboard or mouse it stops attacking, haste, changing gold and skinning; after
15 minutes everything but exercise training stops. A team check (`/botcheck`) stops its attacking at once until the
player touches the keyboard or mouse. It does not log back in after the server's idle logout.

**A "bot" report about a Lunaris Client player:**
1. Killing monsters with auto-target, spells and runes while the player plays and chats is the Helper: allowed.
2. `/botcheck <name>`: a player who is away stops killing within 5 minutes, and at once when the check arrives, so
   "kept hunting without answering" (Admin > Anti-Bot) means another program or a player who ignores the team.
3. Walking between spawns alone, attacking for hours with no chat and no check answered, or healing during an arena
   fight point to a third-party bot. The server sees the Standard Client and the Lunaris Client the same way (the
   server stays the authority, D22); the Lunaris Client is plain Lua that someone could change, so judge by what the
   character does, never by the client's name.
4. A character standing still and casting light or healing spells is the Helper's magic level training while the
   player is around: it stops after 15 minutes without keyboard or mouse. Hours of it with no answer to a check is
   not the Helper.

## Server control

| Command | Rank | Usage | What it does |
| --- | --- | --- | --- |
| `/save` | God | `/save` or `/save <minutes>` | Saves players, houses and hirelings now. With minutes: one save that many minutes later (no confirmation, does not repeat). |
| `/closeserver` | God | `/closeserver` | Closes the server: kicks everyone without the always-log-in flag, saves, and blocks their logins. `/openserver` opens it again. |
| `/closeserver save` | God |  | Starts the daily server save now: everyone is warned every minute for 5 minutes, then the server saves and shuts down as at 06:00, and the VPS starts it again (the service restarts it within seconds). |
| `/closeserver shutdown` | God |  | Kicks everyone, saves and stops the server **at once**. No countdown: prefer `/closeserver save`. |
| `/closeserver maintenance` | God | `maintainance` also works | Blocks every new login, staff included, without kicking anyone. |
| `/closeserver <any other word>` | God |  | Does nothing and shows the usage (before 2026-10-01 any word, even `open`, closed the server). |
| `/openserver` | God |  | Reopens logins after a close or maintenance. |
| `/reload` | God | `/reload <type>` | Turned off (`allowReload = false`): it only answers "Reload command is disabled." Restart the server instead. |
| `/b` | GM | `/b <text>` | Red administrator message to every online player. The sender is not shown. |
| `/clean` | GM |  | Deletes items dropped on the map outside houses and protection zones. Map items and items with an action id stay. **Cannot be undone.** |
| `/raid` | God | `/raid <name>` | Force-starts a raid, ignoring day and chance: a Lua raid from `/listraid`, or an XML raid by name. Players get the raid broadcast. |
| `/listraid` | God |  | Lists the Lua raids. XML raids are not listed. |
| `/forceperiod` | God | `/forceperiod day` / `night` / `auto` | Forces the day or night ambient sound in six city sound zones. Does not change light or the clock; lost on restart. |

## Items, money and rewards

A named player must be online unless the row says otherwise.

| Command | Rank | Usage | What it does |
| --- | --- | --- | --- |
| `/i` | God | `/i <item name or id>[, <count>[, <tier>]]` | Creates items and tells you how many were made and where. Stackable: count = total amount (at most 500 stacks); whole stacks go into the free places of your bags (the main backpack, then the bags inside it; a new backpack when the stacks outnumber the free places; never into a quiver or the gold pouch), the rest at your feet (up to 1,000 items on the square). The count may also follow the name after a space: `/i great mana potion 500`. With charges: count = charges. Others: count = number of items (1-100), with you or at your feet. Tier 1-10 makes classified items. Nothing is made on a square that takes items away (a trash holder, a teleport, a mailbox). |
| `/r` | God | `/r`, `/r <count>` or `/r all` | Removes the top thing on the tile you face: a creature (a player is kicked, a monster leaves no corpse), an item, or part of a stack. `all` clears every item but the ground, walls and doors included. |
| `/attr` | God | `/attr <key>[, <value>]` | Edits the item, creature or player on the tile you face. Keys below the table (any capitals). |
| `/addmoney` | God | `/addmoney <name>, <amount>` | Adds gold to a character's bank, online or offline. A name nobody has is answered without writing to the server log. |
| `/addreward` | God | `/addreward <item>[, <amount>[, <player>]]` | Puts a new reward bag holding the items in the player's reward chest (no name = you). |
| `/inbox` | God | `/inbox <name>, add, <item id>` or `/inbox <name>, remove, <item id>` | Adds 1 item to, or removes every one of that item from, a player's Store inbox, and tells you privately how many. |
| `/rewardbag` | GM | `/rewardbag <bag id>, <opens>` | Simulates opening a reward bag up to 10,000 times and writes the tally to the server log. Gives no items. Bags: 34109 You Desire, 39546 Primal, 43895 You Covet. |
| `/adddusts` | God | `/adddusts <name>, <amount>` | Adds forge dust, up to the player's dust limit. |
| `/removedusts` | God | `/removedusts <name>, <amount>` | Removes forge dust. |
| `/setdusts` | God | `/setdusts <name>, <amount>` | Sets forge dust (not to 0). |
| `/getdusts` | God | `/getdusts <name>` | Shows a player's forge dust. |
| `/adddustlevel` | God | `/adddustlevel <name>, <amount>` | Raises the player's dust limit. |
| `/openforge` | God |  | Opens the Exaltation Forge window wherever you are. |
| `/regalia` | God | `/regalia list`, `chance <name>`, `give <piece name>` | The Phase Regalia (Antirra Grayhound's rarest reward): the 26 pieces and which can drop now; a player's chance now; a piece in your backpack without a finder's line (its Look says "Given by a gamemaster."). |
| `/regalia` | God | `/regalia rounds`, `round <set> <armor\|weapons> <on\|off>`, `clientcheck <on\|off>` | What may drop. A piece drops only once the owner has approved its art round (each set's armor, then its weapons: zenith, ascendant, moonless, waning, meridian), and never while the client check is off. Turn the client check on only once clients without the 26 pieces' pictures are refused at login (S1's check, D-S1.3): such a client cannot read a piece's Market price. Before that, S2 turns the pieces' Market trade ids back on in the server's appearances (the owner's R12: off until then, so no player can post a Market offer for a piece). Kept in the database: a restart keeps them. While the client check is off, keep any piece you make (`/regalia give`, `/i`) off the Market. **Paused (the owner, 2026-10-07, D93):** leave every round and the client check off; the Phase Regalia is not in the game at release. |

**`/attr` keys.** Item: `aid`, `uid`, `desc`, `name`, `remove`, `decay`, `transform` (item id), `attack`, `defense`,
`extradefense`, `armor`, `charge`. Creature: `health`, `mana`, `speed` (each adds the value), `maxHealth`, `droploot`,
`skull`, `direction` (0-3), `say`. Player: `fyi`, `tutorial`, `guildnick`, `group`, `vocation`, `stamina` (minutes, max
2520), `town`, `balance` (adds), `save`, `type` (account type, saved at once; **6 makes the account God**), `premium`
(adds days), `maxHealth`, `maxMana`, `skullTime`, `addItem`, `removeItem`. Capitals don't matter (before 2026-10-01 the
last five never worked).

## Characters

The player must be online. "No name = you" means the command falls back to your own character.

| Command | Rank | Usage | What it does |
| --- | --- | --- | --- |
| `/addskill` | God | `/addskill <name>, <skill>[, <amount>]` | Raises level, magic level or a skill by whole levels (default 1, at most 10,000). Skill words: `level`, `magic`, `club`, `sword`, `axe`, `dist`, `shield`, `fish`; any other word raises fist. A negative, zero or broken amount adds nothing (before 2026-10-01 a negative level amount gave a huge gain). |
| `/addaddon` | God | `/addaddon <name>, <looktype or all>, <0-3>` | Unlocks an outfit and adds addons: 1 first, 2 second, 3 both, 0 outfit only. `all` covers every outfit in `outfits.xml`. Never removes addons. |
| `/addmount` | God | `/addmount <name>, <mount id or all>` | Gives a mount. `all` gives every mount in `mounts.xml`. |
| `/addachievement` | God | `/addachievement <name>, <id or name>` | Unlocks an achievement with its points. Use the id: names with small words (of, the) fail. |
| `/removeachievement` | God | `/removeachievement <name>, <id or name>` | Removes an achievement and its points. |
| `/checkachievements` | God | `/checkachievements <name>` | Lists the player's achievements. |
| `/addtitle` | God | `/addtitle <name>, <title id>` | Unlocks a Cyclopedia title. |
| `/settitle` | God | `/settitle <name>, <title id>` | Sets the title the player shows. No message, no unlock check. |
| `/addbadge` | God | `/addbadge <name>, <badge id>` | Unlocks a Cyclopedia badge. |
| `/addcharms` | God | `/addcharms <name>,<amount>` | Adds charm points (negative subtracts, max 32,767). |
| `/addminorcharms` | God | `/addminorcharms <name>,<amount>` | Adds Minor Charm Echoes. |
| `/resetcharms` | God | `/resetcharms [name]` | Zeroes charm points, removes the expansion and locks every rune. No name = you. |
| `/charmexpansion` | God | `/charmexpansion [name]` | Gives the Charm Expansion. No name = you. |
| `/charmrunes` | God | `/charmrunes [name]` | Unlocks every charm rune. No name = you. |
| `/setbestiary` | God | `/setbestiary <name>,<monster or all>,<kills>` | Adds bestiary kills (adds, does not set). Unlocks and charm points follow as normal. |
| `/addbosskill` | God | `/addbosskill <kills>, <boss>[, <player>]` | Adds Bosstiary kills; boss points when the level rises. **A player who is not online silently means you.** |
| `/clearcooldown` | God | `/clearcooldown <boss>[, <player>]` | Clears a boss cooldown so the player can fight it again. No name = you. |
| `/resetcd` | God | `/resetcd [name]` | Clears every spell cooldown. No name = you. |
| `/proficiency` | God | `/proficiency <experience>` | Adds weapon-proficiency experience to your equipped weapon. |
| `/vip` | God | `/vip <action>, <name>[, <days>]` | LunarisOT VIP time on the account: `check`, `adddays` (1-90), `removedays`, `remove`. Saved at once; perks apply immediately. Without a name: the usage. |
| `/addtutor` | God | `/addtutor <name>` | Makes the player's whole account a Tutor account. |
| `/removetutor` | God | `/removetutor <name>` | Turns a Tutor account back into a normal one. |
| `/getstorage` | GM | `/getstorage <name>, <key or path>` | Shows a storage value. The key is a number or its path in the scripts, e.g. `Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard` (also without `Storage.`). Unset shows -1. |
| `/setstorage` | God | `/setstorage <key or path>, <value>[, <name>]` | Sets a storage value (a number) and saves the player. No name = you. |
| `/getkv` | God | `/getkv <key>[, <name>]` | Shows a KV value; dotted keys reach scopes. No name = you. |
| `/getallkv` | God | `/getallkv [name]` | Lists the KV keys whose value is a number of 0 or more (not a full dump). |
| `/setkv` | God | `/setkv <key>,<value>[,<name>]` | Sets a KV value. **The value runs as Lua**: numbers, true/false, "quoted text" only. |
| `/hasflag` | God | `/hasflag <name>, <flag>` | Says whether the player's group has a flag (name, or number 0-39). |
| `/setflag` | God | `/setflag <name>, <flag>, group` | Turns a flag on for the player's **whole group** (every character in it) until restart. Without `, group` it only tells you what it would change. |
| `/removeflag` | God | `/removeflag <name>, <flag>, group` | Turns a flag off for the whole group until restart. Without `, group` it only tells you. |
| `/settaint` | God | `/settaint <name>, <1-5>` | Soul War: clears all taints, then sets only that one. |
| `/removetaint` | God | `/removetaint <name>, <1-5>` | Soul War: removes that taint from the player (before 2026-10-01 it looked at your own taints). |
| `/moonhunts` | GM | `/moonhunts <name>, finish` or `/moonhunts <name>, marks <n>` | Moon Hunts. `finish` gives the player's running hunts all their kills (they claim them at Orion). `marks` adds Moon Marks, or takes them with a minus, logged as a GM correction; a new rank is announced as if earned. |
| `/almanac` | GM | `/almanac status`, `invite <name>`, `uninvite <name>`, `gate on\|off\|auto`, `moon full\|normal\|auto` | The Almanac of the Dark Orders during the beta (D-AL32). Until the launch the Gate of Phases, the Door of Phases and Antirra's lever open only for invited testers (the catacombs stay open to everyone). `invite` tells the player; `gate off` opens them for everyone early, `gate auto` goes back to "closed until the launch". `moon` sets Antirra's full or normal moon for the next two hours of lever pulls (then the date decides again). `status` shows the gate, who is invited and online, and the moon. Players: `deploy/ALMANAC-PLAYTEST.md`. |

## Monsters, NPCs and the world

Monsters cannot be placed in a protection zone; step out of the temple first. To remove a creature, face it and use `/r`.

| Command | Rank | Usage | What it does |
| --- | --- | --- | --- |
| `/m` | God | `/m <monster>[, <count>[, <forge>[, <radius>[, <force>]]]]` | Spawns monsters next to you; with a count, in rings up to the radius (default 5). Forge: `fiendish`, or influenced level 1-5 (0 = none, as a placeholder). Suggests names on a typo. |
| `/s` | God | `/s <monster>` | Summons a monster that follows you. |
| `/spawn` | God | `/spawn <monster>[, <seconds>]` | Makes a respawn point where you stand (default 60 s). Lasts until restart; no command removes it. |
| `/n` | God | `/n <npc>` or `/n <npc>,true` | Places an NPC next to you until restart. `,true` (no space) also writes it into `otservbr-npc.xml` so it stays. |
| `/setmonstername` | God | `/setmonstername <name>` | Renames every monster within 4 squares. Stats and loot stay. |
| `/setfiendish` | God |  | Makes the monster you face the fiendish monster. |
| `/fiendish`, `/influenced` | God |  | Teleports you to a fiendish or influenced monster. Type them alone. |
| `/zones` | God | `/zones <sub>[, <zone>]` | Zone tools: `list` (optional filter), `goto`, `countMonsters`, `countNpcs`, `countPlayers`, `listPlayers`, `size`, `removeMonsters`, `removeNpcs`, `kickPlayers` (sends everyone in the zone out, you too). The sub-words are case-sensitive; a missing or unknown zone is answered. |
| `/changeflowmap` | God | `/changeflowmap empty`, `inundate` or `ebb` | Loads a Soul War Ebb and Flow map variant. The quest swaps it again within 2 min. |
| `/countmonsters` | GM |  | Counts the monster spawn entries in the map's spawn file and writes them to `monster_count.txt` in the server folder. No in-game answer. |

## Houses and hirelings

| Command | Rank | Usage | What it does |
| --- | --- | --- | --- |
| `/owner` | God | `/owner <player>` or `/owner none` | Stand inside the house. Gives it to an online player; `none` clears the owner. **Plain `/owner` also clears it, with no confirmation.** The old owner's items go to their depot, guests are moved out, and the guest, subowner and door lists are wiped. |
| `/gotohouse` | God | `/gotohouse [player]` | Takes **you** to the door of an online player's house (no name: your own house). A player without a house: you are told. |
| `/hireling` | God | `/hireling [name][, 2]` | Creates a hireling owned by you and puts its lamp in your Store inbox. `2` = female, otherwise male. |
| `/clearhirelingstas` | God | `/clearhirelingstas [player]` | Spelled "stas". Locks all hireling jobs and hireling outfits again (for testing). No name, or a name that is not online, means you. |

## Moderation

| Command | Rank | Usage | What it does |
| --- | --- | --- | --- |
| `/ban` | GM | `/ban <name>, <days>[, <reason>]` | Bans the character's whole account for that many days (0.5 = 12 h, max 350,000). Online: kicked, and every player sees the ban message. A longer ban extends an existing one. Works on staff too. |
| `/unban` | GM | `/unban <name>` | Removes the account ban and any IP ban on the character's last IP. Always answers "unbanned", even when there was no ban. |
| `/ipban` | God | `/ipban <name>` | Bans the character's last IP for 7 days (fixed, no reason) and kicks it if online. **Hits every account on that IP** (families, cafés): use it only for a bot farm. |
| `/kick` | GM | `/kick <name>` | Disconnects an online player (not staff). They can log back in at once. |
| `/namelock` | GM | `/namelock <name>, <reason>` | Forces a rename: the character is held in its temple with the Store open on a free name change until it picks a new name. Offline characters get it at their next login. No command lifts it. |
| `/info` | GM | `/info <name>` | An online player's IP, position, level, skills, speed, and other characters on the same IP. |
| `/spy` | GM | `/spy <name>` | Window listing an online player's equipment and backpack contents, bags inside bags too. They are not told. |
| `/mc` | GM |  | Every IP with 2 or more characters online, with names and levels. |
| `/botcheck` | GM | `/botcheck <name>` | Asks an online player to say `!here` within 5 min; the result comes back to you. A player who kept gaining experience without answering is flagged for review in Admin > Anti-Bot. Nothing is kicked or banned. |
| `/economy` | GM |  | Saves the game, then 10 s later recounts today's gold and refreshes Admin > Economy. Answers with total gold, bank gold, characters holding gold and new alerts. Once a minute server-wide. |
| `/goldrank` | GM |  | Top 10 characters by bank balance, as of the last save (players and tutors only). |

In `/ban` and `/namelock`, put no space before the comma: the name would end in a space and an online character would
not be found. These commands also call a Discord webhook, but `discordWebhookURL` is empty, so nothing is posted.

## Movement and visuals (GM and up)

All of these need a Gamemaster account or higher.

| Command | Usage | What it does |
| --- | --- | --- |
| `/a` | `/a <steps>` | Jumps that many squares the way you face (negative = backwards), same floor. |
| `/up`, `/down` |  | One floor up or down at the same x, y. Fails silently if there is no tile. |
| `/pos` | `/pos` or `/pos <x>, <y>, <z>` | Alone: shows your position. With a position: teleports you there. Also takes `{x = .., y = .., z = ..}` and `Position(x, y, z)`. The `!pos` alias also says the text aloud, so use `/pos`. |
| `/goto` | `/goto <name>` | Teleports you to a player, NPC or monster with that exact name. Say it again to step through every creature with that name ("2/15: Dragon"). |
| `/goto` | `/goto fiendish` or `/goto influenced` | Steps through the Forge's fiendish or influenced monsters. |
| `/town` | `/town <name or id>` | Teleports you to that town's temple. |
| `/t` | `/t` or `/t <player>` | Sends you, or an online player, to their home temple. The player is told. |
| `/c` | `/c <name>` | Pulls a player, NPC or monster next to you. |
| `/active` |  | Teleports you to a random active player (moved in the last 5 min, not training). |
| `/listplayers` | `/listplayers` or `/listplayers all` | Window of online players (active only, or everyone). Pick one to teleport to them. |
| `/teleport`, `/tp` | `/teleport <x>, <y>, <z>` | Puts a magic portal on the tile in front of you that sends anyone who enters to x, y, z. Does not move you. Probably gone after a restart. |
| `/ghost` |  | Toggles invisibility to players. |
| `/afk` | `/afk on` / `off` | Shows "AFK !" over your spot every 5 s. Walking ends it; `on` turns ghost mode off. |
| `/looktype` | `/looktype <id>` | Changes your outfit's look type (0-1468). Colours and addons stay. |
| `/getlook` | `/getlook <name>` | Prints a player's, NPC's or monster's outfit as a `<look ... />` line to paste into monster or NPC files. |
| `/effect` | `/effect <id>` | Shows magic effect `<id>` on your tile (`CONST_ME_*` numbers). |
| `/distanceeffect` | `/distanceeffect <id>` | Shoots missile effect `<id>` 7 squares ahead (`CONST_ANI_*` numbers). |
| `/setlight` | `/setlight <colour>[, <intensity>]` | Sets your own light. Use colour 0-255 (higher values break) and intensity 0-32, default 4. |

Town ids for `/town` (from the datapack's town table): 1 Dawnport Tutorial, 2 Dawnport, 3 Rookgaard, 4 Island of
Destiny, 5 Ab'Dendriel, 6 Carlin, 7 Kazordoon, 8 Thais, 9 Venore, 10 Ankrahmun, 11 Edron, 12 Farmine, 13 Darashia,
14 Liberty Bay, 15 Port Hope, 16 Svargrond, 17 Yalahar, 18 Gray Beach, 19 Krailos, 20 Rathleton, 21 Roshamuul,
22 Issavi, 23 Event Room, 24 Cobra Bastion, 25 Bounac, 26 Feyrist, 33 Blue Valley.

## Test and debug tools

Use these on the local server only. Several delete items.

| Command | Rank | Usage | What it does |
| --- | --- | --- | --- |
| `/test` | God | `/test <name>` | Runs the in-server test `deploy/tests/<name>.lua` and prints PASS/FAIL lines. Exists only when Canary is started by `deploy/tests/run.ps1`; the live server does not have it. |
| `/hit` | God | `/hit [<damage> or kill][, <element>]` | Hits your target, or the monster you face or stand next to, for exact damage (default 10,000 death) through normal combat, so resistances and boss mechanics apply. Elements: physical, fire, energy, earth, ice, holy, death. `kill` = up to 50 full-health hits. |
| `/simraid` | God | `/simraid <initial %>, <target % per day>, <max % per check>` | Simulates the raid chance system until it triggers 10 times, 10 years of checks or 2 seconds, whichever comes first. The last two values must be above 0 (before 2026-10-01, 0 values froze the server for good). It still holds the server for up to 2 seconds: not on the live server. |
| `/createloot` | God | `/createloot <1-10000>` | Fills your loot pouch (Store inbox) with random test items and gems. |
| `/addloot` | God | `/addloot <item> [count]` | Creates an item in your loot pouch. Count after a space, not a comma; 100 at most for stackables. |
| `/createtestshop` | God |  | Puts one of every loot-shop item into your loot pouch (hundreds of items). |
| `/countloot` | God |  | Counts the items in your loot pouch. |
| `/clearloot` | God |  | Deletes everything in your loot pouch. No confirmation. |
| `!testcontainer` | God | `!testcontainer` or `!testcontainer remove` | Counts the items in your backpack. `remove` **deletes everything in it**. |
| `/testlog` | God | `/testlog <level>, <message>` | Writes the message to the server log at level info, warn, error or debug. |
| `/testmessage` | God | `/testmessage <type>[, <colour>]` | Sends you a test message of that message type. |
| `/testicon` | God | `/testicon <n>[, <n>...]` or `/testicon special, <n>` | Shows status icons on your own client only. |
| `/bakragoreicon` | God | `/bakragoreicon <n>` or `/bakragoreicon remove` | Gives you a Bakragore icon, or removes them. |
| `/playericon` | God | `/playericon <icon 0-24>, <count>[, up or down]` | Shows a counting creature icon over you. |
| `/testtaintconditions` | God |  | Re-applies your own Soul War taint condition. |
| `/bless` | GM |  | Re-sends your blessing status to your client. Prints nothing. |
| `/areasound` | God | `/areasound <id>[, <id2>]` | Plays a sound effect to players near you. |
| `/internalsound` | God | `/internalsound <id>[, <id2>]` | Plays a sound effect to you only. |
| `/globalsound` | God | `/globalsound <id>[, <id2>]` | Plays a sound effect to every online player. |
| `/ambientsound` | GM | `/ambientsound <id>` | Sends you an ambient sound. |
| `/musicsound` | GM | `/musicsound <id>` | Sends you a music track. |

## Player commands (everyone, gods included)

These work for every account. Commands with no usage shown take no parameters.

| Command | Usage | What it does |
| --- | --- | --- |
| `!aol` |  | Buys an amulet of loss for 50,000 gold (carried gold first, then the bank). |
| `!autoloot` | `!autoloot on` / `all` / `off` | Loots kills automatically. `on` skips bosses, `all` includes them. Off until first used. |
| `!b` | `!b <message>` | Guild leader or vice-leader only: message to every online guild member. 200 letters, 30 s cooldown per guild. |
| `!balance` |  | Shows the bank balance. |
| `!bless` |  | Buys every missing blessing (no Twist of Fate on this Optional PvP world). Refused in fight outside a protection zone. |
| `!checktaint` |  | Soul War: shows your taint level. |
| `!checkvip`, `!vip` |  | Shows the VIP time left on the account. |
| `!commands` |  | Opens a window listing the player commands. |
| `!deposit` | `!deposit <amount>` or `!deposit all` | Carried gold into the bank. |
| `!events` |  | Window: events now and the next 5, boosted creature and boss, weekly raid times. |
| `!flask` | `!flask on` / `off` | `on` = no empty flasks after potions; `off` = flasks again. |
| `!here` |  | Answers a GM presence check (`/botcheck`). |
| `!hiddenshop` | `!hiddenshop on` / `off` | `on` hides items an NPC would buy that you are not carrying. |
| `!hunt` |  | Moon Hunts status: running hunts, rank, Moon Marks. |
| `!livestream` | `!livestream <sub>[, <value>]` | Level 200+: stream your game to viewers. Subcommands: on, off, show, kick, ban, unban, bans, mute, unmute, mutes, password, desc, status, help. +5% experience while streaming without a password. Viewers log in with the e-mail `@livestream` and any word as password (the stream's password if it has one), in the same client as the streamer; the website's Livestreams page lists who is live. Viewers see the streamer's screen, backpacks and VIP list, not private messages. |
| `!online` |  | Players online, split into training, idle and active. |
| `!outfit` |  | Guild leader only: copies the leader's outfit colours to every online member. 5 min cooldown per guild. |
| `!position` |  | Senior tutor and up: shows your position. |
| `!refill` |  | Recharges one of each charged item you carry (pendulet, sleep shawl, rings...) for 2 or 5 silver tokens each. |
| `!report` | `!report <name>, <reason>` | Level 20+: reports a character to the team (Admin > Anti-Bot). 5 reports per account per day. |
| `!serverinfo` |  | Window with rates and rules taken from the live config. |
| `!time` |  | Tibia time and whether it is day or night. |
| `!transfer` | `!transfer <name>, <amount>` | Bank to another character's bank, online or offline. |
| `!uptime` |  | Time since start and time to the next server save. |
| `!withdraw` | `!withdraw <amount>` | Bank to inventory. No `all`. |

**Turned off:** `!buyhouse`, `!sellhouse` and `!leavehouse` are not loaded because houses go through Cyclopedia auctions.
`!emote` answers that emote spells are disabled. `!reward` does nothing (`toggleReceiveReward = false`).

## Known limits (what stays as it is)

These were looked at on 2026-10-01 and kept; know them before you use the command.

- `/closeserver shutdown` has no countdown. Use `/closeserver save` for a restart with warnings.
- `/clean`, `/r all`, `/clearloot` and `!testcontainer remove` cannot be undone.
- Plain `/owner` (no word) clears the house owner without asking.
- `/attr type, 6` makes an account God, saved at once.
- `/setkv` runs the value as Lua: type only numbers, true/false or "quoted text".
- `/setflag`/`/removeflag` always change the whole group: Canary keeps flags on groups, not on characters.
- `/addbosskill` with a player who is not online changes your own character.
- `/unban` always answers "unbanned"; `/ipban` hits everyone on the IP.
- `/namelock` cannot be lifted by a command (only in the database).
- `/spawn` and `/n` (without `,true`) last until the next restart; `/n <npc>,true` writes the NPC into the map's NPC file.
- `/addachievement` by name fails for names with small words: use the id.
- The dust commands raise a script error when the amount is missing (harmless; give the amount).
- `/simraid` holds the server while it simulates (up to 2 seconds): never on the live server.
- `/reload` is off: restart the server to load script changes. A change in `config.lua` also needs a restart for the
  settings read only at startup (the ports, `ip`, `authType`, the database settings, `toggleMapCustom`, the depot
  settings, the map's name): a config reload keeps their old values (`deploy/tests/p6_config_reload.ps1`).

## Helping players

- **"I can't cast an attack spell: Sorry, not possible."** On our Optional PvP world, as in real Tibia, a player who is
  not the first one on their square cannot use attack spells, area or field runes, Heal Friend (sio) or Mass Healing
  (and the party spells); healing themselves, haste and other support spells, making runes and runes on a target still
  work (since 2026-10-05, engine diff i08; before it every spell was refused). They walked through another player (on
  Optional PvP two tries in two seconds put you on their square), were teleported onto someone, or stand on a summon's
  or familiar's square. Tell them to step to a free square; it works again at once. Outside protection zones the game
  tells them itself, at most every 5 minutes: "You share this square: attack spells and area runes don't work here.
  Step aside."
- **Swearing at NPCs.** Guards answer "Take this!" and burn the player (5 x 10 hit points in Thais, 10 x 10 elsewhere);
  the king's and queen's guards leave them at 1 hit point; some officers only say "Take this!". The talk goes on. This
  is real Tibia, not a bug.
- **Transfers to a wrong name** are answered "does not exist" and nothing is logged; check the spelling with the player.
- **"My health and mana don't come back in the depot / on the boat."** In a protection zone nothing regenerates (food,
  Recovery and regenerating items alike) unless the player has a daily reward streak AND stands on a **Resting Area**:
  depots (not Krailos, Feyrist or Bounac), temples (not Krailos or Feyrist), every house and guildhall, the
  Adventurers' Guild. The streak gives health from day 2, mana from day 3, both doubled from days 5 and 6, soul points
  from day 7 (stamina refills in every protection zone here anyway). Only there the status bar shows "Within Resting
  Area" (no bonus yet) or "Within Active Resting Area" (hover it for the bonuses). Boats, shops, banks and quest rooms
  are protection zones without it. Real Tibia does the same (since 2026-10-06, engine diff j04; Canary gave the bonus in
  every protection zone). A god reads a streak with `/getkv daily-reward.streak, <name>`.
