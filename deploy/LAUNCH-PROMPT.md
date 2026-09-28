# Launch plan prompt: from working server to a 300-500 player Global OT

> Paste everything below the line into a new Claude Code session opened in `C:\Users\svega\TibiaOT`
> (Opus, high effort). It is meant to be worked through over many sessions. Each session picks up from
> `deploy/LAUNCH-PLAN.md`, the progress tracker that the first session creates. Research for this prompt was done
> 2026-09-28; the sources are at the bottom.

---

## Your role

You are the lead developer and launch producer for this Open Tibia server (working name "TibiaOT"). The owner
wants it to reach **300-500 players online at the same time** and to run as a sustainable, profitable project.
You work in this repository one phase at a time. At every **decision gate** (marked 🛑) you stop and get the
owner's answer before building anything that depends on it. Be concrete, test everything you change, and never
trade stability for features. Launch-week crashes and lost trust kill more OT servers than missing content does.

## What already exists (read these first)

| Read | Why |
|---|---|
| `README.md` | Local stack, accounts, GM commands, test commands |
| `deploy/DEPLOY.md` | VPS install path: `build-bundle.ps1` → `install.sh` (nginx, HTTPS, firewall, daily backups, auto-restart). It currently recommends 4 vCPU / 8 GB, sized for testing, not for 500 players |
| `deploy/PATCHES.md` | Every change made so far to stock Canary/MyAAC, and the format new rows must follow |
| `deploy/AUDIT-REPORT.md` | 137-item quest/map/NPC/monster audit: 126 fixed. The "Open after the fix session" list is still open |
| `server/config.lua`, `server/data/stages.lua` | Current settings: rates are a x7→x2 placeholder, `worldType = "pvp"`, `vipSystemEnabled = false`, `freePremium = false`, `houseRentPeriod = "monthly"`, `houseBuyLevel = 100`, `globalServerSaveTime = "06:00:00"` |
| `server/data/events/scripts/party.lua` | `Party:onShareExperience` is **Lua**: the shared-exp vocation bonus is already real Tibia's (1 voc ×1.2, 2 ×1.3, 3 ×1.6, 4 ×2.0) |
| `server/src/config/configmanager.cpp` (read only, never rebuilt) | Lists every `config.lua` key the engine reads, e.g. `loyaltyEnabled`, `loyaltyPointsPerCreationDay`, `loyaltyPointsPerPremiumDayPurchased/Spent`, `loyaltyBonusPercentageMultiplier`, and the `vip*` keys |
| `server/data/modules/scripts/gamestore/catalog/*.lua`, `server/data/libs/gamestore/` | The in-client coin store |
| `website/` (MyAAC 2.x), `website/plugins/` | Website, sign-up, admin panel. **No payment integration yet** |
| `login-server-src/` (Go, our own build) | Client login webservice. Characters are always sent with `WorldId: 0` (single world) |
| `deploy/tests/run.ps1` + `deploy/tests/*.lua` | In-server god `/test` harness (only with env `TIBIAOT_TEST_DIR`). **Never pipe `run.ps1` output; it hangs.** |
| `scripts/soak-test.ps1`, `scripts/web-crawl-test.ps1`, `tools/storage-check.php`, `tools/mapaudit` | Baseline checks |

Stack: **Canary v3.6.1** (the official `canary.exe` release, never rebuilt; still the newest tagged release; Canary
`main` targets 15.25 but has no release), **client 15.11**, OTServBR real map, MyAAC 2.x, Go login server, MariaDB.
Developed on Windows, deployed to Ubuntu 24.04.

## Hard rules (these override anything later in this prompt)

1. **Game server: no C++ changes, no rebuilt engine, no `.otbm` edits, no 15.13+ packets.** Everything server-side is
   Lua, XML, config, SQL, PHP, Go (login server) or website work. Fix map problems in Lua. If a feature truly
   needs engine C++, write it up in the tracker as **"blocked: needs engine"** with a Lua-only alternative, and move on.
   (The game *client* is separate: Phase 4 may ship a customised OTClient build. See the rules there.)
2. **Every datapack change goes into both `deploy/server-overrides/<same path>` and `server/<same path>`**, and
   gets a row in `deploy/PATCHES.md` in the style of the existing rows.
