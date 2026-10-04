# H4 - Sources for implementing / fixing real Tibia quests (research, 2026-10-04)

Read-only research. Nothing was cloned, downloaded or changed. Started from `deploy/upstream/NOTES.md` and
`deploy/upstream/canary-v3.6.1-to-main.md` (snapshot main `04b83b51`, 2026-09-27); this file only adds what is new
or quest-specific. About 4 unauthenticated GitHub API calls were used (55 left at the end).

## 1. Canary release status

- **No release newer than v3.6.1.** Releases/tags pages (checked 2026-10-04): v3.6.1 (2026-07-01) is "Latest";
  before it v3.6.0 (Jun 9/10), v3.5.0 (May 21), v3.4.1, v3.4.0, v3.3.0. Policy "move to the newest stable" = stay on
  v3.6.1.
- **main has not moved since our inventory.** Newest commits on `main` are still #4133 and #4143 (2026-09-27); the
  commits Atom feed agrees. So there is **no quest work merged after v3.6.1 that the inventory misses**: every quest
  PR in that range (#4025, #4047, #4053, #4060, #4063, #4064, #4074, #4075, #4083, #4084, #4107, #4110, Thais/Carlin
  NPC dialogue) is listed there as ported.
- New open PRs since the inventory's watch list (2026-10-01):
  - **#4146 "fix reward wall"** (2026-10-04, Lua only): daily-reward streak/joker fixes, and removes
    `player:setStorageValue(14899, 1)` from `mr_morris.lua` (storage clash with the reward wall). Our `server/` has no
    `14899` (our Mr Morris is an N3 rewrite), so only the daily-reward half could matter. Review flagged non-atomic DB
    updates. Watch, do not take yet.
  - Quest-related open PRs (all Lua only, run on v3.6.1): **#4135** Tentugly two-phase fight (A Pirate's Tail;
    "changes requested": the phase change recreates the boss and loses the phase-1 damage map, so phase-1-only
    players get no reward), **#4127** Dream Courts scripted teleports (authorization before entry; adds a 151-case
    standalone Lua test; stale), **#4109** Pits of Inferno Bazir maze portal nil-check (stale), **#4108** Oramond
    elevator nil-checks (stale).
  - Closed unmerged: #4112 claimed to fix #4091 (Inquisition monk prize) but only touched CI scripts - nothing usable.

### Canary quest status board?

There is **no maintained quest status board** (no wiki page, no docs page, no project board). The two "checklist"
issues are stale:
- **#618 "Quests that need to be developed or revised"** (opened 2019, body last edited 2026-05-01): 305 task-list
  lines linking TibiaWiki spoiler pages, **304 unchecked, 1 checked** (Soul War). It is just a list of all quests by
  version, not a status. Useful only as a ready-made master list with TibiaWiki links.
- **#615 "Lista de todos BOSS sem quests"** (2020, updated 2025-02-18): 152 non-quest bosses (raids/respawns) with
  spawn positions, 31 checked. Useful as a boss/raid position checklist.

### Open Canary quest issues (17 open with "quest" in the text; plus a few more by label)

Verify each in our tree before acting (many are stale, "Pending Test"):

| # | Quest / problem | Priority |
|---|---|---|
| 3534 | Hidden City of Beregar: cracks do not teleport after the pickaxe | Critical |
| 3605 | Cults of Tibia: Misguided amulet needs pre-charge, client crash, kill counter, boss wall | Critical |
| 3259 | Secret Library: forcefield 32963,32312,8 (aid 4930) to the Furious Scorpion never opens | Medium |
| 3478 | Freequest: Secret Library questlines not added to the quest log | Medium |
| 3479 | Brain Head boss not spawning | Medium |
| 2066 | Cults of Tibia: Barkless + Leiden heal | Medium |
| 3500 / 3506 | Soul War bosses / Grave Danger bosses | Low |
| 3424 | Soul War taints | Low |
| 3875 | Pale Worm fight mechanics missing (Rotten Blood) | Low |
| 3770 | Ice Islands (Nibelor 2): jug on the mast does nothing | Low |
| 3447 | The New Frontier: Wyrdin words not working | Low |
| 3438 | Lion's Rock: fountain part not working | Low |
| 2730 | Grizzly Adams task: The Snapper not counted | Low |
| 4091 | Inquisition reward room has no monk prize (Merudri Nanbando 50261, no room for a 10th chest) | Missing content |
| 4057 | Way of the Monk: 3 of 10 shrines unreachable on the map + 2 wrong floors | Pending test |
| 3453 | Oasis magic door | Medium |
| 2553 | Primal Pods / Plunder Patriarch do not respawn | Medium |

