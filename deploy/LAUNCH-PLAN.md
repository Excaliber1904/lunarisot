# Launch plan tracker

Progress tracker for `deploy/LAUNCH-PROMPT.md` (phases 0-8). **Every session starts by reading this file and ends
by updating it** (status, commit, test, next step).

Status values: `todo` · `doing` · `done` · `blocked` · `skipped` · `🛑 owner` (waiting for an owner decision).

**Current phase: 1 (game design and config).** Next step: free blessings to level 50, then QoL, server save, starting
experience, player commands, SERVER-INFO.md, baseline, owner playtest.

Tooling notes: the Grep tool (ripgrep) silently skips some files under `server/` (e.g. `data/scripts/creaturescripts/player/*`);
search the datapack with PowerShell `Select-String`. PATCHES.md has the 6 uncommitted store rows (D9): stage it without
them (build the blob from the working file minus those rows, LF endings, `git update-index --cacheinfo`).

## Decisions

| # | Topic | Decision | Date |
|---|---|---|---|
| D1 | Name and tagline | **LunarisOT** (the owner's own name). Moon theme: future worlds **Lunara, Nocturne, Selene, Eclipse**; store coin **Lunari**; branded client **LTC**. Tagline still to write (Phase 5). Domains with no DNS records on 2026-09-28 (likely free, not bought): lunarisot.com / .net / .gg, lunaris-ot.com, lunarisonline.com; lunaris.com/.net/.gg are taken. No OT server named Lunaris found. Note: "LTC" is also Litecoin's ticker; if we accept crypto, call the client "Lunaris Client" on payment pages. | 2026-09-28 |
| D2 | World 1 PvP type | **Optional-PvP** (world 1, "Lunara"). World 2 later takes Open PvP. Correction confirmed by the owner in the Phase 1 session: the Phase 0 question said Optional-PvP allows guild wars; it does not (real Tibia and Canary: no player attacks at all outside arenas, no skulls). Owner kept Optional-PvP; guild competition comes from bosses, highscores and events, wars from world 2. | 2026-09-28 |
| D3 | Rates | **RubinOT's table up to level 400, then each stage ~20% slower** (401-500 x8, 501-600 x5.6, ... exact table in Phase 1 / SERVER-INFO). Skill/magic stages: RubinOT's shape. rateLoot stays 1. | 2026-09-28 |
| D4 | Region and language | **English-first, hosted US-East/Miami.** Portuguese/Spanish website pages later (Phase 5, optional). Server save ~06:00 US Eastern. | 2026-09-28 |
| D5 | Premium model | **Everyone premium (`freePremium = true`), VIP is the paid layer.** Closes NPC-021 (no free/premium split). | 2026-09-28 |
| D6 | Client and bot policy | **Official 15.11 client + branded OTClient ("LTC") for PC and Android with limited built-in helpers** (auto-heal, auto-haste, equip ring). Third-party bots and cavebot/targeting banned. OTC feasibility checked first (Phase 4). | 2026-09-28 |
| D7 | Identity pillars | **All four confirmed as written**: 1) real Tibia done right, 2) English-first and international, 3) fair monetisation (loyalty earned, capped below +10, no unearnable gear power), 4) trust and permanence ("never wipe after launch", beta excepted). | 2026-09-28 |
| D8 | Launch date and budget | **Saturday 12 December 2026**, lean budget: ~€100-150/month DDoS-protected hosting + ~€600 one-off launch ads (5-day otservlist countdown ≈ €450, first-month highlight + featured ≈ €115). Prices re-checked in Phases 6/7. Timeline: T-6 weeks = 31 Oct, T-4 = 14 Nov, T-2 = 28 Nov. | 2026-09-28 |
| D9 | Uncommitted store/hireling diff (asked before Phase 2) | 🛑 pending | |

## Blocked (needs engine / client / map)

