# LunarisOT Launch-Day Runbook

From the day before the launch to 72 hours after it, plus the wipe the Monday before and the beta's openings and
closings. Written 2026-10-03 (launch kit chat). **The launch: Saturday 12 December 2026, 00:00 US Eastern
(05:00 UTC).** All times US Eastern unless a line says otherwise.

**How to use it:** numbered steps with a box to tick. Each step says **who** does it, **what** to do (the exact command
or page), **how to check** it worked, and **what to do if it fails**. Do them in order; don't skip a check.

## Who Is Who

| Who | Does | Where |
|---|---|---|
| **Owner** | Decides; runs everything on the VPS (SSH) and as GOD in the game; posts the announcements | VPS shell, the game, Discord, Admin |
| **GM** (gamemaster on duty) | Answers players, watches the game, team checks, bans with evidence | The game, Discord tickets, Admin > Anti-Bot |
| **CM** (community manager) | Posts the prepared texts, answers #help, opens and closes tickets | Discord |
| **A chat** (Claude on this PC) | Prepares a fix or a text when asked; never touches the VPS or posts | This PC |

The owner decides every "Problems" case (part F). If the owner can't be reached for 30 minutes, the senior GM on duty
may post the prepared messages and close the server (`/closeserver`), nothing more.

**On the VPS:** `sudo tibiaot status | start | stop | restart | logs | backup` (`deploy/linux/tibiaot`). The database:
`sudo mariadb canary`. The game's settings: `/opt/tibiaot/server/config.lua` (Canary reads them at its start).
**The prepared SQL** of this runbook as files: `fill.php` writes them to `deploy/marketing/out/launch/` (copy with
`scp` to the VPS). **Check the SQL before using it:** `deploy/marketing/launch-sql-check.php` counts what each statement
would touch, read only (part G).

## What This Runbook Collects from the Tracker

| Item | Tracker row | Here |
|---|---|---|
| Wipe the test characters and "Test Guild" | Phase 5 "LAUNCH-DAY (Phase 7)" | A6 (all characters but staff, all guilds) |
| Purge `lunaris_payments.sandbox = 1`; never run the public site in sandbox mode | Phase 2 findings, Phase 5 "LAUNCH-DAY" | A6 W10, B4 |
| Empty the Hall of Fame | Phase 3 chat 3 finding (1) | A6 W8 |
| Reset `accounts.creation` if beta accounts are kept (loyalty) | Phase 1 findings, "Loyalty values" row | A6 W2 |
| Start #deaths fresh if beta deaths reached Discord | Phase 5 "LAUNCH-DAY", DISCORD.md "Launch Week" | A9 |
| Tune `AntiBot.settings` and `Economy.settings` from the beta | Phase 3 chat 2 finding (2) | B1 |
| Discord verification High in launch week | DISCORD.md Step 4, "Launch Week" | C3, E3 |
| The places that hold the launch moment agree | WEBSITE-PLAN section 8 | B3 |
| Clear MyAAC's caches after plugin changes | Phase 3 chat 1 finding (1) | A8, B2 |
| Redirect every other host name to the website's (else pictures break) | Phase 5 chat 1 finding (20) | B2 |
| Founder packs delivered at the first login after the launch | D17, Phase 2 "Launch supporter packs" | C12 |
| The website shows the news first and the Changelog in its menu from the launch | D51 | C6 |
| Only security and crash fixes from two weeks before the launch | Phase 6 "Upstream sync" | B1 |
| Watch a busy livestream for 10+ minutes with real players | Phase 7 "Livestream feature" | Beta (timeline) |
| Lists hide servers that stay offline; otservlist's count rules | Launch kit research | Part 0, B2 |

## Part 0: Opening and Closing the Server (Beta, Stress Test, Launch)

Canary's **maintenance mode** keeps the server closed to players across restarts (the daily 06:00 save restarts it),
staff can still log in, and players trying to log in see our message. **Close or open only this way**, never by
stopping Canary: the server lists hide or delete servers that stay offline.

