# Small docs notes (main agent)

## OVERNIGHT-REPORT-2026-10-04.md
- 1.1 HIGH Inigo (Dawnport) bug: "sure"/"leave" sends to Rookgaard, vocation reset, items deleted; missing brackets npc/inigo.lua:573. Not fixed overnight; scan found same mistake nowhere else in NPC/quest scripts. Tracker Phase 3 "Findings (overnight chat, quest designs)" (1).
  -> FIXED later 2026-10-04 by game content chat: commit 96b6bbd3 (server + override inigo.lua, test npc025_inigo_rookgaard 67/67, bot_snapshot.php, upstream report deploy/upstream/report-inigo-rookgaard.md, "loso" -> "lose", no/not/don't/never never confirm, CALLBACK_ON_SAY drops topic). Upstream main still has bug (inigo.lua:554 main, :552 v3.6.1). Not posted (owner posts).
- Package C quest designs (docs only, nothing built): isle-of-destiny (D-IoD1-25, 7-9 h), the-curse-spreads (D-CS1-18, 6-7 h), norman-the-foreman = Venore daily jobs (D-VD1-16, 4-5 h), peter-yalahar-gate (Peter already fixed chat 5 eb5e7c33; other six gate guards checked), goblin-merchant (Rafzan six daily tasks east of Venore, missing; task leads nowhere, tools do nothing; 5,200 exp + 1,100 gold/day; Task Manager after 500; D-GM1-23, 5-6 h), ravenous-madness (Hector the Mentor; Thais Wolf Den on map with doors/chests but 3 creatures, spawns, quest missing; Hector's mission lines ours; D-RM1-20, 5-6 h). Commits 7407209d, c5d5dbb3, 9ff9e8cf; tracker N4 pointers 0ccf54c7.
- Section 5 findings: Goblin Merchant Quest missing; Oracle's level-10 line; Seymour's placeholder line; several NPCs wear the Noblewoman look; map gaps for The Curse Spreads; Rafzan (Venore) never given CipSoft lines; two items.xml slips (perfume gatherers' texts, sign never decays); loose task tool on map may come back after every restart; Ravenous Madness creatures need website pictures.
- Section 3 C: design decision lists D-IoD1-25, D-CS1-18, D-VD1-16, D-GM1-23, D-RM1-20 "to confirm".

## GAME-CONTENT-CHAT-PROMPT.md (parallel chat, 2026-10-04)
- Scope: datapack only (+ deploy/n3, deploy/tests, tracker, PATCHES). No C++, no .otbm, no config, no client.
- Order: 1 Inigo (HIGH) -> 2 Ravenous Madness (first override copy of world/otservbr-monster.xml; 3 creatures need website pictures) -> 3 Isle of Destiny (+ Narai's 4 quiz lines first; adds spawns; test Rookgaard->Oracle and Dawnport->Inigo) -> 4 Goblin Merchant then Venore Daily Tasks (shared storages.lua U9_80, deploy/n3/venore.json, n3_venore) -> 5 The Curse Spreads (also closes Lion Sanctum finding (1) Daniel's missions) -> 6 deploy/QUESTS-PLAYTEST.md.
- Owner's biggest choices per design: RM: Hector lines ours + 20 wolves required; IoD: Oracle sends lvl 8-9 to the Isle; Monk only through Dawnport; GM: tasks repeatable 20 h after payment, guardcatcher hits 1 in 2; VD: repeatable 20 h after payment; CS: Last Sanctum flame + death portals only through quest; Werecreatures Moon Hunt stays doable in Edron cave + Grimvale.
- Status observed in repo (git, 2026-10-04): step 1 committed (96b6bbd3, owner answers to the five designs recorded); step 2 Ravenous Madness IN PROGRESS, uncommitted in working tree: new lib/quests/ravenous_madness.lua, monster/mammals/rabid_wolf.lua, ragged_rabid_wolf.lua, monster/quests/ravenous_madness/, scripts/quests/ravenous_madness/, world/otservbr-monster.xml (modified + override copy), quests catalog 031_tibia_tales.lua, storages.lua, quest.lua, door_quest.lua, items.xml, npc hector_the_mentor.lua, benjamin.lua; tests rm_lib, rm1_hector, rm2_kills, rm3_doors, rm4_rewards, rm5_benjamin, rm6_spawns, rm7_full, p3_hector_flow (modified), af_lib (modified); website gifs rabidwolf, raggedrabidwolf, trollwut.

## LION-SANCTUM-DESIGN.md (An Ancient Feud, Grimvale Quest) - BUILT + tested 2026-10-02, decisions confirmed by owner 2026-10-02
- Storages Storage.Quest.U10_80.GrimvaleQuest: AncientFeudDoors 45150, AncientFeudShortcut 45151, AncientFeud.{Questline 45154, PoolOfBlood 45155, Stonepile 45156, Pagoda 45157, Skull 45158, RhargusDemand 45159, Kills 45160, BossDoor 45161, Stump 45162}; 45163-45179 free.
- NPCs new: domizian.lua, rhargu.lua, heliodor.lua, a_skull.lua; daniel_steelsoul.lua + "lion" (+42 plain topics follow-up). N3 block deploy/n3/ancient_feud.json.
- Map gaps fixed by Lua: blood pagoda 34227 at 33204,32431,10 (D-AF1); stump 7958 at 33136,32353,5 (D-AF15).
- Code: lib/quests/ancient_feud.lua; scripts/quests/grimvale/ancient_feud_*.lua; actions_ancient_feud_entrances.lua rewritten; register_actions.lua + skinning.lua (chopping); data/scripts/systems/reward_chest.lua hook AncientFeud.addBossItem; items.xml 34078->33948 after 3 s; door_quest.lua three keys (D-AF12); quest catalog 054_grimvale_quest.lua.
- Bosses (Yirkas, Srezz, Utua, Katex) cooldown changed 10 h -> 20 h (owner 2026-10-02).
- Tests af1_start..af8_full, af11_boss_kill, af12_skull_clock, n3_ancient_feud; playtest pg_setup/pg_check, pg2_setup/pg2_check; plus p3_moon_hunts, storage-check, npc-shops, npc-regression.
- Findings: Daniel lacks The Curse Spreads missions -> N4 (open, given to game chat step 5); Halif, Mugluf, Asima second spawn far outside the world (N2 follow-up (8)).
- LevelStats guard (level 8/9 engine quirk drifting Bot Tester 2).
- Owner to-do: playtest An Ancient Feud (LION-SANCTUM-PLAYTEST.md) - open in overnight report list.

## LION-SANCTUM-PLAYTEST.md
- Owner guide; GM commands tested by pg_setup/pg_check, pg2_setup/pg2_check (2026-10-02). Reset: 11 storage keys to -1, /removeachievement 510 (Drama in Darama), /clearcooldown per boss; bosstiary kills + exp cannot be undone. Boss slabs need level 250.

## ARENA-CHAT-PROMPT.md (Duelling Arenas)
- Four supervisors have full CipSoft N3 dialogue (Brutus Ankrahmun, Shadowpunch Edron, Brom Kazordoon, Roughington Rathleton), nothing happens on fight request. Victor at Thais arena spot 32255,32216,8 scripted as potion seller (check: fifth supervisor). Brutus' farewell has stray "}}" (brutus.lua). OTServBR lever arena in Thais (scripts/actions/arena_pvp/arena_2x2.lua, arena_10x10.lua) is not real Tibia. PvP-zone tiles only from map; none within 25 sqm of the supervisors -> needs .otbm flags exception or small engine change (D65). Decisions D2, D13; tracker row "Duelling Arenas working in full". Status: prompt for a future chat (not built). (Svargrond Arena is a different thing - not in this prompt.)

## NARAI-CHAT-PROMPT.md (Isle of Destiny, Paladin Narai)
- Quiz: CipSoft transcript has only wrong-answer replies; right answers bow/holy/distance only ask next question, "arrows" gets ordinary topic answer: quiz never ends. Lines to be written by us (owner: in her tone). Files deploy/n3/isle_of_destiny.json (q1-q4), n3-apply.php, test n3_isle_of_destiny (439 tests then). Becoming a paladin stays N4 (island route). D37. Now folded into game content chat step 3 (open).

## TASK-SYSTEM.md (Moon Hunts)
- 20 Years a Cook quest not in this datapack: Nimmersatt's Dragons hunt closed (breeding ground only through that quest).
- Cobra Bastion closed until its boat (level 250+, cobra_bastion/actions_boat.lua) - opened same day 2026-10-01.
- Werelions and Werehyaenas hunt open in full since 2026-10-02 through An Ancient Feud.
- Ingol hunt partly limited: Vasko opens only his laboratory; deeper floors wait for the rest of The Cradle of Monsters (owner 2026-10-01).
- Quest/taming rewards not built yet (Glooth Glider, Shellodon, Giant Beaver...) stay for their quests (not sold in Orion's shop).
- One kill counts for Moon Hunt, Grizzly Adams (Killing in the Name of), prey and bestiary at once.

## upstream/report-inigo-rookgaard.md
- Report text for owner to post to opentibiabr/canary; not posted. Fix + test npc025_inigo_rookgaard.lua.

## Other record sources noticed (not in the requested list)
- deploy/audit-work/quests-1-verified.md (Quests A-F, 30 findings: 27 confirmed, 1 uncertain, 2 refuted Q1-021/Q1-022), quests-2-verified.md, quests-3-verified.md, map-items-verified.md, npcs-verified.md, monsters-verified.md (+ *-findings.json): raw verifier passes behind AUDIT-REPORT.md (Q1-/Q2-/Q3- ids).