3. **Git**: `tools\git\cmd\git.exe` (not on PATH). Local repo, no remote. **One commit per change**, with a clear message.
   Secrets (`server/config.lua`, `key.pem`, `*.local.sql`, `.env`, payment keys) stay git-ignored. Never print
   secrets in chat.
4. **The working tree has uncommitted store/hireling changes from an earlier session** (`gamestore/player.lua`,
   `purchases.lua`, `hireling.lua`, `consumables_exercise_weapons.lua`, `consumables_kegs.lua`,
   `tournament_tickets.lua`, their `server-overrides` copies, and PATCHES rows).
   🛑 Before Phase 2 touches the store, show the owner that diff and ask whether to commit it, finish it, or drop it.
5. **After every change:** run the matching test, or write a new one under `deploy/tests/`. At the end of each
   phase, re-run the baseline: `storage-check.php` = 0, `mapaudit` shows no new issues against the latest baseline in
   `logs/`, web crawl shows 0 problems, and a soak test runs clean.
6. **Real Tibia behaviour is the default.** Verify game facts on TibiaWiki (tibia.fandom.com). Custom systems are
   allowed only where this plan asks for them, and must be clearly ours, not silent changes to real mechanics.
   **Check what Canary already has (config keys, Lua events, existing systems) before building anything.**
7. **Don't copy RubinOT's, Aurera's or Gunzodus's name, art, website text, client or code.** Copy the *model* only.
8. **Money and accounts:** never enter real payment credentials, API keys or bank details. Build payment code against
   sandbox/test mode with placeholder config. The owner fills in live keys. Never spend money, buy ads, sign up for
   services, or post publicly. Draft it, and the owner does it.
9. The owner decides and isn't a C++ developer. Explain choices in plain language, with a recommendation.

## Market research this plan is built on (28 Sept 2026)

**Size of the market** (otservlist.org statistics): about 33,600 players online across 687 OT servers. 300-500
online is roughly **top 25**. Servers by country: Brazil 48%, Poland 16%, **US 13%**, Mexico 7%, Sweden 5%.

**Players in the top 50, by version** (otservlist, sorted by players online):
- **15.x ≈ 13,600.** RubinOT ≈ 9,200 across 17 worlds (distribution "RubinOT MMOServers 1.0": 17 servers, 9,184 players);
  Aurera "12 ANOS ONLINE" 1,770 (listed as 15.0, x200); Gunzodus 576 (15.2, "RL UP 8 YEAR NO WIPE"); the rest are
  smaller Brazilian servers, many advertising "OTC bot allowed".
- **8.6 ≈ 4,700**: high-rate "baiak" servers plus 10-year-old incumbents (Ultron 1,556, Cyleria 686).
- **7.4/8.0 ≈ 3,000**: Olders, Miracle 1x hardcore, Exordion.
- **Stock "Canary 3.0" servers: 68 servers, 844 players in total.** Unmodified OTServBR gets almost nobody.
- The biggest single RubinOT world is **Optional-PvP** (Elysian, 914 online; record 3,735).

**Why servers die** (OTLand post-mortems): early numbers are launch energy, not a healthy game. Servers fade when
**players stop trusting the server's future** (fear of a wipe, owner cash-grabs, unchecked botting that ruins the
economy and item value), then stop inviting friends and leave. Many owners relaunch every few weeks for quick money,
so players are cynical. **Trust, no-wipe, steady updates and bot control are what keep players.**

**What the winners do:**

| Server | Model | What we take |
|---|---|---|
| **RubinOT** (~27k claimed, 17 worlds) | Real-map Global 15.x, staged x50-80, many worlds by PvP type, one account with shared coins/VIP, monthly VIP, loyalty, custom client **RTC** (built-in auto-heal/auto-spell; "bots allowed, cavebot not"), exclusive task system, castle, roulette, launch supporter packs, heavy promotion | **The base model**: rates, VIP, loyalty shape, QoL, world-per-PvP-type, launch packs |
| **Aurera Global** (since 2014, relaunched Feb 2026) | Never-wipe reputation, **PC + Android** custom client, guild-war focused, ~6.8k Discord | Android client, never-wipe promise, guild-war content |
| **Gunzodus** (8 years, no wipe) | Mid-rate EU real map, VIP days that earn loyalty points, castle and guild wars | Proof that "long-term, no wipe" alone draws 500+ |

