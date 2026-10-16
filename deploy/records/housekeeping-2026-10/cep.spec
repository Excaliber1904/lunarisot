# The split of memory canary-engine-pitfalls by topic (the records housekeeping chat, 2026-10-16, D117)
part npc canary-pitfalls-npc-lib.md | Canary pitfalls: NPCs (the NPC library, keywords, greetings, shops) | Canary pitfalls, part: NPCs. The NPC library's traps: talk types and focus, greetings and farewells, keyword matching, what an NPC says and when, shops, NPC types and files (split from canary-engine-pitfalls, 2026-10-16)
sub npc/talk | Talk, focus, greetings and farewells
sub npc/kw | Keywords: how a message is matched
sub npc/say | What the NPC says, and when
sub npc/shops | Shops
sub npc/types | NPC types, files and spell teachers
part items canary-pitfalls-items-and-moves.md | Canary pitfalls: items and moves | Canary pitfalls, part: items. Item types, items.xml and the client's appearances, decay and transforms, giving and taking items, moves, slots, containers and capacity, Use and "use with", outfits, the Market, the Store items, the Supply Stash, the forge and the depot (split from canary-engine-pitfalls, 2026-10-16)
sub items/types | Item types, items.xml and the client's appearances
sub items/decay | Decay, durations and transforms
sub items/make | Making, giving and taking items
sub items/moves | Moves, slots, containers and capacity
sub items/use | Use and "use with"
sub items/outfits | Outfits and addons
sub items/market | The Market, the Store items, the Supply Stash and the forge
sub items/depot | The depot
part kv canary-pitfalls-kv-and-saves.md | Canary pitfalls: the KV store, saves, the database and money | Canary pitfalls, part: the KV store, player and server saves, offline players, the database (async order, transactions, locks, MariaDB) and money (coins, gold, the bank, the Store's payments) (split from canary-engine-pitfalls, 2026-10-16)
sub kv/kv | The KV store
sub kv/saves | Player and server saves
sub kv/offline | Offline players
sub kv/db | The database: async order, transactions, results
sub kv/maria | MariaDB behaviour and race tests
sub kv/money | Money: coins, gold, the bank, the Store's payments
part scripts canary-pitfalls-scripts-and-events.md | Canary pitfalls: scripts and events (login and logout, actions, moves, global events, config) | Canary pitfalls, part: scripts and events. Lua and LuaJIT traps, the Lua bindings, load order and start-up, login and logout events, creature events and EventCallbacks, actions, MoveEvents and talkactions, storages and the Quest Log, global events, the event scheduler and config reload (split from canary-engine-pitfalls, 2026-10-16)
sub scripts/lua | Lua and LuaJIT traps
sub scripts/bind | The Lua bindings: read them before you rely on a name
sub scripts/load | Load order and start-up
sub scripts/login | Login and logout events, titles
sub scripts/events | Creature events, the events scripts and EventCallbacks
sub scripts/actions | Actions, MoveEvents, talkactions and GM commands
sub scripts/storages | Storages, quests and the Quest Log
sub scripts/global | Global events, the event scheduler and config
part combat canary-pitfalls-combat-and-bosses.md | Canary pitfalls: combat, spells, kills, bosses and loot | Canary pitfalls, part: combat. Damage and healing (the sign, health events, addHealth, reflection), spells and the wheel, kills and kill credit, bosses (levers, cooldowns, the Bosstiary), loot and the reward chest (split from canary-engine-pitfalls, 2026-10-16)
sub combat/dmg | Damage, healing and health events
sub combat/spells | Spells, the wheel and skills
sub combat/kills | Kills, deaths and kill credit
sub combat/bosses | Bosses, levers, cooldowns and the Bosstiary
sub combat/rewards | Loot and the reward chest
part creatures canary-pitfalls-creatures-and-time.md | Canary pitfalls: players, creatures, teleports, zones and time | Canary pitfalls, part: players and creatures. Players' ids, stats, capacity, stamina, regeneration and speed; monsters, raids, summons and familiars; spawns and respawn; teleports and movement; zones and spectators; time (the clock, the server save, timers) (split from canary-engine-pitfalls, 2026-10-16)
sub creatures/players | Players: ids, stats, capacity, stamina, regeneration, speed
sub creatures/monsters | Monsters and raids
sub creatures/summons | Summons and familiars
sub creatures/spawns | Spawns and respawn
sub creatures/tp | Teleports and movement
sub creatures/zones | Zones and spectators
sub creatures/time | Time: the clock, the server save, timers
part proto canary-pitfalls-client-and-protocol.md | Canary pitfalls: the client and the protocol | Canary pitfalls, part: the client and the protocol. Packets and what the client is sent, the livestream and its pings, the status port, worlds and the connection limits (split from canary-engine-pitfalls, 2026-10-16)
sub proto/packets | Packets and what the client is sent
sub proto/live | The livestream
sub proto/net | Ports, the status port, worlds and the connection limits
part map canary-pitfalls-map-and-houses.md | Canary pitfalls: the map, doors and houses | Canary pitfalls, part: the map. Squares made lazily, custom maps, drawing order, map objects, doors, teleports and start-up tables, and houses (rent, bids, transfers, kits, squares) (split from canary-engine-pitfalls, 2026-10-16)
sub map/map | The map: squares, custom maps, drawing, map objects
sub map/doors | Doors, teleports and start-up tables
sub map/houses | Houses
part web canary-pitfalls-website-myaac.md | Canary pitfalls: the website (MyAAC) | Canary pitfalls, part: the website. MyAAC's traps (global scope, Twig and table caches, hooks, routes, uploads) and the website's own code and tools (split from canary-engine-pitfalls, 2026-10-16)
sub web/myaac | MyAAC
sub web/web | The website's own code and tools
part tools canary-pitfalls-build-tools-and-tests.md | Canary pitfalls: our engine build, server tests and tooling | Canary pitfalls, part: our engine build and the release, server tests (/test, run.ps1, stubs, the log), PowerShell, the Claude tools, the browser, git and shared records (split from canary-engine-pitfalls, 2026-10-16)
sub tools/build | Our engine build and the release
sub tools/tests | Server tests: /test, run.ps1, stubs, the log
sub tools/ps | PowerShell, the Claude tools and the browser
sub tools/git | Git and shared records
part idx _index-extract.md | (for the index) | (scratch: the lines that go into the index file by hand)
sub idx/idx | The old file's headings and index lines

label 11 -
label 13 (first block, 2026-09-28/30)
label 99 (2026-10-01)
label 145 (2026-10-02, An Ancient Feud)
label 157 (2026-10-02)
label 162 (2026-10-02, Lion Sanctum follow-up)
label 179 (2026-10-02)
label 185 (2026-10-02, Phase 5 website)
label 191 (2026-10-02)
label 203 (2026-10-03, wheel chat)
label 217 (2026-10-04, overnight chat)
label 223 -
label 226 (2026-10-04, forge chat)
label 239 (2026-10-05)
label 248 (2026-10-04, wheel review)
label 261 (2026-10-05, VIP engine chat)
label 287 (2026-10-05, C1 Almanac design)
label 308 (2026-10-08, P0-F)
label 320 (2026-10-05, P0-E)
label 330 (2026-10-05, Astra 02 verify chat)
label 344 -
label 348 (2026-10-05, P0-E2)
label 365 (2026-10-05, C3 Almanac build)
label 377 (2026-10-05/06, engine chat J)
label 395 (2026-10-06, quality review research)
label 404 (2026-10-06, P0-A2 Dawnport)
label 415 (2026-10-06, P0-B The Way of the Monk)
label 428 (2026-10-07, C4 Phase Regalia)
label 462 (2026-10-07, onHealthChange chat)
label 480 (2026-10-07, P0-C1)
label 507 (2026-10-07, Astra 04 verify chat)
label 522 (2026-10-07, engine chat K)
label 549 -
label 551 (2026-10-07, quest lane 1, P0-D)
label 566 (2026-10-07, C4b Phase Regalia step 4)
label 583 (2026-10-07, Astra 04 verify chat)
label 588 -
label 592 (2026-10-07, website and boosts chat)
label 603 -
label 605 (2026-10-07, quest lane 2, P0-C2)
label 620 -
label 621 (2026-10-07, quest lane 1, P0-G)
label 664 -
label 666 (2026-10-08, the release build chat)
label 674 (2026-10-08, the reward wall chat)
label 725 -
label 727 (2026-10-14, the livestream viewer chat)
label 759 -
label 761 (2026-10-08 to 2026-10-14, quest lane 1, P0-G2)
label 777 (2026-10-14)
label 810 -
label 814 -
label 816 (2026-10-14, quest lane 1, P0-H1)
label 832 -
label 834 (2026-10-14/15, engine chat M)
label 877 -
label 878 (2026-10-15, engine chat M's part D)
label 905 -
label 907 (2026-10-15, the quality backlog chat)
label 932 -
label 934 (2026-10-15, the second quality backlog chat)
label 956 -

# the first block (2026-09-28/30)
11 idx/idx
13 items/decay
15 combat/bosses
16 npc/types
17 creatures/tp
18 scripts/lua
19 scripts/load
21 npc/talk
22 creatures/monsters
24 combat/spells
25 npc/kw
26 npc/shops
27 scripts/events
28 tools/ps
31 map/houses
34 scripts/events
37 proto/packets
40.1-2 tools/tests
40.3 combat/dmg
43 creatures/players
44 tools/ps
46 tools/tests
47 items/outfits
50 tools/tests
52 web/myaac
54 web/myaac
55 scripts/global
58 creatures/time
60 proto/packets
62 proto/packets
64.1 scripts/events
64.2 kv/db
64.3 scripts/actions
67 tools/tests
69 tools/git
71.1 npc/types
71.2-3 npc/shops
75 npc/shops
78.1 npc/kw
78.2 npc/talk
78.3-4 npc/types
83 tools/tests
85 tools/tests
87.1-2 proto/packets
87.3 scripts/storages
91 combat/rewards
93 kv/kv
94 web/myaac
95 tools/ps
96 tools/ps
# 2026-10-01
99.1-2 combat/spells
99.3 npc/talk
99.4 combat/rewards
99.5-6 creatures/monsters
99.7 combat/rewards
106 tools/ps
108 web/web
110.1 npc/say
110.2 npc/kw
110.3 npc/talk
116.1-2 creatures/time
116.3 tools/tests
120 combat/spells
131.1 npc/talk
131.2-7 npc/say
139.1 web/myaac
139.2 tools/ps
142 tools/ps
# 2026-10-02
145.1-2 scripts/actions
145.3 scripts/load
145.4 npc/kw
145.5-6 npc/talk
145.7 npc/kw
145.8 items/types
145.9 scripts/storages
157 tools/ps | -
162.1-4 creatures/players
162.5 combat/rewards
162.6 creatures/tp
162.7 creatures/time
162.8-9 combat/bosses
179 tools/ps | -
185 web/myaac
191.1-4 tools/ps | -
191.5 web/myaac
199 creatures/players | -
# 2026-10-03, 2026-10-04
203.1-3 tools/build
203.4 scripts/bind
203.5 proto/packets
203.6 tools/tests
213 combat/spells
217.1 proto/net
217.2 creatures/players
217.3 proto/net
223 npc/kw
226.1 items/market
226.2-5 items/market
226.6 tools/tests
226.7 creatures/zones
226.8 tools/tests
226.9 items/market
239.1-2 tools/git
239.3 web/myaac
239.4 web/web
245 tools/tests
248.1 kv/kv
248.2-3 creatures/players
248.4-5 tools/tests
248.6 combat/spells
248.7 combat/dmg
# 2026-10-05
261.1-6 scripts/global
261.7 items/depot
261.8 tools/tests
261.9 combat/spells
261.10 combat/dmg
261.11 items/types
261.12-13 combat/spells
261.14 scripts/login
261.15 scripts/login
287.1-4 combat/bosses
287.5-6 items/use
287.7 scripts/actions
287.8-9 map/houses
287.10 proto/packets
287.11-12 map/map
308 scripts/actions
320.1 npc/kw
320.2 scripts/storages
320.3 map/doors
320.4 map/doors
330 kv/money
344 tools/git
348.1-2 scripts/login
348.3 kv/kv
348.4 scripts/storages
348.5 map/doors
348.6 scripts/actions
348.7 combat/kills
348.8-9 creatures/monsters
348.10 scripts/lua
365.1-2 creatures/zones
365.3 combat/bosses
365.4 combat/dmg
365.5 combat/rewards
365.6 scripts/events
365.7 creatures/tp
377.1 kv/saves
377.2-4 proto/packets
377.5 scripts/global
377.6 creatures/zones
377.7 map/houses
377.8 tools/tests
377.9 tools/git
# 2026-10-06
395 kv/db
400 kv/db
401 kv/db
402 kv/db
404.1-3 npc/kw
404.4 items/make
404.5-6 scripts/storages
404.7 creatures/tp
415.1-2 creatures/tp
415.3 combat/spells
415.4 npc/say
415.5 scripts/actions
415.6 map/map
415.7-8 map/map
# 2026-10-07
428.1 items/market
428.2 scripts/events
428.3-7 combat/dmg
428.8 scripts/events
428.9 combat/dmg
428.10-11 combat/spells
428.12-13 combat/dmg
428.14 creatures/players
428.15 combat/spells
428.16 proto/packets
428.17-18 items/types
428.19-20 combat/dmg
428.21 combat/rewards
428.22 combat/bosses
428.23 combat/rewards
428.24 items/market
428.25 items/make
428.26 kv/db
462.1-5 combat/dmg
462.6 combat/bosses
462.7 combat/bosses
462.8 combat/dmg
480.1-7 npc/talk
480.8 items/types
480.9-12 items/make
480.13 tools/tests
507 kv/maria
522.1-5 kv/kv
522.6 kv/maria
522.7 combat/dmg
522.8 proto/net
522.9 kv/saves
522.10 tools/build
522.11-13 proto/net
522.14 scripts/login
522.15 kv/maria
549 idx/idx
551 kv/money
555.1-3 scripts/actions
555.4 items/decay
559 items/use
566.1 kv/offline
566.2-3 items/types
566.4-5 items/market
566.6 items/moves
583 tools/build
588 idx/idx
590 idx/idx
592 scripts/load
599.1 creatures/monsters
599.2 creatures/time
603 idx/idx
605 creatures/tp
607 combat/kills
608 creatures/time
612 creatures/time
615 items/moves
617 npc/shops
620 idx/idx
621 items/decay
624 creatures/monsters
626 scripts/actions
628 creatures/tp
630 kv/kv
635 map/houses
639 kv/kv
644 scripts/storages
646 items/decay
651 creatures/time
654.1 combat/kills
654.2 scripts/actions
656 items/outfits
658 combat/rewards
660 items/make
# 2026-10-08
664 idx/idx
666 tools/build
669 tools/build
671 tools/build
674 scripts/bind
675 scripts/bind
680 items/types
683 scripts/login
686 scripts/actions
687 kv/kv
689.1 combat/kills
689.2 combat/kills
692 combat/kills
698 items/market
700 creatures/tp
702 creatures/summons
704 web/myaac
706 creatures/summons | -
714 scripts/events
717 combat/bosses
721 creatures/summons
# 2026-10-14: the livestream
725 idx/idx
727 proto/live
735 proto/live
738 proto/live
740 proto/live
742 kv/kv
746 tools/tests
748 creatures/monsters
750 proto/live
756 proto/live
# P0-G2
759 idx/idx
761 scripts/login
763 map/map
766 map/map
769 map/map
772 tools/tests
774 map/doors
777 map/doors
781 map/doors
785 map/map
786 creatures/spawns | -
798 items/moves | -
808 scripts/storages
810 idx/idx
812 idx/idx
# P0-H1
814 idx/idx
816 items/make
819 scripts/lua
821 combat/bosses
823 items/outfits
827 map/doors
829 tools/ps
# engine chat M
832 idx/idx
834 items/moves
838 items/moves
841 items/moves
844 items/moves
846 items/moves
848 kv/kv
850 kv/offline
852 kv/saves
856 kv/db
858 kv/db
860 creatures/tp
870 creatures/tp
873 creatures/players
875 kv/kv
877 idx/idx
878 creatures/tp
884 creatures/zones
889 kv/saves
892.1 items/market
892.2-3 npc/shops
897 creatures/time
900 proto/live
# the quality backlog chats
905 idx/idx
907 map/map
911 map/houses
917 kv/db
919 kv/db
921 scripts/global
923 kv/offline
926 items/decay
927 items/decay
929 web/web
932 idx/idx
934 scripts/login
938 items/decay
941 items/decay
943 items/decay
947 items/types
952 items/decay
956 idx/idx
958 idx/idx