- [ ] **0.1 Close (before a closed period).** Owner, VPS, any time before the 06:00 save that starts the closed period:
  ```
  sudo sed -i 's/^toggleMaintainMode = .*/toggleMaintainMode = true/' /opt/tibiaot/server/config.lua
  sudo sed -i 's/^maintainModeMessage = .*/maintainModeMessage = "LunarisOT opens on Saturday 12 December at 00:00 US Eastern."/' /opt/tibiaot/server/config.lua
  grep -E '^(toggleMaintainMode|maintainModeMessage) ' /opt/tibiaot/server/config.lua
  ```
  The message for each closed period: before the beta "The LunarisOT beta opens on Saturday 14 November at 14:00 US
  Eastern."; after the beta "The stress test opens on Friday 4 December at 14:00 US Eastern."; after the stress test
  the launch line above. The 06:00 restart then comes back closed. To close at once instead: GOD `/closeserver`
  (kicks everyone, saves).
  - **Check:** after the restart, `sudo tibiaot status` shows tibiaot-canary active; a player account's login shows
    the message; GOD can log in.
  - **If it fails:** the grep shows the wrong line: run the `sed` again; the restart came back open: GOD `/closeserver`.
- [ ] **0.2 Open (at a set minute).** Owner. A few minutes before:
  ```
  sudo sed -i 's/^toggleMaintainMode = .*/toggleMaintainMode = false/' /opt/tibiaot/server/config.lua
  grep -E '^toggleMaintainMode ' /opt/tibiaot/server/config.lua
  ```
  At the minute, as GOD in the game: `/openserver`. (No restart: the next 06:00 restart stays open because of the line
  above.)
  - **Check:** a player account logs in; `sudo tibiaot status` shows players online rising.
  - **If it fails:** `/openserver` did nothing: `sudo tibiaot restart` (the config now says open; about a minute).

`install.sh` never touches these two lines (they are not in `deploy/config-settings.lua`), so a re-install keeps them.

| Period | Close (0.1) | Open (0.2) |
|---|---|---|
| Before the beta | When the VPS is installed | Sat 14 Nov, 14:00 |
| Between the beta and the stress test | Mon 30 Nov, before the 06:00 save | Fri 4 Dec, 14:00 |
| Between the stress test and the launch | Mon 7 Dec, before the 06:00 save | **Sat 12 Dec, 00:00** (C5) |

## Part A: The Wipe (Monday 7 December 2026)

The stress test ends at the 06:00 save. Then every character except staff is deleted, accounts stay (owner, D-L4).

- [ ] **A1 Sun 6 Dec, 20:00: tell the players.** CM, #server-status (ping @Status pings):
  ```
  **The stress test ends at the server save, <t:1796641200:F>.**
  After it every character is wiped. Your account and your Founder packs stay.
  The server stays closed until the launch: <t:1797051600:F>.
  ```
- [ ] **A2 Mon 7 Dec, before 06:00: close for the launch** (0.1, the launch message). Owner.
- [ ] **A3 06:10: stop the game server.** Owner, VPS: `sudo systemctl stop tibiaot-canary`
  - **Check:** `sudo tibiaot status` shows tibiaot-canary inactive.
  - **If it fails:** `sudo journalctl -u tibiaot-canary -n 50` and wait for the save to finish (up to 3 minutes).
- [ ] **A4 Back up.** Owner, VPS: `sudo tibiaot backup` (prints the file name), then copy it off the VPS:
  `scp root@<VPS>:/opt/tibiaot/backups/<file> .`
  - **Check:** the file is on your PC and about the size of the last daily backup or larger.
  - **If it fails:** **stop. No wipe without a backup.**
- [ ] **A5 Look at what the wipe will touch.** Owner, VPS (copy `deploy/marketing/launch-sql-check.php` there first):
  `sudo php launch-sql-check.php --config=/opt/tibiaot/server/config.lua --runbook=LAUNCH-DAY.md`
  It runs only reads and prints, for each statement, the rows it would change, then the Lunari each account will get
  back (W1) and every hand-made Lunari change (manual credits) for you to look over.
  - **Check:** the players to delete match the beta's characters, the staff characters (GOD, the Sample characters,
    the GMs) stay, the Lunari list looks right (real purchases only; manual credits tied to a real payment).
  - **If it fails:** a statement errors: don't run it; ask a chat with the error text.
