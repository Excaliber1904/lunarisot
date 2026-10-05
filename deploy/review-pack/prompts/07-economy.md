# Area 07: Game systems: economy, exploits, balance and performance

**Why now:** after launch there are no wipes, so one gold or item exploit that slips through stays forever. These
scripts also run on every kill, login and server tick, so they decide whether the server stays smooth at 1,000
players.

## What is in this zip

Our changed Lua systems (`data/libs/systems/`: economy, anti-bot, blessings, daily boosts and rewards, the event
calendar, Exaltation Forge prices, Founder, Hall of Fame, hirelings, loyalty, Moon Hunts, VIP), shared Lua functions
(`data/libs/functions/`), the NPC library (`data/npclib/`: buying and selling), our changed scripts
(`data/scripts/`: talkactions, creature scripts, event callbacks, global events, spells, and the OTServBR scripts we
changed, without quests), the daily reward module, the config we apply (`config-settings.lua`), the storage checker,
GM rules, server info and audits. Also two generated tables from all 1,000+ NPCs (`generated/`):
`npc-prices.csv` (every item that NPCs both sell and buy, with the cheapest buy and best sell price) and
`npc-arbitrage.csv` (items an NPC buys back for more than another NPC sells them).

## Reading order

1. `generated/npc-arbitrage.csv` and `generated/README.md`
2. `deploy/server-overrides/data/npclib/`
3. `data/libs/systems/economy.lua`, `hireling.lua`, `blessing.lua`, `daily_reward.lua`, `moon_hunts.lua`,
   `anti_bot.lua`, `exaltation_forge.lua`
4. `data/scripts/talkactions/` (player commands first), `data/scripts/globalevents/`, `creaturescripts/`,
   `eventcallbacks/`
5. `data/libs/functions/`, `config-settings.lua`, `SERVER-INFO.md`, then the rest

## Part A: hunt for

- Gold and item duplication: NPC buy and sell gaps (the arbitrage table), house leave and transfer with items,
  hirelings, trades, depot and inbox moves, store items sold to NPCs, anything that gives items before checking cap
  or space and then refunds.
- Rewards claimable twice: daily rewards, Moon Hunts, tasks, boosts and events (relogging, two characters, server
  save timing, time zones).
- Player commands: spam or database-heavy commands that a player can repeat to lag the server, information leaks.
- GM and god commands: missing permission checks.
- Boosts that stack beyond what was intended (experience, loot, VIP, events).
- Anti-bot: easy false positives that would punish real players, and easy ways around it.
- Storage key collisions between systems; nil errors that break a script for everyone.

## Part B: improvements we would like your view on

- Performance: work done on every kill, login or tick (database queries, loops over all players, string building)
  that should be cached, batched or moved.
- Economy health: the gold sinks and sources we are missing, and the numbers to watch after launch.
- Retention ideas that fit these systems (Moon Hunts, daily boosts, events) without breaking "real Tibia".

## Out of scope here

Quest scripts (zip 09), the in-game store and payments (zip 02), engine C++ (zip 06), rates and levelling pace
(zip 08).
