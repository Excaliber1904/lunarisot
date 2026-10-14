# Grave Danger Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: Grave Danger Quest |
| Tier, batch | P0 / P0-F |
| Chat, date | quest lane 2 (P0-F), 2026-10-14 |
| Static check | `tools/quest-audit`: the six `pitfall-damage-sign` rows of the bosses gone (GD1); the dead action ids 36568 (the Cobra Bastion's fire walls), 36569 (the custodian's door) and 14561 (Duke Krule's exit) stay in the baseline (GD3) |
| Walkthrough test | `deploy/tests/gd1_damage_sign.lua` (the bosses' damage handlers, real hits), `gd2_jack.lua` (Jack Springer, the Quest Log, the bosses' kill event, the Order of the Cobra); both in `quest-regression.ps1` as `gd` |
| Commit | the damage handlers: aebd3933; Jack Springer, the Quest Log, the kill event: this commit |

## The Quest in Short

The Inquisition's Jack Springer (under Thais, 32326,32261,9) learns that the death cultists of the Shiron'Fal raise
fallen knights as lich knights. The player sanctifies or visits twelve graves and kills the lich knights already
raised (Count Vlarkorth in Edron, Lord Azaram in the Ghostlands, Earl Osam on Cormaya, Sir Baeloc and Sir Nictros in
Darashia, Duke Krule under Thais), reports, and stops the ritual that raises King Zelos beneath the Isle of the Kings.
Level 250 (300 recommended), premium, in the Quest Log (TibiaWiki "Grave Danger Quest"). Reward: the basic Hand of the
Inquisition outfits and the achievement Inquisition's Hand.

## Missions

1. Jack Springer, "late" (the end of his chain from "discuss"): the quest starts; he sells the Vial of Potent Holy
   Water ("trade").
2. The twelve graves, in the Quest Log's order (TibiaWiki BR): Edron (Count Vlarkorth), the Dark Cathedral (holy
   water), the Ghostlands (Lord Azaram), Cormaya (Earl Osam), the Femor Hills (defiled: a visit), the isle north-east
   of Ankrahmun (the Cobra Bastion's basement, holy water), Kilmaresh (after The Revenge of the Ogres' six tests, holy
   water), Vengoth (defiled), Darashia (Sir Baeloc and Sir Nictros), the old Thais temple (Duke Krule), the Orclands
   entrance (defiled), the Ice Islands (Folda, defiled). The bosses every 20 hours, up to 5 players each.
3. Jack Springer, "report" with all twelve: the ultimate plan, "threat": King Zelos.
4. King Zelos beneath the Isle of the Kings: four lich knights first (Rewar the Bloody, The Red Knight, Magnor
   Mournbringer, Nargol the Impaler), the longer they take the stronger Zelos; up to 10 players, 24 minutes, every 20
   hours.
5. Jack Springer, "report": the outfit and Inquisition's Hand.

## NPCs and Keywords