- [ ] **A6 Run the wipe.** Owner, VPS: `sudo mariadb canary < A-wipe.sql` (`out/launch/A-wipe.sql`, the block below).
  It runs as one transaction: all or nothing.

  ```sql
  -- file: A-wipe.sql
  -- LunarisOT launch wipe (owner, D-L4). Canary stopped, after a backup (A3, A4).
  START TRANSACTION;

  -- W1 Lunari: every account gets back what it bought with real money before the launch, spent in the beta or not.
  --    VIP bought with Lunari ends with them. Founder packs bring their Lunari and VIP at the first login after the
  --    launch (founder.lua), so they are not counted here.
  -- count: SELECT COUNT(*) FROM accounts WHERE coins <> 0 OR coins_transferable <> 0 OR tournament_coins <> 0 OR vip_until <> 0 OR id IN (SELECT l.account_id FROM lunaris_coin_ledger l JOIN lunaris_payments p ON p.id = l.payment_id AND p.sandbox = 0)
  UPDATE accounts a
  LEFT JOIN (SELECT l.account_id, SUM(l.coins) AS bought FROM lunaris_coin_ledger l
      JOIN lunaris_payments p ON p.id = l.payment_id AND p.sandbox = 0
      WHERE l.reason IN ('purchase', 'refund', 'chargeback', 'dispute_won', 'manual_credit', 'manual_debit')
      GROUP BY l.account_id) r ON r.account_id = a.id
  SET a.coins = GREATEST(0, COALESCE(r.bought, 0)), a.coins_transferable = 0, a.tournament_coins = 0, a.vip_until = 0;

  -- W2 Loyalty starts at the launch for everyone (D78: 1 point per 30 days from 12 December, and 1 per 30 days of VIP
  --    bought from then on: the beta's VIP bought doesn't count; a Founder pack's VIP counts when the game delivers it).
  UPDATE accounts SET creation = 1797051600 WHERE creation < 1797051600;
  UPDATE accounts SET vip_days_bought = 0 WHERE vip_days_bought <> 0;

  -- W3 The beta's store history.
  DELETE FROM store_history;
  DELETE FROM coins_transactions;

  -- W4 The characters of player and tutor accounts. Staff accounts (type 4 and up) keep theirs: GOD, the GMs and the
  --    Sample characters new characters are made from. Their items, depot, storages, deaths, market offers, guild
  --    memberships and the guilds they lead go with them (the database's own cascade).
  DELETE FROM players WHERE account_id IN (SELECT id FROM accounts WHERE type < 4);

  -- W5 Every guild (wars too: none on Optional PvP).
  DELETE FROM guildwar_kills;
  DELETE FROM guild_wars;
  DELETE FROM guilds;

  -- W6 Every house free again, its items and guest lists gone (the map's own furniture comes back at the start).
  -- count: SELECT COUNT(*) FROM houses WHERE owner <> 0 OR new_owner <> -1 OR paid <> 0 OR warnings <> 0 OR guildid IS NOT NULL OR bidder <> 0 OR highest_bid <> 0 OR internal_bid <> 0 OR bid_end_date <> 0 OR state <> 0 OR transfer_status <> 0
  UPDATE houses SET owner = 0, new_owner = -1, paid = 0, warnings = 0, guildid = NULL, bidder = 0, bidder_name = '', highest_bid = 0, internal_bid = 0, bid_end_date = 0, state = 0, transfer_status = 0;
  DELETE FROM house_lists;
  DELETE FROM tile_store;

  -- W7 The deleted characters' saved progress kept outside their table (Canary's KV store, "player.<id>....").
  DELETE FROM kv_store WHERE key_name LIKE 'player.%' AND SUBSTRING_INDEX(SUBSTRING_INDEX(key_name, '.', 2), '.', -1) NOT IN (SELECT CAST(id AS CHAR) FROM players);

  -- W8 Our systems start empty: the Hall of Fame, Moon Hunts, highscores, anti-bot data, the economy baseline.
  --    (The GMs' home and cafe marks, lunaris_shared_ips, stay.)
  DELETE FROM lunaris_hof_kill_members;
  DELETE FROM lunaris_hof_kills;
  DELETE FROM lunaris_hof_marks;
  DELETE FROM lunaris_hunts_log;
  DELETE FROM lunaris_hunts_progress;
  DELETE FROM lunaris_hunts_players;
  DELETE FROM lunaris_highscores;
  DELETE FROM lunaris_activity;
  DELETE FROM lunaris_bot_checks;
  DELETE FROM lunaris_bot_flag_log;
  DELETE FROM lunaris_bot_flags;
  DELETE FROM lunaris_player_reports;
  DELETE FROM lunaris_economy_alerts;
  DELETE FROM lunaris_economy_daily;
  DELETE FROM lunaris_economy_holders;
  DELETE FROM lunaris_economy_items;
  DELETE FROM lunaris_gold_transfers;

  -- W9 The players-online record starts again (the server lists show it).
  UPDATE server_config SET value = '0' WHERE config = 'players_record';
  -- (and the status port's own record, our engine's k05: it counts only the players the status port reports)
  UPDATE server_config SET value = '0' WHERE config = 'lunaris_status_record';

  -- W10 Test payments (none should exist on the VPS: the public site never runs in sandbox mode).
  DELETE FROM lunaris_founders WHERE payment_id IN (SELECT id FROM lunaris_payments WHERE sandbox = 1);
  DELETE FROM lunaris_coin_ledger WHERE payment_id IN (SELECT id FROM lunaris_payments WHERE sandbox = 1);
  DELETE FROM lunaris_payment_events WHERE payment_id IN (SELECT id FROM lunaris_payments WHERE sandbox = 1);
  DELETE FROM lunaris_payments WHERE sandbox = 1;

  COMMIT;
  ```
  - **Check:** no error printed. Then A7.
  - **If it fails:** an error before `COMMIT` changes nothing (the transaction is dropped when the connection ends).
    An error you can't explain: restore the backup (A10) and ask a chat.