| Item | Why blocked | Lua-only alternative |
|---|---|---|
| Shared account, coins and VIP across worlds | Canary's schema has no world id; login server sends `WorldId: 0` | Separate Canary + DB per world; Go login server lists both; website moves coins/VIP (Phase 6, `MULTIWORLD.md`) |
| MAP-015 Oskayaat underground | Needs an .otbm edit | Crack says "too narrow" until the tile exists (done) |
| Guild wars on world 1 | Optional-PvP: the engine refuses player attacks before any Lua event (combat.cpp) | Arena PvP zones on the map; wars on world 2 (Open PvP) |
| House level requirement (RubinOT: 300) | The engine never checks `houseBuyLevel` for Cyclopedia bids | None without engine changes; real Tibia has none either |
| House bid rules | `Game::playerCyclopediaHouseBid` sends the refusal (one bid per account, no Rookgaard, guild-hall rank) but does not return, so the bid still goes through | GM check: `SELECT bidder, COUNT(*) FROM houses WHERE bidder > 0 GROUP BY bidder HAVING COUNT(*) > 1` (add to the GM handbook / admin report, Phase 6) |

## Phase 0: Decisions and baseline

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Read README, DEPLOY, PATCHES, AUDIT-REPORT, config.lua, stages.lua, memory | done | | | Findings below |
| git status | done | | | Clean apart from the known store/hireling diff (6 files + their 6 override copies + PATCHES rows) |
| Baseline: storage-check | done | | `tools/storage-check.php` | 2,610 known paths, **0 missing** |
| Baseline: mapaudit | done | | `logs/mapaudit-20260928-p0` | **0 new lines** vs `logs/mapaudit-20260928` in all six issue files (lua 60, spawn-monster 774, spawn-npc 18, teleport 1523, teleport-runtime 9, waypoint 2) |
| Baseline: web crawl | done | | `scripts/web-crawl-test.ps1` | 150 pages, **0 problems**, 0 slow, no MyAAC error logs |
| Baseline: soak | done | | `scripts/soak-test.ps1 -Minutes 10 -Bots 10` → `logs/soak-20260928-131250.txt` | **11/11 bots OK**, 0 warnings/errors, RAM 1480→1487 MB, 54 s CPU. The soak's GOD `/m` spawns are refused because GOD stands in the temple (PZ); the script should step GOD out first (small fix, Phase 6 load-test work) |
| Create this tracker | done | | | |
| 🛑 Owner questions (D1-D8) | done | | | Answered 2026-09-28, see Decisions |
| Record decisions, update memory, commit | done | see git log | | |

Findings while reading (to act on in Phase 1):
- `rateUseStages = false` in config.lua, so the x7→x2 table in `stages.lua` is **not active**; the server runs 1x.
  Phase 1 must turn stages on.
- `ownerName = "OpenTibiaBR"`, `location = "South America"`, `serverName = "TibiaOT"`: all branding placeholders.
- `houseLoseAfterInactivity = 30` exists (days), so the 7/10-day rule is config plus `vipKeepHouse`.
- Skulls today: red at 3/5/10, red 1 day, black 3 days, frags 24 h; `lowLevelBonusExp = 50` (up to level 50).
- Stamina offline/PZ/trainer regen is off (`staminaPz = false`, `staminaTrainer = false`).
- Loyalty is already on (1 point per account day, premium days 0, multiplier 1.0): Phase 1 tunes it.
- `server/AGENTS.md` is upstream Canary's contributor file (branches, pushes, C++ builds). It does not apply to this repo.

