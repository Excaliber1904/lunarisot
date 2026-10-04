# World 2 Beside World 1 (a design: nothing built)

Written 2026-10-04 by the overnight chat (Phase 6 row "`deploy/MULTIWORLD.md`, `deploy/GM-HANDBOOK.md`"). The plan
for the day LunarisOT opens a second world: **world 1 "Lunara", Optional PvP** (D2) and **world 2, Open PvP** (D2;
D1's names: Nocturne, Selene, Eclipse). Phase 8 decides *when* ("world 2 trigger"); this file says *how*, what it
costs and what has to change. Read-only research: Canary v3.6.1's source, our login server, MyAAC, our plugins and
scripts, Crystal Server's multi-world pull request.

## The Short Answer

- **Canary v3.6.1 knows one world per process and one world per database**: no world id anywhere (config, source,
  schema). Two worlds = **two Canary processes**, each with its own `config.lua` and its own database.
- Players expect **one account for both worlds** (one login, one Lunari balance, VIP and Founder packs for the
  account). Recommended: **each world keeps its game data in its own database, and the account-level tables live once
  in world 1's database**; world 2's database reaches them through **MariaDB views** (simple views can be read,
  updated and inserted into) and cross-database foreign keys. **No C++ change.**
- **Our login server** (Go, `deploy/login-server-overrides`) learns a list of worlds and lists each account's
  characters from both databases (the 15.x client shows a world per character). One login server, one `login.php`.
- **The website** (MyAAC 2.x has a hidden "multiworld" setting marked "not implemented yet") becomes world-aware in
  our own plugins and in the core pages that list characters.
- Cost: about **6-9 chats** of work and **one more Canary process** on the same VPS (the recommended 32 GB machine can
  host both at the start), new ports or a second IP with the host's DDoS rules, a second otservlist listing.

## How the Pieces Fit

```
                 one website (MyAAC + our plugins)            one login server (login.php)
                    |  reads both worlds                         |  worlds: Lunara :7172, Nocturne :7174
                    v                                            v
   database "canary" (world 1)  <---- views + foreign keys ----  database "canary_w2" (world 2)
     accounts, account_bans, sessions, coins,                       players, items, guilds, houses,
     store history, payments, founders  (shared)                    market, kv_store, server_config ...
     + world 1's players, items, guilds, houses ...                 (world 2's own)
                    ^                                                     ^
             Canary "Lunara" (Optional PvP)                       Canary "Nocturne" (Open PvP)
             /opt/tibiaot/server, 7171/7172                       /opt/tibiaot/server-w2, 7173/7174
```

## Canary (one process per world)

What Canary v3.6.1 does, read in `server/src` and `config.lua.dist`:

- `config.lua` sets one `worldType`, one `serverName`, the ports, one `mysqlDatabase`. Nothing in the source reads a
  world id (`worldId`, `world_id`: no match), and `schema.sql` has no world column.
- Everything the game keeps lives in its database: players and their items, storages, KV, guilds, houses
  (`houses`, `house_lists`, `tile_store`), the market, `global_storage`, `server_config` (the player record, the
  database version), the boosted creature and boss.
- **So:** world 2 = a second folder (`/opt/tibiaot/server-w2`) with its own `config.lua` (`worldType = "pvp"`,
  `serverName`, `gameProtocolPort`/`loginProtocolPort`/`statusProtocolPort`, `mysqlDatabase = "canary_w2"`, the IP),
  the same datapack (a copy made by install.sh from the same bundle, so both worlds always run the same code), the map
  linked, not copied (176 MB), and its own systemd unit `tibiaot-canary-w2`.
- Canary's migrations (`data/migrations`) run per database at start-up: a migration that alters an account table would
  fail on world 2 (a view there): run world 1 first, and check every future migration for account tables (risk below).

**The C++ alternative, for later:** Crystal Server (a 15.24 Canary fork) merged a multi-world system on 22 Aug 2026
(zimbadev/crystalserver PR #451: a `worlds` table, `world_id` on player, market and server-config data, migration 61).
Porting it would need our own engine build (D54/D60 allow only named engine fixes) and moves us away from Canary
upstream (D39: stay close to it). Not recommended unless Canary itself adds multi-world.

## The Database

### Which tables are the account's and which the world's

| Kind | Tables | Where |
|---|---|---|
| **Account (shared)** | `accounts` (password, e-mail, coins, premium, `vip_until`), `account_bans`, `account_ban_history`, `account_sessions` (the login server's session keys), `account_vipgroups`, `coins_transactions`, `store_history`; ours: `lunaris_payments`, `lunaris_payment_events`, `lunaris_coin_ledger`, `lunaris_founders`, `lunaris_captcha_used`, every `myaac_*` table except the game copies below | world 1's database only; world 2 sees them as views |
| **World (each its own)** | `players` and every `player_*` table, `players_online`, `account_viplist` and `account_vipgrouplist` (they point at player ids), `guilds*`, `guild_*`, `houses`, `house_lists`, `tile_store`, `market_*`, `global_storage`, `kv_store` (player and world keys), `server_config`, `boosted_*`, `daily_reward_history`, `forge_history`, `active_livestream_casters`; ours: `lunaris_activity`, `lunaris_bot_*`, `lunaris_player_reports`, `lunaris_shared_ips`, `lunaris_economy_*`, `lunaris_gold_transfers`, `lunaris_highscores*`, `lunaris_hof_*`, `lunaris_hunts_*`, `lunaris_raid_schedule`, `lunaris_monster_races` | each world's database |
| **Server data (same in both)** | `myaac_monsters`, `myaac_spells`, `myaac_weapons`, `towns` | world 1's (the website reads them once) |

### The shared tables in world 2

```sql
-- in canary_w2, for each shared table (a simple view: MariaDB lets Canary SELECT, UPDATE, INSERT and DELETE through it)
CREATE VIEW `accounts` AS SELECT * FROM `canary`.`accounts`;
-- players.account_id then points across databases (InnoDB allows it on one server)
ALTER TABLE `players` ADD CONSTRAINT `players_account_fk` FOREIGN KEY (`account_id`) REFERENCES `canary`.`accounts` (`id`) ON DELETE CASCADE;
```

To check on a scratch copy before relying on it: every query Canary and the login server send to the shared tables
works through a view (`SELECT ... FOR UPDATE`, `INSERT ... ON DUPLICATE KEY UPDATE` included), the `canary` user's
grants cover both databases, and `schema.sql` imports into `canary_w2` with the account tables left out.

### Character names

Names must be unique across both worlds (the client, the website's character pages and GM commands find characters by
name). Canary only checks its own `players`. Recommended: the website's character creation and our name-change paths
check both databases; a small `lunaris_names` table in world 1 (name, world, player id) filled by both worlds'
`onLogin`/creation keeps a single list for the website. A GM `/namelock` or the store's name change then checks it.

## The Login Server (one `login.php`)

Today (`configs/game_server.go`): one world from the environment (`SERVER_NAME`, `SERVER_IP`, `SERVER_PORT`,
`SERVER_LOCATION`), characters read from one database. Change (our overrides, Go, with tests like the existing ones):

- a `WORLDS` setting in `.env` (written by install.sh), e.g. `1:Lunara:<ip>:7172:canary,2:Nocturne:<ip>:7174:canary_w2`;
- the login answer lists both worlds and each account's characters from both databases with their world id;
- `cacheinfo` (the login screen's players online) per world or summed for the screen only (otservlist forbids a
  status port that sums worlds: each world's own status port keeps its own count);
- the event schedule (the login screen calendar) stays one calendar unless the worlds differ.

## The Website

MyAAC 2.x is single-world (its `multiworld` setting is hidden, "not implemented yet"; a few templates show a world
name if a `world_id` column exists). Our work, roughly by page:

| Part | Change |
|---|---|
| Character creation | a world choice (Lunara / Nocturne, with the PvP type in plain words); creates in that world's database; the name check covers both |
| Character page, Who Is Online, Last Kills, Guilds, Houses | a world filter or tabs; read from the chosen world's database (a second PDO connection; MyAAC's OTS classes bound to the main one need small patches) |
| Highscores, Hall of Fame, Moon Hunts, Livestreams (`lunaris-rankings`) | per world (RubinOT ranks per world) |
| Admin > Anti-Bot, Economy, Hall of Fame (`lunaris-gm`) | a world switch |
| Events (`lunaris-events`), Server Info (`lunaris-site`) | per world when the calendars or rates differ (Server Info reads `SERVER-INFO.md`: a second file or sections) |
| Shop, VIP, Founder Packs (`lunaris-payments`) | **no change**: coins, VIP and packs are the account's (both worlds) |
| Discord bridge (`lunaris-discord`) | deaths, firsts and the online message carry the world's name (or a channel per world) |
| Status bar, landing | players online per world |

## Our Scripts and Systems (what assumes one world)

- **Account-level, shared through the views (works as is):** Lunari and the store balance refresh
  (`tibiaot_store_balance.lua` reads `lunaris_coin_ledger`), VIP (`accounts.vip_until`, `tibiaot_vip_sync.lua`),
  Founder packs (`founder.lua`: coins and VIP once per account, items on every character, now on both worlds: check the
  once-per-account step under two servers, with a row lock), bans on the account.
- **Per world, automatically separate (their tables are in each database):** anti-bot flags, the economy snapshot,
  Hall of Fame, Moon Hunts, highscores, raids, the boosted creature and boss, daily boosts, the event scheduler
  (`data/json/eventscheduler/events.json` in each world's folder).
- **World type matters (Optional PvP vs Open PvP):** Twist of Fate (D13: greyed out on Optional PvP, sold on PvP),
  `!bless` (already world-type aware), skulls and frags, the Duelling Arenas, A1's stacking hint (Optional PvP only),
  the secure-mode note in `Creature:onTargetCombat`, the welcome text and `!serverinfo` (they say "Optional PvP"), the
  website's rules and Server Info. Each needs a check on an Open PvP test world.
- **install.sh** knows one world (`$SERVER`, one service, one cron set, one backup database): a world list, a second
  folder and service, both databases in `backup.sh` and the drill, both ports in ufw and the health check.

## Costs

| Item | Cost |
|---|---|
| VPS | the recommended 32 GB machine (`deploy/HOSTING-RESEARCH.md`) can run both worlds while world 2 is new (about +2-3 GB and one more busy core); a bigger machine when both are full |
| Network | world 2's ports (7173/7174) in ufw and the host's DDoS firewall, or a second IPv4 so both use 7171/7172 (cleaner for players and lists; a few dollars a month at most hosts) |
| Listing | a second otservlist entry (its own status port and count); ads per world |
| Staff | GMs and events for two worlds; the Discord channels per world |
| Work | about 6-9 chats (below) |

## Steps (when Phase 8 says go)

1. **Owner decisions:** the world's name (D1's list), Open PvP (D2) and its rules, rates (the same D3 table?), the
   opening date, whether the Founder packs and the Hall of Fame "firsts" carry over (firsts per world recommended).
2. **A scratch test of the database plan** (half a chat): `canary_w2` from `schema.sql`, the views and the foreign key,
   a world-2 Canary on this PC on other ports logging in a bot, coins and VIP changed in one world seen in the other.
3. **Login server** (one chat): `WORLDS`, both worlds' characters, tests.
4. **Canary world 2** (one chat): the folder, `config.lua` values in a second settings file
   (`config-settings-w2.lua`), the service, Open PvP checks of our scripts (the list above), bot tests on a test world.
5. **Website** (two to three chats): character creation, the pages above, the Discord bridge.
6. **install.sh and backups** (one chat): the world list, the second folder and service, both databases in
   `backup.sh`/`restore.sh`/the drill, both ports in ufw, the health check and the host firewall.
7. **Load test with both worlds** on the VPS, a short beta for world 2, the otservlist entry, then the opening.

## Risks

- **Canary updates touching account tables** (a migration that alters `accounts` would fail on world 2's view): read
  every migration before a Canary update (D39's move to 15.25 already lists migration 59 on `players` only).
- **Two servers writing one account row** (coins from the store in one world while the website credits): the same
  read-then-write race as today between the website and one world; the ledger shows it if it ever happens.
- **Name collisions** if a path forgets the shared name check (the store's name change, GM commands).
- **Lists:** otservlist bans "login servers summing online players from a few servers": each world's status port must
  report its own world only (Canary's does).
