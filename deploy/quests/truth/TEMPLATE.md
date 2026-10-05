# <Quest Name>: Truth Sheet

<!-- Template (Q0 quest foundation chat, 2026-10-05). Copy to deploy/quests/truth/<quest-slug>.md (the slug is the
register's H3 id, e.g. captain-iglues-treasure) and fill every section; write "none" rather than deleting one. Facts
describe the real game at client 15.11 (builds up to 14 Oct 2025): when a source describes a later change, use its
revision from before that date and say so. Example: captain-iglues-treasure.md. Rules: BATCH-RULES.md "How to work on
one quest"; plan section 4.2 (Definition of Done). -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: <status before> -> <status now> |
| Tier, batch | P? / <batch> |
| Chat, date | <chat>, <date> |
| Static check | `tools/quest-audit`: <0 new problems / the problems that concern this quest> |
| Walkthrough test | `deploy/tests/<prefix>_full.lua` (<n> checks), in `deploy/tests/quest-regression.ps1` as `<key>` |
| Commit | <sha> |

## The Quest in Short

<Two or three sentences: who gives it, where, what the player does, what they get. Premium or free, level
required and recommended, other gates.>

## Missions

<Each mission in order: what starts it, what the player does, what ends it. "None" for a one-step quest.>

| # | Mission | Starts with | Done when |
|---|---|---|---|

## NPCs and Keywords

<Every NPC the quest uses: where they stand (x,y,z), the keywords and their answers as CipSoft wrote them (source
named; copy by script, never retype), conditions (items taken, storage needed).>

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|

## Quest Log

<The Quest Log entry and each mission's state texts, exactly. "None in real Tibia" when the quest has no entry.>

| Mission | Value | Text |
|---|---|---|

## Items and Positions

<Every map object and item the quest uses: chests, doors, levers, teleports, quest items, with item ids, positions,
action/unique ids on OUR map (tools/mapaudit), and what each does.>

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|

## Creatures and Bosses

<Creatures on the way and guards (spawns on our map), bosses with their timers.>

## Rewards

<Items (ids, counts), outfits/addons, mounts, achievements, titles, access, experience; once per character or
repeatable; the exact server message.>

## Gates and Timers

<Level, vocation, premium, other quests first, cooldowns, daily respawns, the server save.>

## Sources

<Each source with its revision or date: TibiaWiki <Quest> and <Quest>/Spoiler (revision id and date), TibiaWiki BR,
NPC transcripts (s2ward commit), CipSoft's data in our client, TibiaMaps markers, videos. Note where they disagree.>

| Source | Revision / date | Used for |
|---|---|---|

## Our Code Compared

<Our files (Lua, tables, catalog, map ids) against the truth: each difference found, and what was done about it
(fixed in this commit / a finding in the tracker / left on purpose and why).>

| Difference | Where | Done |
|---|---|---|

## Open Questions

<Anything the sources do not settle, lines we had to write ourselves (marked for the owner), parts left for a map
chat. "None" when all is settled.>