Jack Springer (CipSoft's transcript, s2ward `Thais/Jack_Springer.txt`; the reward from TibiaWiki BR):

- greeting before the quest "Welcome, <player>! There is much we have to discuss."; on it (BR) "Welcome, <player>! Is
  there anything to report?"; farewell "Good bye".
- "discuss": "I have a mission of great urgency, that will need all of your skills."; "mission": "I need your help in
  a matter of utmost urgency."; then urgency, start, source, events, more, many, iceberg, hand, predates, language,
  legion, goal, stopped, clashes, hurry, problem, knights, lich, scheme, threats, rituals, purge, late.
- "report" before the twelve graves: "Sadly, I have no news yet. ..."; "locations": the twelve places; with all
  twelve: "By now the cultists of the Shiron'Fal ..."; "ultimate", "threat" (King Zelos).
- the reward (BR): "Incredible! You averted a crisis that would have utterly crippeled our defenses against any other
  threat that is arising. Let me grant you the honor to be one of the hands of the inquisition alongside with the
  according outfit as a reward."
- "name": "My name is Jack Springer."; "job": "I am an Inquisitor."; "trade": "Of course, my friend."

## Quest Log

"Grave Danger" (OTServBR's catalog 047, its texts of unknown source): "* Grave Danger - The Lich Knights" (counts the
graves explored), twelve "NN The grave in ..." missions (shown from "late", completed when the grave is done) and "The
Order of the Cobra" (from Gaffir's death to Scarlett Etzel's; its first text ours).

## Rewards

The Hand of the Inquisition outfits (looktypes 1243 male, 1244 female; both entries, as every outfit) and the
achievement Inquisition's Hand from Jack Springer. The addons (Hand of the Inquisition Outfits Quest): the first from a
Final Judgement (31738), the second from a Shadow Cowl (31737), each used (`data/scripts/actions/items/
usable_outfit_items.lua`, achievement Inquisition's Arm).

## Sources

`deploy/n3/src/grave_danger/` and its `SOURCES.txt`: TibiaWiki "Grave Danger Quest/Spoiler" (rev 1176165), "Grave
Danger Quest" (rev 993205), "King Zelos" (rev 1181364), "Hand of the Inquisition Outfits" (rev 1200945) and its spoiler
(rev 770853); TibiaWiki BR "Grave Danger Quest" (rev 423920); CipSoft's transcript of Jack Springer (s2ward, commit
cfa256e5).

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Five boss handlers summed Canary's negative damage as TFS's positive: Count Vlarkorth's Dark summons, Earl Osam's spheres, Rewar the Bloody's Fetters, Lord Azaram's soul phase and the Ugly Monster never came; Scarlett Etzel's handler failed on a hit by nobody | `creaturescripts_count_vlarkorth.lua`, `earl_osam`, `king_zelos`, `lord_azaram`, `sir_baeloc_health` (unregistered), `cobra_bastion/creaturescripts_ugly_monster.lua`, `creaturescripts_scarlett.lua` | counted positive (aebd3933) |
| Lord Azaram's and Sir Baeloc's monsters had no kill event: the Ghostlands and Darashia graves never counted, so no player could reach twelve and King Zelos | `monster/quests/grave_danger/bosses/lord_azaram.lua`, `sir_baeloc.lua` | `grave_danger_death` registered (this commit) |
| Jack Springer: "discuss" answered with the "mission" line, no "mission"; "report" only right after "late"; a player who had finished the quest greeted as a "suspicious" stranger; his own addon path (the items taken on "report", which give the addons when used); the reward's spelling; his farewell the library's | `npc/jack_springer.lua` | CipSoft's lines, "report" at any time on the quest, the items' own path only (this commit) |
| The Quest Log's grave missions expected 1 and 2 where the code writes 0 (after "late") and 1 (done): a grave showed only once done and with its "find" text, and the first mission counted -12 to 0 graves | `lib/core/quests/catalog/047_grave_danger.lua` | 0 and 1, the count from the graves done (this commit) |
| "The Order of the Cobra": nothing wrote its key, and its first state was empty | `047_grave_danger.lua`, `creaturescripts_boss_kill.lua` | started at Gaffir's death, done at Scarlett Etzel's; the first text ours (this commit) |

## Open Questions

- **To confirm:** the four defiled graves (Femor Hills, Vengoth, the Orclands, Folda) update the Quest Log when the
  player walks up to them in TibiaWiki BR ("basta apenas entrar na cripta"), with the holy water in TibiaWiki's
  spoiler ("only need a visit and the Holy Water"); ours: the holy water used on them (OTServBR's message "This grave is
  already defiled and the lich knight has left! There is nothing you can do here.").
- **To confirm:** King Zelos' lever lets any team of level 250 in; no source names the quest's step as a condition.
  The batch's "King Zelos finale needs a real team check": a fight with a real team (a playtest), not built here.
- **Ours or OTServBR's, to confirm:** the greeting below level 250 ("Hello, stranger! Sorry, but I never heard about
  you. ..."), his answer after the reward ("Indeed you averted us a great danger! ..."), his answer while King Zelos
  lives ("You need to travel to the isle of the kings ..."); "late" starts the quest below level 250 too; the Quest
  Log's texts; Sir Baeloc's kill alone counts the Darashia grave (TibiaWiki BR advises killing both).
- **GD3, next:** the dead action ids 36568 (the Cobra Bastion's fire walls, by the custodian), 36569 (the custodian's
  door) and 14561 (Duke Krule's exit teleport), which no map item carries.
