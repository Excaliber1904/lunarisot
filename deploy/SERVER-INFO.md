# LunarisOT: Rates and Rules

The single source of truth for every rate and rule on world 1 ("Lunara"). The website's server-info page (Phase 5)
is built from this file, and the game's `!serverinfo` shows the same values, generated from the live settings.
Where a value lives: `deploy/config-settings.lua` (config.lua values), `server/data/stages.lua` (rate stages), and the
scripts named below. Change the setting first, then this file. `deploy\tests\server-info-check.ps1` checks the two agree.

## At a Glance

| | |
|---|---|
| World Type | **Optional PvP**: players can't attack each other or each other's summons, except in arenas. No skulls and no guild wars |
| Experience | **x50 → x80 → … → x1** by level (table below), **+50% up to level 50** |
| Skills / Magic Level | **x10** at the start, down to **x2** (tables below) |
| Loot | **x1** (the normal rate), respawn x1 |
| Premium | **Free for everyone** (all boats, carpets, spells, promotion). VIP is optional and paid (see VIP) |
| Blessings | **All free up to level 50** |
| Party Bonus | +20% / +30% / +60% / +100% for 1 / 2 / 3 / 4 or 5 vocations (as in the real game) |
| Houses | Weekly rent from your bank, lost after 7 days without logging in, 3-day auctions |
| Server Save | Every day at **06:00 US Eastern**, with a restart |
| Map and Client | The real map, client 15.11 |

## Experience by Level

| Levels | Rate | | Levels | Rate |
|---|---|---|---|---|
| 1-8 | x50 | | 501-600 | x5.6 |
| 9-50 | x80 | | 601-700 | x4.8 |
| 51-100 | x60 | | 701-800 | x4 |
| 101-150 | x40 | | 801-900 | x3.2 |
| 151-200 | x30 | | 901-1000 | x2.4 |
| 201-300 | x15 | | 1001-1200 | x1.6 |
| 301-400 | x12 | | 1201-1400 | x1.2 |
| 401-500 | x8 | | 1401+ | x1 |

Up to level 400 these are the rates of the biggest real-map servers; from 401 every stage is 20% slower, for a longer
high-level chase and a slower economy. The rate multiplies the monster's experience together with these bonuses:

- **Low level**: +50% up to level 50.
- **Stamina**: +50% while stamina is between 42:00 and 39:00 ("happy hours"); half experience and **no loot** at 14:00
  and below; nothing at 0.
- **Boosted creature**: double experience, extra loot and faster respawn for the day's boosted creature (picked as in
  the real game: never Hard or Challenging, always one that spawns, no repeat within 30 days; the boosted boss also has
  no repeat within 30 days and resets everyone's cooldown for it). **Prey**: the prey bonus (list reroll 150 gold per
  level).
- **XP boosts** from the store and the daily reward, as in the real game.
- **Livestream**: +5% while a level 200+ player streams without a password (`!livestream on`). Viewers log in with the
  e-mail `@livestream`; the [Livestreams](/livestreams) page lists who is live.
  <!-- owner 2026-10-01: Canary's +15% would have been a hidden rate for everyone 200+ -->


The client's skills window shows the base rate for your current stage (it follows you when you level into the next
stage).

## Skills and Magic Level

| Skill Level | Rate | | Magic Level | Rate |
|---|---|---|---|---|
| 0-80 | x10 | | 0-80 | x10 |
| 81-100 | x7 | | 81-100 | x7 |
| 101-120 | x4 | | 101-120 | x4 |
| 121+ | x2 | | 121-130 | x3 |
| | | | 131+ | x2 |

These also apply to exercise weapons and offline training.

## Party

Shared experience as in the real game: +20% (one vocation), +30% (two), +60% (three), +100% (four or five), divided
between the members. The lowest level in the party must be at least two thirds of the highest: a level 150 shares
with level 100 and up.

## Death and Blessings