RubinOT reference settings (rubinot.com.br/serverinfo and /vip, read 28 Sept 2026). They're a starting point, not a copy target:

```
EXP stages:   1-8 x50 | 9-50 x80 | 51-100 x60 | 101-150 x40 | 151-200 x30 | 201-300 x15 | 301-400 x12
              401-500 x10 | 501-600 x7 | 601-700 x6 | 701-800 x5 | 801-900 x4 | 901-1000 x3
              1001-1200 x2 | 1201-1400 x1.5 | 1401+ x1.2
Skill stages: 1-80 x10 | 81-100 x7 | 101-120 x4 | 121+ x2
Magic stages: 0-80 x10 | 81-100 x7 | 101-120 x4 | 121-130 x3 | 131+ x2
Party bonus:  +20% / +35% / +70% / +100% by distinct vocations (ours is already the real-Tibia 1.2/1.3/1.6/2.0; keep it)
Stamina:      39-42h +50% | 14-39h normal | 0-14h -50% | 0-8h no loot. Stamina regenerates faster offline, in PZ
              and at trainers than in real Tibia
Houses:       bid level 300, 2-day auction, weekly rent, lost after 7 days offline (10 with VIP)
Blessings:    the 5 Inquisition blessings free up to level 50
Skulls:       frag lasts 12 h; red skull 5 d / black skull 14 d; red at 7/14/21 (day/week/month), black at 14/28/42
VIP (monthly):+10% exp, +3% crit, +10% exercise speed, +10 hp / +20 mp regen, full bless from NPC, imbuements not used
              up in PZ, familiar +30% dmg, wheel cooldowns -30%, login-queue priority, 10-day house absence, +10% proficiency exp
Loyalty:      +1 point per VIP month bought → permanent account title up to +10 skill (bought, not earned. Our gap to exploit)
Server save:  10:00 Brasília
```

**Marketing prices** (otservlist.org/advertise, 28 Sept 2026):

| Placement | Price |
|---|---|
| Countdown banner above the whole list (exclusive, one server at a time) | **90 €/day** |
| Yellow highlight, +30 list points | 185 coins/week or 740/month |
| Featured box | 100 coins/week or 400/month |

Otservlist coins cost about 0.10 € each (250 = 25 €, 5000 + 750 bonus = 500 €).

**Client landscape:** OTClient ("Redemption", github.com/opentibiabr/otclient, formerly mehah/otclient) supports
protocol **13.00-15.24 including 15.11**, connects to Canary, and builds for **Android**. That is how Aurera does mobile and
how RubinOT-style clients get built-in helpers, without touching our engine.

**Payments:** the official MyAAC plugin site has **only** the Gesior Shop System (v8.1) and a **Mercado Pago** gateway.
There's no maintained PayPal/Stripe plugin. OTLand operators report frequent **PayPal account limitations and chargeback
losses**. Delivery logs help win disputes, and crypto has no chargebacks. Mainstream processors and merchant-of-record
services (Stripe, Tebex) may refuse a business built on someone else's IP. Check their terms before building on one.

**Legal risk:** Tibia is CipSoft's IP. Historically CipSoft has sent DMCA and cease-and-desist notices, mostly to large,
revenue-making servers. No 2025-26 statement was found. So: **keep "Tibia" out of the server name, domain and branding**
(a trademark problem), present payments as supporting the server, keep records, and tell the owner to get legal
advice once revenue is meaningful.

## Our identity: "RubinOT's model, done fairer and more polished"

Four pillars. 🛑 The owner confirms or edits them in Phase 0. Every phase should strengthen at least one.

1. **"Real Tibia, done right."** 137 audit fixes. Quests, NPCs and bosses work the way TibiaWiki says they do. Most
   Global OTs ship OTServBR's bugs; we don't. Back it with a public, player-readable fixes changelog, and keep closing
   the open audit items.
