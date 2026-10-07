# Killing in the Name of... Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED (the boss rooms, Grizzly Adams' bosses, the Quest Log; the batch's scope) |
| Tier, batch | P0 / P0-C2 |
| Chat, date | quest lane 2, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems |
| Tests | `deploy/tests/kn_boss_rooms.lua` (every room on the real map, a real entry into each, the visit rule), `kn_grizzly_boss.lua` (a real Snapper kill, the boss rules, the caps, the special tasks), `kn_quest_log.lua` (every mission against its task), `kn_djinn_reward.lua` (Malor's task lines; Malor's and Gabel's gold with no free capacity; 3d99c387); with `p4_grizzly_flow`, `p4_grizzly_data`, `p4_walter_flow` in `deploy/tests/quest-regression.ps1` as `kn` |
| Commit | see the register row |

## The Quest in Short

The Paw and Fur hunting society (Grizzly Adams, Port Hope) gives kill tasks by level range (6-49, 50-79, 80-129,
130+). A task gives experience, Paw and Fur points (ranks Huntsman, Ranger, Big Game Hunter, Trophy Hunter, Elite
Hunter) and some tasks a boss of their own; boss points let the hunter pick a boss. Each boss lives in a room behind a
teleport: one entry per boss task, ten minutes to kill and loot it. Other NPCs give their own tasks (Daniel Steelsoul,
Budrik, Lugri, Raymond Striker, Gabel, Malor, Walter Jaeger's Horned Fox via Budrik).

## The Rules Checked (TibiaWiki "Killing in the Name of... Quest/Spoiler", 2026-10-07)

| Rule | Source | Ours |
|---|---|---|
| A boss costs one boss point; no points: no boss | spoiler; CipSoft's "Do tasks for our society to earn the right to kill a boss." (s2ward Port Hope/Grizzly Adams) | fixed: OTServBR spent points it did not have and kept the boss question open, so each repeated boss name reopened a room and spent another point (negative points; Canary #2730 "the Snapper again and again") |
| At the most points of the level range: no points, but a boss of the range or below | "Players who have reached the maximum amount of points for their level's rank will not receive more points. When they complete tasks, however, they may select any boss in or below their level range." | fixed: a boss point per such task (OTServBR gave it only for a task with its own boss); the Elite Hunter (130+, 100 points) gains no more points (OTServBR kept adding them) |
| Lower-range bosses free for a level 130 hunter with 100 points and at least one boss point, once | spoiler | fixed: OTServBR gave every lower boss free to anyone above its range |
| Special tasks: Trophy Hunter rank and level 90 (Tiquanda's Revenge), level 100 (Demodras) | spoiler's "Special Tasks" table | fixed (ours: 70 points and level 80 for both) |
| Grizzly's lines for "mission"/"quest", "promotion" at the highest rank, "special" when both are done, the newcomer's greeting | CipSoft's transcript | fixed ("Hi there, do you want to to {join}" was a typo) |
| Malor's blue djinn task lines | CipSoft's transcript (s2ward Ankrahmun/Mal'ouquah/Malor) | fixed: the two-part offer and "Is that all you can do? So far you've killed N out of 500 blue djinns and Marid." (finding (67)) |

## Boss Rooms (`scripts/quests/killing_in_the_name_of/movements_boss.lua`)

- Each room has a box (center and ranges) in which the script looks for players (one visit at a time) and monsters.
  Eight boxes missed squares of their rooms (Old Widow 28, Sulphur Scuttler 30, Demodras 38, Bruise Payne 28,
  Stonecracker 10, Necropharus 10, the pirates 5, Bloodweb 2): a player on such a square was not seen, so a second
  player could enter, and was not sent out. Fixed box by box (checked square by square against the map); the test
  walks every room from its arrival square on the live map.
- A visit owns its room. OTServBR's ten-minute timer removed every monster in the room, whoever's: a player who entered
  after the first had left lost the boss when the first player's ten minutes ran out. Now each entry is a new visit,
  a timer clears only its own visit, the boss left by an earlier visit goes first, and the step is spent only when the
  boss was created (a creation that fails logs a warning and sends the player back).
- `flamePosition` (the audit's "3 flame positions on no tile": Tiquanda's Revenge, Demodras, the Horned Fox) is never
  read by any script: dead data, no effect in the game.

## Quest Log (`lib/core/quests/catalog/011_killing_in_the_name_of.lua`)

- Finding (19) said the kill counts read keys nothing writes. Not so: `MonsterKillCount.<X>Count` is `KillCount` (42179)
  plus the task's id, the key `creaturescripts_monster_kill.lua` writes (`kn_quest_log` compares every task). Fixed
  there: a count never shows below 0 (a character with an unset key saw "-1/300"); the gargoyles' and mutated tigers'
  totals as their tasks (200 and 250; the log said 300).
- Grizzly also cleared the wrong key after a report (`KillCounter` itself instead of `KillCounter + id`): fixed.

## Open Questions and What Is Left (LAUNCH-PLAN, P0-C2)

- **Kill credit:** TibiaWiki gives the kill to the player with the most damage, in a party with shared experience to
  all who hit, and counts a summon's damage as its owner's. The review feared that a summon's kill went to no one (and
  that Grizzly would then open the room again for free); tested, it does not: Canary gives the kill to the summon's
  owner (`kn_grizzly_boss` kills the Snapper with the bot's summon: counted on the old code and the new; no change
  made). Left (shared code, `data/libs/functions/functions.lua` `onDeathForParty`, about 20 scripts): every party
  member gets the kill when shared experience is only switched on; kills of summoned task creatures (the Old Widow's
  giant spiders) count.
- After a failed attempt (the boss room entered, the boss not killed) Grizzly opens the room again at the next "task" or
  "report" (OTServBR's rule; TibiaWiki says nothing): unverified.
- **Gold rewards** (lane 1's finding (77), lesson L45): `player:addMoney` adds only the coins that fit, and the rest was
  lost. Malor's and Gabel's 5,000 and Grizzly's money rewards now go through `payKillingInTheNameOfReward` (the rest
  to the bank, "N gold coins transferred to your bank."; test `kn_djinn_reward` with no free capacity). Daniel
  Steelsoul's and Raymond Striker's task gold are in finding (77)'s list for their own files.
- Recorded from the review: a player who logs out inside a boss room (where logging out is allowed) is not sent out by
  a later timer; `/reload scripts` starts the rooms' visit count again, so a timer from before the reload can clear a
  later visit (GM only); an Elite Hunter's task now gives a boss point but Grizzly's answer does not mention it (no
  CipSoft line known).
- Gabel's task reward ("Take this for your efforts") is given only after the Merikh room; CipSoft's Gabel transcript has
  no task lines: unverified.
- Budrik: a failed Horned Fox attempt cannot be tried again (`budrik.lua` asks `FoxCount == 1`).
- Boss points from lower-range tasks should still be spent by a level 130 hunter (spoiler); ours does not track where a
  point came from: the free pick needs only level 130, 100 points and one boss point.
- Grizzly lacks about 38 of CipSoft's plain topics (an N3 block, chat N1).
- Lines of ours: none added.