- [ ] **A7 Check the result.** Owner, VPS: `sudo mariadb canary < A-check.sql` (`out/launch/A-check.sql`):

  ```sql
  -- file: A-check.sql
  -- After the wipe: what is left (read only)
  SELECT (SELECT COUNT(*) FROM players) AS characters_left,
         (SELECT COUNT(*) FROM players p JOIN accounts a ON a.id = p.account_id WHERE a.type < 4) AS player_characters,
         (SELECT COUNT(*) FROM guilds) AS guilds,
         (SELECT COUNT(*) FROM houses WHERE owner <> 0) AS owned_houses,
         (SELECT COUNT(*) FROM lunaris_hof_marks) + (SELECT COUNT(*) FROM lunaris_hof_kills) AS hall_of_fame,
         (SELECT COUNT(*) FROM lunaris_payments WHERE sandbox = 1) AS test_payments,
         (SELECT COALESCE(SUM(coins), 0) FROM accounts) AS lunari_on_accounts,
         (SELECT COUNT(*) FROM lunaris_founders WHERE revoked = 0 AND delivered_at = 0) AS founder_packs_waiting;
  ```
  - **Check:** player_characters 0, guilds 0, owned_houses 0, hall_of_fame 0, test_payments 0; characters_left = the
    staff characters; lunari_on_accounts = the total of A5's Lunari list; founder_packs_waiting = the packs sold.
  - **If it fails:** a number is wrong: don't start the server; restore (A10) and ask a chat.
- [ ] **A8 Start the server (closed) and clear the website's caches.** Owner, VPS:
  `sudo tibiaot start`, then `sudo TIBIAOT_WEB=/var/www/tibiaot php /opt/tibiaot/setup/myaac-clear-cache.php`
  - **Check:** `sudo tibiaot status` all active; GOD logs in; a player's login shows the launch message; the website's
    Highscores, Hall of Fame and Who Is Online are empty; Account Management still shows each account's Lunari.
  - **If it fails:** `sudo tibiaot logs` for Canary's error; the website shows old lists: clear the cache again.
