# LunarisOT Launch Timeline

From today (Sat 3 Oct 2026) to four weeks after the launch (Sat 9 Jan 2027). Written 2026-10-03 (launch kit chat).
Dates owner-approved: the announcement **Tue 3 Nov** (D-L2), the beta **Sat 14 Nov to Mon 30 Nov**, the stress test
**Fri 4 Dec to Mon 7 Dec** (D-L3), the launch **Sat 12 Dec, 00:00 US Eastern** (D8). Times US Eastern.

**Tick each box when done.** Who: **Owner**, **GM**, **CM** (community manager), **chat** (a Claude chat on this PC,
started by the owner). The texts: `deploy/marketing/out/` after `fill.php`; the runbook: `deploy/LAUNCH-DAY.md`.

## At Risk: Flagged Now

| What | Needed by | Why it may not make it | What to do now |
|---|---|---|---|
| **The host and the VPS** (Phase 6: recommendation, purchase, `install.sh`, HTTPS, backups with a tested restore, monitoring) | The website on its domain for the announcement (Tue 3 Nov); the game for the beta (Sat 14 Nov) | Phase 6 has not started (tracker: every row "todo") | Start the Phase 6 chat **this week**; buy the host by Fri 16 Oct |
| **Live payments** (Stripe live; PayPal business with approval for "virtual in-game currency") | The Founder Packs on sale at the announcement (Tue 3 Nov); never sell in sandbox mode | PayPal's pre-approval takes an unknown time; Stripe asks for business details | Open both accounts **now**. If not live by Fri 30 Oct: announce without Founder Packs (`discord/01` message 3 waits) and start the sale when they are |
| **Our own Canary build on the VPS** (the wheel's engine fixes, D54/D55) | The beta (Sat 14 Nov), at the latest the freeze (Thu 10 Dec) | It needs the VPS first (built on it, tracker Phase 6 row) and the wheel chat's work | If not ready for the beta: the beta runs Canary's official build; the wheel fixes go in before Thu 10 Dec or after the launch in a maintenance window |
| **The load test** (300 / 500 / 700 bots, 60 min) and `maxPlayers` | The stress test (Fri 4 Dec) | The owner pauses the engine side project first (tracker Phase 6) | Plan it right after the VPS exists (week of 26 Oct) |
| **The status port's player count vs otservlist's rules** (4 per IP, no idle or training players) | Listing at the beta (Sat 14 Nov) | Not checked yet (launch kit finding) | Phase 6 chat checks it; a wrong count means an IP ban from the list |

Not blocking: the card marks (the button says "Card"), e-mail confirmation (off until SMTP, D-W4), Discord Discovery
(needs 8 weeks and 1,000 members: January at the earliest).

## Week by Week

### Now to Sat 10 Oct

- [ ] **Start the Phase 6 chat** (host recommendation, VPS plan, load test plan, the status-port check) · Owner
- [ ] **Open the payment accounts:** Stripe; PayPal business with the virtual-currency approval (`deploy/DEPLOY.md`
  "Payments") · Owner
- [ ] **Back up the Android signing key** (`deploy/ltc/ANDROID.md`): the app is paused (D66, 2026-10-04), but an
  update to it can only ever be signed with this key · Owner
- [ ] The Wheel of Destiny and login art chat (D52) and website chat 2 go on · chats
- [ ] Look over the launch kit (`deploy/marketing/README.md`) · Owner

### Sun 11 Oct to Sat 17 Oct

- [x] **Buy the domain**: lunarisot.com bought 2026-10-03 at Cloudflare (paid to 2028-10-03, transfer lock on) · Owner
- [ ] **Buy the host** (Phase 6's recommendation) · Owner
- [x] ~~Decide the Android update fix~~: not needed, the Android app is paused, no Android download at the launch
  (D66, 2026-10-04) · Owner
- [x] **The support address receives mail** (2026-10-03): support@lunarisot.com is your Google Workspace user, sending
  as "LunarisOT Support"; Google's MX and SPF, DKIM (google._domainkey, 2048-bit) and DMARC (p=none, reports to
  support@) are in DNS (checked); your test mail went in and the reply came out (tracker 79d6008e) · Owner
- [ ] The website's SMTP for its own mails (Brevo or SES, D-W4; tracker Owner to-do "SMTP") · Owner
- [ ] Confirm D41's pre-approved website decisions (D-W1..D-W13) · Owner
- [x] **The in-game name rules** (tracker Phase 5 "In-game name rules", D77): done 2026-10-04 (e3d9f6d3), so the VPS's
  first server refuses the names the website refuses · chat
- [ ] **Start the VIP engine chat** (`deploy/VIP-ENGINE-CHAT-PROMPT.md`; D78 step 4: the four engine perks), so the VPS's
  first build has them · Owner (a chat builds it)
- [ ] **OK the new loyalty and VIP lines** (D78; tracker Owner to-do "VIP and Loyalty v2"): VIP bought now adds loyalty
  and VIP now gives a little combat power, so the landing page, the login page, /vip and the marketing must stop saying
  "loyalty is never sold" and "nothing you can't earn" before the website goes public with the VPS · Owner, then a chat
  swaps them in

### Sun 18 Oct to Sat 24 Oct

- [ ] **The VPS installed** (`deploy/DEPLOY.md`: bundle, `install.sh --domain`), HTTPS, the admin password and
  `--admin-ip`; **closed** (`LAUNCH-DAY.md` 0.1, the beta message) · Owner (a chat prepares the bundle)
- [ ] Backups copied off the VPS and **one restore tested** · Owner
- [x] **`ownerEmail`** set: support@lunarisot.com (2026-10-03, `deploy/config-settings.lua`, D-W14; `fill.php` reads it) · Owner
- [ ] **The Discord server built** (`deploy/DISCORD.md`, about two hours), the never-expiring invite in `config.ini`
  (`social_discord`), the five webhooks in `/opt/tibiaot/discord.local.php` · Owner
- [ ] **YouTube and TikTok accounts** (`marketing/social/PROFILES.md`), their links in `config.ini` · Owner
- [ ] The redirect of other host names to the website's (tracker Phase 5 finding (20)) checked on the VPS · Owner

### Sun 25 Oct to Sat 31 Oct

- [ ] **The load test** on the VPS (Phase 6; the owner pauses the side project first) · chat + Owner
- [ ] **The upstream sync, first round** (D39; tracker Phase 6 "Upstream sync", due before the beta) · chat
- [ ] **Phase 4 and Phase 5 sign-offs** (the client, the website) · Owner
- [ ] **The teaser filmed** (`marketing/social/TRAILER.md`, 30 s) · Owner
- [ ] **Live payment keys** in `/opt/tibiaot/payments.local.php`, `'mode' => 'live'`, one real small purchase and refund
  tested end to end · Owner
- [ ] **The downloads built for the domain** (`deploy/build-bundle.ps1 -Domain <domain>`) and on the website's
  Downloads page: the announcement sends players there · chat + Owner
- [ ] **Fill the texts:** `tools\php\php.exe deploy\marketing\fill.php --website=https://<domain>` lists only `{...}`
  slots; `check-facts.php --site=https://<domain>` passes · chat
- [ ] Gunzodus opens Peacodus (Sat 31 Oct): no posts from us that day

### Sun 1 Nov to Sat 7 Nov: the Announcement

- [ ] **Mon 2 Nov:** read every announcement text once more (`out/discord/01-announcement/`, `out/news/01-announcement.html`) · Owner
- [ ] **Tue 3 Nov, 14:00: THE ANNOUNCEMENT** · Owner + CM
  - [ ] #announcements: `discord/01-announcement.md` messages 1-2 (message 3 only if payments are live) · CM
  - [ ] Website news: `news/01-announcement.md` (Admin > News, General) · Owner
  - [ ] YouTube: the teaser (`social/POSTS.md` YouTube 1); TikTok post 1 · Owner
  - [ ] **Book the otservlist countdown** for Wed 9 to Sun 13 Dec (`marketing/ADS-PLAN.md` A1, D-L8) · Owner
- [ ] Thu 5 Nov: TikTok post 2 · Owner
- [ ] Sat 7 Nov: YouTube 2 (How to Start); TikTok post 3 · Owner
- [ ] **By Sat 7 Nov:** the game on the VPS answers the status port while closed (`sudo tibiaot status` prints
  players online), ready for the lists on Sat 14 Nov · Owner

### Sun 8 Nov to Sat 14 Nov: the Beta Opens

- [ ] Tue 10 Nov: YouTube 3 (the Helper); TikTok post 4 · Owner
- [ ] Thu 12 Nov: TikTok post 5 · Owner
- [ ] **Fri 13 Nov:** GMs ready (accounts made, `deploy/GM-HANDBOOK.md` read, Admin access) · Owner
- [ ] **Sat 14 Nov, 14:00: THE BETA OPENS (T-4 weeks)** · Owner + CM
  - [ ] Open (`LAUNCH-DAY.md` 0.2) · Owner
  - [ ] #announcements `discord/02-beta-opens.md`; news `news/02-beta-opens.md`; YouTube 4, TikTok 6 · CM + Owner
  - [ ] Add the server to otservlist and the other lists (`marketing/listings/OTSERVLIST.md`, `OTHER-LISTS.md`) · Owner
  - [ ] OTLand Test Server Gala thread (`marketing/listings/OTLAND.md`) · Owner

### Sun 15 Nov to Sat 28 Nov: the Beta

- [ ] Every day: #bug-reports and tickets read; each confirmed bug in the tracker; fixes tested on this PC first, then
  deployed · CM, GM, chat, Owner
- [ ] Testers who ask get a level from a GM (D-L9) · GM
- [ ] A busy livestream watched for 10+ minutes with the Standard Client (tracker Phase 7 "Livestream feature") · GM
- [ ] Tue 17 Nov: YouTube 5 (Moon Hunts); TikTok 7 · Owner
- [ ] Sat 21 Nov: `discord/03-beta-week.md` update; YouTube 6; TikTok 8 · CM + Owner
- [ ] **Sat 28 Nov (T-2 weeks):** `discord/04-two-weeks.md`, `news/03-two-weeks.md`; **the trailer** (YouTube 7,
  TikTok 9); **creator outreach** starts (`marketing/discord/10-creators.md`, about 10 at a time) · Owner + CM

### Sun 29 Nov to Sat 5 Dec: the Stress Test

- [ ] **Sun 29 Nov:** close for after the beta (`LAUNCH-DAY.md` 0.1, the stress-test message) · Owner
- [ ] **Mon 30 Nov, 06:00:** the beta ends at the save; `discord/05-beta-ends-stress-test.md` message A · CM
- [ ] Mon 30 Nov to Thu 3 Dec: the beta's fixes; **`AntiBot.settings` and `Economy.settings` tuned** from the beta
  (tracker Phase 3 chat 2 finding (2)); `maxPlayers` from the load test · chat + Owner
- [ ] Thu 3 Dec: TikTok 10 · Owner
- [ ] **Fri 4 Dec, 14:00: THE STRESS TEST OPENS** · Owner + CM
  - [ ] Open (0.2); `discord/05` message B; `news/04-stress-test.md`; YouTube 8 · Owner + CM
  - [ ] otservers.org launch countdown, Fri 4 to Tue 15 Dec ($54, `ADS-PLAN.md` A5) · Owner
- [ ] **Sat 5 Dec, 00:00:** the OTLand launch thread (Server Gala, 7 days before); the Polish boards
  (`marketing/listings/FORUMS.md`) · Owner

### Sun 6 Dec to Fri 11 Dec: the Last Week

- [ ] **Sun 6 Dec, 20:00:** `LAUNCH-DAY.md` A1 (the stress test ends at the save) · CM
- [ ] **Mon 7 Dec: THE WIPE** (`LAUNCH-DAY.md` part A, owner-approved D-L4), then `discord/06-last-week.md` (Monday),
  `news/05-wipe-done.md` · Owner + CM
- [ ] Tue 8 Dec: `discord/06` (Tuesday); `LAUNCH-DAY.md` B2 · CM + Owner
- [ ] Wed 9 Dec: `discord/06` (Wednesday); YouTube 9; the otservlist countdown starts; `LAUNCH-DAY.md` B3 · CM + Owner
- [ ] **Thu 10 Dec, 00:00: the freeze** (only security and crash fixes); `discord/06` (Thursday); B4, B5 · all
- [ ] **Fri 11 Dec:** `discord/06` (Friday); the #events Full Moon post (`discord/09-events.md`); B6, B7 (otservlist
  coins) · CM + Owner

