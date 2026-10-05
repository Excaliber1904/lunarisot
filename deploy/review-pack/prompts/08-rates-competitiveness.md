# Area 08: Rates, progression pacing and competitiveness

**Priority:** high, right after security, safety and stability (zips 01-07).

**Why now:** the rates decide whether players stay for months or burn out in weeks, and they can only change freely
before the beta (14 Nov 2026); after launch on 12 Dec there are no wipes. We compete directly with RubinOT and the
other big Open Tibia servers for the same players. **Our goal: keep players engaged for a long time**: no levelling
so fast that they run out of things to do, and none so slow that they quit.

## What is in this zip

Every number that sets the pace of the game:

- `deploy/server-overrides/data/stages.lua`: experience, skill and magic-level stages (our decision D3: RubinOT's
  experience stages up to level 400, then each stage 20% slower; RubinOT's skill and magic stages).
- `deploy/config-settings.lua` (our values) over `server/config.lua.dist` (Canary's defaults for everything we did
  not set): loot x1, spawn x1, the low-level bonus (+50% to level 50), stamina, party sharing, blessings, prey, house
  rent, the livestream bonus.
- How experience is calculated: `data/events/scripts/player.lua` (stamina, XP boosts, prey, low-level bonus, VIP,
  events).
- Everything that adds to it: VIP (`vip.lua`), loyalty (`loyalty.lua`), daily boosts, the event calendar (double
  experience and skill events), Moon Hunts (our daily hunting tasks, `moon_hunts.lua`, with their hunts and levels),
  Founder packs, exercise weapons (and their store offers), blessings and death penalties, and the in-game store's
  other progression offers.
- `generated/monsters.csv`: every monster with its experience, health, Bestiary class and how many spawn on the map;
  `generated/stages-summary.md`: our stages next to RubinOT's.
- Our research: `deploy/content-research/E-competitors.md` (RubinOT, Aurera, Gunzodus, Kingsvale, Taleon and more,
  as of 4 Oct 2026), `F-balance.md` (monster bands, gold per 1,000 experience, equipment and quest rewards, an
  experience-curve check), `deploy/SERVER-INFO.md` (our public rates page), `deploy/VIP-LOYALTY-PLAN.md`,
  `deploy/EVENT-CALENDAR.md`, `deploy/TASK-SYSTEM.md`, and every decision we made (`tracker/LAUNCH-PLAN-decisions.md`).

If you can browse the web, check the competitors' current rates on their own websites and on otservlist.org and
say where each number came from. Mark any number you are not sure of.

## Reading order

1. `deploy/SERVER-INFO.md`, `deploy/server-overrides/data/stages.lua`, `deploy/config-settings.lua`
2. `deploy/server-overrides/data/events/scripts/player.lua`
3. `vip.lua`, `loyalty.lua`, `daily_boosts.lua`, `event_calendar.lua`, `moon_hunts.lua`, `blessing.lua`, `founder.lua`
4. `deploy/content-research/E-competitors.md`, then `F-balance.md`
5. `generated/stages-summary.md`, `generated/monsters.csv`
6. `tracker/LAUNCH-PLAN-decisions.md` (D3, D5, D7, D12, D30 and D78 matter most here), then the rest

## What we want (this zip uses its own sections instead of the brief's Part A and Part B)

### 1. Time to level

A table of the hours of hunting, and the calendar days, to reach levels 50, 100, 150, 200, 300, 400, 500, 600, 800,
1,000 and 1,200 for three players: casual (2 hours a day), regular (4 hours a day) and hardcore (10 or more hours a
day). Base it on realistic experience per hour on the real Tibia map at each level band (the monsters and hunts in
this zip), with our stages, stamina, the low-level bonus and VIP, and once more with typical boosts. State your
assumptions. Put RubinOT and two or three other big servers next to it.

### 2. Pacing problems

- **Cliffs and plateaus:** sudden drops where players feel punished. For example: at level 51 both the stage
  (x80 to x60) and the +50% low-level bonus end at once (about x120 to x60); at 201 the stage halves (x30 to x15);
  at 401 it drops a third. Say which drops hurt, and suggest smoother steps that keep the total time the same or
  longer.
- **Too fast or too slow:** the bands where players will race past content (and miss quests, gear and hunts made for
  their level), and the bands where they will stall and quit.
- **Content gates:** compare the level curve with when the important content opens (the big quests, bosses and
  hunting areas of 15.11): will a regular player reach it at a good moment, too early, or too late?
- **Skills and magic level:** time to sword, axe, club and distance 100/110/120 and magic level 80/100/120 for each
  vocation, from hunting and from exercise weapons. Balance between vocations. Is training on exercise weapons
  (sold in the store) too strong a pay-to-progress path?

### 3. Stacking

The highest experience multiplier a player can reach by stacking everything at once (stage, low-level bonus, stamina,
XP boost, prey, boosted creature, VIP, loyalty, daily boosts, events, livestream), at levels 8, 50, 200 and 600. Is
any combination absurd? Which bonuses should not stack, or need a cap? The same for skills and loot.

### 4. Economy versus pace

With loot x1 and fast experience, do players earn enough gold at each level band for supplies, imbuements,
blessings, the forge and houses, or will they out-level their wallets (and feel pushed to buy coins)? Is loot x1
right? What about the death penalty at each level (what a death costs in hours of hunting)?

### 5. The long game

Where players will hit "nothing left to do", and what keeps level 500+ players logging in (bosses, the Bestiary,
charms, achievements, the Wheel of Destiny, the Forge, the Hall of Fame, Moon Hunts, events). What to add or change
so that a player is still engaged after 6 and 12 months.

### 6. Competitiveness

A head-to-head table against RubinOT and the other big servers: rates, PvP type, client, VIP price and perks, the
store, features, quality of life, events, anti-bot, uptime and trust, website and community. Where we are better,
equal or worse. Then the **top 10 recommendations to make LunarisOT more competitive**, ranked by impact and effort,
each fitting our rules (or saying which rule or decision it would change and why).

### 7. Your recommended rates

A final recommended `experienceStages`, `skillsStages` and `magicLevelStages`, written in the same Lua format as
`stages.lua`, plus any `config-settings.lua` values you would change, each with a one-line reason. If you think our
current rates are already right, say so and explain why.

### 8. Problems

Any place where the code does not match the public rates page (`SERVER-INFO.md`) or our decisions, and any bug in how
bonuses are calculated, in the brief's Part A format.

Keep the whole answer under about 12,000 words; tables count.