- [ ] **A9 Discord: start #deaths fresh.** Owner: in Discord delete #deaths and make it again (DISCORD.md Step 3),
  make a new "LunarisOT Deaths" webhook (Step 8) and paste its address into `/opt/tibiaot/discord.local.php` (`'deaths'`).
  Then post `discord/06-last-week.md` (Monday) and publish `news/05-wipe-done.md`.
  - **Check:** the bridge's dry run (`sudo -u www-data php /var/www/tibiaot/plugins/lunaris-discord/bridge.php --once --dry-run`)
    shows no error for the deaths webhook.
- [ ] **A10 If you must undo the wipe: restore the backup.** Owner, VPS:
  `sudo /opt/tibiaot/setup/restore.sh --yes /opt/tibiaot/backups/<file>.sql.gz` (A4's file). It checks the file, keeps
  a copy of the wiped database (`pre-restore-<time>.sql.gz`), puts the backup back, checks every table and starts
  everything again (still closed from A2); then A8. DEPLOY.md "Restore".

## Part B: The Days Before (Mon 7 to Fri 11 December)

- [ ] **B1 Mon 7 Dec: last settings from the beta, then the freeze.** A chat (asked by the owner) tunes
  `AntiBot.settings` and `Economy.settings` with the beta's numbers (tracker Phase 3 chat 2 finding (2)), the owner
  deploys it (bundle + `install.sh`, `deploy/DEPLOY.md`). **From Thu 10 Dec 00:00 nothing changes** on the VPS but
  security and crash fixes (tracker Phase 6 "Upstream sync").
  - **Check:** after the deploy, the 06:00 restart's log has no `[warning]` or `[error]` about the settings.
- [ ] **B2 Tue 8 Dec: the website on the VPS.** Owner:
  - open the site under every other name (`http://` + the bare IP, `http://www.`): each must redirect to the website's
    own address (tracker Phase 5 chat 1 finding (20)), and its pictures load; `https://www.` only works with
    Cloudflare's redirect rule (DEPLOY.md step 2), and `https://` + the bare IP is refused (no certificate for it);
  - after any plugin change: clear the caches (A8's command; tracker Phase 3 chat 1 finding (1));
  - the server lists: the status port answers (`sudo tibiaot status` prints players online), the listings show us.
- [ ] **B3 Wed 9 Dec: one launch moment everywhere.** A chat on this PC:
  `tools\php\php.exe deploy\marketing\check-facts.php --site=https://<your domain>` (the seven places in the
  repository agree, the live pages match). Owner, VPS: `grep launch_at /opt/tibiaot/discord.local.php` shows
  `1797051600`.
  - **If it fails:** a date differs: a chat fixes the file it names; deploy before Thu 10 Dec.
- [ ] **B4 Thu 10 Dec: payments live, never sandbox.** Owner, VPS: `sudo grep -n "'mode'" /opt/tibiaot/payments.local.php`
  shows `'mode' => 'live'`; the Founder Packs page has no "Test mode" banner.
  - **If it fails:** the site is in sandbox: set `'live'` with the live keys (DEPLOY.md "Payments"), or switch the
    payment providers off until it is: **never sell in sandbox mode** (test orders would deliver real packs).
- [ ] **B5 Thu 10 Dec: the night's team.** Owner: who is online from 23:00 to 03:00 and from 05:30 to 10:00 (at least
  the owner and one GM each), in #staff-chat. Everyone has `deploy/GM-HANDBOOK.md` and this runbook open.
- [ ] **B6 Fri 11 Dec, 00:00 (T-24 h): the last full check.** Owner, VPS:
  `sudo tibiaot backup` and copy it off; `df -h` (at least 20% free); `free -m`; `sudo tibiaot status`.
  - **If it fails:** disk under 20%: delete old logs (`sudo journalctl --vacuum-time=7d`), never backups.
- [ ] **B7 Fri 11 Dec: the paid lists** (`marketing/ADS-PLAN.md`, D-L8). Owner: the otservlist countdown runs (booked
  for Wed 9 to Sun 13 Dec); buy the otservlist coins for the highlight and featured box from Sat 12 Dec.

## Part C: Launch Night, Hour by Hour (Fri 11 to Sat 12 December)

- [ ] **C1 Fri 20:00 (T-4 h): ready check.** Owner: `sudo tibiaot status` (all active, closed); GOD logs in; a test
  player login shows the launch message; Discord's prepared posts open in a text file (`out/discord/07-launch-day/`).
- [ ] **C2 Fri 22:00 (T-2 h): the machine.** Owner: `free -m`, `df -h`, `uptime` (load); the website, Downloads and
  the sign-up page open; the Discord bridge's log has no errors (`/var/www/tibiaot/system/logs/discord.log`).
- [ ] **C3 Fri 23:00 (T-1 h): "One Hour".** CM: post `discord/07-launch-day.md` "One Hour". Owner: Discord
  verification to **High** (Server Settings > Safety Setup; DISCORD.md, launch week).
- [ ] **C4 Fri 23:50 (T-10 min): open the config.** Owner, VPS: 0.2's `sed` (toggleMaintainMode false) and its `grep`.
  GOD logged in and standing in the Thais temple. GMs in Thais, Carlin and Venore.
- [ ] **C5 Sat 00:00: OPEN.** Owner, as GOD: `/openserver`.
  - **Check:** within a minute a player account logs in; `sudo tibiaot status` shows players online rising; the
    website's countdown is gone and the news come first (D51, by itself).
  - **If it fails:** `sudo tibiaot restart` (config already open); post part F's "Delay" text if it takes over 5 minutes.
- [ ] **C6 Sat 00:01: "We Are Live".** CM: post it (`discord/07-launch-day.md`); owner: publish
  `news/06-we-are-live.md`; change the otservlist title to `LunarisOT · No Wipes` (`marketing/listings/OTSERVLIST.md`).
- [ ] **C7 00:00 to 01:00: watch.** Owner: `sudo tibiaot logs` (errors), `sudo tibiaot status` every 10 minutes.
  GMs: answer in the game's Help channel; CM: #help and new tickets (#open-a-ticket's thread list) every 15 minutes.
  - **If it fails:** a crash, lag or login trouble: part F.
