# Captain Iglues Treasure Quest: Truth Sheet

<!-- The first truth sheet (Q0 quest foundation chat, 2026-10-05): the example for deploy/quests/truth/TEMPLATE.md and
the whole pipeline (truth sheet, static check, fix, walkthrough test, register row). -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-A1 (done early by the Q0 chat as the pipeline's example; P0-A1 skips it) |
| Chat, date | Q0 quest foundation chat, 2026-10-05 |
| Static check | `tools/quest-audit`: 0 new problems (515 known, none about this quest) |
| Walkthrough test | `deploy/tests/ciq_full.lua` (25 checks, all pass; Bot Tester 1 unchanged after), in `deploy/tests/quest-regression.ps1` as `ciq` |
| Commit | the "Q0 step 7" commit (`git log --grep "Q0 step 7"`) |

## The Quest in Short

A free-account Rookgaard quest, also called the Orc Language Quest or Salmon Quest. Below the poison spider tower in
northern Rookgaard, six floors down, a walled room holds two chests guarded by two Skeletons: the left one is a
daily-respawn container with salmon and the letter "Treasure of Captain Iglue", the right one a quest chest with 2
salmon, once per character. Amber in the Rookgaard Academy trades a word of the Orcish language for a salmon. No level
is required (TibiaWiki BR says 2), level 5 is recommended, and a rope is needed.

## Missions

None: one quest chest, no NPC starts or ends it.

## NPCs and Keywords

Amber, Rookgaard Academy, 32104,32180,8 on our map. Her lines below are CipSoft's (s2ward transcript); they are the
quest's "Orc Language" part. Keywords in braces are how our NPC files mark them.

| Player says | Amber answers |
|---|---|
| orcs | Not the nicest guys you can encounter. I had some clashes with them and finally ended up being their {prisoner} for a few months. |
| prisoner / language | I speak some Orcish words, not many though, just a few basics like '{yes}' and '{no}'. |
| (then) yes | It's 'mok' in Orcish. I tell you more if you bring me some {food}. |
| (then) no | In Orcish that's 'burp'. I tell you more if you bring me some {food}. |
| food | My favourite dish is {salmon}. Oh please, bring me some. |
| salmon | Yeah! If you give me some salmon, I'll tell you another Orcish word. Okay? |
| (then) yes, with salmon | Thank you. Orcs call arrows 'pixo'. (one salmon is taken) |
| (then) yes, without | You don't have any salmon! |
| (then) anything else | Ok, then I won't tell you another Orcish word. |

The Orcish words matter for the Blind Orc's trade (TibiaWiki BR).

## Quest Log

None in real Tibia.

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Start: the poison spider tower | | 32058,32091,7 (TibiaWiki; TibiaMaps marks a "Spider lair" way down at 32051,32110,7) | | one floor down, then holes and stairs to floor 13 |
| Stairs of the chest room | 1947 | 32034,32120,13 | | up to floor 12 |
| Left chest | 2472 | 32038,32121,13 | none (a map container) | daily respawn: 12 salmon (3579) and a stamped letter (3506), text "Treasure of Captain Iglue", author Iglue |
| Right chest | 2472 | 32039,32121,13 | uid 5028 (set at startup from `startup/tables/chest.lua` ChestUnique; handler `scripts/actions/system/quest_reward_common.lua`) | the quest chest: 2 salmon, once per character |

## Creatures and Bosses

Spiders and Poison Spiders on the way (two poison gas fields on one floor); two Skeletons guard the chest room (our
spawns: 32038,32120,13 and 32041,32124,13, 90 seconds). No boss.

## Rewards

- The quest chest: 2 salmon, once per character. Message "You have found 2 salmons."; opened again: "The chest is
  empty."
- The left chest is not the quest reward: whoever comes first takes its salmon and letter, and they come back with the
  daily respawn (on our server: every restart, so the 06:00 server save).
- Amber: an Orcish word for a salmon (no item).

## Gates and Timers

Free account. Level 0 (TibiaWiki) or 2 (TibiaWiki BR); level 5 recommended. A rope for the way. The quest chest has no
timer (once per character); the left chest respawns daily.

## Sources

All revisions are older than 14 Oct 2025, so they describe the game at 15.11.

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Captain Iglues Treasure Quest" | rev 1044895, 2023-11-11 | infobox: names, reward, location, level, dangers |
| TibiaWiki "Captain Iglues Treasure Quest/Spoiler" | rev 1013321, 2023-07-14 | the route, both chests and their contents, the Skeletons |
| TibiaWiki "Treasure of Captain Iglue (Book)" | rev 1022102, 2023-07-28 | the letter: a stamped letter, its text and author, a daily respawn with up to 12 salmon |
| TibiaWiki "Stamped Letter" | rev 1103613, 2025-05-26 | item id 3506 |
| TibiaWiki BR "Captain Iglues Treasure Quest" | oldid 310525 (validated 2021-05-21) | second opinion: right chest 2 salmon, left chest up to 12 salmon and the letter (daily), level 2 |
| s2ward/tibia `data/npcs/text/Rookgaard/Amber.txt` | commit 97195f0ce55b, 2024-07-02 | Amber's lines (CipSoft) |
| TibiaWiki "Amber/Transcripts" | rev 284551, 2010-03-08 | older lines only ("favorite", "bring me some of it"): s2ward wins |
| TibiaMaps `markers.json` | b42d73529c18 (reference/tibiamaps) | the "Spider lair" marker |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| The quest chest gave 1 salmon (`{ 3579, 1 }`; its own comment said 2) | `startup/tables/chest.lua` [5028] | fixed: 2 salmon |
| Amber said "My favorite dish" (CipSoft: "favourite") | `npc/amber.lua` | fixed (the line copied from the s2ward transcript) |
| The MAP-007 test expected 1 salmon | `deploy/tests/map007_duplicate_chests.lua` | expects 2 now |
| The left chest on our map holds 12 salmon and the stamped letter (text "Treasure of Captain Iglue") | the main map | already right: nothing to do |
| Amber's answers marked `reset = true` reach `NpcHandler:say` twice (Canary's `StdModule.say` says the text, then its reset branch says it again) | `data/npclib/npc_system/modules.lua` | nothing to do: the second call cancels the first, still waiting, so the player sees each line once (`NpcHandler:say` stops the pending event); `n3_lib` lists both calls |

## Open Questions

- The way from the tower down to floor 13 is not walked by a bot (the chest room, its stairs and a path inside it
  are checked); the owner's playtest covers it (`deploy/QUESTS-PLAYTEST.md`).
- Required level: 0 (TibiaWiki) or 2 (TibiaWiki BR); neither the real chest nor ours checks a level, so nothing to do.
