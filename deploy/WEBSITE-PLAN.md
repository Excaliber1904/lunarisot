# LunarisOT website plan (Phase 5)

Written 2026-10-02, Phase 5 chat 1 of 2. Research done the same day (sources at the end). The owner pre-approved
the recommended options ("i approve your recommendation"); every such choice is marked **pre-approved, to confirm**
and listed again in the tracker. Decisions the owner made in this chat are marked **owner**.

**Status at the end of chat 1 (2026-10-02):** everything in sections 3-9 is built and tested except what is marked
"chat 2" or 🛑 (owner); what is left is in the tracker (`deploy/LAUNCH-PLAN.md`, Phase 5).

Standing goals for every page (owner, 2026-10-02): **good security, clear organisation, less clutter (easy to read,
keeps interest), up-to-date information.** RubinOT and the other big OT servers are the model; our own words and art.

## 1. Where the site stands (survey 2026-10-02)

Tool: `scripts/page-check.ps1` (headless Edge, DevTools protocol: each page at 1280 and 375 px, full-page
screenshot, overflow check, JS errors, failed requests). Run: `powershell -ExecutionPolicy Bypass -File
scripts\page-check.ps1 -UrlFile <list> -BaseUrl http://localhost:8080 -Widths 1280,375 -Out logs\page-check-<name>
-SaveHtml -MinOverflowPx 4` (use `localhost`, MyAAC's site address, or every page shows a false font error).
Baseline: `logs/page-check-20261002-before/` (53 guest pages, 106 checks).

- **Phones:** no viewport tag, no DOCTYPE (quirks mode), `min-width: 1000px` and no `@media` rules: every page is the
  desktop page shrunk to 37.5% (text about 4.5 px). All four competitors are phone-ready.
- **CipSoft's art and text on every page:** the TIBIA logo with "by CipSoft", the background art, statues, pedestal,
  menu/login/button text images ("Join Tibia"), box frames, 38 headline images ("Tibia Rules"), the newcomer box, the
  footer "Layout by CipSoft GmbH.", tibia.com's login slogan, "See you in Tibia!" after sign-up, the Hint panel's
  "real Tibia", the meta keywords "open tibia server, myaac, wodzaac", MyAAC's "M" as favicon and share picture.
- **Outside requests:** Facebook's SDK and Twitter's widget (CipSoft's own pages) on 52 pages, outfit-images.ots.me
  (outfit pictures) on 52, static.tibia.com on 2, and the server sends each sign-up visitor's IP to ipinfo.io. The
  Privacy page says nothing goes to anyone else: not true while these load.
- **Broken or stale:** a menu script error on 6 pages; 30 broken rune pictures on /spells (`.gif` asked, `.png` exist);
  a broken image on /guilds; /changelog answered 403 locally (fixed, see section 5); Exp Stages says "no stages, x1";
  Server Info shows "localhost:8080", "NO-PVP" and x1; the houses text is MyAAC's rent rules, not ours; character
  times say "CEST" for New York times; the FAQ is one demo entry; the Changelog is "MyAAC installed. (:"; Lost
  Account cannot work without mail; the sign-up hint is wrong (account names, password by e-mail); test characters
  and a "Test Guild" show in public lists; the Shop menu ignores its own switch.
- **Clutter to hide or remove:** Forum (default boards, no posts), Gallery and the Screenshots box, the poll box, the
  news "Comment" link (dead), the view counters, the "Template:" switcher (lets visitors switch to MyAAC's other
  template).
- Admin pages need a login: checked after the go-ahead (all 23 at 1280 and 375 px with `page-check.ps1 -Cookie`; the
  only outside request was Google Fonts, removed).

## 2. What the big servers do (structure only)

| | RubinOT (model) | Aurera | Gunzodus | tibia.com |
|---|---|---|---|---|
| Layout | tibia.com-style 3 columns, parchment content, blue box headers, gold, Cinzel; navy dark mode | hero header, top menu, right sidebar | status bar, top menu, right sidebar | classic 3 columns |
| Launch countdown | new-world box, the whole box links to sign-up | next server save | per event; new-world page | none |
| Online count | top bar, every 60 s | hero | status bar | top bar |
| Discord | top bar link + a box | hero icon | menu | none |
| "N steps" | /guide, 4 steps | none | none | separate Quickstart |
| Store promotion | Webshop box, "HOT" on VIP | "Contribute" menu | Shop menu, "Buy Character" box | Premium box |
| Support | tickets (login, 8 categories, rating) | ticket page, WhatsApp | staff list with online status, forum | help centre: search, 6 topic tiles |
| Captcha | Cloudflare Turnstile | reCAPTCHA | reCAPTCHA | not verified |
| Phone-ready | yes | yes | yes | yes |

- rubinot.com is a one-screen world picker (painted art, logo, "Players Online", a dark card per world); the game
  site is rubinot.com.br; wiki.rubinot.com is near-black with a sprite beside every menu item, Highlights cards and a
  worlds table. Reference shots (ours): `logs/reference-20261002/`.
- RubinOT already runs worlds "Lunarian" and "Solarian", tibia.com has "Noctalia" and "Eclipta": a moon name alone
  does not set us apart, the look and the promises must.
- RubinOT and Aurera sell power through VIP and sell loyalty: the opposite of our pillar 3, a selling point for us.
- Gunzodus opens a new world ("Peacodus") on 31 Oct 2026, our announcement date.
- Nobody publishes a support reply-time promise.

## 3. Theme (Part 3)

Mockup: `deploy/website-mockups/landing.html` (`?theme=a|b|c`), shots in `logs/mockups-20261002/` (serve the repo
with a restricted local router, see the mockup's header). All three keep the template's three columns; only art,
colours and fonts change.

| | A. Moonlit Parchment | B. Nightfall | C. Eclipse |
|---|---|---|---|
| Mood | classic Tibia, at night | modern, all dark | warm, dramatic |
| Page | night sky #060A1C → #1C2248, stars, the moon | #0B1020 | black #0A0A0F with a gold ring |
| Frames, headers | silver lines, indigo headers #1B2340 → #2E3A6B | #141B2E panels | dark gold |
| Content | parchment #F1E0C6 / #D4C0A1 kept | dark panels, light text | parchment kept |
| Buttons | gold for the main action (#D9B45A), indigo for the rest | silver-blue | gold |
| Risk | lowest: the 15 plugin pages are built on parchment | every page needs a dark restyle | most new art |

**D-W1, pre-approved, to confirm: A (Moonlit Parchment) for the launch.** It is RubinOT's model (classic three
columns, parchment content, own colours) in our moon identity, it keeps every existing page readable, and its colours
are CSS variables, so B can come later as a dark mode and C fits the future Eclipse world.

**Done in Part 3** (theme commits in the tracker): tibia.com's art out of the template (374 pictures, the 38 headline
pictures included, and the last three CipSoft buttons in MyAAC's own pages), the frame drawn in HTML and CSS
(`templates/tibiacom/lunaris.css`: `--lx-*` colour tokens and `.lx-*` pieces every plugin page uses), a DOCTYPE, a
viewport tag and a phone layer (one column, a sticky top bar with Menu, the content first, touch targets of 40 px+),
a thin status bar on every page ("Opens in N days", after the launch players online; Discord once the invite exists;
Download), our own boxes (Join in 3 steps, Founder Packs, social links, Today, Top Levels; a box hides on the page it
repeats), Facebook's and Twitter's embeds gone, our footer (Rules, Terms, Refunds, Privacy, "Not affiliated with
CipSoft GmbH.", a small "Powered by MyAAC") instead of "Layout by CipSoft GmbH.", the events calendar as a day list on
phones, and the Downloads page in the theme's buttons (brand only: the page belongs to the client chat). Every page
checked at 1280 and 375 px (`logs/page-check-round2`: 108 checks, 0 page scroll, 0 overflow, 0 JS errors; the only
outside host is the outfit picture service).

## 4. Brand placeholder and tagline (D1)

- **Logo (placeholder until the owner's art):** the Lunaris Client's moon (`deploy/ltc/make-placeholder-art.ps1`
  output, reused unchanged) beside "LunarisOT" in Uncial Antiqua (SIL OFL, already in the template).
- **D-W2, owner's pick (2026-10-02): tagline "Real map. Fair play. No wipes."** The first placeholder, "The classic
  world, done right.", read as cheesy to the owner; three short claims, each one a pillar we can prove.

## 5. Security pass (Part 2)

Method: Claude Code's `/security-review` only reviews git diffs, so four reviewers applied its method (only
exploitable issues, confidence 0.8+, each finding re-checked with a concrete request) to all plugin code and the
patched core files; every finding below was checked again by hand before it went in.

### Findings

| # | Where | What | Severity | Status |
|---|---|---|---|---|
| S1 | `system/pages/guilds/change_logo.php` | A guild leader (any player: everyone is premium) uploads a GIF with PHP inside named `shell.php`: saved as `images/guilds/<guild>.php`, and the web server runs it: code on the server | HIGH | fixed: saved with the extension of the image type found in the file (`tibiaot_image_extension`); same for the admin editor upload; PHP runs only at MyAAC's entry points (local router now, nginx in install.sh) |
| S2 | `/characters?name=` and the error box | A typed name came back inside `<a>`/`<b>` tags with their attributes (`onmouseover=`): script on our site | MEDIUM | fixed: the error box escapes everything and keeps only bare bold/italic and same-site links (`safe_message` filter, 63 callers) |
| S3 | lunaris-payments, NOWPayments | "confirmed"/"sending" credited the full package for any deposit, also an underpaid one; "finished" can be underpaid too | HIGH | fixed (fc5a4a70): only "finished" with `actually_paid >= pay_amount` (exact decimal compare) credits, anything less goes to review; NOWPayments off at launch anyway (owner) |
| S4 | lunaris-payments, disputes | One account lock for several chargebacks: winning (or the buyer cancelling) one dispute lifted the lock of another | MEDIUM | fixed (163c0130): the lock stays while another reversed payment still misses coins |
| S5 | lunaris-payments, refund during a dispute | The refunded coins came back when the dispute closed | LOW | fixed (2368ff5b): the refunded share stays out; same end state as a refund without a dispute |
| S6 | `/moonhunts` jump links | A crafted link (`//other.site/?subtopic=moonhunts`) made every jump link point at the other site | LOW | fixed: only the page's own path is used |
| S7 | `system/router.php` (our patch) | The stale-cache redirect sent the raw address, so `//other.site/...` could leave the site | LOW | fixed |
| S8 | forum edit form (upstream MyAAC bug) | A player's topic or text ran script in a moderator's browser on Edit | MEDIUM | fixed: always escaped (the browser shows the moderator the exact text) |
| S9 | `generateRandomString` | Recovery keys, lost-account codes and confirmation links came from the predictable `mt_rand` | MEDIUM | fixed: `random_int` |
| S10 | 10 comparisons | Password hashes, codes and recovery keys compared with loose `==` (number-like strings compared as numbers) | LOW | fixed: `hash_equals` |
| S11 | lunaris-payments, PayPal webhook (found while hardening) | PayPal signs only a CRC32 of the body, which can be forged: the headers of one genuine delivery carried any other body (e.g. "capture completed" for an unpaid order), as often as wanted; a test credited 7,200 Lunari | HIGH | fixed (d48e7d4a): each transmission id serves one event (stored, unique), and its time must be within PayPal's retry window |
| S12 | lunaris-payments, Stripe | A key file holding the other mode's webhook secret let test events credit a live site (or the reverse) | LOW | fixed (c87a2d03): the event's `livemode` must match the site's mode |
| S13 | Admin > Payments | A hand-made POST could refund a charged-back payment (the button was only hidden) | LOW | fixed (8ff611ba): refused on the server |

Also found and fixed after the review: fields sent as arrays (`name[]=x`) gave blank 500s on seven public pages and
forms (character search, spells, a house's page, sign-up, login, old `?subtopic=` links, any form with
`csrf_token[]`); the public Bans list would have shown a chargeback lock ("Payment reversed") beside the character's
name (now left out; test `p5_bans_page.php`).

Tests: `deploy/tests/p5_security.php` (S1, S2, S6-S10, headers, CSRF, login lock, robot check, array fields; 64 checks) and
`deploy/tests/p5_payments_logic.php` (S3-S5, S11-S13 with real amounts, scratch database; 52 checks).

Checked and fine (reviewers' evidence in the tracker row): admin pages are gated before any plugin page loads; CSRF
on every state-changing POST (32-byte token, `hash_equals`); Twig autoescape on; every SQL statement prepared or
cast; webhook signatures (Stripe HMAC + 5 min window, PayPal RSA from PayPal hosts, NOWPayments HMAC-SHA512),
idempotent credits under a row lock; no input reaches a file path; staff hidden from public lists.

Hardening (Part 2 unless marked chat 2): session cookie `Secure` on HTTPS (HttpOnly, SameSite=Lax, strict mode
already); security headers; `mail_send_when_change_password` off (it mails the new password in plain text);
ipinfo.io off (`account_country_recognize`); `admin_plugins_manage_enable` off; `/client/hints` cache header
private; `is_string` guards on list parameters (`/highscores?list[]=` answered 500); `Gm::e` with `ENT_SUBSTITUTE`;
the Highscores box uses the staff filter. Chat 2 / tracker: an audit trail for GM undo actions, a GM role narrower than MyAAC's admin flag, lost-account
codes that expire, sandbox orders never reaching the live world (LAUNCH-DAY). The GM role and the expiring codes: done
2026-10-05 (Astra review 03, A-03 and A-04; plain Admin opens only the GM pages); `mail_send_when_change_password` on
again then (the e-mail holds no password; owner D-A03).

### MyAAC upstream (`deploy/upstream/myaac-2.0-alpha-to-main.md`)

Our base `ed90791` is the tip of upstream `2.x`; no security fix came after it on any branch, all 22 earlier ones are
in our copy, and neither MyAAC CVE applies. `develop` (3.0) rewrites 16 of our 24 patched files and needs PHP 8.2:
follow `2.x`.

### MyAAC settings (`setup/myaac-bootstrap.php`; run after the go-ahead, 2026-10-02 13:00)

Set explicitly so a re-run restores them: login lock on (5 wrong passwords per IP = 30 minutes; MyAAC's own, keyed on
the real address, not on headers), sign-up cooldown per IP (one account per 10 minutes, MyAAC's
`account_create_ip_block_cooldown`), CSRF on, session SameSite Lax, the three privacy/plain-text items above off, the
clutter of section 9 off, and `lunaris_csp_enforce` (the policy is **enforced**: the crawl of 65 guest pages at 1280
and 375 px and all 23 admin pages found nothing but the admin panel's Google Fonts, now removed;
`TIBIAOT_CSP_ENFORCE=false` makes it report-only again). Note for Phase 6: behind Cloudflare, nginx must pass the
visitor's real IP, or everyone shares Cloudflare's IP and locks each other out.

### nginx (`deploy/linux/install.sh`)

- PHP only at the entry points (`index.php`, `admin/index.php`, `admin/tools/*.php`, `tools/validate.php`,
  `tools/generate_account_number.php`, `tools/status.php`, `tools/signature/index.php`,
  `templates/*/headline.php`); every other `.php` answers 404 (S1's second wall).
- Security headers: `X-Content-Type-Options`, `Referrer-Policy`, `X-Frame-Options`/`frame-ancestors`,
  `Permissions-Policy`, no `X-Powered-By`; HSTS only on HTTPS. The Content-Security-Policy is sent by PHP (so it is
  tested locally), enforced since the crawl (above), and allows the payment providers in `form-action` (the coin
  pages post to us and we redirect to Stripe/PayPal).
- `--admin-ip` (opt-in allow-list for `/admin`, remembered for re-runs), `limit_req` on login, sign-up, lost account
  and `/admin` (POSTs only for the account pages).
- The HTTPS server block written by install.sh itself (today certbot edits the file once and re-runs never touch it
  again, so new headers would never reach an HTTPS install).

### Captcha (D-W3, owner 2026-10-02: approved ALTCHA)

**ALTCHA, hosted by us** (npm `altcha@3.2.4`, MIT, 6 files, 113,844 bytes: widget, CSS, PBKDF2 worker, es-419 and
pt-br texts, licence) with our own PHP server side (built-in functions only, a table of used challenges). No player
data leaves the site, no cookies, no keys; one checkbox, about 1-2 s. It makes each sign-up cost computer time (it
does not prove a human), so the per-IP cooldown and `limit_req` stay. Fallback if bots get through after launch:
Cloudflare Turnstile (owner signs up, keys). Forms: sign-up first; lost account and resend-verification through
`HOOK_BEFORE_PAGE`.

### E-mail confirmation (D-W4, pre-approved, to confirm)

Off until the owner has a domain and SMTP. Today: no password reset, no confirmation. Before switching it on: mail
templates without passwords (done: client launch chat), Lost Account tested (its links work 24 hours: Astra review 03,
A-04). `mail_send_when_change_password` is on again since that e-mail holds no password (owner D-A03, 2026-10-05).
Recommended provider: Amazon SES (about $0.10 per 1,000; production access needed) or Brevo Starter ($9/month, no
daily cap); free plans capped at 100-300 a day would break sign-ups on launch day (MyAAC deletes an account whose
confirmation mail fails).
Finding: confirmation blocks only the website login; the game login (login server) does not check it.

## 6. Discord (Part 4)

Full structure: `deploy/DISCORD.md` (the server to build by hand, step by step, with its five webhooks). **Built:** the
bridge `website/plugins/lunaris-discord/` (`bridge.php --once`, cron every minute while
`/opt/tibiaot/discord.local.php` exists; install.sh makes that file once, chmod 640, and rotates its log), tested
against a local Discord mock (`deploy/tests/p5_discord_bridge.php`, 111 checks) and once with the live database's
rows (the online message and the first news post went to the mock once; a second run sent nothing; the bridge's two
tables dropped again). Choices made for the owner (to
confirm): vocation firsts count as firsts (as the website shows them), Hall of Fame posts and the online message are
silent like deaths, test accounts never count as online, a reviewed anti-bot flag that reopens is posted again, quiet
hours off.

- **D-W5, pre-approved, to confirm:** START HERE (#welcome, #rules, #announcements: announcement channel, #server-status,
  #events), LUNARA (#hall-of-fame, #deaths: read-only, bridge), COMMUNITY (#general, #help forum, #trade,
  #looking-for-team), FEEDBACK (#suggestions, #bug-reports: forums with tags), SUPPORT (#support-info,
  #open-a-ticket: private threads, no bot), HANGOUT, VOICE (Lobby, Hunt 1-2 max 5, Boss Team max 10), STAFF; PT/ES
  categories later behind language roles. Roles: Owner, Admin (the only one with Manage Webhooks/Server/Roles),
  Community Manager, Gamemaster, Tutor, Content Creator, ping roles, vocation roles; nobody gets Administrator, staff
  2FA. Onboarding: questions (feeds, vocation, pings), Rules Screening (14 one-line rules from our rules page), Server
  Guide. Verification Medium, High in launch week. News published to following servers. A Founder role by hand.
- **D-W6, pre-approved, to confirm: the bridge** (`website/plugins/lunaris-discord/`, a PHP job every minute, no Lua,
  no Canary restart): news -> #announcements; deaths of level **150+** -> #deaths (grouped, silent); Hall of Fame firsts
  (not beta; edited if a GM voids one) -> #hall-of-fame; the online count as ONE edited message in #server-status
  (only when it changes, at most every 5 minutes); staff webhook: the weekly economy summary (D24), anti-bot review
  flags (D22), bridge health. A sent ledger (unique keys) so nothing posts twice; `/api/v10/` URLs (an unversioned URL
  answers 429 waits in milliseconds); `allowed_mentions: {parse: []}` on every post and edit; 2 s between calls to one
  webhook and small caps per run; 429 -> wait `retry_after` (global: pause everything); 404/10015, 401, 403 -> that
  webhook off + staff alert; 10008 -> post a new online message; a Cloudflare page or 20 errors in 10 min -> stop
  60 min. Webhook URLs only in a git-ignored local file. No IPs, e-mails or order numbers in any channel.
- **Canary's own `discordWebhookURL` stays empty** (it retries a failed post every second forever and posts every
  death; Discord bans the IP for repeated hits, which would also block the bridge).
- Discovery needs 8 weeks and 1,000 members (about 26 Dec at the earliest). The website's invite must never expire.

## 7. Social accounts (D-W7, pre-approved, to confirm)

Discord (the hub), YouTube (trailer, guides) and TikTok (short clips, reach) at the announcement; Instagram and X
later if there is time to post. The owner creates them; the site shows only the links that are set. CipSoft's
Facebook/Twitter embeds are removed now.

## 8. Landing page and server info (Part 5)

**D-W8, pre-approved, to confirm: the landing page** (centre column, in order): the launch box (countdown to
Sat 12 Dec 2026 00:00 US Eastern = 05:00 UTC, the visitor's own time under it, Create account + Join Discord; after
the launch "N online now"), Join in 3 steps (account, download, log in), the four pillars as cards (title, one plain
line, a link to the proof: the rates page, the rules, the changelog), At a glance (6 facts), Founder packs (three
cards, "sold until launch, N days left"; after the pillars on purpose, so the store never comes first), news (moves
up after the launch). Right column: the countdown mini-box, Founder packs, Discord, today's events, top 5 levels after
the launch. A thin top bar on every page: online count or "opens in N days", Discord, Download. Phones: the centre
first, boxes below.

**D-W9, pre-approved, to confirm: server info reads `deploy/SERVER-INFO.md`** (one source; the owner edits one file):
each `##` section becomes a card with an icon, tables are styled (experience stages in colour bands), "At a glance"
becomes sprite tiles, a jump bar on top, one "Important" callout (loyalty is earned, never bought), the "What differs
from real Tibia" table kept (no competitor has one). A test checks that every heading and table row of the file shows
on the page; `server-info-check.ps1` keeps the file honest against the config. Replaces MyAAC's Server Info and Exp
Stages pages.

**Built (Part 5):** the landing sections (plugin `lunaris-site`, `HOOK_BEFORE_PAGE` on the home page; test
`p5_landing_page.php`) and `/server-info` (test `p5_server_info_page.php`: every heading and table row of the file on
the page). **The launch moment** (Saturday 12 December 2026, 00:00 US Eastern = 05:00 UTC) is written in five places
that must agree: `Landing::LAUNCH`, `offers.php` (`until`, the end of the Founder sale and the packs' delivery),
`templates/tibiacom/config.ini` (`launch_utc`, the status bar) and `discord.local.php` (`launch_at`); in the game, the
event calendar's launch entry and the Hall of Fame's end of beta say 00:00 too (they said 06:00, the server save; owner
2026-10-02: "I'll take your recommendation for the time", 00f41e0c; Canary reads them at its next start).

**Payment pages (owner, 2026-10-02):** "make the vip and founder's page look more aesthetic ... very bland" and "logos
... match the logos of the company they represent". VIP: perks as icon cards, the Celestial Avenger and the three
Pegasus pictured, price cards with the price per month. Founder Packs: three moon-phase cards with every reward
pictured (store pictures we have; the Lion of War drawn from the client with `tools/creatureimages`), price, "best
value", a countdown to the end of sales. Buy Lunari: package cards. Payment buttons (D-W11). **Built** (test
`p5_shop_pages.php`, 110 checks; forms, CSRF and addresses unchanged, so `p2_payments` still applies).

**D-W11, owner 2026-10-02:** download the official marks that need no account (Google Pay mark 72 KB, PayPal 2024
logos white + black 116 KB, Powered by Stripe 6 KB, Bitcoin 4 KB, Tether USDT 2 KB); the Visa, Mastercard and Amex
logos come from the owner (their sites need an agreement). Our own neutral buttons with the unchanged marks (PayPal's
User Agreement: equal or better placement, so the PayPal button sits beside the card one). No NOWPayments logo (its
terms forbid it without permission). **Apple Pay off** (Apple's web rules forbid currency purchases unless Apple
approves). **NOWPayments off at launch** (its terms of 31 Aug 2026 exclude residents and citizens of the US, EU, UK
and UAE); chat 2 looks for a crypto provider that serves them. **PayPal: the owner asks for approval to sell "virtual
in-game currency" when opening the business account** (PayPal's Acceptable Use Policy requires it).

## 9. Organisation and up-to-date information

- **D-W12, pre-approved, to confirm:** hide Forum, Gallery, Polls, the stock Changelog (our player changelog replaces
  it in chat 2), the FAQ (replaced in chat 2), Exp Stages and MyAAC's Server Info (replaced by section 8), the dead
  Comment link, the view counters and the Template switcher; keep a small "Powered by MyAAC" credit. Menu: News,
  Account, Community, Library, Shop, with only working, current pages.
- Fix what is stale: the houses text (our rules: weekly rent, 7/10 days), the "CEST" label, the sign-up hint and its
  checkbox (Terms and Privacy), "See you in Tibia!", the meta keywords, the rune pictures, the menu script error, test
  characters and "Test Guild" out of public lists, the Privacy page (name what still loads from outside, e.g. the
  outfit pictures, until we host them).
- **D-W13, pre-approved, to confirm: no outside requests** except the payment providers at checkout. Done 2026-10-02:
  outfit and mount pictures are drawn by us too (/outfit, animated; 99c2dec0), so no page loads anything from elsewhere.
- **Done in chat 1:** every stale item above except the test characters (a launch-day wipe) and the FAQ/Changelog
  (hidden; chat 2 writes ours); the menu and settings through `setup/myaac-bootstrap.php`; the first news post said
  "The server is up." under a countdown (now: when we open and what to do until then); the Privacy page names Discord
  and the outfit service (v2).
- MyAAC's spare template `templates/kathrine` (tibia.com-style art, CipSoft's button pictures among it) is deleted
  (owner-approved 2026-10-02, 29373407; a template that cannot load falls back to tibiacom).
- **Left for chat 2:** MyAAC's stock pictures outside the template (`images/news` icons used by
  Admin > News, `images/global`, `images/forum`, the default guild logo and house picture) want the same review;
  wide tables on phones scroll inside their box without a hint.

## 10. Portuguese and Spanish (D4)

Later, as decided. Everything new uses real text (no text drawn into images), so the pages can be translated.

## 11. Decisions

| # | Decision | Status |
|---|---|---|
| D-W1 | Theme A, Moonlit Parchment (B later as dark mode, C for the Eclipse world) | pre-approved, to confirm |
| D-W2 | Placeholder logo (client moon + Uncial Antiqua); tagline "Real map. Fair play. No wipes." | owner, 2026-10-02 (tagline); logo is a placeholder |
| D-W3 | Captcha: ALTCHA hosted by us; Turnstile as fallback | owner 2026-10-02 |
| D-W4 | E-mail confirmation off until domain + SMTP; SES or Brevo | pre-approved, to confirm |
| D-W5 | Discord structure, roles, onboarding | pre-approved, to confirm |
| D-W6 | Bridge events; deaths from level 150 | pre-approved, to confirm |
| D-W7 | Social: Discord, YouTube, TikTok first | pre-approved, to confirm |
| D-W8 | Landing page content and order | pre-approved, to confirm |
| D-W9 | Server info read from SERVER-INFO.md + test | pre-approved, to confirm |
| D-W10 | Phone layer for the whole site | pre-approved, to confirm |
| D-W11 | Payment marks; Apple Pay off; NOWPayments off at launch; PayPal pre-approval | owner 2026-10-02 |
| D-W12 | Stock pages hidden; menu of working, current pages | pre-approved, to confirm |
| D-W13 | No outside requests except checkout (outfit pictures ours since 2026-10-02) | pre-approved, to confirm; built |
| D49-D51 | The polish (section 14): the look and the new moon everywhere, our own drawn scene; the character page (a privacy setting, earned outfits only); the Changelog from the launch and the extras | owner 2026-10-02 (details in the launch plan) |
| D-W14 | Until the owner's inputs are set, pages say "our support e-mail (coming before the launch)" and leave out what is missing (no Discord button without an invite). The inputs live in two files (`config.lua` `ownerEmail`, `config.ini` `social_discord`) and Admin > Settings > LunarisOT Support; every page reads them through `LunarisSite\Contact` (`deploy/OWNER-INPUTS.md`) | owner 2026-10-03 (chat 2) |
| D-W15 | We answer every e-mail and ticket within **24 hours, every day**, no set hours (Admin > Settings can change both) | owner 2026-10-03 |
| D-W16 | The Support page and Our Team as pictured; the FAQ inside Support (also at /faq, not in the menu); Our Team shows online or offline for Tutors, Senior Tutors, Gamemasters and Community Managers, **never the God** | owner 2026-10-03 (the online rule the owner's own words) |
| D-W17 | Server Info on a phone: a drop-down list instead of the 14 jump pills, sections folding, Back to Top | owner 2026-10-03 |
| D-W18 | Crypto: **Stripe's stablecoin payments if Stripe approves LunarisOT**; the owner asks Stripe first; built only after their yes; if no, cards and PayPal at launch (`deploy/CRYPTO-PROVIDERS.md`) | owner 2026-10-03 |
| D-W19 | Terms v2, Refunds v2, Privacy v3, Where Your Money Goes v2 in plain words, every fact checked against the code (`p5_trust_pages`); plain-words texts, not legal advice | owner 2026-10-03 |
| D-W20 | The Changelog as pictured (12 areas, chips, newest first); the landing's pillar "Faithful to the Real Game" points at it from now on | owner 2026-10-03 |
| D-W21 | MyAAC's unused stock pictures deleted (102); the ones still shown redrawn as ours (`tools/stock-pictures.php`) | owner 2026-10-03 |
| D-W22 | Part 9 picks: log out by POST only; a scroll hint on wide tables on phones; the GM audit table. Not picked: a public "bans this week" line | owner 2026-10-03 |

## 12. Owner actions

1. Create the Discord server from `deploy/DISCORD.md` and its webhooks; paste the URLs into the local file (never in
   chat). Until then the bridge is tested against the local mock.
2. Download the Visa, Mastercard and Amex marks (agreements on their sites; the exact pages are in the tracker).
3. PayPal business account: ask for approval to sell virtual in-game currency. Keep Apple Pay off in Stripe.
4. Domain and SMTP (SES or Brevo), then the mail settings in Admin > Settings.
5. The admin account: a strong unique password (account 1 is also the game's GOD), then `--admin-ip` on the VPS.
6. Social accounts (Discord, YouTube, TikTok); then the never-expiring Discord invite in `templates/tibiacom/config.ini`
   (`social_discord`): the landing, the status bar and the social box show the Discord button only then.
7. Confirm or change the pre-approved decisions (section 11) and the Discord choices (section 6).
8. Real brand art when ready (logo, background, share picture): the theme takes it through `lunaris.css` and
   `images/lunaris/`. Since the polish (D49) the night scene, the moon, the favicons and the share picture are our own
   drawings (`tools/moonart`); an artist's piece can replace them later.

9. The contact inputs in `deploy/OWNER-INPUTS.md` (the support e-mail, the Discord invite, the reply time, the
   team's languages): every page picks them up (chat 2, D-W14).
10. Ask Stripe whether they will take stablecoin payments for LunarisOT (D-W18); a chat builds it after their yes.
11. Before taking real money: have Terms, Refunds and Privacy read by someone who knows the law where you live.

Done by the owner's word (2026-10-02): the launch at 00:00 in the game too; MyAAC's kathrine template deleted.

## 13. Sources (all checked 2026-10-02)

Competitors: https://rubinot.com.br/ , https://rubinot.com/ , https://wiki.rubinot.com/en , https://www.gunzodus.net/ ,
https://aurera-global.com/ (Cloudflare check; read from
https://web.archive.org/web/20250423150519/https://aurera-global.com/?view=informacoes_do_servidor), https://www.tibia.com/
(Cloudflare check; read from https://web.archive.org/web/20250817231751/https://www.tibia.com/news/?subtopic=latestnews and
https://web.archive.org/web/20260911024908/https://www.tibia.com/support/?subtopic=gethelp), https://ot-hub.com/server/gunzodus .

Discord: https://discord.com/community , https://docs.discord.com/developers/resources/webhook ,
https://docs.discord.com/developers/topics/rate-limits , https://docs.discord.com/developers/topics/opcodes-and-status-codes ,
https://docs.discord.com/developers/resources/message , https://docs.discord.com/developers/change-log ,
https://birdie0.github.io/discord-webhooks-guide/other/rate_limits.html , https://github.com/discord/discord-api-docs/issues/2474 ,
https://github.com/discord/discord-api-docs/issues/4043 , https://github.com/discord/discord-api-docs/issues/4413 ,
https://discord.com/servers/rubinot-1069690873178226819 .

Captcha and mail: https://altcha.org/docs/ , https://github.com/altcha-org/altcha ,
https://data.jsdelivr.com/v1/packages/npm/altcha@3.2.4?structure=flat , https://developers.cloudflare.com/turnstile/plans/ ,
https://docs.hcaptcha.com/faq , https://docs.cloud.google.com/recaptcha/docs/compare-tiers , https://aws.amazon.com/ses/pricing/ ,
https://docs.aws.amazon.com/ses/latest/dg/request-production-access.html , https://postmarkapp.com/pricing ,
https://github.com/slawkens/myaac-plugins .

Payments and marks: https://nowpayments.zendesk.com/hc/en-us/articles/18395434917149-Payment-statuses ,
https://nowpayments.io/blog/best-integration-practices-at-nowpayments , https://nowpayments.io/doc/fd-tos.pdf?v=1.4.2 ,
https://www.paypal.com/us/legalhub/paypal/acceptableuse-full , https://newsroom.paypal-corp.com/media-resources ,
https://stripe.com/newsroom/brand-assets , https://stripe.com/legal/marks , https://docs.stripe.com/payments/cards/supported-card-brands ,
https://developers.google.com/pay/api/web/guides/brand-guidelines , https://developer.apple.com/apple-pay/marketing/ ,
https://developer.apple.com/apple-pay/acceptable-use-guidelines-for-websites/ , https://globalclient.visa.com/brand-mark ,
https://corporate.visa.com/en/about-visa/brand.html , https://en.bitcoin.it/wiki/Promotional_graphics , https://tether.to/en/media .

MyAAC: https://github.com/slawkens/myaac (branches 2.x, main, develop; details and commits in
`deploy/upstream/myaac-2.0-alpha-to-main.md`).

## 14. Polish: RubinOT study, audit and the new look (2026-10-02)

Prompt `deploy/WEBSITE-POLISH-PROMPT.md`; the owner's picks are D49-D51 in `deploy/LAUNCH-PLAN.md`; every changed
file is in `deploy/PATCHES.md` ("Website polish" rows).

### RubinOT study (looked at, nothing copied)

RubinOT (rubinot.com, .com.br) at 1280 and 375 px, with Gunzodus, Aurera and tibia.com for comparison:
- **Background:** one large painted scene (a 3840 x 2160 WebP) fixed behind the page, covering the window, anchored at
  the top, with its detail in the outer thirds that the columns leave free. Ours follows the idea, not the picture: a
  scene drawn by our own code (`tools/moonart`): a 2560 x 1440 landscape painting (200 KB WebP: the castle cliff with
  our banner, mountains, the lake, pines, fireflies), SVG layers for the sky (stars, twinkling stars, Milky Way, a few
  moonlit clouds) and the moon with its glow and fog right of the columns. Phones get their own crop.
- **Frame:** the logo centred over the scene, three columns, every box in an ornamental frame with a title band (icon,
  small caps), the menu as framed buttons with icons, a status strip (download, players online). Ours: gold frames with
  our crescent caps and corner marks, Marcellus SC titles (Uncial Antiqua only in the logo), item sprites as icons.
- **Home:** a news ticker and the news. Ours keeps the landing first until the launch (owner) and puts the News Ticker
  and the news first from the launch.
- **Character pages:** the auction header's outfit square beside the item slots. Ours: a header card with the outfit on
  its mount and the ten slots in the client's layout, then tabs.
- **Lists:** pictures where players look for them (top players, creatures). Ours: a podium for the top three on the
  highscores, even creature pictures, outfits in the online list.

### Audit before the polish

39 pages at 1280 and 375 px (`logs/page-check-polish-before/`): no page scroll, overflow, script error or outside
request. What looked wrong (all changed unless noted):
- the top of every page was weak (logo in the left column); frames were plain 1 px lines nested three deep; bands had
  no icons and the first band often repeated the page title; Uncial titles read badly ("Douses", "Dalf Moon").
- texts of 9-11 px; three table styles (theme, old MyAAC grids, DataTables); grey (#4a4a4a) active states outside the
  palette; orphan cards on the last row; tabs in three shapes; payment marks in four sizes.
- stock MyAAC words ("Here you can get detailed information...", "The requested URL... was not found"), lowercase
  labels, "This house dont have any beds", six date formats.
- weak or missing empty states (bans, characters, houses, the team page); the character page's outfit lying on the
  table like a stamp; the house picture showing stripes; the guild page breaking words.
- phones: the same ~1,300 px of side boxes under every page; wide tables cut (spells, guild members, Hall of Fame);
  hover-only hints.
- **Not changed here (tracked in the launch plan):** the support address placeholder in Rules, Terms and Refunds (the
  owner publishes it before the launch); the text pages as plain text; the in-game `!serverinfo` spell wording (a game
  file); MyAAC's `images/news` icons in Admin > News; the length of Server Info on phones.

### What the polish built

- The theme and the night scene (D49), the home page before and after the launch with a News Ticker, the character page
  with mounts, equipment and a privacy setting (D50), every MyAAC page in the theme, the plugin pages restyled, a
  friendly 404, the Changelog from the launch (D51), Highscores with a podium, guilds and houses as cards, empty states.
- The new moon in the logo, the favicons, the home-screen icon and the share picture (D49).
- On phones the side boxes show only under the home page; wide tables scroll inside their box.
- The VPS: nginx compresses CSS, scripts and SVG and lets browsers keep the site's pictures, fonts and styles a week.

Checked: the website tests (18 files, 711 checks) on the live site, the web crawl (150 pages, 0 problems) and the page
check (40 pages x 1280/375, nothing flagged but the 404 test page) after the merge (`logs/page-check-polish-after/`).

### Follow-up after the owner's look-over (2026-10-03)

The owner: "looks great! only thing i want to improve on is the server rules page" (the layout stays; the wording
should be easier to understand, every fact accurate), and the privacy setting in three.

- **Server Rules v2** (`setup/trust-pages.php`): every line led by its point in bold, one idea each; "waits in arenas"
  became "In arenas it pauses completely, healing too, so fights between players stay fair". The owner's four
  additions: Team Checks (`!here` within 5 minutes), If You Break a Rule (a ban covers the whole account; the Bans
  page), Reports and Appeals (`!report`, level 20, 5 players a day), and "only the Helper as we ship it is allowed".
  Commands as the site's code chips. `deploy/tests/p5_rules_page.php` checks every number and promise against the
  code (the Helper's engine, `anti_bot.lua`, `/namelock`, `/ban`, `config.lua`), the links and the clients' names.
- **The clients' names** (D32): the Lunaris Client is "our official client", the 15.11 client the **Standard Client**
  (owner's pick over "Classic Client" and "Client 15.11") on the rules, the Downloads page (still "Recommended"
  until D44's switch; the Lunaris card's badge "Official Client"), /livestreams, the Discord texts and the GM handbook.
- **The support e-mail line**: Terms, Refunds and Privacy said "the support address on this page", which was nowhere
  on them; now "our support e-mail (shown here before the launch)" until the owner's address is in `config.lua`.
- **Privacy in three switches** (D50): equipment, outfits and mounts each on their own. A hidden part shows "Private"
  in its place (the empty slots under a seal, a lock on its tab, a note in it; "Mount: Private" and the outfit
  without its mount), and nothing of it reaches the page. `p5_character_page` 40 checks.

## 15. Chat 2 (2026-10-03): support, trust and the last pages

Prompt `deploy/WEBSITE-CHAT2-PROMPT.md`; decisions D-W14..D-W22 (section 11); tracker rows in Phase 5.

- **Contact in one place** (Part 1, D-W14/D-W15): `plugins/lunaris-site/lib/Contact.php` reads the e-mail
  (`config.lua` `ownerEmail`), the Discord invite (`config.ini` `social_discord`, an https discord.gg or discord.com/invite link only) and
  Admin > Settings > LunarisOT Support (reply hours, days, team languages). In templates: `{{ lunaris_contact() }}`
  (the e-mail as a link, or the fallback line), `lunaris_email()`, `lunaris_discord()`; in PHP `Contact::emailHtml()`,
  `Contact::replyLine()`. Never write an address or invite into a page: use these. `deploy/OWNER-INPUTS.md` lists
  every input with its file and line; `p5_contact_info` proves both states (unset, and every input set in memory by
  its own PHP server on port 8097 that evals MyAAC's index.php, so no real config file changes).
- **Support, FAQ, Our Team** (Part 2, D-W16): `/support` (`lib/Support.php`): the reply promise, the password
  warning, six topic tiles, How to Reach Us, the FAQ, How to Tell Real Staff. The FAQ is MyAAC's table (Admin > FAQ)
  shown by `templates/tibiacom/faq.html.twig`: open/close items, a search box, placeholders in answers (`{contact}`,
  `{discord}`, `[discord]..[/discord]`, `[nodiscord]..[/nodiscord]`, `{launch}`: an entry with `{launch}` shows only
  before the launch), answers escaped with a few tags and same-site links allowed (`lib/Faq.php`). Our Team
  (`/team`, was Support List): by role (God to Tutor), languages from the setting, online state for Tutor to CM.
- **Changelog** (Part 3, D-W20): 96 entries (94, then the wheel and the login painting) from `setup/changelog-entries.php` (each with its source commit or test),
  areas as a "[Area] text" tag (`lib/Changelog.php`: 12 areas, icons), filter chips and paging (`?area=`).
- **Seeding once:** `myaac_lunaris_seed(kind, seed_key, row_id)` remembers what the bootstrap added (FAQ, changelog),
  so an entry the owner edits or deletes in Admin is never put back. A new entry needs a new key.
- **Trust pages** (Part 4, D-W19): Terms v2, Refunds v2, Privacy v3, Where Your Money Goes v2 (`setup/trust-pages.php`,
  MD5-guarded swaps in the bootstrap: a page the owner edited is left alone). `p5_trust_pages` checks each fact
  against the code (refund days, Founder packs, chargebacks, what is kept and for how long, Discord, loyalty, VIP).
  Plain words written from our code, not legal advice (owner to-do: a review before taking real money).
- **Server Info on a phone** (Part 5, D-W17): under 800 px a drop-down list replaces the jump pills, sections fold,
  each has Back to Top; the desktop page is unchanged.
- **Logged-in pages** (Part 6): Account Management, character and guild pages checked with a test account at
  1280/375 (nothing submitted), titles in Title Case, plain words; field names, tokens and hooks unchanged.
- **Pictures** (Part 7, D-W21): MyAAC's stock pictures still shown redrawn as ours (`tools/stock-pictures.php`), 102
  unused ones deleted. **Crypto** (Part 8, D-W18): `deploy/CRYPTO-PROVIDERS.md`.
- **Part 9** (D-W22): log out by POST with the token only (`p5_logout`); "Scroll sideways for more ›" over wide
  tables on phones; the GM audit table `myaac_lunaris_gm_audit` (`Gm::audit()`, "Recent Changes on This Page").
- **Today's Boosted badges** (owner, mid-chat): 16 px, in a top strip of the frame the picture never enters.
  `scripts/page-check.ps1` now flags a picture covered by a badge or ribbon (`covered=N`) and loads lazy pictures
  before checking, so a phone page's lower pictures are checked and show in the screenshots.
- **The night scene's left third** (owner, mid-chat): a waterfall in a gorge under a stone bridge, into a pool at the
  lake with foam, spray, mist and rings; the lantern path from the gate over the bridge and down a spur to the
  boathouse; a forested slope under the castle in bands of pines and mist; the banner and pennants lit like the night
  (`tools/moonart/land.php`, a712ee67). New parts of the painting draw from their own generator (`$GLOBALS['rng']`,
  see `rnd()`), so the rest stays pixel-identical: render, then diff against the last render outside the changed
  area. Avoid a blur filter on a `<g>` there (it changed how Edge drew unrelated parts); use a gradient instead.
  `lunaris.css` loads `land.webp?v=`: bump it with each new painting.
- **Checks at the end:** 24 website tests (819 checks), the crawl (250 pages), page-check of every touched page
  (32 pages at 1280/375, `logs/page-check-chat2-final`), and the covered-picture check over all 250 crawled pages
  at 1280/375 (500 checks, `logs/page-check-covered-sweep`), all passed. Findings (1)-(4) in the tracker.

## 16. The background painted by AI (website background chat, 2026-10-03, D61)

Prompt `deploy/WEBSITE-BACKGROUND-AI-PROMPT.md`; sources, prompt and terms in `website/images/lunaris/scene/SOURCES.txt`.

- **How it joins the site (owner: option B):** one AI painting of our scene, sky included (`painted.webp`, 2560 x 1440,
  288 KB; phones in portrait `painted-phone.webp`, the frame's left 1600 px, 173 KB), in the landscape's place but
  under the moon set. Our moon, its glow, the drifting fog and the twinkling stars stay live; the drawn sky, Milky
  Way and clouds are off. Switch: `$config['lunaris_scene'] = 'drawn'` in `config.local.php` brings the drawn scene
  back (`lunaris.css` `.lx-scene--painted`, set by `index.php`).
- **The painting:** Nano Banana Pro in Figma Weave at 4K (5504 x 3072, mapping onto the whole frame), from our drawn
  scene shot whole without the page or the moon disc (`tools/moonart/scene-shot.html?disc=0`). Three runs (69
  credits); the owner picked the one that painted its own moon, with **our moon over it**. Brightness as painted.
- **Our moon over the painted one:** the moon set is 1.19 times larger on the painted scene and centred on the painted
  moon (2268, 220 of the frame; radius 167): `moon.php`'s picture keeps a margin, its disc is 0.4297 of the picture,
  so at the drawn size (146 px) a pale rim of the painted moon showed. Painting the moon out with the sky around it
  left streaks: not used. On windows narrower than 16:9 the whole painting slides left (at most 6 % of the frame) so
  the moon stays whole; a 4:3 window still cuts its edge.
- **Finishing:** `tools/moonart/scene_finish.php` (scale, optional levels, a seam blend, WebP under a size budget, the
  phone crop). The model left one straight seam in the sky (x 1731, rows 0-64, where the Milky Way's haze stopped):
  `--seam 1731,0,68` spreads its step over 80 px each side; a scan of the whole painting found no other.
  Quality 90: 288 KB at 43 dB (q95 was 466 KB for 44.7 dB). The share picture shows the painted scene
  (`share.html`, `?scene=drawn` for the old one).
- **Pictures for checking:** `tools/moonart/scene-shot.html` draws the scene without the page (`?paint=`, `?disc=0`,
  `?sky=0`, `?land=`, `?bg=`).
- **Checks:** page-check of 7 pages at 1280/375 (`logs/bg-ai/page-check-after`, 14/14 as before) and the website
  tests (see the tracker's session log); pictures at 1920, 1440, 1280, 1024 and 2560 x 1080 in `logs/bg-ai/`.