- [ ] **C8 01:00: "The First Hour".** CM: post it with the real numbers (`!online` in the game).
- [ ] **C9 03:00: quiet check.** Owner or GM: status, `free -m`; GM handover in #staff-chat.
- [ ] **C10 05:50: the first server save.** CM: #server-status message (`discord/07-launch-day.md`, "the First Server
  Save"). Owner: **check the config still says `toggleMaintainMode = false`** (0.2's grep): otherwise the restart comes
  back closed.
- [ ] **C11 06:00 to 06:10: the save and restart.** The game warns every minute from 06:00, saves at about 06:05 and
  the VPS restarts it.
  - **Check:** by 06:10 `sudo tibiaot status` active; a player logs in (open); the Full Moon is on (`!events`).
  - **If it fails:** not back in 5 minutes: `sudo tibiaot logs`, then `sudo tibiaot start`; part F "Crash".
- [ ] **C12 06:30: the backup and the Founder packs.** Owner, VPS: the 06:20 backup exists
  (`ls -l /opt/tibiaot/backups | tail -2`), copy it off. Founder packs delivered so far:
  `sudo mariadb canary -e "SELECT COUNT(*) AS packs, SUM(delivered_at > 0) AS delivered FROM lunaris_founders WHERE revoked = 0"`
  (delivered grows as buyers log in).
  - **If it fails:** a buyer says the pack didn't arrive: GM checks their first login was after 00:00 (it is
    delivered at a login after the launch); else ask a chat with the account id.
- [ ] **C13 09:00: "Good Morning".** CM: post it.
- [ ] **C14 12:00: midday check.** Owner: status, resources, Admin > Economy alerts, Admin > Anti-Bot.
- [ ] **C15 20:00: "Day One".** CM: post it with the day's numbers.

## Part D: The First 72 Hours (Sun 13 to Tue 15 December)