### Sat 12 Dec: THE LAUNCH

- [ ] **Fri 23:00 to Sat 20:00:** `LAUNCH-DAY.md` part C, hour by hour · all
- [ ] otservlist yellow highlight and featured box from Sat 12 Dec (`ADS-PLAN.md` A3, A4); otservers.org highlight
  (A6) · Owner

### Sun 13 Dec to Sat 19 Dec: the First Week

- [ ] Sun 13 Dec: Feroxa; YouTube 10 (launch night) · Owner
- [ ] Tue 15 Dec: the 72-hour review (`LAUNCH-DAY.md` D2) · Owner + chat
- [ ] Wed 16 Dec: the first Hall of Fame records (`discord/08-first-week.md`) · CM
- [ ] Sat 19 Dec: "One Week of LunarisOT" (`discord/08`), `news/07-first-week.md`; Discord verification back to Medium · CM + Owner

### Sun 20 Dec to Sat 9 Jan: the First Month (Phase 8)

- [ ] Tue 22 Dec: Holiday Double XP & Skill posts (`discord/09-events.md`, `news/08-holiday-double-xp.md`) · CM + Owner
- [ ] Thu 31 Dec: the Double Bestiary post (`discord/09`); Thu 7 Jan: Rapid Respawn · CM
- [ ] **Mon 4 Jan: the event calendar's next month:** plan April 2027's weekends and keep the Full Moon a year ahead
  (`deploy/EVENT-CALENDAR.md`; the server warns when weekends run out within 6 weeks, today planned to 8 Mar) · chat
- [ ] **Every week (from Mon 14 Dec):** bug triage; one visible update or event; a changelog post; a backup-restore
  spot check; GM reports (Admin > Anti-Bot); the economy report (Admin > Economy); the 5-minute upstream check
  (tracker Phase 6 "Upstream sync") · Owner + chat
- [ ] **Sat 9 Jan (four weeks): the first-month review:** peak and average online, new accounts a day, how many come
  back after 1, 7 and 30 days, revenue a week and per provider, chargebacks, store top sellers, bans, flags (tracker
  Phase 8); **decide the creators' rewards** (D-L6); the otservlist highlight for the next month if 500+ players
  (`ADS-PLAN.md`); watch the world 2 trigger (about 250 at the peak for 3 weeks) · Owner + chat