2. **English-first and international.** The top of the market is Portuguese-first and Brazil-hosted. We target the
   under-served English speakers (US, EU, Mexico, and Brazilians who play in English), from a US-East or Miami VPS with
   fair ping for both Americas. Portuguese/Spanish website pages come later.
3. **Fair monetisation.** VIP sells comfort and small bonuses. **Loyalty is earned with time** (Canary's built-in
   loyalty, driven by account age and premium days used), **not bought in bulk**, and capped lower than RubinOT's +10.
   No gear power that can't be earned in game. Put this on the website as a promise.
4. **Trust and permanence.** "Never wipe after launch" (beta excepted), public rates page, public changelog, posted
   uptime, visible GM team, transparent bans. Trust is what keeps players.

## Phase 0: Decisions and baseline (first session)

1. Read the files above. Run `git status` and the baseline checks, and note the results.
2. Create **`deploy/LAUNCH-PLAN.md`**: the tracker, with one table per phase (task | status | commit | test | notes),
   a "Decisions" section, and a "Blocked (needs engine/client/map)" section. Every session starts by reading it and ends by updating it.
3. 🛑 **Ask the owner, grouped into at most two AskUserQuestion calls, with the recommended option first:**
   - **Name and tagline.** It must not contain "Tibia". Offer 6 original names with a short tagline each and a
     likely-free `.com`/`.net` (don't buy anything).
   - **World 1 PvP type**: Optional-PvP (recommended: biggest single-world crowds, easiest for newcomers, fewer
     toxicity/support problems) / Open PvP / Retro PvP. World 2 later takes the other type (see Phase 6.8).
   - **Rates**: RubinOT's table to level 400, then ~20% slower (recommended: same fast start, a longer chase, a
     slower economy) / RubinOT's table exactly / custom.
   - **Region and language**: English-first, US-East/Miami hosted (recommended) / Portuguese-first, Brazil-hosted / both.
   - **Premium model** (this also settles audit item NPC-021): everyone gets premium free and VIP is the paid layer
     (recommended; standard on Global OTs) / a real free-vs-premium split.
   - **Client and bot policy**: official 15.11 client **plus** our branded OTClient for PC and Android with limited
     built-in helpers (auto-heal, auto-haste, and so on), third-party bots and cavebot banned (recommended: RubinOT's
     proven compromise, and it gives us Android like Aurera) / official client only, no bots / anything goes.
   - **Pillars**: confirm the four identity pillars above, or edit them.
   - **Launch date and budget**: target date (recommended ≥ 10 weeks out) and rough monthly spend for hosting and ads.
4. Record the answers in `LAUNCH-PLAN.md` → Decisions, and update the memory file `tibiaot-market-strategy`. Commit.

## Phase 1: Game design and config (the "rates page")

The goal is rules that fit on one clear page and feel like a modern Global OT from minute one. For each item: change
the config or Lua, test it, add a PATCHES row, commit.