## 2. opentibiabr/otservbr-global (old datapack)

- Archived (read-only) since 2023-05-20, GPL-2.0, "datapack was migrated to Canary". Also
  `opentibiabr/otservbr-global-archived` (older history, archived the same day).
- **0 open issues**; 98 closed issues match "quest" (all closed by 2022). No quest status doc in README or wiki
  (wiki = build guides). Value: history only (`git blame` context for old quest code); nothing to port.

## 3. zimbadev/crystalserver (Crystal Server)

- **Licence:** GitHub detects GPL-2.0; the LICENSE file is the GPLv2 text. Same licence family as Canary, so Lua can
  be ported into our GPL-2.0 server; keep author credit and say where it came from.
- **Lineage:** Canary/OTServBR-derived datapack (`data-global/`, quest folder layout nearly identical to Canary's),
  but the engine and Lua API have diverged (e.g. `addDialogOptions`, `clearArea` binding #785, Lord Retro, Bazaar,
  multiworld). Its **map has diverged too**: `data-global/world/world.otbm` in the repo, "Map Updated and Fixes" #637
  (Port Hope revamped, libraries, graveyards, fishing water), and open issue #943 "world.otbm NEED REVISION!"
  (contributors work on different map versions and lose fixes). Positions/aids/uids must be checked against OUR map.
- **Versions:** release 4.1.7 = protocol **15.11** (2026-06-08), 4.1.8 = 15.24 (2026-07-05), main = 15.25 (still very
  active: commits to 2026-09-29). **Tag 4.1.7 is the best snapshot for item IDs that match our 15.11 assets**; fixes
  after it may use 15.2x item ids not in our appearances.
- **Quest work beyond Canary:** 116 merged PRs match "quest" (most by Paco161315, GuiValladao, jprzimba). Folder diff
  with our `server/data-otservbr-global/scripts/quests` (122 vs 115 folders): Crystal-only = Blood Brothers, Isle of
  Evil, Shadows of Yalahar, A Piece of Cake, Between the Lines, 25 Years of Tibia, Candia bosses, Newhaven, Targuna,
  rookgaard_quests (plus renames of folders we also have). Many more are fixes inside shared folders.
- **Quality signals:** tests = Boost.ut engine unit/integration only, **no quest tests**; quests are verified by
  community play ("merged only when people test", #749) and YouTube comparisons (#664). Some PRs were merged with
  known gaps (#642: "Do not merge yet, a map update will be required"; #575 Bookworld = teleporter only) and some
  mention removing AI-written comments (#711, #712). Regression example: open #954 "#932 dropped the Thieves Guild
  Mission 06 door aid that #617 relies on". 10 open issues, 101 total. Treat as a strong lead, never as truth.

## 4. Other Canary/TFS-family projects

| Project | Base / version | Licence | Verdict |
|---|---|---|---|
| mattyx14/otxserver (OTX) | Canary fork, custom map ("custom OpenTibia") | GPL-2.0 | Not a real-map quest source. |
| arken-fall/ArkOT (BlackTek 15.25) | BlackTek engine; its 726 quest scripts are machine-ported from Canary; 50 quests working | GPL-2.0 | Downstream of Canary, nothing new. |
| Black-Tek/BlackTek-Server | TFS-derived, 10.98, SeeingBlue 10.98 datapack | open source (licensing folder) | Older than OTServBR; skip. |
| orts/server (ORTS) and forks (Codex-NG, dbjorkholm, slawkens/orts2) | TFS 1.2, client 10.77 | see repos | Ancestor of OTServBR; history only. |
| nicollassantos/canary etc. | personal Canary 15.11 forks | GPL-2.0 | No quest work found. |
| OTLand threads (e.g. "The Inquisition Quest (Tested on Canary 13.21)", "Wrath of the Emperor (Mission 01) [1.X]") | forum posts | **no licence stated** | Read for ideas only; rewrite, do not paste. |
| Leaked CipSoft server files (7.7 "RealOTS") | - | not licensed | Never use. |

No dedicated "tibia-quests" repository with real-Tibia 15.x quests was found.

## 5. Accuracy data sources

| Source | What it offers | Licence | Freshness | Reliability | How we use it |
|---|---|---|---|---|---|
| TibiaWiki EN (tibia.fandom.com) `/Spoiler` pages, `Infobox Quest`, `<NPC>/Transcripts` | Step-by-step quest flow, rewards, `implemented` version, `log=yes`, `transcripts=yes`; 764 pages use Infobox Quest; "Quest Log" page lists every quest that appears in the quest log | CC BY-SA (fandom licensing) | Live (Quest Log page 2025-07-26; Blood Brothers spoiler 2025-10-09) | High for facts; prose varies | Master list (filter `implemented <= 15.11`), mechanics, positions, rewards. MediaWiki API works with plain Invoke-WebRequest (`api.php?action=query&prop=revisions...`, up to 50 titles per call). Facts only; do not copy prose. |
| TibiaWiki BR (tibiawiki.com.br) | Portuguese quest guides, positions, transcripts, boss cooldowns | not found (treat as unlicensed) | Mixed (Blood Brothers page 2024-08-17) | Medium-high | Second opinion. API gives 403; firecrawl works. |
| CipSoft data in our 15.11 client (`client/assets`: map-*.dat NPCs, appearances.dat NPC trades) | Authoritative NPC positions and trades for 15.11 | CipSoft | Exact version | Highest | Already used (tools/npc-audit). Contains **no quest-log text** (quest log is sent by the server). |
| s2ward/tibia | NPC transcripts by city (`data/npcs/text/<City>/<Name>.txt`), 1,370 books (`data/books/book_database.json`), `data/status/npc_status.json` | none ("work of CipSoft, fan project") | **Stale: last commit 2024-10-20** (misses NPCs from the Monk update onwards) | High for what it has | Dialogue keywords/answers for quest NPCs, book texts. Raw files via raw.githubusercontent. |
| tibiamaps/tibia-map-data (TibiaMaps.io) | Fully explored map PNGs, pathfinding, `data/markers.json` (6,398 markers; 42 say "quest", many more name quest objects, e.g. "Old shrine (Blood Brothers quest)") | MIT | Active (2026-10-01) | High | Real-Tibia coordinates of quest objects = our map coordinates; cross-check positions in scripts and on our map (tools/mapaudit). |
| tibia.com Library | Achievements (official names/points/descriptions), World Quests, Experience table, Maps; news archive = update notes per version | CipSoft | Live | Highest | Achievement texts for quest rewards; which quests each update added. No regular-quest data. |
| OTServBR `lib/core/quests.lua` (our catalog `lib/core/quests/catalog/*`) | Quest log mission names/descriptions as entered by contributors | GPL-2.0 | - | Medium | No public dataset of official quest-log texts exists; TibiaWiki does not carry them systematically (checked Blood Brothers EN+BR). Correct texts from screenshots/videos where needed. |
| YouTube walkthroughs, TibiaQA | Visual proof of mechanics and quest-log texts | various | - | Medium | Tie-breaker when sources disagree. |

## 6. How others test quests

- **Canary:** GoogleTest unit + integration tests (disposable DB, `tests/README.md`); **standalone Lua tests**
  in `tests/lua/` run with plain `luajit` and mocked globals (`Player`, `addEvent`, `CreatureEvent`) and `dofile()`
  of the real script (e.g. `test_advance_save_debounce.lua`), run in CI by `reusable-tests-lua.yml`. PR #4127 shows the
  quest version: a 151-case test of the Dream Courts teleport rules. **tools/canary_audit** (#4031, already in our
  inventory as optional): Python static checker of item/monster/NPC/storage/action-id references.
- **Crystal:** engine-only Boost.ut tests; quests by community play and GM helper talkactions (e.g.
  `talkactions_gm_cakequest.lua`).
- **Us:** Bot Tester 1 live walkthroughs, N3 generated tests, storage checks, mapaudit - already stronger than either.

## 7. Quests where an external implementation clearly exists and looks better than ours

All in our version (TibiaWiki `implemented` <= 15.11). "Ours" = `server/data-otservbr-global` today.

| Quest (version) | External work | Ours today | Notes |
|---|---|---|---|
| **Blood Brothers** (8.40) | Crystal [#642](https://github.com/zimbadev/crystalserver/pull/642) + [#652](https://github.com/zimbadev/crystalserver/pull/652) (+2,385/-188; "all missions, achievements, perfect questlog", Arthei boss, Armenius "His True Face") | NPCs (Julius, Armenius, ...) and quest-log catalog only; **no quest scripts** | #642 author warned a map update was needed: check Vengoth castle objects on our map. |
| **The Isle of Evil** (8.50) | Crystal [#919](https://github.com/zimbadev/crystalserver/pull/919) (+154/-48 Lua: questlog, storages, King Tibianus/Mortimer, bosses, juice squeezer fix) | empty `TheIsleOfEvil = {}` storage table, Rapanaio NPC only | Mission 4 needs Crystal [#915](https://github.com/zimbadev/crystalserver/pull/915), a **C++ change** (map items start decaying on load); for us either an engine diff (D65 bar) or a Lua timer replacement. |
| **Shadows of Yalahar** (8.50) | Crystal [#906](https://github.com/zimbadev/crystalserver/pull/906) (all missions, 100% questlog, achievement "Golem in the Gears", map changes by script) | empty `ShadowsOfYalahar = {}` table | Lua only per PR. |
| **The New Frontier** (8.54) | Crystal [#645](https://github.com/zimbadev/crystalserver/pull/645) (Wyrdin keyword storage 1-4, NPC handled only 1-3) + [#900](https://github.com/zimbadev/crystalserver/pull/900) | likely same bug (Canary issue #3447 open) | Small, high value: check our Wyrdin. |
| **A Pirate's Tail** | Canary PR [#4135](https://github.com/opentibiabr/canary/pull/4135) (Tentugly 2-phase fight, Krakoloss mount, achievement) + Crystal [#711](https://github.com/zimbadev/crystalserver/pull/711) (Ratmiral spells, loot, missing tentacle) | Canary base | #4135 has the reward bug noted above; fix that before porting. |
| **The Dream Courts** (12.00) | Crystal [#749](https://github.com/zimbadev/crystalserver/pull/749) (unified death handler, Plant Attendant -> Abomination, Faceless Bane immunity) + #951 summer court storage; Canary PR [#4127](https://github.com/opentibiabr/canary/pull/4127) (teleport authorization + test) | Canary base (+ #4064 storage fixes) | Two independent improvements; compare with TibiaWiki. |
| **Soul War** (12.40) | Crystal #612 (Goshnar's Greed mechanics), #875, #265, #131 (taint exp boost), #497 | Canary base (issues #3500, #3424 open) | Verify each mechanic separately. |
| **Feaster of Souls - Brain Head** | Crystal #389 (single spawn control) | Canary issue #3479 open | Small. |
| **The Secret Library** (11.80) | Crystal #318 (teleport), #72 (infinite reward) | Canary issues #3259, #3478 open | Check whether #318 is the forcefield bug. |
| **In Service of Yalahar** (8.40) | Crystal #616 (Mission 08), #793 | Canary base | - |
| **Cults of Tibia** (11.40) | Crystal #664 (= Canary #4074, already ours), **#787** (June 2026) | Canary issues #3605, #2066 open | Read #787 to see if it covers the Misguided amulet. |
| **Ice Islands** (8.00) | Crystal #608 (storage), #635 (Breaking the Ice) | Canary issue #3770 open | Not confirmed to fix the jug/mast bug. |
| Smaller fixes worth diffing | Crystal: Thieves Guild #617 (beware #954), Meriana #620, Hidden Threats #528/#610, Ape City M7 #602, Postman #600, Lion's Rock #629/#648, Sanctuary of the Lizard God #523, A Father's Burden #527/#680, Inquisition #679, Ancient Tombs #707, Assassin Outfits #726, Secret Service #672, Children of the Revolution #656, White Raven Monastery #551, To Outfox a Fox #596, Traveling Trader M3 #630, Blue Legs #636, Horned Fox #638, Dawnport #628, Hot Cuisine #853, Rottin Wood #838, Threatened Dreams #744 (incl. Fairy Treasure #595), Pits of Inferno bosses #939, Wrath of the Emperor M2 #952, Rotten Blood #712 (loot fixes; Pale Worm still open in both) | - | One PR per quest; small diffs. |

**Not better / not for us:** Between the Lines (15.10; Crystal #575 is only the Bookworld teleporter), 25 Years of
Tibia (12.85; Crystal has Lord Retro basics only), A Piece of Cake (8.70 world event; Crystal #895 needs map
adjustments), **Newhaven (15.12) and Targuna (15.24): newer than our 15.11 client**, Jungle Camp (mini world change,
15.2x content).

## 8. Recommended safe workflow (port-and-verify, never paste blind)

1. **Pick the truth first:** TibiaWiki spoiler + transcripts (+ BR wiki, TibiaMaps markers, video) define the
   expected behaviour; write it down as the quest's acceptance list (missions, storages, rewards, quest-log states)
   before looking at any implementation.
2. **Read the external PR, not the whole tree:** use the PR's own diff (one quest per PR), at Crystal tag 4.1.7 where
   possible; list every item id, aid/uid, position, storage, NPC, monster and Lua API it uses.
3. **Check every dependency on our side:** item ids exist in our 15.11 `appearances.dat`/items.xml; positions/aids/
   uids exist on OUR map (tools/mapaudit; Crystal's map differs); Lua functions exist in Canary v3.6.1 (Crystal-only
   APIs such as `addDialogOptions` must be rewritten); storages go into our `storages.lua` without clashes; C++ needs
   (e.g. #915 decay) go through the D65 rule (Lua workaround first).
4. **Rewrite into our structure** (our N3 NPC files, our catalog `lib/core/quests/catalog`, `deploy/server-overrides/`),
   in-game text in our style; no verbatim paste of whole files.
5. **Test:** a Bot Tester 1 walkthrough per quest (storage progression, quest log states, rewards, boss timers), plus a
   standalone Lua test where logic is pure (Canary `tests/lua` pattern), plus a static reference check
   (consider running `tools/canary_audit` from #4031 against our datapack).
6. **Record:** a PATCHES.md row per quest, and anything not fixed into LAUNCH-PLAN.md.

### Credit and licence notes for PATCHES.md

- Canary (opentibiabr/canary, GPL-2.0) and Crystal Server (zimbadev/crystalserver, GPL-2.0): fine to port into our
  GPL-2.0 server. Row format suggestion:
  `**<Quest>** (owner <D-number>): ported and adapted from Crystal Server PR #<n> by <author> (zimbadev/crystalserver,
  GPL-2.0, commit <sha>, tag 4.1.7 where possible); checked against TibiaWiki <page> (CC BY-SA, facts only); changes:
  <ids/positions/APIs>; test <file>.`
- TibiaWiki (CC BY-SA): use facts; if any prose is reused (e.g. book or guide text), credit TibiaWiki with a link.
- tibia-map-data (MIT): keep the MIT notice if marker data is copied into a tool.
- NPC dialogue, book and quest-log text are CipSoft's work (s2ward says so); OTServBR already ships such text - the
  owner should know this is the norm, not a licence.
- OTLand posts and any leaked CipSoft files: no licence - ideas only / never.

## Links

- Canary releases: https://github.com/opentibiabr/canary/releases ; commits: https://github.com/opentibiabr/canary/commits/main
- Canary #618: https://github.com/opentibiabr/canary/issues/618 ; #615: https://github.com/opentibiabr/canary/issues/615
- Canary open quest issues: https://github.com/opentibiabr/canary/issues?q=is%3Aissue+is%3Aopen+quest
- Canary tests: https://github.com/opentibiabr/canary/tree/main/tests ; auditor doc: https://raw.githubusercontent.com/opentibiabr/canary/main/docs/systems/content-reference-auditor.md
- otservbr-global: https://github.com/opentibiabr/otservbr-global
- Crystal: https://github.com/zimbadev/crystalserver ; releases 4.1.7/4.1.8: https://github.com/zimbadev/crystalserver/releases ; quest PRs: https://github.com/zimbadev/crystalserver/pulls?q=is%3Apr+is%3Amerged+quest
- TibiaWiki Quest Log list: https://tibia.fandom.com/wiki/Quest_Log ; API: https://tibia.fandom.com/api.php
- s2ward: https://github.com/s2ward/tibia ; TibiaMaps data: https://github.com/tibiamaps/tibia-map-data
- Tibia library: https://www.tibia.com/library/
