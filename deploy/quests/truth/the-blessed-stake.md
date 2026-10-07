# The Blessed Stake Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P2 / P0-C1 (carried: it shares the Friends and Traders Quest Log) |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems |
| Walkthrough test | `deploy/tests/ft_stake.lua`; in `deploy/tests/quest-regression.ps1` as `ft` |
| Commit | see the register row |

## The Quest in Short

Quentin, the monk in Thais' temple, knows a prayer that binds holy power to a stake, but each of its ten lines must be
said by another priest. Gamon sells a wooden stake for 5,000 gold ("Making a stake from a chair?"). The stake goes from
Quentin to Tibra (Carlin), Maealil (Ab'Dendriel), Yberius (Venore), Isimov (Kazordoon), Amanda (Edron), Kasmir
(Darashia), Rahkem (Ankrahmun), Brewster (Port Hope) and Tyrias (Liberty Bay), who hands back a blessed wooden stake.
Chondur on Meriana then gives the achievement Blessed! and blesses further stakes, one a week. Premium (the route reaches
Edron); no level (15+ recommended).

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | The Blessed Stake (Friends and Traders) | Quentin: "wooden stake", "yes" | ten priests' lines in order (2-11); Tyrias gives the blessed stake (11); Chondur (12) |

## NPCs and Keywords

All lines: TibiaWiki "The Blessed Stake Quest/Spoiler" (each priest: "wooden stake" -> "Yes, I was informed what to do.
Are you prepared to receive my line of the prayer?", "yes" -> "So receive my prayer: '\<line\>'. Now, bring your stake to
\<next\> ... I will inform him/her what to do."). CipSoft's transcripts agree where they record the stake (Quentin,
Maealil, Isimov, Brewster: "You already received my line of the prayer.").

| NPC | Position | The line | Value after |
|---|---|---|---|
| Quentin | 32369,32239,7 | (start) "... Is this stake really important enough to you ...?" "yes" -> "Alright, I guess you need a stake first. ..."; then "Light shall be near - and darkness afar" | 1, 2 |
| Gamon | 32408,32170,7 | "Making a stake from a chair? ... it will cost 5000 gold pieces. Okay?" "yes" -> "Argh... my heart aches! ..." | wooden stake 5941 |
| Tibra | 32318,31783,7 | "Hope may fill your heart - doubt shall be banned" | 3 |
| Maealil | 32732,31631,7 | "Peace may fill your soul - evil shall be cleansed" | 4 |
| Yberius | 32961,32076,7 | "Protection will be granted - from dangers at hand" | 5 |
| Isimov | 32653,31925,11 | "Unclean spirits shall be repelled" | 6 |
| Amanda | 33222,31814,8 | "Wicked curses shall be broken" | 7 |
| Kasmir | 33212,32452,1 | "Let there be honour and humility" | 8 |
| Rahkem | 33194,32848,7 | "Let there be power and compassion" | 9 |
| Brewster | 32595,32744,7 | "Yes, I have been informed and haven't yet drunk enough to forget, ..."; "Your hand shall be guided - your feet shall walk in \<hicks\> harmony" | 10 |
| Tyrias | 32317,32823,7 | "Brewster sent me a strange message about some strange hocus-pocus. ..."; "Your mind shall be a vessel for joy, light and wisdom' - uh, wow, something happened. ..." | 11, blessed wooden stake 5942 |
| Chondur | 32360,32549,7 | "Ten prayers for a blessed stake? Don't tell me they made you travel whole Tibia for it! ..."; later "Would you like to receive a spiritual prayer to bless your stake?" "yes" -> "\<mumbles\> Sha Kesh Mar!"; resting: "Sorry, I'm still exhausted from the last ritual. Come back later and try again." | 12, Blessed!; one stake a week |

## Quest Log

OTServBR's texts (TibiaWiki quotes none; they follow each priest's words): value 1 "Quentin told you about an old
prayer ...", values 2-11 "You received \<priest\>'s prayer: "\<line\>". Now, bring your stake to \<next\> ...", 11 "...
if you need some mumbo jumbo again, you should rather go to Chondur.", 12 "Chondur was surprised ... He offered you help
with the blessing if you should need one again in the future." (`catalog/008_friends_and_traders.lua`, mission 3).

## Items and Positions

Wooden stake 5941 (Gamon, 5,000 gold), blessed wooden stake 5942 (Tyrias; Chondur). No map items.

## Creatures and Bosses

None.

## Rewards

A blessed wooden stake (for vampire and demon dust), the achievement Blessed! (grade 1, 2 points, TW), Chondur's
blessings (one a week).

## Gates and Timers

Premium (Edron on the route). Chondur's blessing: once a week (7 days).

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Blessed Stake Quest/Spoiler" | 1004505, 2023-06-09 | every line, the route, Chondur's week |
| TibiaWiki "Blessed!", "Wooden Stake", "Blessed Wooden Stake" | 2021-2025 | the rewards |
| CipSoft transcripts (s2ward: Quentin, Gamon, Maealil, Isimov, Brewster, Chondur, Ninev, Iptar-Sin) | 2024-10 | the after-quest lines; Chondur's "stake" question; Ninev and Iptar-Sin (Issavi, 12.20) record nothing about it |
| CipSoft's NPC list in our 15.11 client | 15.11 | positions |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Ninev and Iptar-Sin (Issavi's priests) carried a copy of Quentin's lines: the quest could start in Issavi with Quentin's prayer | `npc/ninev.lua`, `npc/iptar-sin.lua` | fixed: removed (every source starts it with Quentin) |
| Brewster said "take your stake ... I shall let him know what he is to do." | `npc/brewster.lua` | fixed: TW's line |
| Tyrias said nothing about the stake after Chondur | `npc/tyrias.lua` | fixed: his "rubbish" line from value 11 on |
| Chondur blessed a stake at once (no question), said "\<mumblemumble\>", and his rest line was OTServBR's | `npc/chondur.lua` | fixed: TW's question, "\<mumbles\> Sha Kesh Mar!", TW's rest line |

## Open Questions

- Chondur's rest line on TibiaWiki is written without capitals ("sorry I'm still exhausted ... come back later and try
  again."); ours has the same words with capitals.
- "I think you have forgotten to bring your stake ..." and the other "no stake" answers are OTServBR's (no source).