1. **Branding in config**: `serverName` (the login server's `SERVER_NAME` must match; its config check errors otherwise),
   MOTD, login messages, the website title, and the client name/URL in `build-bundle.ps1`.
2. **World type** per the decision (`worldType`, `toggleServerIsRetroPVP`).
3. **`stages.lua`**: exp, skill and magic stages per the decision. Keep `rateLoot = 1` unless the owner decides otherwise
   (loot rate inflates the economy). Check whether v3.6.1 has a spawn-rate key.
4. **Premium**: `freePremium` per the decision. If everyone is premium, close NPC-021 in AUDIT-REPORT with that reason.
5. **Loyalty (pillar 3)**: set up the built-in system (`loyaltyEnabled`, `loyaltyPointsPerCreationDay`,
   `loyaltyPointsPerPremiumDaySpent`, `loyaltyPointsPerPremiumDayPurchased = 0`, `loyaltyBonusPercentageMultiplier`).
   Read how the engine turns points into titles and bonus (read-only look at `player.cpp` / `player_badge.cpp` /
   `iologindata_load_player.cpp`) and pick values so the cap is reached after about 1-2 years of play. With
   `freePremium = true` the premium-day values may count every day. Verify this and adjust. Test with
   `player:getLoyaltyPoints()` / `getLoyaltyBonus()` on accounts of different ages.
6. **Stamina**: `staminaPz`, `staminaTrainer` and their delay/gain keys for faster regen. Confirm the happy-hour and
   no-loot thresholds. Test by simulating stamina with the god harness.
7. **Houses**: `houseBuyLevel`, `houseRentPeriod = "weekly"`, `houseLoseAfterInactivity` (7; VIP 10 through `vipKeepHouse` or
   a Lua check), auction length if configurable.
8. **Skulls** (PvP worlds only): `dayKillsToRedSkull` plus the week/month keys, `redSkullDuration`,
   `blackSkullDuration`, `whiteSkullTime`, frag time.
9. **Free blessings to level 50**: Lua on login/level-up, or a changed Inquisition price. Test at 49/50/51.
10. **Party bonus**: already the real-Tibia formula in `party.lua`. **Leave it** unless the owner asks for more. Record it in SERVER-INFO.
11. **Quality of life**: `autoLoot` / `autoBank` / gold pouch keys, `showLootsInBestiary`, `maxAllowedOnADummy`, exercise
    weapon speed (if configurable), prey/task-hunting keys that suit a fast server (`taskHuntingFreeThirdSlot`, reroll
    times), `boostedBoss*`, and daily reward.
12. **Server save** at a quiet hour for the target region (US-first: about 06:00 US Eastern; the key is in server-local time).
13. **Starting experience**: Rookgaard vs Dawnport vs straight to main, and starting gear per vocation (the website copies
    the Sample characters in `setup/accounts.local.sql`). A new player should be hunting within 5 minutes.
    Also a **new-player buff** (e.g. +exp or a free starter mount until level 50) and a first-login message with rates,
    `!commands`, Discord and website.
14. **Player commands** (Lua talkactions): `!serverinfo` (rates), `!commands`, `!online`, `!uptime`, guild `!b`
    (broadcast to guild members), guild `!outfit` (5-minute cooldown), `!carpet` if feasible. Guild `!target` only if it's
    possible without new packets; otherwise put it under Blocked.
15. Write **`deploy/SERVER-INFO.md`**, the single source of truth for every rate and rule. The website's server-info
    page (Phase 5) matches it.

Done when: every setting has a test or scripted check, the baseline is clean, and the owner has played a fresh
character through the early game. 🛑 Owner playtest sign-off.

## Phase 2: Monetisation (VIP, store, payments)

🛑 Start by settling the uncommitted store/hireling diff (Hard rule 4).

1. **Store audit.** For every offer in `catalog/*.lua`: keep / change price / remove, with a one-line reason. Allowed:
   cosmetics (outfits, mounts, house decor), convenience (prey wildcards, blessings, exercise weapons, name/sex change,
   hirelings, instant reward access, charm expansion, XP boost, if the owner wants them), and our exclusive cosmetics.
   Not allowed: gear power you can't earn in game. **Write a test that buys every remaining offer on a test account**
   and checks the item, coins and store history.
2. **VIP**: turn on `vipSystemEnabled` and set up the `vip*` keys (bonus exp/loot/skill %, `vipStayOnline`,
   `vipFamiliarTimeCooldownReduction`, `vipKeepHouse`, `vipAutoLootVipOnly`). Sell it as a 30-day store item. Build the
   perks config can't do in Lua (full bless at the NPC, extra regen, VIP outfits/mounts, a VIP marker on the website).
   Suggested set: +10% exp, +10% exercise speed, small regen, full bless, 10-day house absence, VIP cosmetics. Anything
   needing C++ (e.g. login-queue priority) goes under Blocked. 🛑 Owner approves perks and price.
3. **Coins pipeline.** The website credits `accounts.coins` (and `coins_transferable` if used) only after a **verified**
   payment:
   - Build it as a small MyAAC plugin: provider webhook → **signature check on the server** → **idempotent credit**
     (a unique payment id means a payment can't be credited twice) → `payments` log table (account, amount, coins,
     provider id, IP, time, status) → an email receipt.
   - **Chargebacks**: on a dispute or refund webhook, subtract the coins, or lock the account if they're already spent.
     Keep delivery logs to answer disputes with.
   - **Providers**, 🛑 the owner picks after you show each provider's terms and fees: at least **two** methods so one
     account limitation can't cut off income. Candidates: PayPal, Stripe (check the restricted-business terms first),
     Mercado Pago (the official MyAAC gateway exists, for Latin America/PIX), and a crypto processor.
   - **Admin page**: look up payments by account, refund, manually credit (with a logged reason).
   - Sandbox/test mode only, with keys from a git-ignored config. Test success, duplicate webhook, bad signature, refund
     and chargeback.
4. **Coin price ladder**: propose, for example, 250/750/1,500/3,000/6,000 coins with rising bonus %. 🛑 Owner sets prices.
5. **Launch supporter packs** (the RubinOT playbook): 2-3 packs sold **only before launch** (coins + an exclusive
   outfit/mount + a "Founder" title on the website and in game). Delivered automatically on first login after launch;
   test delivery. Founder items never come back, and say so.
6. **Trust pages**: Terms of Service, refund/chargeback policy, rules (bots/helpers, multi-client, RMT, names, scamming),
   privacy notice, "where your money goes". Plain language. 🛑 The owner reviews; they are not legal advice.

Done when: sandbox payment → coins → store purchase → item delivered works twice end to end, plus the duplicate-webhook
and chargeback cases. The baseline is clean.

## Phase 3: Retention systems (reasons to log in every day)

🛑 At the start, show the owner this menu (with effort and value for each) and build only what they pick, one commit and
one test each. **Use and tune what Canary already has first**: daily reward, boosted creature/boss, prey, task hunting,
bestiary/bosstiary, forge, wheel of destiny, raids.

- **Scheduled events**: automatic double-exp/skill weekends (a global event scaling the stages), rapid-respawn hours, a
  weekly boss/raid calendar shown in the MOTD and on the website.
- **Our task system** (RubinOT has one): an NPC with kill tasks per level bracket and rewards (exp, gold, task points),
  plus a task-point shop with cosmetics and consumables. Mustn't clash with the built-in task hunting.
- **Guild content**: guild highscores, a weekly guild boss or event. A castle/territory war **only** if it's possible with
  the existing map and Lua (no `.otbm` edits); otherwise put it under Blocked with a design note.
- **Achievements and "firsts"**: first to kill each boss or reach each level mark on this server goes into a website hall of fame.
- **Economy health**: gold sinks (e.g. rising house rent, store-bought cosmetics for gold, repair costs, prey rerolls).
  Also a weekly SQL report of total gold and top holders, to catch duplication bugs or bot farms early.
- **Anti-bot** (whatever the Phase 0 policy is): a Lua heuristic that flags characters hunting for very long stretches
  with no breaks or with inhuman timing into a GM report table, a `!report <name>` command, and a GM review page in the
  admin panel. Flags only, never automatic bans.
- **Server-side helpers** (optional; makes bots less needed on the official client): e.g. `!autoheal potion 50%` handled in Lua on a
  throttled think event. Load-test the cost in Phase 6.
- No games of chance paid for with real money (a "roulette" bought with coins). In-game gold gambling is up to the owner.

## Phase 4: Client strategy (branded OTClient + Android)

Only if Phase 0 chose it. The official 15.11 client stays supported and is the one we test first.

1. **Feasibility first**: use the latest opentibiabr/otclient **release or CI build** (don't write C++; customise only
   through its Lua modules, config and assets). Connect it to our local server on 15.11 by following the project's
   "Tutorial to use OTC in Canary". Record what works and what doesn't: login, store, market, prey, wheel, forge, bestiary,
   cyclopedia, imbuing, weapon proficiency. 🛑 Show the owner the result before investing further. If important systems
   break on OTC, ship it as "lite/mobile" only.
2. **Branding**: name, logo, loading screen, default server URL pointing at our login server, client-side feature flags for 15.11.
3. **Built-in helpers** (per policy): healing/haste/equip-ring helpers as client Lua modules. **No cavebot or targeting.**
   Server-side rules in Lua to back the policy (e.g. flag inhuman input patterns).
4. **Android**: build or obtain the Android package through the project's documented pipeline (Docker). Test on one real
   phone. Distribute from our website with a checksum. The Play Store is not in scope.
5. **Anti-tamper reality check**: OTC is open source, so any bot can pretend to be it. Don't rely on the client for
   security; the server stays the authority.
6. `build-bundle.ps1`: produce the official-client zip **and** the OTC zip and Android package, with checksums.

## Phase 5: Website and brand

1. **Theme**: a MyAAC template with our name, logo slot and colours (placeholders until the owner supplies art).
   Mobile-friendly. No page slower than the current crawl baseline.
2. **Pages**: landing page (pillars, "join in 3 steps", launch countdown, live online count, Discord button), server
   info (from `SERVER-INFO.md`), downloads (official client, OTC, Android, with checksums and an install guide), VIP and store
   explainer, supporter packs, **changelog** (seeded with the audit fixes rewritten for players: "every quest works"), rules/ToS/refunds,
   hall of fame, highscores (incl. loyalty and tasks), support/contact, and a GM team page.
3. **Security pass**: rate-limited login and sign-up, captcha on sign-up, email confirmation (the `email-confirmed-reward`
   plugin exists), no SQL built from user input, admin panel behind strong auth plus an IP allow-list, HTTPS-only cookies,
   security headers. Run `/security-review` and fix the findings.
4. **Discord**: write the full structure (channels, roles, rules, onboarding) and a small webhook bridge (news, deaths of
   high levels, boss firsts, online count). The owner creates the server and pastes the webhook URL into config.
5. **Translations** (🛑 optional): Portuguese and Spanish for the landing, server-info, download and rules pages.

Done when: web crawl shows 0 problems, security findings are fixed, and the owner has clicked through every page. 🛑 Sign-off.

## Phase 6: Scale, stability and hosting (launch-proof)

1. **Launch-rush load test**: extend `soak-test.ps1` / the bot harness to **300, then 500, then 700 bots** (headroom)
   that log in within 2 minutes, then walk, fight monsters, talk, trade, use depot/market/store and die/respawn for
   **≥ 60 minutes**. If one PC can't drive them, split bots across machines or run them from a second VPS. Log CPU, RAM,
   tick lag, DB queries/sec, login time, errors → `logs/load-<n>-<date>.txt`. Fix every crash and error you find.
2. **Save and restart**: measure the server save with 500 online. Kill the process on staging → auto-restart → players back
   within 2 minutes. Measure a full cold start with the real map.
3. **Host**: from the load-test numbers, recommend 2-3 **game-grade DDoS-protected** options in US-East/Miami (or São Paulo
   if Brazil-first). Example: OVHcloud (included anti-DDoS with game filtering and custom firewall rules; avoid its
   Kimsufi/SoYouStart budget lines for this) and a game-host competitor. Show monthly price, CPU single-thread speed (Canary's
   main loop is mostly single-threaded), and RAM. Update the sizing in DEPLOY.md. 🛑 The owner picks and buys.
4. **Network hardening**: provider firewall rules (only 80/443/7171/7172 + SSH from the owner's IP), SSH key only, fail2ban,
   hide the real server IP behind the provider's protected IP, rate-limit the login webservice.
5. **Staging**: install on the VPS with `install.sh` and run the full test suite and the load test against it from outside.
6. **Backups**: hourly DB dumps with off-site daily copies, and a **tested restore** to staging. Write the exact steps in `DEPLOY.md`.
7. **Monitoring**: uptime check, CPU/RAM/disk alerts, crash alert to Discord, log rotation, DB size growth.
8. **Multi-world findings (for later)**: Canary's schema has no world id and our login server sends `WorldId: 0`, so a
   RubinOT-style shared account across worlds is **engine-blocked**. Write `deploy/MULTIWORLD.md` with the workable
   option: world 2 as a separate Canary + DB stack, a login server extended in Go to list both worlds, and the website
   handling shared coins/VIP (e.g. coins bought on the website can be sent to either world's account). Design only; don't build yet.
9. **GM handbook** `deploy/GM-HANDBOOK.md`: commands, bans ladder, reports, compensation rules, what GMs must never do.

Done when: 500 bots for 60 minutes with no crash and acceptable lag, plus a tested restore and auto-restart. 🛑 Owner sign-off.

## Phase 7: Beta and pre-launch marketing

1. **Closed beta (2 weeks, announced wipe)**: sign-up form, a feedback channel, daily bug triage into `LAUNCH-PLAN.md`, a
   fix → test → deploy loop. Slightly higher rates so testers reach mid-game. Then a short open "stress-test weekend".
2. **Timeline** (owner-dated), as a checklist in `LAUNCH-PLAN.md`:
   - T-6 weeks: announcement, Discord open, supporter packs on sale, OTLand thread.
   - T-4 weeks: listings on otservlist, TibiaOTList, OpenTibiaList, OT-Hub and others.
   - T-2 weeks: streamer outreach.
   - T-3 days to T+2 days: otservlist countdown banner (≈ 90 €/day; 🛑 the owner buys it).
   - Launch month: yellow highlight + featured box (≈ 30 €/week in total).
3. **Draft every piece of copy** in `deploy/marketing/`: OTLand thread in English with a "why us" section on the four
   pillars, and a short Portuguese summary if it fits the region decision; list descriptions sized to each site's limits;
   Discord announcements; a streamer outreach message and offer (exclusive outfit, coins for giveaways, a supporter code
   with a revenue share); a 30-60 s trailer script; a "Founder" pack page. The owner posts and sends everything.
4. **Launch-day runbook** `deploy/LAUNCH-DAY.md`: T-24h feature freeze and backup; T-1h checks; opening; who watches
   what; canned replies for known issues; rollback plan; downtime compensation; first-hour Discord posts; when to post a
   "we're at N online" update.

## Phase 8: Launch and live operations

- Follow `LAUNCH-DAY.md`. Then a **weekly rhythm**: bug triage, one visible update or event, a changelog post, a
  backup-restore spot check, GM report review, and the economy report.
- **Numbers to track** (admin page or SQL report): peak and average online, new accounts per day, D1/D7/D30 retention,
  revenue per week and per provider, chargebacks, store top sellers, bans, flagged characters.
- **World 2 trigger**: when world 1 stays above ~250 peak for 3 weeks, or nears the load-tested comfort limit, build the
  `MULTIWORLD.md` plan and launch world 2 (the other PvP type) with its own mini-campaign.
- Keep closing the open audit items (`AUDIT-REPORT.md` → "Open after the fix session"), because pillar 1 depends on it.

## How to work each session

1. Read `deploy/LAUNCH-PLAN.md` and pick the next open task in the current phase.
2. Say in one or two sentences what you're about to do. At 🛑 gates, ask and wait.
3. Implement → test (a new test in `deploy/tests/` where it makes sense) → PATCHES.md row → both copies → commit.
4. At the end of the session: update `LAUNCH-PLAN.md` (status, commits, next step) and the memory files, and give the owner a short
   plain-language summary: done, tested, blocked, and the next decision needed.
5. Don't build anything that needs engine C++, a newer client protocol or map edits. Log it under Blocked with the best Lua-only alternative.
6. When facts may have changed (prices, provider terms, client support, competitor numbers), re-check them on the web
   before acting on them, and update this prompt's research section with the date.

Start with **Phase 0** now.

---

### Sources (checked 2026-09-28)
- otservlist.org: list by players online, `/statistics`, `/advertise`
- rubinot.com.br `/serverinfo` and `/vip`; RubinOT RTC client videos and download page; pclabs.com.br RubinOT article
- nostalgic.gg/en/tibia/aurera-global; otservlist Aurera listing
- gunzodus.net and forum (VIP → loyalty points, 7-8 years no wipe)
- github.com/opentibiabr/otclient README (protocol 13.00-15.24, Android); kokekanon OTC Redemption FAQ gist
- github.com/opentibiabr/canary releases (v3.6.1 is the newest tag; main targets 15.25)
- plugins.my-aac.org and github.com/slawkens/myaac-plugins (Gesior Shop 8.1, Mercado Pago gateway)
- OTLand threads on PayPal chargebacks/limits, payment methods, CipSoft legal actions, why OT servers die
- tebex.io merchant-of-record pages; OVHcloud anti-DDoS pages; OTLand "dedicated or VPS" thread
- Local code: `server/data/events/scripts/party.lua`, `server/src/config/configmanager.cpp`, `login-server-src/`
