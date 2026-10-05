# Quest Log Lint (P0-E, 2026-10-05)

The Quest Log part of batch P0-E (`deploy/quest-chats/batches/P0-E.md`): every state the static audit
(`tools/quest-audit`) flagged as "nil", empty, a placeholder ("ASD", "INTERNAL MESSAGE") or an XML entity the client
shows as typed (`&quot;`, `&amp;`), checked against the scripts that set each value. Test: `p0e2_quest_log` (105 checks:
the server's own Quest Log code builds every fixed text from a stand-in player; no character or database is touched).

**Sources.** TibiaWiki quotes no Quest Log texts for these quests (the spoiler pages of all 18 were searched), and
Crystal Server 4.1.7 has the same texts and gaps as ours (same OTServBR origin). So: texts that follow a pattern the
catalog already uses are copied from that pattern; texts nobody has are **ours**, written in CipSoft's plain Quest Log
voice from the NPCs' own lines, marked `TibiaOT (P0-E, ours)` in the catalog and listed below for the owner.

## What Changed

| Catalog | Mission | Value | Before | Now | Source |
|---|---|---:|---|---|---|
| 007 Factions | Djinn Greeting, Marid Faction, Efreet Faction | 2 | `""` (nothing sets 2) | end value 1; the empty state removed | no text needed |
| 007 Factions | Djinn Greeting | 1 | `&quot;Djanni'hah&quot;` | `"Djanni'hah"` | the same text |
| 012 Outfit and Addon Quests | Shaman Addon: Staff | 2 | "nil" (Chondur sets 2) | "You have received the second shaman addon, the shamanic staff." | ours, the catalog's addon pattern |
| 012 Outfit and Addon Quests | Shaman Addon: Mask | 2 | "nil" (Chondur sets 2) | "You have received the first shaman addon, the shamanic mask." | ours, the same pattern |
| 012 Outfit and Addon Quests | Assassin, Beggar; Mage & Summoner (two names) | | `&quot;`, `&amp;` | `"`, `&` | the same texts |
| 018 The Beginning | Collecting Wood | 2, 3 | 2 and 3 merged into one text; 3 "nil" | 2 restored; 3 = "You know that you have to 'Use' a dead tree to break a branch from it, but there is some information missing. You should talk to Zirella again." | 3's first half ours (Zirella's own line), its second half the old text |
| 018 The Beginning | Collecting Wood | 4, 6 | `&amp;` | `&` | the same texts |
| 019 The Djinn War - Efreet Faction | The Tear of Daraman | 1 | `&quot;` | `"` | the same text |
| 025 The Shattered Isles | Reputation in Sabrehaven: Suspicious | 4-13 | texts in another order than the NPCs set the values; 13 "nil" | keyed to the NPCs: 4 whisper beer (Ariella), 5 take it to Ariella (Karl), 7 Morgan's letter, 8 delivered (Eremo), 9 three missions, 10 Duncan's atlas, 11 four missions, 12 Chondur's dolls, 13 five missions | the catalog's own texts, moved |
| 025 The Shattered Isles | Friendly / Loyal | 14-17 / 22 | start 14 (never set), end 17 and 22 (never set) | Friendly 15-16, Loyal ends at 21 (Raymond's last step) | no text needed |
| 028 The Explorer Society | The Ectoplasm, The Spectral Dress, The Spectral Stone, The Island of Dragons | 47, 50, 55, 59 | "nil" (set at delivery) | "You have completed The Ectoplasm." (and the same for each) | the catalog's pattern for every other mission |
| 030 The White Raven Monastery | Access to the Isle of Kings | 2 | end value 2, never set | end value 1 (Dalbrect sets 1) | no text needed |
| 031 Tibia Tales | The hunt for the Sea Serpent | 1 | `""` (Captain Haba sets 1) | "Captain Haba took you out to sea to hunt the sea serpent. Set a bait, then look through the telescope on the lookout and tell the captain where to steer." | ours, from the bait and telescope scripts |
| 031 Tibia Tales | To Appease the Mighty | 0 | start 0 (no text) | start 1 (Kazzan sets 1) | no text needed |
| 031 Tibia Tales | To Outfox a Fox | | the storage was the namespace table: the mission never showed | `ToOutfoxAFoxQuest.Questline`; "succesfully", "helemt" spelt right | the same texts |
| 036 Forgotten Knowledge | all seven missions | 0 | start 0 (no text) | start 1 (the kill storages hold 1 or a timestamp) | no text needed |
| 038 Cults of Tibia | Patron of Arts | 13 | "INTERNAL MESSAGE: THIS NEED QUESTLOG INFORMATION" | "The lever on the patrons' floor has moved three stones. Find out which number they show and tell it to the Denominator." | ours, from the lever and the Denominator |
| 038 Cults of Tibia | Misguided | 1 | "ASD" | "Gerimor told you that people go missing near the outlaw camp east of Thais. Lights have been seen at night in an abandoned ruin south-west of the camp. Find out what is going on there." | ours, from Gerimor's lines |
| 038 Cults of Tibia | The Orc Idol | 1, 2 | "ASD", "ASD" | 1: "Gerimor told you that several Edron orcs have taken to a dangerous idol. Find their cult and stop them before it gains a broad following." 2: "You faced the being the orcs worshipped as their idol and defeated it. Report to Gerimor." | ours, from Gerimor's lines |
| 038 Cults of Tibia | The Secret of the Sandy Cave | 1, 2 | "ASD", "ASD" | 1: "Gerimor told you about a cult whose worshippers wish for eternal life, free of pain and sorrow. The entrance to their cult can be found in the dark pyramid." 2: "Angelo's workers have not returned from the sandy cave beneath the dark pyramid. He opened its door for you: find out what happened to them and report to him." | ours, from Gerimor's and Angelo's lines |
| 038 Cults of Tibia | Zathroth Remmants | 2 | "ASD" | "You defeated the Essence of Malice in the forbidden temple beneath Carlin. Report to Gerimor." | ours |
| 044 Spirithunters Quest | First Mission, Second Mission | 2, 4 | "nil" (the previous mission's last value) | start 3 and 5 (the previous mission shows as completed there) | no text needed |
| 046 Blood Brothers | Mission 01: Gaining Trust | 2, 3 | `""`, `""` | 2: "Julius wants another proof that you are not a vampire. He asked you whether you have ever baked garlic bread." 3: "Bake a garlic bread and bring it to Julius. You can get holy water from a member of the inquisition." | ours, from Julius' lines |
| 046 Blood Brothers | Mission 03: His True Face | 2 | `""` | "Armenius showed his true face when you spoke the magic words and threw you out. Tell Julius about it." | ours |
| 047 Grave Danger | The Lich Knights | 2 | "nil" (Jack Springer sets 2) | "The Shiron'Fal cultists want to raise King Zelos in his hidden grave beneath the Isle of the Kings. Travel there and stop them before the ritual makes him too strong." | ours, from Jack Springer's lines |

The audit learned two things for this (`tools/quest-audit/checks.php`): "INTERNAL MESSAGE" counts as a placeholder,
and the new check `ql-entity` finds XML entities in mission names, states and descriptions (on the old catalog it
found the nine listed above).

## Left on Purpose (with their owner)

| Catalog | Mission | Why it stays | Who |
|---|---|---|---|
| 005 Bigfoot's Burden | four recruitment missions (7, 12, 20, 23) | no script sets these values | P0-H1 verifies |
| 012 Outfit and Addon Quests | Female Mage and Male Summoner Addon: Headgear (11) | never set; Zoltan resets the mission to 0, so the finished mission vanishes | P1-D (tracker finding (30)) |
| 024 The Postman Missions | Mission 07 - Measurements (7) | **reachable**: six measurements take it from 1 to 7 but Kevin wants 8; Lokur checks Kroox's flag and needs 6+, Kroox needs 7+, Ninos counts as Benjamin. A text for 7 would hide a quest bug | P0-C2 (finding (28)) |
| 031 Tibia Tales | Lion's Rock (10) | never set; but `scripts/actions/other/gems.lua` puts the questline back to 6 from 10 or 11 | P2-C1 (finding (29)) |
| 042 The Rookie Guard | Mission 01 (`""`) | nothing sets Mission01 to 1, so the empty state never shows | P0-A1 |
| 047 Grave Danger | The Order of the Cobra | its storage is never written (Scarlett's script sets one on the boss itself) | P0-F |

**A design note for later (tracker finding (31)):** OTServBR's Quest Log hides a mission as soon as its storage passes
the mission's end value (`Player.missionIsStarted`), and many quests keep all their missions on one storage, so only
the current step shows (Bigfoot's recruitment, the Explorer Society, the Sabrehaven reputation). Real Tibia lists
finished missions as "(completed)". Changing that is a change to every catalog; not done here.

## For the Owner

The 15 lines marked "ours" above (Shaman addons 2, The Beginning 1, the Sea Serpent 1, Cults of Tibia 7, Blood
Brothers 3, Grave Danger 1) are written from the NPCs' own words in the plain Quest Log style; the four Explorer
Society lines copy the catalog's own "You have completed ..." pattern. Say OK or give your words; a chat swaps them in.
