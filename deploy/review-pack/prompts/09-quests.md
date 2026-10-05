# Area 08: Quest scripts

**Why now:** quests are where players spend their first weeks. A reward that can be taken twice is an economy
exploit; a quest that gets stuck is a support ticket and a lost player.

## What is in this zip

The quest scripts we changed or added (`data-otservbr-global/scripts/quests/`), the quest libraries
(`data-otservbr-global/lib/quests/`) and core libraries (`lib/core/`, including the storage keys), our quest designs
(`deploy/quests/*.md`: Ravenous Madness, Isle of Destiny, the Goblin Merchant, the Venore Daily Tasks, The Curse
Spreads, and the quest register), the playtest guide, and the storage checker (`tools/storage-check.php`).

## Reading order

1. `deploy/quests/QUEST-REGISTER.md`
2. `deploy/server-overrides/data-otservbr-global/lib/core/` (storages first)
3. the scripts of our five new quests (the designs in `deploy/quests/` name their files), then their designs
4. the rest of `scripts/quests/` and `lib/quests/`
5. `deploy/QUESTS-PLAYTEST.md`, `tools/storage-check.php`

## Part A: hunt for

- Rewards claimable twice: storage set after the reward instead of before, several chests or levers, relogging
  mid-step, two characters on one account, server save in between.
- Rewards lost: the item is given when the backpack is full or the player is over capacity.
- Quests that get stuck: a state that cannot move forward, NPC topics that never unlock, conditions that can no
  longer be met.
- Teleports into walls or unreachable spots; boss rooms (timers, kicks, entry checks, two teams at once).
- Storage keys shared by mistake across quests; missing level or vocation checks.
- Nil errors or wrong arguments that break a script for everyone.

## Part B: improvements we would like your view on

- Clearer Quest Log texts and hints so players do not get lost.
- Quality of life (skipping dialogue already heard, clearer reward messages).
- Gaps in the playtest guide, and quest ideas that fit our content plan.

## Out of scope here

The game systems (zip 07), engine C++ (zip 06).