Every day:
- [ ] **06:10:** the restart came back open (C11's check); the 06:20 backup copied off.
- [ ] **Twice a day:** Admin > Anti-Bot (watch and review flags; `deploy/GM-HANDBOOK.md` "Daily jobs"), Admin >
  Economy (alerts), Admin > Hall of Fame (void a first from a bug or a staff/test character, with a reason).
- [ ] **Tickets and e-mail:** every ticket and every e-mail answered within 24 hours (the Support page's promise,
  D-W15).
- [ ] **House bids:** the GM handbook's query for accounts bidding on several houses.
- [ ] **Bugs:** #bug-reports read; each confirmed bug in the tracker (Phase 8); a fix only after the owner says so.

And:
- [ ] **D1 Sun 13 Dec:** Feroxa (the calendar runs it); a GM in Grimvale for questions.
- [ ] **D2 Tue 15 Dec (T+72 h): the review.** Owner (and a chat): what broke, what players asked most, what to fix
  first; the tracker's session log; post `discord/08-first-week.md` (Wednesday) the next day.

## Part E: The First Week (to Sat 19 December)

- [ ] **E1 Daily:** part D's checks.
- [ ] **E2 Wed 16 Dec:** "The First Hall of Fame Records" (`discord/08-first-week.md`).
- [ ] **E3 Sat 19 Dec:** "One Week of LunarisOT" and `news/07-first-week.md`; Discord verification back to
  **Medium**.
- [ ] **E4 Tue 22 Dec:** Holiday Double XP & Skill: `discord/09-events.md` and `news/08-holiday-double-xp.md`; the
  events are in the calendar (`deploy/EVENT-CALENDAR.md`), they start by themselves at Wednesday's save.

## Part F: Problems

**Who decides:** the owner. The messages below are ready to post; fill the `{...}`. In the game, a GM broadcasts with
`/b <text>` (red, to everyone). Times in Discord: `fill.php --timestamp="2026-12-12 03:00"` gives `<t:...:t>`.

### F1 A Delay at the Opening

- **Do:** C5's "If it fails". Say it at once, then every 15 minutes.
- **Discord (#announcements, @everyone):**
  ```
  **A short delay.** We're fixing {one plain line} and open as soon as it's done. New time here in 15 minutes at the latest. Thank you for waiting!
  ```

### F2 The Server Is Down (Crash or Unplanned Restart)

- **Do:** `sudo tibiaot status`; the VPS restarts Canary by itself within 10 seconds (`Restart=always`). If not back in
  2 minutes: `sudo tibiaot logs` (copy the last 50 lines), `sudo tibiaot start`. A crash: save the logs for a chat.
- **Discord (#server-status, @Status pings):**
  ```
  **The server is restarting** after an error. Back in a few minutes. Your character is saved at the last save.
  ```
  When it is back: `**The server is back.** Sorry for the wait. If you lost something, open a ticket in #open-a-ticket with your character name and the time.`
- **In the game, when back (GM):** `/b The server had to restart. If you lost something, tell us in a ticket on our Discord.`
- **Compensation (owner, D-L11):** under 2 hours unplanned, an apology only. Over 2 hours, a Double Loot weekend on
  the next free weekend: a chat adds it to the calendar as "Double Loot Compensation" (`deploy/EVENT-CALENDAR.md`; it
  starts at a server save) and the owner posts it. A boss fight lost to the crash: the GM clears that boss's cooldown
  on request in a ticket (`/clearcooldown <boss>, <player>`).

### F3 A Rollback (Going Back to a Backup)

- **When (owner, D-L12):** only when copied items or gold can't be found and removed, and only to a save at most
  24 hours old. A rollback costs every player their progress since the backup; otherwise remove the copies and ban.
- **Do:** first close in the config, because the restore starts the server again and it must come back closed:
  ```
  sudo sed -i 's/^toggleMaintainMode = .*/toggleMaintainMode = true/' /opt/tibiaot/server/config.lua
  sudo sed -i 's/^maintainModeMessage = .*/maintainModeMessage = "LunarisOT is back shortly: we are going back to an earlier save."/' /opt/tibiaot/server/config.lua
  ```
  Then GOD `/closeserver` (kicks everyone, saves), and restore the chosen backup with A10's command and its file
  (`restore.sh` keeps a copy of the state you leave, `pre-restore-<time>.sql.gz`, and starts everything again,
  closed). A8's cache command. Open with 0.2 (`sed` false, GOD `/openserver`) only after the check.
  - **Check:** before opening, GOD logs in and a character you know shows its progress from the backup's time.
  - **If it fails:** `restore.sh` prints how to go back (its `pre-restore` copy); keep the server closed and ask a chat.
- **Discord (#announcements, @everyone), before:**
  ```
  **We are going back to the save of {time, <t:...:F>}.** {one plain line: why}. Progress after that time is lost. We're sorry: {the compensation}.
  ```
- **Website news (General):** the same text, with what was found and what was fixed.

### F4 Too Many Players (a Queue)

- **What players see:** when `maxPlayers` is reached (Phase 6 sets it from the load test), Canary puts logins in its
  waiting list: "You are at place N on the waiting list", with a retry time.
- **Do:** watch `sudo tibiaot status` and `free -m`; raise `maxPlayers` only if the load test allows it (a config
  change and a restart: not during the first hours).
- **Discord (#server-status):**
  ```
  **The server is full right now.** The game puts you on a waiting list and logs you in when a place is free. Keep the client open. Thank you!
  ```

### F5 An Attack on the Server (DDoS)

- **Do:** the host's protection (Phase 6) works on its own; check its panel. Never post the server's IP address.
  Nothing to change in the game.
- **Discord (#server-status):**
  ```
  **Some players can't connect** because the server is under a network attack. Our host is filtering it. Your character is safe. Updates here.
  ```

### F6 A Payment Provider Is Down

- **Do:** nothing on the server. The other provider keeps working; a payment that went through but shows no Lunari
  arrives when the provider's message comes (Admin > Payments shows it; add Lunari by hand there only with a real
  payment id).
- **Discord (#support-info or #announcements):**
  ```
  **{PayPal / Card payments} are down at {the provider}.** Please use {the other one} or wait. A payment that went through always arrives: if it doesn't within an hour, write to [support e-mail] with your order number (it starts with LN-).
  ```

### F7 A Bug That Copies Items or Gold (a Dupe)

- **Do (GM first):** never talk about it in public. Look: Admin > Economy alerts (a rare item multiplying, an account
  gaining 5% of all gold), `/spy <name>`, `/info <name>`. Stop it: `/ban <name>, 1, dupe under review` on the
  accounts involved (1 day; the owner decides the rest). Owner: decide, with D-L12's rule, between removing the copies
  (Admin and GM commands) and a rollback (F3). A chat finds and fixes the cause.
- **Discord (#announcements), after it is closed:**
  ```
  **We found and closed a bug that could copy items.** The copies are removed and the accounts that used it are banned. Thank you to everyone who reported it in a ticket.
  ```
- **Never** say how it worked.

### F8 The Website or the Login Server Is Down

- **Do:** `sudo tibiaot status` (tibiaot-login, nginx); `sudo systemctl restart tibiaot-login` or `nginx`;
  `sudo tibiaot login-logs`.
- **Discord (#server-status):**
  ```
  **Logging in doesn't work right now.** Players already in the game can keep playing. We're on it: updates here.
  ```

### F9 A Raid on Our Discord

- **Do:** Server Settings > Invites > Pause Invites, then look at #mod-log (DISCORD.md, launch week).

## Part G: The SQL, Checked

Every SQL statement in this runbook is checked with read-only queries:
`tools\php\php.exe deploy\marketing\launch-sql-check.php` (on this PC; on the VPS as in A5). For each statement it
asks the database to explain it (MariaDB's `EXPLAIN` checks every table and column without running anything) and
counts the rows it would touch (its `-- count:` line, or the same `WHERE`). It refuses to run anything but `SELECT`
and `EXPLAIN`, inside a read-only transaction.

Checked on this PC on 2026-10-03 (database version 58; the counts are this PC's test data, not the VPS's):
the result is in `deploy/marketing/research/LAUNCH-SQL-CHECK.txt`.