## Phase 1: Game design and config (the "rates page")

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Settings pipeline: `deploy/config-settings.lua` applied locally (`apply-config.ps1`) and by install.sh | done | eaaf542 | `install-settings-check.ps1`, `apply-config.ps1 -Check` | Local config.lua changes never reached the VPS before |
| Branding: serverName (+ login server SERVER_NAME), MOTD, login messages, website title, build-bundle client name/URL | done | 69b3e26 | `branding-check.ps1` 10/10 | `ownerEmail` empty until the owner has an address on the domain |
| World type (worldType, toggleServerIsRetroPVP) | done | 6a5bcfb | `p1_world_type` 7/7 (2 bots, `TIBIAOT_BOT_SECURE=0`) | no-pvp; retro off |
| stages.lua exp/skill/magic + rateUseStages = true; spawn-rate key check | done | 92c1207 | `p1_stages` 18/18 | rateSpawn exists (integer respawn speed), kept 1; exp display now follows the stage |
| Premium (freePremium); close NPC-021 if all premium | done | bc76efe | `p1_premium.ps1` 5/5 | NPC-021 closed in AUDIT-REPORT |
| Loyalty values (cap after ~1-2 years) | done | 06cdf8c | `p1_loyalty` 17/17 | 7/day: +5% at day 52, +50% (~+4 levels) at day 515; VIP days give none. If beta accounts are kept, reset `accounts.creation` at launch |
| Stamina regen keys, happy hour / no-loot thresholds | done | 0230de5 | `p1_stamina.ps1` 17/17 | Offline regen is Canary's (real Tibia, verified); PZ regen 1.5x real; trainers only on the unused custom map |
| Houses: buy level, weekly rent, inactivity 7 (VIP 10), auction length | done | ce8ed5b | `p1_houses.ps1` 22/22 | Engine rent was never really paid: replaced by `tibiaot_house_upkeep.lua`. VIP 10 days is built in, active once VIP is on |
| Skulls (PvP worlds only) | skipped | | | World 1 is Optional-PvP (no skulls). Values for world 2 in MULTIWORLD.md later |
| Free blessings to level 50 | todo | | | Test at 49/50/51 |
| Party bonus: record in SERVER-INFO (no change) | todo | | | Already 1.2/1.3/1.6/2.0 |
| QoL: autoloot, autobank, bestiary loot, dummies, prey/task hunting, boosted boss, daily reward | todo | | | |
| Server save hour for the target region | todo | | | |
| Starting experience: start town, gear, new-player buff, first-login message | todo | | | |
| Player commands: !serverinfo !commands !online !uptime, guild !b / !outfit, !carpet | todo | | | guild !target only if no new packets |
| `deploy/SERVER-INFO.md` | todo | | | |
| Phase baseline re-run | todo | | | |
| 🛑 Owner playtest sign-off | todo | | | |

## Phase 2: Monetisation (VIP, store, payments)

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| 🛑 Settle the uncommitted store/hireling diff (D9) | todo | | | |
| Store audit (keep / price / remove per offer) + buy-every-offer test | todo | | | |
| VIP config + Lua perks; 🛑 owner approves perks and price | todo | | | |
| Coins pipeline plugin (webhook → signature → idempotent credit → log → receipt) | todo | | | Sandbox only |
| Chargeback / refund handling | todo | | | |
| 🛑 Providers (≥ 2) | todo | | | |
| Admin payments page | todo | | | |
| 🛑 Coin price ladder | todo | | | |
| Launch supporter packs + first-login delivery | todo | | | |
| Trust pages (ToS, refunds, rules, privacy, where money goes); 🛑 owner review | todo | | | |
| Phase baseline re-run | todo | | | |

## Phase 3: Retention systems

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| 🛑 Owner picks from the menu | todo | | | |

## Phase 4: Client strategy (branded OTClient + Android)

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Feasibility: OTC on 15.11 against our server; 🛑 show result | todo | | | Only if D6 chooses OTC |

## Phase 5: Website and brand

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Theme, pages, security pass, Discord structure + webhook bridge | todo | | | |
| 🛑 Owner sign-off | todo | | | |

## Phase 6: Scale, stability and hosting

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Load test 300 / 500 / 700 bots, 60 min | todo | | | |
| Save / restart / cold start measurements | todo | | | |
| 🛑 Host recommendation; owner buys | todo | | | |
| Network hardening, staging, backups + tested restore, monitoring | todo | | | |
| `deploy/MULTIWORLD.md`, `deploy/GM-HANDBOOK.md` | todo | | | |
| 🛑 Owner sign-off | todo | | | |

## Phase 7: Beta and pre-launch marketing

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Closed beta, stress-test weekend | todo | | | |
| Timeline checklist (owner-dated) | todo | | | |
| `deploy/marketing/` copy, `deploy/LAUNCH-DAY.md` | todo | | | |

## Phase 8: Launch and live operations

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Weekly rhythm, metrics report, world 2 trigger | todo | | | |

## Session log

| Date | Session | Done | Next |
|---|---|---|---|
| 2026-09-28 | Phase 0 | Baseline clean (storage 0, mapaudit 0 new, crawl 0, soak 11/11); tracker created; decisions D1-D8 recorded | Phase 1: branding, then world type, stages, premium, loyalty |
