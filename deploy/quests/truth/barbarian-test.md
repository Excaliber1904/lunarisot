# The Barbarian Test Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-D (Travel and access gates II) |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: see the register row |
| Walkthrough test | see the register row; in `deploy/tests/quest-regression.ps1` as `bt` |
| Commit | see the register row |

## The Quest in Short

Svargrond's jarl Sven tests foreigners who want to become honorary barbarians: ten sips of barbarian mead in a row
without passing out (the player brings the honey), hugging a sleeping bear knocked out with a full mead horn, and
knocking over a lonely mammoth after three mugs of mead. Passing makes the player an honorary barbarian: citizenship
of Svargrond, Buddel's boat, The Ice Islands Quest and the Svargrond Arena open, the achievements Bearhugger and
Honorary Barbarian. Premium; level 0, 25 recommended. The Quest Log keeps it under The Ice Islands.

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | Barbarian Test 1: Barbarian Booze | Sven (32202,31153,7): `barbarian`, `test`, `yes`, `yes` | `mead`, `yes` with a honeycomb: 20 sips from the mead bucket behind Sven; ten in a row without passing out ("The world seems to spin but you manage to stay on your feet."; else "The mead was too strong. You passed out for a moment."); then `mead`: the mead horn |
| 2 | Barbarian Test 2: The Bear Hugging | Sven: `mead` after the sips | the empty horn filled at the bucket, the full horn used on the sleeping bear north of the town (it falls unconscious), the bear used (hugged): the achievement Bearhugger; Sven: `hug` |
| 3 | Barbarian Test 3: The Mammoth Pushing | Sven: `hug` | three mugs of mead (or beer) drunk, the lonely mammoth north-west of the town used; Sven: `mammoth`: the achievement Honorary Barbarian |

## NPCs and Keywords

| NPC | Position | Keywords | Notes |
|---|---|---|---|
| Sven | 32202,31153,7 | `barbarian`, `test`, `mead`, `hug`, `mammoth`; greeting "Be greeted, Player! What brings you here?", goodbye "May wind and weather be with you, Player." (TibiaWiki's and CipSoft's transcripts) | after the test, his plain topics (CipSoft's transcript: N3) |
| Dankwart | 32202,31161,7 | sells mead in mugs | |
| Halvar | 32231,31097,7 | the arena's fights | "He'll only let you enter the arena if you completed the barbarian test" (TibiaWiki "Halvar") |

## Items and Positions

| What | Item id | Position | Does |
|---|---|---|---|
| honeycomb | 5902 | bears, wasps | one per 20 sips |
| the mead bucket | 7142 | 32201,31154,7 (behind Sven) | the sips; fills the empty horn |
| mead horn, empty / full | 7140 / 7141 | | "You can only fill it with mead from the bucket near Sven" (TibiaWiki) |
| sleeping bear | 7174 (unconscious 7175) | 32253,31049,5 | the full horn knocks it out; hugged when unconscious; it wakes up by itself after 5 s (items.xml: 7175 decays to 7174; test `bt_gates`) |
| the mammoth | 7176 (knocked over 7177) | 32154,31028,5 | used while drunk |

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Barbarian Test Quest/Spoiler" | 2024-12-23 (before 15.11's cutoff) | the method, Sven's quest lines, the messages |
| TibiaWiki "Barbarian Test Quest" | 2025-05-05 | premium, level, rewards |
| TibiaWiki "Mead Horn", "Mead Horn (Empty)", "Sleeping Bear", "Mammoth (Object)", "Bearhugger", "Honorary Barbarian", "Halvar", "Svargrond Arena", "Sven/Transcripts" | 2012-2025 | items, achievements, the arena's rule |
| CipSoft transcript (github.com/s2ward/tibia, Svargrond/Sven.txt) | copy in `deploy/n3/src/barbarian_test/` | Sven's plain topics and his greeting |
| Our map (mapaudit FIND) | 2026-10-07 | the bucket, the bear, the mammoth |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| The empty mead horn filled on any target and the full horn knocked out the bear from anywhere: the script checked that the bucket and the bear were on their squares, not what the horn was used on | `scripts/quests/barbarian_test/action_horn.lua` | fixed: only the bucket, only the bear; test `bt_gates` |
| Halvar let anyone fight in the arena | `npc/halvar.lua` | fixed: honorary barbarians only (TibiaWiki); the refusal line is ours |
| A player who refused the husky compensation (the test set back to -1) and took the test again had The Ice Islands Quest's progress set back to 1 | `npc/sven.lua` | fixed: set only from nothing |
| Sven answered "barbarian" only before the test, "quest" and "mammoths" not at all after it, and said goodbye without the name; none of his plain topics | `npc/sven.lua` | fixed; N3 (`deploy/n3/p0d_build.php barbarian`) |

## Open Questions

- **The mammoth after three mugs:** TibiaWiki says three mugs of mead or beer; ours needs the drunk condition (one
  drink gives it). Drinking only sets or extends the condition, so a count needs its own storage. Recorded.
- **Lines no source has:** Halvar's refusal (ours); Sven's "10 sips in a row. Yeah!" and the husky compensation talk
  (OTServBR's, kept).
- **A lost mead horn:** Sven gives it only at the step after the mead (the horn can be sold on the Market); a player who
  loses it can't hug the bear. No source says whether CipSoft gives another. Recorded.
- **"test" and "quest" during the test** (steps 1-7) get no answer; no source records Sven's lines there.
