# Launch plan tracker

Progress tracker for `deploy/LAUNCH-PROMPT.md` (phases 0-8). **Every session starts by reading this file and ends
by updating it** (status, commit, test, next step).

Status values: `todo` · `doing` · `done` · `blocked` · `skipped` · `🛑 owner` (waiting for an owner decision).

**Current phase: 3 (retention) - chat 1 done (#1 events, #3 tuning, #4 Grizzly/Walter, #2 what's on today); chat 2 built: #9 anti-bot (D22, D23) + #8a economy report (D24), 🛑 owner check of Admin > Anti-Bot / Economy and the in-game commands; next chat 3: #6 hall of fame firsts + #11 more highscores.** Phase 1 and Phase 2 signed off on
2026-09-28. Phase 2 left open on purpose: the trust pages are a first version (the owner adds more content later, e.g.
in Phase 5), Founder packs are a start (more features later), and the real provider sandbox accounts come at the very
end (until then the local mock). Keep fixing what the playtest finds along the way (owner: always improve the player
experience).

Tooling notes: the Grep tool (ripgrep) silently skips some files under `server/` (e.g. `data/scripts/creaturescripts/player/*`);
search the datapack with PowerShell `Select-String`. Running `run.ps1 -Restart` (or a wrapper with `-Restart`) from
the Claude shell never returns: Canary inherits the output pipe. Start the wrapper with `Start-Process` (own output
files) and read `logs\canary-*.log` instead.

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
| D9 | Uncommitted store/hireling diff (asked before Phase 2) | **Commit all six fixes** (hireling window, failed-delivery charge, XP boost shared price, Ultimate Health Keg, Exercise Wraps id, tournament ticket). Checked in-game by the Phase 2 buy-every-offer test. | 2026-09-28 |
| D10 | Premium and VIP (owner, Phase 1 playtest) | **Every character is premium** (the client showed free accounts: login server fixed, f68d91a). **VIP is bought on the website**, like RubinOT: website coin/VIP purchase (Phase 2 coins pipeline), VIP as account days (`isVip`), benefits per Phase 2. Inspiration RubinOT + Aurera, own identity. | 2026-09-28 |
| D12 | VIP perks, price, where sold | **Perks approved**: +10% exp, exercise 10% faster, +10 hp / +20 mana every 3 s, 10 days house absence, Celestial Avenger outfit + 3 Pegasus mounts while VIP (plus "is VIP" on look, `!serverinfo` section). Skipped: loot bonus, idle stay-online, VIP-only autoloot, familiar cooldown, crit/familiar damage (combat power), wheel/imbuement (C++), NPC full bless (`!bless` already does it). **Sold in the store and on the website** (same coins). **Price (owner, confirmed 2026-09-28): 300 / 850 / 1,600 / 3,000 coins** for 30 / 90 / 180 / 360 days (20% above real Tibia premium per month; a year costs the same as a real Tibia year). VIP is LunarisOT's own (`accounts.vip_until`), not Canary's premium-day VIP. | 2026-09-28 |
| D13 | Twist of Fate on world 1 | World 1 stays **Optional PvP** (owner, re-confirmed). Twist of Fate can never trigger there (no player damage outside arenas; arena deaths lose nothing; verified in `p1_world_type` and the engine's death code), so it stays greyed out. RubinOT runs the same standard world types (6 Optional PvP worlds); PvP players go to Open/Retro worlds (our world 2). 🛑 owner may still ask to sell it anyway. | 2026-09-28 |
| D14 | Payment providers | **Stripe (cards, Apple/Google Pay) + NOWPayments (crypto) + PayPal.** Terms and fees checked 2026-09-28: Stripe 2.9% + $0.30 (+1.5% foreign cards, $15 dispute), allows in-game currency sold by the world's operator; PayPal 3.49% + $0.49 (+1.5% international, $15-20 dispute), OTLand reports frequent OT chargebacks; NOWPayments ~0.5-1%, no chargebacks. Stripe and PayPal both forbid selling what infringes someone else's IP, so either can close the account: that is why there are three, one of them crypto. Mercado Pago/PIX need a Brazilian (or LatAm) business: later if a partner has one. Tebex (merchant of record, 5%) does not list Tibia-based games. | 2026-09-28 |
| D15 | Coin price ladder | **$0.04 per coin** (close to real Tibia): 250 Lunari $9.99, 750 (+40 bonus) $29.99, 1,500 (+150) $59.99, 3,000 (+450) $119.99, 6,000 (+1,200) $239.99. VIP month = 300 coins, about $12. USD only. | 2026-09-28 |
| D16 | Website template | **tibiacom** (owner): the template LunarisOT's look will be built on in Phase 5. Its stock art still says "Tibia" (logo, "Get your Tibia Account" box): must be replaced before launch (trademark, pillar: own identity). | 2026-09-28 |
| D17 | Founder (launch supporter) packs | **Three moon packs, sold only until the launch (2026-12-12 00:00 server time):** Crescent $19.99 (500 Lunari + Jousting Eagle), Half Moon $49.99 (1,300 Lunari + Jousting Eagle + Lion of War outfit), Full Moon $99.99 (2,700 Lunari + Jousting Eagle + Cerberus Champion + Lion of War + 30 days VIP); every pack gives the Founder mark. Delivered on the first login after the launch (Lunari/VIP once per account, items on every character). These exclusives are never sold or given again; the Dragon Slayer outfit and the tournament house items stay for events and bosses. | 2026-09-28 |
| D18 | Rules and refunds | **Multi-client allowed, at most 2 characters online per person, each played by hand. Real-money trading forbidden** (ban; no help with scams). **Refunds: unspent Lunari within 14 days on request; spent Lunari, started VIP and store items not; Founder packs until the launch.** A chargeback instead of asking locks the account while coins are missing. | 2026-09-28 |
| D19 | Store inbox weight | **The Store inbox weighs nothing** (owner): items in it never count toward the character's capacity; taken out, they weigh as usual. Real Tibia (and the engine) count it; done in Lua with an equal capacity allowance. | 2026-09-28 |
| D20 | Event calendar (Phase 3 #1) | **Option B: an event every weekend**, Double XP only about every two months (real Tibia's rhythm, Gunzodus's weekly rotation). Launch weekend only the Full Moon; Holiday Double XP & Skill 23-28 Dec; then 1st weekend Double XP & Skill / Rapid Respawn 5x alternating, 2nd Double Bestiary (+1.5x respawn), 3rd Fast Exercise, 4th Forge Time, 5th Fast Respawn 2x. Full Moon 12th-15th every month (real Tibia). Owner also approved: Double XP additive like real Tibia, no double fishing, 3-day full moon, and **Double Loot only as compensation** after a long unplanned outage. Rotation and how to add months: `deploy/EVENT-CALENDAR.md` | 2026-09-28 |
| D21 | Economy principle (owner, Phase 3 #3) | **Real Tibia at the core, faster than real Tibia, but gold and items keep their value.** Experience boosts and loot bonuses mean more gold, and gold and coins are bought on the website, so the economy must stay balanced with what we sell: players should work for things (less than on real Tibia, it is an OT) but never as easily as on high-rate servers. Rates and economy take their lead from **RubinOT, Aurera and Gunzodus**. Applies to every later change (#8a economy report, gold sinks, events: no Double Loot except compensation) | 2026-09-28 |
| D22 | Anti-bot (Phase 3 #9) | **Option B, flags only (never kicks or bans):** a hunting tracker (hours hunted per server day, longest stretch without a 20-minute break) with **watch** at 8 h non-stop / 14 h a day and **review** at 12 h non-stop / 18 h a day / 12 h+ three days in a row, player reports (`!report`, 1 = watch, 3 accounts in 7 days = review), a GM presence check (`/botcheck`: say `!here` within 5 minutes; kept killing without answering = review), and the GM review page (Admin > Anti-Bot: false alarm / keep watching / banned + note). Review tells the GMs online. Research: RubinOT catches bots with "software checks, behavioral analysis, database checks ... and manual checks where players must interact with the team" (we copy that shape); Gunzodus allows solo botting and punishes a whole IP; nothing public on Aurera. Rejected: reaction/potion timing (people holding hotkeys look like bots; cost on every hit), automatic captcha pop-ups (a modal window takes the keyboard mid-hunt), auto-kicks. Thresholds are starting values, tuned in the beta | 2026-09-30 |
| D23 | Watching the 2-characters rule (D18) | **Soft watch:** 3+ characters from one IP hunting at the same time for 30+ minutes show up on the GM page as a group (names, levels, places, party or not). GMs can mark an IP as a known home or café (player count + note), which silences it up to that count. No kicks, no per-IP limit (it would hit families, cafés and mobile networks that share one IP; real bot farms use proxies). Gunzodus allows 4 per person but bans every character on the IP: we stay softer | 2026-09-30 |
| D24 | Economy report (Phase 3 #8a) | **Option B:** a daily snapshot after the 06:00 server save of all gold by place (bank, carried, depot, mail inbox, reward chest, market buy offers, houses counted in game, guild banks), Lunari on accounts and every item type's count; alerts to the GMs online, the log and the page for world gold +20% in a day (once the world holds 500kk+; EverQuest II found a gold dupe from a 20% jump in 24 h), an account gaining 5% of all gold in a day (10kk-500kk), a rare item suddenly multiplying (+5 and +50% in a day), a character below level 50 holding 10kk+, market sales at 10x an item's normal price; a log of bank transfers and trades of 1kk+; Admin > Economy with the weekly report (8 weeks, 30-day chart, top 20 characters/accounts, gainers, transfers, alerts). Later: the weekly summary to a staff Discord channel (Phase 5 bridge) | 2026-09-30 |
| D11 | Store audit policy (`deploy/STORE-AUDIT.md`) | **Keep** cosmetics, house items, hirelings, blessings, exercise weapons, casks/kegs, **potions and runes**, and the power conveniences **XP Boost, Charm Expansion, Permanent Prey Slot, Permanent Hunting Task Slot** (all real Tibia). **Tournament exclusives out of the store**, kept as rewards for events, bosses and founder packs. **Twist of Fate greyed out on Optional-PvP.** Prices stay at real Tibia coin prices. | 2026-09-28 |

## Blocked (needs engine / client / map)

| Item | Why blocked | Lua-only alternative |
|---|---|---|
| Shared account, coins and VIP across worlds | Canary's schema has no world id; login server sends `WorldId: 0` | Separate Canary + DB per world; Go login server lists both; website moves coins/VIP (Phase 6, `MULTIWORLD.md`) |
| MAP-015 Oskayaat underground | Needs an .otbm edit | Crack says "too narrow" until the tile exists (done) |
| Guild wars on world 1 | Optional-PvP: the engine refuses player attacks before any Lua event (combat.cpp) | Arena PvP zones on the map; wars on world 2 (Open PvP) |
| House level requirement (RubinOT: 300) | The engine never checks `houseBuyLevel` for Cyclopedia bids | None without engine changes; real Tibia has none either |
| "Founder" as a Cyclopedia title | Titles are hard-coded in C++ (`Game::m_titles`), sent to the client by id | Look text ("He is a Full Moon Founder."), the Founder line on the website's character page |
| The client's own "Report" (rule violation) window | Canary v3.6.1 has the packet switched off (`protocolgame.cpp`: `// case 0xF2: parseRuleViolationReport`), so the Lua `Player:onReportRuleViolation` never runs and client reports go nowhere | `!report <name>, <reason>` in game (Phase 3 #9, D22), for any reason (bot, bad name, insults) |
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
| Free blessings to level 50 | done | 1bfbafe | `p1_blessings.ps1` 9/9 | adventurersBlessingLevel 51; fixed the Lua grant's off-by-one (level 51 also got it) |
| Party bonus | done (fixed) | 00dc1d3 | `p1_party_bonus` 10/10 | Was not real Tibia: parties of 4+ members got 0.1 less (4 knights +10%). Now tibia.com's 20/30/60/100% |
| QoL: autoloot, autobank, bestiary loot, dummies, prey/task hunting, boosted boss, daily reward | done | 99bd2f2 | `p1_qol` 11/11 | Opt-in `!autoloot`; everything else real Tibia (autoBank off). Third prey/task slots stay store convenience (Phase 2 decides) |
| Server save hour for the target region | done (no change) | | `p1_qol` | 06:00 server time = 06:00 US Eastern on the VPS (install.sh --timezone America/New_York) |
| Starting experience: start town, gear, new-player buff, first-login message | done | 2e0832d | `p1_welcome` 15/15 | Level 8, Thais/Carlin/Venore, vocation gear; buff = +50% exp to 50 and free blessings; welcome window. Fixed: Druid/Monk Samples carried gear, so new druids/monks got two sets |
| Player commands: !serverinfo !commands !online !uptime, guild !b / !outfit, !carpet | done | 8b91f1e | `p1_commands` 37/37 | `!carpet` not built (unclear what it should do); guild `!target` blocked (needs client support) |
| `deploy/SERVER-INFO.md` | done | 785e335 | `server-info-check.ps1` 41/41 | Includes "what differs from real Tibia" |
| Phase baseline re-run | done | | see notes | storage-check 0; mapaudit 0 new lines (`logs/mapaudit-20260928-p1`); web crawl 150 pages / 0 problems; branding 10/10; all p1 tests on the final config (127 checks in one run + the four wrapper tests); soak 10 min / 10 bots: 11/11 OK, 0 warnings, RAM 1491-1496 MB (`logs/soak-20260928-144542.txt`). The status port reports 4 online for 10 bots from one IP (Phase 0 too): likely a per-IP limit in the status count; confirm in Phase 6 |
| 🛑 Owner playtest sign-off | done | | owner playtest | Signed off 2026-09-28 after the welcome window / !serverinfo / !commands rework (5cd1275) and the free-premium login fix (f68d91a) |

Owner playtest checklist (Phase 1 sign-off). Start everything with `START-SERVER.bat`, then:
1. On http://localhost:8080 create a new account and a character (any vocation), log in with the client (e-mail).
2. First login: the outfit window, then the welcome window. Is the text clear? Is anything missing?
3. Say `!serverinfo` and `!commands`: are the rates and rules what you want to advertise?
4. Hunt near the city for 10-15 minutes: does the speed feel right (x80 + 50% up to level 50)? Try `!autoloot on`.
5. Die once on purpose below level 50: no items lost.
6. Look at a house door and the Cyclopedia house list (rent, 3-day auctions).
7. Anything you would change goes into Decisions; the next session adjusts it before Phase 2.

Findings of the Phase 1 session (for later phases):
- Engine: house rent was never really charged (fixed in Lua); Cyclopedia house bids are not blocked when the engine
  refuses them (Blocked table); `houseBuyLevel` has no effect on auctions.
- `run.ps1` with many bots logs them in at once and only about 5 get in: space logins in the Phase 6 load test.
- `!withdraw -100` / `!transfer x, -5` answer "You have withdrawn -100 gold coins" (the engine treats it as 0, no
  gold is created): cosmetic, fix with the store/bank work in Phase 2.
- Loyalty counts account age: if beta accounts are kept at launch, reset `accounts.creation` then (LAUNCH-DAY.md).
- VIP (Phase 2) will be premium days on the account (`isVip`); the website and the house upkeep already read it.
## Phase 2: Monetisation (VIP, store, payments)

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| 🛑 Settle the uncommitted store/hireling diff (D9) | done | 5cb5793..30b9e39 | code review (in-game by the buy-every-offer test) | Six commits, one per fix, each with its PATCHES.md row. PATCHES.md working copy normalised to LF (it was CRLF, so the whole file showed as changed) |
| Store audit (keep / price / remove per offer) + buy-every-offer test | done | f046a01..b684b9b | `p2_store.ps1` 38/38 (728 offers bought or refused through the real purchase code); `store-catalog-check.ps1` 0 problems | `deploy/STORE-AUDIT.md` + `store-audit-offers.csv` (759 offers, D11). Fixed: server never enforced "not buyable" (6th XP boost at 30, 2nd charm expansion, 11th hireling), house boxes lost with a full inbox, name-change characters, Blood/Heart blessings swapped, Death Redemption did nothing, 6 mounts and Trophy Hunter sold the wrong mount/outfit. Premium Time offers still sell premium days (useless with freePremium): they become VIP in the next task |
| VIP config + Lua perks; 🛑 owner approves perks and price | done | see git log | `p2_vip.ps1` 37/37, `p2_store.ps1` 38/38, `premium-display-check.ps1` 4/4, `login-premium-check.ps1` 3/3, `p1_premium.ps1` 5/5 | D12. Also fixed (owner playtest): the client showed "1 day" of premium after logout (every account now kept at a year of free premium; VIP moved to `accounts.vip_until`). The official client's "Premium Features" side panel cannot be filled with our content (client-side); with a year of premium it should no longer show: 🛑 owner to re-check in the client. Website VIP page + VIP marker: with the coins pipeline |
| Owner playtest fixes: skills per vocation, daily reward | done | see git log | `p2_skills` 44/44, `p2_daily_reward` 14/14 | Elite Knight fist/distance swapped, Monk constants and regeneration wrong, None magic 4.0 (TibiaWiki). Daily reward stayed "collected" after a day the server was off at 06:00; extra items could be picked; history text; store inbox message |
| Website template: tibiacom (D16) | done | 59dcda7 | web crawl 150 pages / 0 problems | The crawl only followed `href="..."`; tibiacom quotes menu links with `'`, so it saw 10 pages. Fixed |
| VIP reaches online characters (website VIP, VIP running out while playing) | done | 966de8c | `p2_vip.ps1` 37/37, `p2_payments.ps1` | Global event every minute (`tibiaot_vip_sync.lua`); before, only at the next login |
| Coins pipeline plugin (webhook → signature → idempotent credit → log → receipt) | done | 2d04949 | `p2_payments.ps1`: 2 rounds payment → in-game store purchase → delivered (8 + 11 game checks), 67 website checks | `website/plugins/lunaris-payments`, keys in `payments.local.php` (template `deploy/payments.example.php`), local provider mock `deploy/tests/payments-mock`. Receipts on the site; e-mail once SMTP is set up (Phase 5/6). Website VIP page (`/vip`) and VIP marker (character page) done here too |
| Chargeback / refund handling | done | 2d04949 | `p2_payments.ps1` | Refund = refunded share of the coins back; chargeback = the rest back, lock (Canary ban) if spent; won dispute = coins back + unlock |
| 🛑 Providers (≥ 2) | done | | D14 | Stripe + PayPal + NOWPayments. Real sandboxes not tried yet: needs the owner's accounts (DEPLOY.md "Payments") |
| Admin payments page | done | 2d04949 | `p2_payments.ps1` (admin section) | Admin > Payments: search, events, ledger, refund (API or by hand), coins by hand with reason, unlock |
| 🛑 Coin price ladder | done | 2d04949 | `p2_payments.php` (ladder check) | D15 |
| Bank commands: negative/fractional amounts (Phase 1 finding) | done (fixed) | 82da4e2 | `p2_bank` 15/15 | Operator-precedence bug in `bank.lua` |
| Launch supporter packs + first-login delivery (owner: OK as a start, more features later) | done | eee9388 | `p2_payments.ps1`: Founder delivery 11/11, removal after refund 5/5, website Founder cases | D17. `/founder` page (Shop menu), `lunaris_founders`, game delivery in `data/libs/systems/founder.lua`. If the launch date moves: change `founder.until` in `offers.php` **and** `UPDATE lunaris_founders SET deliver_after = ...` for packs already sold |
| Trust pages (ToS, refunds, rules, privacy, where money goes); 🛑 owner review | first version, owner-approved; more content later | 2c5e562 | pages render (crawl) | D18. Owner 2026-09-28: good for now, more content comes later (not final). Text in `setup/trust-pages.php`, editable in Admin > Pages. Not legal advice. The contact address shows "published before the launch" until `ownerEmail` is set |
| Engine bug: removed outfits came back at login (found by the Founder refund test) | done (fixed) | 6d75bac, 059b377 | `p2_vip_end` 5/5 at two logins, `p2_founder` 6/6, `p2_vip` 37/37 | Canary never deletes old saved outfit keys when the list shrinks: VIP's outfit stayed after VIP ended (a test character had 3 saved copies). `Player.removeOutfitsForever`. Also: a refunded Full Moon pack now takes its 30 VIP days back |
| Owner playtest: website Lunari not spendable in the in-game store | done (fixed) | 6990e63, 71db604 | `p2_store_balance.php` 7/7 (real client packets), `p2_store_coins` 8/8, `p2_store` 38/38 | Two causes. (1) The client kept the balance it had when the store was opened: now pushed within 20 s with a message. (2) Canary defaulted every offer to "transferable coins only", so the client said "You do not have enough Transferable Tibia Coins" (website Lunari are non-transferable; the server itself accepted them): offers now take any coins, non-transferable first. Casks too (real Tibia: transferable only), since Lunari are never transferable. Heavy offers (e.g. 250 potions) were refused for capacity: fixed by D19 (0a70df5, `p2_store_inbox_weight` 8/8). Owner retest 2026-09-28: store and Store inbox OK (a "missing" keg was in the Store inbox, not the depot Inbox) |
| Owner: premium display in the client | done | | owner check 2026-09-28 | "1 day" / Premium Features panel gone |
| Owner: provider sandbox accounts (Stripe, PayPal, NOWPayments) | 🛑 owner, at the end | | | Owner opens them last (before launch). Until then everything is tested with the local mock (`deploy/tests/payments-mock`) |
| 🛑 Owner sign-off | done | | owner playtest | Signed off 2026-09-28: store, Store inbox, website purchases OK; trust pages OK for now (more content later) |
| Phase baseline re-run | done | | see notes | storage-check 0; mapaudit 0 new lines (`logs/mapaudit-20260928-p2`); web crawl 150 pages / 0 problems (tibiacom); in-game p1/p2 batch 202 checks (world type 7, stages 18, loyalty 17, party 10, QoL 11, welcome 28, commands 38, skills 44, daily reward 14, bank 15); p1_premium 5, p1_stamina 17, p1_houses 22, p1_blessings 9, p2_vip 37, p2_store 38; `p2_payments.ps1` all passed (6 game rounds, 85 website checks); branding, SERVER-INFO, install settings, login premium, premium display, store catalog checks pass; soak 10 min / 10 bots: 11/11 OK, 0 warnings/errors, RAM 1459-1468 MB (`logs/soak-20260928-190214.txt`). Outputs in `logs/baseline-p2/` |

Owner checklist (Phase 2 sign-off). Start everything with `START-SERVER.bat`, and the payment mock (it plays Stripe,
PayPal and NOWPayments, no real money) with `tools\php\php.exe -S 127.0.0.1:8099 deploy\tests\payments-mock\router.php`:
1. ~~Premium display in the client~~ (fixed, confirmed by the owner).
2. On http://localhost:8080 (now tibiacom): Shop > **Buy Lunari**, buy a pack with each payment method on the mock's
   page, then spend the Lunari in the in-game store (with the store already open, the balance updates within 20 s).
3. Shop > **VIP**: buy 30 days while a character is online: the outfit and mounts arrive within two minutes.
4. Shop > **Founder Packs**: are the names, prices and contents what you want to advertise?
5. Read **Server Rules**, **Terms of Service**, **Refunds**, **Privacy** (Account menu) and **Where Your Money Goes**
   (Shop menu). Change them in Admin > Pages or tell me what to change.
6. Admin panel > **Payments**: your test payments, their webhook events, a refund, adding coins by hand.
7. At the very end (before launch): open the providers' sandbox accounts (DEPLOY.md "Payments"); then the real
   sandboxes are tested.

Findings of the Phase 2 session (for later phases):
- **Deploy gap (Phase 6):** `install.sh` copies the website only on the first install (`if [[ ! -f "$WEB/index.php" ]]`),
  so website changes (the payments plugin, fixes) never reach an existing VPS on re-runs. Sync the website code on
  re-runs, keeping `config.local.php`, uploads and caches.
- **Branding (Phase 5):** tibiacom's stock images say "Tibia" (logo, "Get your Tibia Account"): replace before launch.
- Canary's own coin updates are read-then-write (C++, `Account::removeCoins`); the website's are atomic. A website
  change in the same millisecond as an in-game purchase could be lost; the coin ledger would show it. Accepted.
- Testing the real provider sandboxes from this Windows PC may need a CA bundle for PHP's curl (`curl.cainfo`); the
  VPS has the system CAs. The local mock needs none.
- E-mail receipts start working once SMTP is set up (admin panel > Settings > Mail); until then they are on the site.
- The multi-client limit (2 online, D18) is a rule only: no technical limit yet. A per-IP limit would also hit
  families and cafés, so decide in Phase 3 (anti-bot) or Phase 6 whether to enforce it (e.g. a GM report instead).
- LAUNCH-DAY (Phase 7): beta coins from sandbox payments (`lunaris_payments.sandbox = 1`) must not reach the live
  world; Founder packs deliver themselves at the first login after `deliver_after`.
- Test tooling: a test wrapper that restarts Canary (e.g. `p1_houses.ps1`) hangs a caller that captured its output
  through a pipe or `*>` (Canary inherits it). Run such wrappers with `Start-Process` and output files.
- Any future script that takes an outfit away must use `Player.removeOutfitsForever`, not `removeOutfit`.

## Phase 3: Retention systems

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| 🛑 Owner picks from the menu | done | | | Owner split Phase 3 into chats. Chat 1: #1 event calendar, #3 tuning built-in systems, #4 Grizzly Adams check, #2 "What's on today" (`!events` + website box). Chat 2: #9 anti-bot flags + #8a weekly economy report. Chat 3: #6 hall of fame "firsts" + #11 more highscores. Chat 4(-5): #5 own task system (owner supplies the shop list). Later / only if needed: #7a/#7b guild content, #8b extra gold sinks, #10 server-side helpers (after Phase 4). Research for #1 (2026-09-28): real Tibia (monthly alternating Double XP/Skill and Rapid Respawn 5x, extended Christmas Double XP, Full Moon 12th-15th), Gunzodus (an event every weekend), Aurera (+50% XP weekends, daily arena events with a currency shop: an idea for later), RubinOT (5x weekends, big custom holiday events: Phase 5+ idea) |
| #1 Login server: calendar dates | done (fixed) | 2692671 | `p3_event_calendar.ps1`, Go tests | The login server read "02/05/2027" as 2 May (Canary: 5 February): every event dated 1st-12th was on the wrong day in the client's calendar |
| #1 Event calendar (D20) | done | 7d57c99 | `p3_event_calendar.ps1` (all pass, incl. the client's reply) | `events.json` launch to March 2027 + Full Moon to Dec 2027; `deploy/EVENT-CALENDAR.md` for GMs. Canary's `bosscooldown` event only changes the Cyclopedia display (the real cooldowns are set by dozens of quest scripts), so it is not used: 29 Jan got Fast Respawn 2x instead. Rapid Respawn also speeds up quest-room bosses that respawn from the map (engine; they already respawn in 60-90 s) |
| #1 Full Moon 12th-15th with werebears | done (fixed) | 7cfb26c | `p3_full_moon` 16/16, `mon001_feroxa_once` 3/3 | Canary: 13th only, no werebears on the surface |
| #1 Double XP additive, no double fishing | done (fixed) | 6c11940 | `p3_double_xp` 14/14, `p1_stages` 18/18, `p3_events_active.ps1` 9/9 | Canary gave x3.0 with an XP boost during Double XP (real Tibia x2.5); the client's rate display is kept correct during events. `p3_events_active.ps1` starts Canary with a test calendar covering today and checks every event key reaches the engine |
| Client zip shipped this PC's client data (found via the owner's Event Schedule screenshot) | done (fixed) | c524082 | fresh-client start (settings created, our calendar loaded, empty Compendium) | The zip carried the owner's login e-mail (`clientoptions.json`), hotkeys, screenshots, minimap, character data, and a read-only cache with CipSoft's Compendium news and OTServBR's example events (so the client never showed our calendar). Local client cache made writable |
| #3 Tuning built-in systems (research + 🛑 owner table) | done | 870609a, 140f801 | `p3_daily_boosts.ps1` (prey 3/3, boosts 16/16 + 6/6 after a restart) | Owner approved A, B, C and kept the hunting-task reroll at 200. A: prey list reroll 150 gold/level (real; Canary 200). B/C: boosted creature and boss picked like real Tibia (creature Harmless-Medium, with exp and loot, spawns on the map, no repeat in 30 days; boss archfoe, no repeat in 30 days, everyone's cooldown reset), written at the server save because Canary keeps a row dated today. Checked and kept (= real Tibia): prey timers and wildcards, fiendish/influenced creatures, forge, boosted bonuses, bestiary/bosstiary counts, charms, familiars (15 min), wheel, daily reward, raids. Walter Jaeger (Hunting Task Points shop, Thais) is tested in #4 |
| #4 Grizzly Adams (Paw and Fur) + Walter Jaeger (Hunting Task Points) | done (fixed) | 8cdbc1a, 016f288 | `p4_grizzly_data` 3/3 (all 42 tasks vs TibiaWiki), `p4_grizzly_flow` 17/17, `p4_walter_flow` 10/10 (bot talks to the NPCs) | Grizzly: rank promotions gave no rewards (now real Tibia's exp, achievements, demon backpack); 7 task values differed from TibiaWiki (Gargoyles, Mutated Tigers, Hellspawns, Mammoths, Terramites, Demons, Ice Golems' achievement name raised a Lua error). Walter: nobody could buy the Falconer outfit or Antelope (port keywords caught the words), no answer when points were short, "spent" never answered. Kill counting, party sharing, reports and boss access worked. Found, not fixed (minor): Peter (Yalahar gate) teleports on "factory"/"trade" without "pass" (port keywords) |
| Findings to address later (Phase 3 chat 1) | todo | | | (1) **Phase 6 deploy:** after adding or changing a MyAAC plugin on the VPS, clear `system/cache/route.cache` and the `myaac_*` data-cache files, or its pages answer 404 (install.sh also does not sync the website on re-runs, Phase 2 finding). (2) **Creature pictures:** done (1,262 hosted). 30 item-shaped creatures (quest objects: Brain Head, Generator, Void...) have no picture at the item service either; draw them from our own client files in Phase 5 if wanted. (3) Peter (Yalahar gate guard) teleports on "factory"/"trade" without "pass". (4) The launch entry's hour is the server save until Phase 7 sets the real launch hour |
| #2 additions (owner, 2026-09-28) | todo | | | Besides `!events` and the website box: a "LunarisOT Launch" calendar entry on 12 Dec (the login screen's Event Schedule is not empty before launch), players online on the login screen (login server `cacheinfo`, today an error), and our website news in the client's Compendium (login server `news`, format from the client's cache: `gamenews` items with id, headline, message HTML, category, type, publishdate). Done: launch entry 3e992a8, Hint panel 6c39a91 (`/client/hints`: next events + tips), players online + Compendium 2e3539c. **Still to build: the website's Events page** (every event text and hint already sends players to "Events on the website") and `!events` |
| Regression after #1, #3, #4 (2026-09-29) | done | | `logs/regression-p3-chat1/` | storage-check 0; config check; clean restart 0 warnings; 17 in-game tests 268 checks (p1, p2, p3_full_moon, p3_double_xp, p3_prey_price, p4 Grizzly/Walter, Feroxa); p1_premium, p1_stamina, p1_blessings, p2_vip, p2_store; event calendar, branding, SERVER-INFO, install settings, login premium, premium display, store catalog, client hints, login screen; web crawl 150 pages / 0 problems; soak 10 min / 10 bots 11/11 OK, 0 warnings/errors, RAM 1677-1679 MB |
| #2 "What's on today": `!events`, login lines, Event Schedule page, today box | done | 139884d, d21c79b, 9490f7b | `p3_events_cmd` 27/27, `p3_events_page.php` 24/24, `p3_client_hints.php` 12/12, `p1_commands` 38/38, `mon007_raid_schedule` 14/14, web crawl 150/0 | In game: `!events` window (on now, next five, boosts, weekly raids, where to see all), one login line per event on now. Website: `/events` (menu Latest News > Event Schedule; month view opening on the next event's month, Coming Up, Today's Boosts with pictures, Weekly Raids, How Events Work; times also in the visitor's own zone), a "today" box atop the right column, header monster = boosted creature. New plugin `lunaris-events`; the Hint panel reuses its reader. Found and fixed: MyAAC legacy `?subtopic=` links 404 after a partial cache clear (router now self-heals) |
| Creature pictures hosted by us (owner-approved download) | done | 98db456, 526da76 | `p3_events_page.php` 24/24, creature pages load local pictures | `tools/fetch-creature-images.php`: 908 saved (1.4 MB) + 354 existing; the Library creature pages and the events plugin use our copies first. 30 item-shaped creatures have no picture anywhere (see Findings) |
| Event calendar stays planned ahead (owner: players always see the latest info) | done | f1e575a | `p3_events_cmd` 28/28, `p3_event_calendar.ps1` | Startup warning and a failing check when weekend events run out within 6 weeks (Full Moon: 3 months). Planned now to 8 Mar 2027 (Full Moon to Dec 2027) |
| 🛑 Owner: events in the client and on the website | done | | owner check 2026-09-30 | "Loved the events set up both in the website and the client ... user friendly and aesthetic ... for now this works perfect" | Start the client and open its Event Schedule (login screen): December to March should show the events on the right days, and the Full Moon every month |
| Chat 2 start: tracker vs repo, clean start | done | | storage-check 0, clean restart | Tracker matched the repo (cd10e07, clean tree). Stack restarted: Canary 0 warnings/errors, login server and website answer. 🛑 design shown; owner picked #9 B, D18 soft watch, #8a B (D22-D24) |
| #9 Hunting tracker + flags | done | 2de7d88 | `p3_antibot_hunting` 25/25 | `data/libs/systems/anti_bot.lua`: 0.45 ms per minute for 500 players (the server-day date is worked out once per minute, not per player: it was 6 ms). Thresholds in `AntiBot.settings` |
| #9 `!report <name>, <reason>` | done | ad7ea48 | `p3_antibot_report` 19/19, `p1_commands` 38/38 | The client's own Report window never reaches the server (Blocked table). Level 20+, 5 a day, same character once a day; review from 3 players on different IPs. `!commands` "Fair Play" (its line was 31 letters: shortened in f5e0422) |
| #9 `/botcheck` + `!here` (GM presence check) | done | f5e0422 | `p3_antibot_botcheck` 15/15 | Red on-screen request, reminder halfway; no answer while gaining experience = review flag. No pop-up window (it takes the keyboard mid-hunt) |
| D23 IP watch (2-characters rule) | done | 373ac25 | `p3_antibot_multiclient` 13/13 | 3+ hunting together from one IP for 30 min = watch (5+ = review, a threshold detail added here); GMs mark homes/cafés. Canary's `/mc` stays for a quick look. Canary keeps IPs in memory byte order (the website converts with `pack('V')`) |
| #9 Admin > Anti-Bot (plugin `lunaris-gm`) | done | 3f7cc56, 0155e9d | `p3_antibot_page.php` 25/25 | List, character view (flags + history, 14 days of hunting, reports, checks, other characters), IP view (mark a home/café), review saved with the admin. Thresholds shown from the game's file. Checked visually with sample data (dates/amounts kept on one line) |
| #8a Daily economy snapshot + alerts | done | 6887468 | `p3_economy_snapshot` 23/23 | `data/libs/systems/economy.lua`: queued on the database thread, 12 ms in the game locally (50,000 result rows cost 13 ms). `systemTime()` is the tick's cached time (useless inside one call): timings use `os.clock()`. Canary's `/goldrank` (bank only) stays |
| #8a Big-transfer log (bank transfers, trades 1kk+) | done | 8baff95 | `p3_economy_transfers` 10/10, `p2_bank` 15/15 | Player-to-player bank transfers (bank NPCs and `!transfer`) and trades; guild bank moves are not logged (Findings) |
| #8a Admin > Economy (weekly report) | done | 07841cb, 0155e9d | `p3_economy_page.php` 23/23 | Header, alerts with checks, 8-week report, 30-snapshot chart, where the gold is, top 20 characters/accounts, gainers, transfers and receivers fed by 3+ accounts. Billions as "kkk" |
| GM login line + snapshot clean-up fix | done | 35ef6eb | `p3_gm_digest` 5/5, `p3_economy_snapshot` | A GM logging in is told how many flags/alerts wait on the website (the game raises them at any hour). Found by the snapshot test: old rows were pruned from the snapshot's day, so a test's made-up 2031 day deleted today's real rows; now pruned from the real day (with a test guard) |
| Regression after chat 2 (2026-09-30) | done | | `logs/regression-p3-chat2/` | storage-check 0; config check; clean restart 0 warnings; 26 in-game tests 421 checks, 0 failed (p1, p2, p3 events/moon/XP/prey, p4 Grizzly/Walter, Feroxa, raids, and the 7 new anti-bot/economy tests); p1_premium 5, p1_stamina 17, p1_blessings 9, p2_vip 37, p2_store 38; event calendar, branding, SERVER-INFO, install settings, login premium, premium display, store catalog; website tests client hints, login screen, events page, Anti-Bot page 25, Economy page 23; web crawl 150 pages / 0 problems; soak 10 min / 10 bots 11/11 OK, 0 warnings/errors, RAM 1486-1488 MB, 34 s CPU (`logs/soak-20260930-140247.txt`) |
| Owner review: Economy page accuracy (2026-09-30) | done | see git log | `p3_economy_snapshot`, `p3_economy_command`, `p3_economy_page.php` 26/26, `p3_antibot_page.php` 26/26, `p3_economy_command` 6/6, `p3_economy_snapshot` 26/26 | Owner: "top 20 doesn't include a name, Sebhazard has money in the bank unaccounted for". Causes: the test bug above had deleted today's per-character rows, and characters under 100k were never listed, so lists and totals could not add up. Now every character with gold has a row (name, gold by place), the page shows the breakdown and a line proving characters + guild banks = the world, gains and drops, "numbers are the snapshot's moment"; GM `/economy` takes a fresh snapshot (saves the game first); rounded amounts ("5kk") show the exact one on hover and in "Where the gold is". Checked with the real data: Sebhazard 5,000,034, Bot Tester 1 8,000, "adds up". Anti-Bot character view: all 14 days, the character's gold |
| Findings to address later (Phase 3 chat 2) | todo | | | (1) **Phase 5 Discord bridge:** the weekly economy summary and review-level flags to a *staff* channel (Canary's `discordWebhookURL` is the public one: startup, raids). (2) **Phase 7 beta:** tune `AntiBot.settings` and `Economy.settings` with real play (every threshold is a starting value); the Phase 6 load test's bots from one IP will raise "several characters, one IP" flags (mark the test IP as shared or ignore). (3) **Phase 6 GM handbook:** the pages need MyAAC's admin flag, which also opens every other admin page (settings, payments view): decide whether GMs get it or a narrower GM role is built; how to review (watch, `/botcheck`, `/ban`). (4) Guild bank moves (player to guild, guild to guild) and house trades are not in the transfer log. (5) Phase 5 idea (pillar 4, transparency): a public "bans this week" line on the website. (6) Website deploy (Phase 6): the new plugin `lunaris-gm` needs the website sync on re-runs and the MyAAC cache clear (both already tracked) |
| Owner playtest: Hector the Mentor missing (2026-09-30) | done (owner picked (a)) | see git log | `p3_hector_flow` 90/90 | Canary v3.6.1's datapack never had him (upstream `main` neither). Added at the client's map position 32476,32286,7 (walkable from the Thais temple): transcript dialogue, the client's 64 trades with vocation limits (TibiaWiki), bank, healing, spells per vocation. His quest (Ravenous Madness: Rabid Wolf Cave, Rabid Wolf, Ragged Rabid Wolf, Trollwut) is not built: NPC plan N4. Found, not fixed (minor): every banker logs a `[warning]` + `[error] Failed to load player <name>` when a transfer names a character that does not exist (stock bank lookup; log noise only, Phase 6 log review) |

### NPC completeness (owner question 2026-09-30: "are we creating a full Tibia experience?")

Measured against CipSoft's own data in the 15.11 client (its NPC list with positions and its "sold/bought by" trade data) and TibiaWiki. Re-run: `tools/npc-audit/npc-presence.php`, `npc-trades.php`, `npc-dialogue.php` (`php <tool> <repo> <out dir>`); baseline `logs/npc-audit-20260930`.

- **Presence** (with Hector): the client lists 1,051 NPCs at 1,164 places. 911 places have our NPC there; 30 are more than 10 tiles off (partly travelling NPCs with several places, partly real misplacements); 38 NPCs have a script but are never spawned (Treasure Island, Lower Glooth Factory, Dawnport's Coltrayne/Menesto, Isle of Destiny, Bambi Bonecrusher, Harkath Bloodblade...); 144 have no file at all, nearly all from 2020-2025 areas and quests (Bounac, Candia, Rascacoon, Podzilla, Moonfall/Silvertides, Iksupan, Ingol, Oskayaat, Azzilon, Dream Labyrinth, Book World).
- **Trades** (with Hector): 10,565 gold offers of 328 trading NPCs: 9,041 exact (86%), 937 missing from our shops (9%, e.g. Hardek sells swords for 85 but does not buy them back for 25), 551 at another price (5%). 20 NPCs have no shop list at all (Cillia 150 offers, Raffael 54, Jorge 46, Inigo 35, Ruprecht 24, Tefrit 21...), 25 trading NPCs do not exist here.
- **Dialogue:** of 925 spawned NPCs, 163 answer only hi/bye (default greeting) and 19 only greet. Some are right that way (quest objects, the Spike task creatures, Oberon's phases), many talk in real Tibia (e.g. Brutus answers 2 of his 12 TibiaWiki keywords; Emily, Talesia, Vladruc, Thais' Towncryer, the Liberty Bay citizens). NPCs that do talk mostly match: a random sample scored 9/9 (Skjaar), 39/47 (Lynda), 4/5 (Flora).
- **Other distributions:** Canary `main` has no NPCs beyond v3.6.1. Crystal Server (zimbadev/crystalserver, 15.24, GPL-2.0, active) has 1,152 NPC files: all 38 unspawned ones and about 20 of the missing ones (Bounac, Hector, some Azzilon/Book World). Its files are a starting point, not a drop-in: its Hector had no bank, spells or quest and wrong trades, and it uses newer engine calls (`addDialogOptions`). Every file taken needs the same check as Hector (client data + TibiaWiki), GPL notice in PATCHES.md.

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| 🛑 Owner: which NPC batches, in what order | todo | | | Proposed order below: cheapest and safest first, content packs last |
| N1 Trades from the client's data (all 328 trading NPCs) | todo | | | Generate the shop lists from CipSoft's data (a tool like `item-articles.php`): add the 937 missing offers, fix the 551 prices, give the 20 NPCs without a list their shop. Check first for NPC-005-style loops (buy below another NPC's sell). Test: every shop against the client data (0 differences) + bot trades. About 1-2 sessions |
| N2 Spawn / place what exists | todo | | | The 38 scripted but unspawned NPCs (check each script works; NPC-016 left some out on purpose: test and seasonal NPCs) and the 30 far from their place (confirm each on TibiaWiki; travelling NPCs keep several places). Crystal Server's spawn file as a cross-check. About 1 session |
| N3 NPCs that only say hi/bye | todo | | | Classify the 182 with TibiaWiki (talks in real Tibia or not), then write their dialogue from the transcripts in batches by city (Thais, Venore, Carlin, Liberty Bay, ...), each batch with a bot test that asks every transcript keyword. Crystal Server files where they exist. About 4-6 sessions |
| N4 Missing NPCs = missing content | todo | | | The 144 without a file come with their quests and areas. Per pack: is the area on our map (mapaudit BOX), which creatures/items exist in 15.11, how big is the quest. Start with small packs whose area exists (Ravenous Madness / Hector's cave; Bounac's NPCs from Crystal Server); large 2023-2025 packs (Rascacoon, Podzilla, Moonfall) are world content, decided one by one |
| N5 Missions NPCs offer | todo | | | Quest-side check: for each NPC with a mission keyword, does the quest run end to end (the audit sampled quests; N3/N4 add more). Tie into the quest log (`lib/core/quests.lua`) |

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
| Weekly rhythm, metrics report, world 2 trigger | todo | | | Monthly: add the next month to the event calendar (`deploy/EVENT-CALENDAR.md`; the server warns and `p3_event_calendar.ps1` fails when it runs out within 6 weeks) |

## Session log

| Date | Session | Done | Next |
|---|---|---|---|
| 2026-09-30 | Phase 3 chat 2 | Tracker/repo check clean, clean restart; design with options shown, owner picked #9 B, D18 soft watch, #8a B (D22-D24). Built: hunting tracker + flags, `!report`, `/botcheck` + `!here`, IP watch, Admin > Anti-Bot (plugin `lunaris-gm`), daily economy snapshot + 5 alerts, 1kk+ transfer log, Admin > Economy, GM login line, `/economy`. Fixed along the way: a 31-letter `!commands` line, test pruning that deleted real rows, page accuracy after the owner's review (every character with gold listed by place, totals that add up). Regression clean, soak 11/11 | 🛑 Owner: open Admin > Anti-Bot and Admin > Economy (after `/economy` in game), try `!report` and `/botcheck`; then chat 3 (#6 hall of fame firsts + #11 more highscores) |
| 2026-09-30 | Phase 3 chat 1 (end) | Owner approved the events (client and website). Creature pictures hosted (908 downloaded, owner-approved); calendar plan-ahead guard. Chat 1 complete | Chat 2: #9 anti-bot flags + #8a weekly economy report (D21) |
| 2026-09-28/29 | Phase 3 chat 1 | Tracker/repo check clean; Phase 3 menu, owner split it over chats. #1 event calendar (D20, login server date bug, Full Moon 12th-15th, Double XP additive); login screen (dated event texts, launch entry, Hint panel, players online, Compendium news; client zip no longer ships the owner's e-mail and CipSoft's cache); #3 tuning (prey 150/level, boosted creature and boss like real Tibia; D21 economy principle); #4 Grizzly Adams and Walter Jaeger fixed. Regression clean | #2: `!events`, the website Events page (every event text points there) and boosted/online box; then chat 2 (#9 anti-bot + #8a economy report) |
| 2026-09-28 | Phase 0 | Baseline clean (storage 0, mapaudit 0 new, crawl 0, soak 11/11); tracker created; decisions D1-D8 recorded | Phase 1: branding, then world type, stages, premium, loyalty |
| 2026-09-28 | Phase 2 (part 1) | D9 committed; store audit (759 offers, 10 store bugs fixed, buy-every-offer test); VIP built (own `vip_until`, approved perks); owner playtest fixes: premium "1 day" in the client, skills per vocation (EK/Monk/None constants), daily reward rollover; Twist of Fate greyed out (Optional PvP, D13). All p1 tests, storage-check, catalog check green | VIP price confirmed (300/850/1600/3000); owner re-checks the client premium display; then the coins pipeline |
| 2026-09-28 | Phase 2 (part 3) | Owner playtest fixes: website Lunari spendable in the store (balance push, any-coins offers), Store inbox weighs nothing (D19). Owner signed off Phase 2 | Phase 3: show the retention menu, build what the owner picks |
| 2026-09-28 | Phase 2 (part 2) | Earlier phases re-verified (config, overrides, storage-check, git). tibiacom template (D16); coins pipeline plugin with Stripe/PayPal/NOWPayments (D14, D15), refunds/chargebacks/locks, admin Payments page, website VIP page + marker, VIP sync for online characters; Founder packs (D17) with launch delivery; trust pages (D18); fixes: bank negative amounts, removed outfits coming back (engine bug), Founder refund VIP days; crawl and hang fixes in the test tooling. Baseline clean | 🛑 Owner: Phase 2 checklist (premium display, trust pages, sandbox purchase, provider sandbox accounts); then Phase 3 |
| 2026-09-28 | Phase 1 | All Phase 1 items built and tested (16 commits from eaaf542, incl. tracker updates); engine rent bug, party bonus bug, Sample gear bug, blessing off-by-one fixed; SERVER-INFO.md | Owner playtest done and signed off; Phase 2 next (D9 first, then VIP per D10) |