- **Up to level 50** every login gives you all blessings for free (the Adventurer's Blessing, extended from the real
  game's level 20): you lose no items and less experience when you die.
- From level 51: buy blessings from the priests or with `!bless` (the real game's prices); `!aol` buys an amulet of
  loss.

## Stamina

42 hours, as in the real game. It refills:
- **Logged out**: after 10 minutes, 1 minute per 3 minutes; between 39:00 and 42:00, 1 minute per 6 minutes
  (so 39:00 → 42:00 takes 18 h 10 min).
- **Online in a protection zone** (temples, depots, houses): 1 minute per 2 minutes, 1 per 4 minutes above 39:00
  (1.5 times the real game's resting-area rate).

## Loyalty

Loyalty points come with your account's age: **1 point for every 30 days**. Every **30 days of VIP bought** add **1
more point**, counted when you buy them (VIP given by the team doesn't count). The points belong to the account, so all
its characters share them. Each title raises **all skills and magic level** as a share of your skill progress, from
**+4% at 1 point** up to **+50% at 24 points**: at the top that is worth about 4 skill or magic levels. Every title can
be reached with time alone, the highest in about 2 years; with VIP all the time, in about 1 year. Your title shows in
the Cyclopedia and when others look at you; `!serverinfo` shows your points.

| Title | Points | Bonus |
|---|---|---|
| Moonlit Wanderer | 1 | +4% |
| Night Watcher | 2 | +8% |
| Lantern Bearer | 3 | +12% |
| Crescent Guardian | 5 | +16% |
| Moonsworn Ranger | 7 | +20% |
| Silver Sentinel | 9 | +25% |
| Keeper of the Tides | 12 | +30% |
| Starwarden | 15 | +35% |
| Eclipse Sage | 18 | +40% |
| Celestial Savant | 21 | +45% |
| Luminary of Lunaris | 24 | +50% |

## Houses

- Bought through the **Cyclopedia house auction** in the client. Auctions last **3 days**. No level requirement.
- **Rent every 7 days**, taken from the owner's bank: a quarter of the house's monthly rent in the real game (a typical
  house costs 25,000 gold a week). If the bank does not cover it, the owner is told at each server save and loses the house
  after **7 unpaid server saves**; its items go to the owner's depot.
- A house is also lost after **7 days without logging in** (**10 days** for VIP accounts).
- Owners get a message at their next login about due rent or a lost house.

## VIP

Everyone is premium; VIP is optional and paid, for the whole account, bought with Lunari in the game's Store (VIP Shop)
or on the website. What VIP gives:

- **+10% experience** from monsters (shown in the client's experience rate)
- **Exercise weapons train 10% faster**
- **+10 health and +20 mana every 3 seconds** (outside protection zones, like food)
- Keep your house for **10 days offline** (instead of 7)
- The **Celestial Avenger** outfit with both addons and the **Dawnbringer, Wrathfire and Skybreaker Pegasus** mounts,
  yours while VIP lasts
- Others see "He is VIP." when they look at you; `!checkvip` shows your VIP time
- **+2.5% critical hit chance** (shown in your skills)
- Your **familiar hits 25% harder**
- **Full Protection** from Henricus once you have finished The Inquisition Quest: all **seven** blessings, the two
  blessings of the mountain included, each at its normal price (without VIP: the five blessings, 10% more)
- **+8% weapon proficiency** experience
- **Wheel of Destiny cooldowns 20% shorter:** Gift of Life (24 / 16 / 8 hours by stage instead of 30 / 20 / 10) and
  the Avatar spells
- **Every imbuement pauses in protection zones** (without VIP only the damage imbuements do)
- **VIP first in the login queue** when the server is full

VIP time: 30, 90, 180 or 360 days (300 / 850 / 1,600 / 3,000 Lunari). Every 30 days of VIP bought also add 1 loyalty
point (see Loyalty).

## Quality of Life

- `!autoloot on` (or `all` for bosses too) loots the monsters you kill automatically, following the client's Quick Loot
  settings. Off by default.
- Gold stays gold: no automatic bank deposit (use the gold pouch and the bank).
- Prey, task hunting, bestiary, bosstiary, daily reward, boosted creature and boss, forge, Wheel of Destiny, weapon
  proficiency: as in the real game.
- Idle characters are logged out after 15 minutes.
- Spells come with your level: you learn your vocation's spells automatically when you reach their level, with no
  teacher to visit and no gold to pay. When you level up, the game tells you which new spells you can use. Spells from
  the Wheel of Destiny and from quests still have to be earned.

## Starting Out

New characters are made on the website: any of the five vocations, starting at **level 8** in Thais, Carlin or Venore
with their vocation's equipment, a backpack, rope, shovel and potions. The first login shows a welcome window with
the rates at your level, the free blessings and the commands to know.

## Commands

`!serverinfo`, `!commands`, `!online`, `!uptime`, `!autoloot on|all|off`, `!bless`, `!aol`, `!balance`,
`!deposit`, `!withdraw`, `!transfer`, `!flask`, `!refill`, `!hiddenshop`, `!livestream`, `!time`, `!checktaint`,
`!checkvip`;
guild leaders: `!b <message>` (with vice-leaders) and `!outfit`. What each one does: the [Commands](/commands) page, or
`!commands` in the game.

## What Differs from the Real Game (and Why)

| | The Real Game | Here | Why |
|---|---|---|---|
| Rates | x1 | Stages x80 → x1 | A fast, modern real-map server |
| Premium | Paid | Free for everyone | VIP is the optional paid part (see VIP) |
| Adventurer's Blessing | Up to level 20 | Up to level 50 | Fewer frustrating early deaths |
| Stamina in Protection Zones | 1 per 3 min (with a daily-reward streak) | 1 per 2 min, always | Faster server |
| House Rent | Monthly | Weekly, a quarter of the monthly price | Inactive owners' houses come free sooner |
| House Inactivity | None | 7 days | The same |
| House Auction | Fixed length | 3 days | Faster |
| Loyalty | 1 point per day | 1 point per 30 days, +1 per 30 days of VIP bought | Our own 11 titles; the top bonus (+50%) in about 2 years, or 1 with VIP, instead of 10 years |
| Autoloot | No | Opt-in `!autoloot` | Fewer reasons to use a bot |
| Spells | Bought from NPCs | Known from their level on | Less running around |<!-- owner, D29 -->

Everything else (monsters, skills, death, the market) follows the real game. Quests and NPCs are being checked one by
one: the [Changelog](/change-log) lists every fix.
