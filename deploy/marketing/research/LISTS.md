# Research: Server Lists, Forums and Prices

Checked 2026-10-03 (launch kit chat), read only: no sign-up, login, vote, form or download. otservlist.org and
otland.net refuse simple page readers (403), so they were read in a browser. Other servers' texts are described by
structure only. "Not verified" means the page was behind a login or Cloudflare.

## Corrections to What We Had

- **otservlist's country split counts servers, not players.** /statistics: online servers by hosting country BR 333
  (48.4%), PL 110 (16.0%), US 94 (13.7%), MX 43 (6.3%), SE 36 (5.2%), DE 19, CL 14. Counting today's list rows by
  hosting flag, players sit on servers hosted in Brazil 74.6%, Poland 10.0%, US 8.1%, Sweden 3.5%, Mexico 2.4%
  (still hosting, not where players live). Memory and D8 said "players": corrected in tibiaot-market-strategy.
- **otservlist's prices are unchanged since 28 Sept 2026** (D8 re-checked).
- **Gunzodus opens Peacodus on Sat 31 Oct 2026, 18:00 CET (13:00 US Eastern)**, with a launch competition until
  14 Nov 18:00 CET (https://www.gunzodus.net/custom/wiki/launch_competition). Its PvP type isn't confirmed on the live
  pages. Not on otservlist yet. Our announcement moved to 3 Nov (D-L2).

## otservlist.org

**Listing** (https://otservlist.org/pages/faq):
- Free. **Servers with 500 or more players are hidden from the list unless they have an active yellow highlight.**
- Bans (IP ban too) for false data: online count, record, uptime; a login server adding up several worlds; counting
  idle or trainer players. Since Dec 2016 at most **4 characters per IP** count as players
  (https://otland.net/threads/very-important-rules-change-on-otservlist-org.247531/); staff said in March 2025 idle
  players must not be counted (https://otland.net/threads/what-are-the-real-rules-on-otservlist-nowadays.291416/).
  The status XML is expected to carry `<players online=.. unique=.. max=.. peak=..>`.
- Data comes from the server's status port (other ports than 7171 work). Pages show unique players, a multi-client
  level, points, uptime, peaks, software, owner, the description and the MOTD history.
- **A server can be listed before it opens** if its status port answers (today: several "coming soon" entries at
  0 players; Gunzodus listed its Brazil world 7 weeks before opening, https://otservlist.org/ots/1664097).
- The add form is behind a login (fields not verified). Delete or claim: `motd = "otservlist.org-delete"`.
- **Title:** 20 characters at most (14 of 50 titles are exactly 20); owners use slogans ("N YEARS ONLINE", "NEW
  LAUNCH", the PvP type). No rule against "Tibia" in names (we still never use it).
- **Version:** shown with one decimal. **A 15.11 server shows as [15.1]**: 27 servers and 371 players there today,
  against 127 servers and 16,388 players at [15.2] (RubinOT, Gunzodus). Our listing can only report what the server
  runs; the description says "client 15.11" plainly.
- Types: PVP, nPVP (our Optional PvP), PVPe, WAR, FUN. Filters: country, type, version, experience, map. Points:
  formula not published; the highlight adds 30; new servers score low (age seems to count).
- Country subdomains (brazil., poland., usa., mexico., sweden.otservlist.org); the site speaks EN, PL, PT, ES, SV, DE.

**Advertising** (https://otservlist.org/advertise, prices in EUR, unchanged since 28 Sept):

| Placement | Price | Notes |
|---|---|---|
| Countdown above every list page | 90 € a day | Exclusive (one server at a time); a **text row**, not a picture: flag, address, one line, otservlist's own "Starts in" timer; can run after the start. Bought through the contact form (inference): https://otservlist.org/pages/contact |
| Yellow highlight | 185 coins a week, 740 a month | +30 points; **the only way to stay listed at 500+ players** |
| Featured box (12 rotate, top left) | 100 coins a week, 400 a month | Text, like the countdown |
| Banners 468×60, 300×250, 125×125 | 0.06 € a click, at least 6 € | Unique clicks only; animated GIF banners run today (a 468×60 2-frame GIF, 44.7 KB). File rules not published |
| Coins | 250 = 25 €, 500 = 50 €, 1000+50 = 100 €, 2000+200 = 200 €, 5000+750 = 500 € | PayPal or crypto |

Not published: booking lead time, a calendar, refunds. **Today's countdown** belongs to a US 8.0 server; no 15.x
launch is booked or announced near 3 Nov or 12 Dec.

**How the top 15.x listings are built** (structure only): RubinOT worlds (x80, [15.2], ~800-1,250 each, all
highlighted), Aurera (x200, [15.0]), Gunzodus (x150, [15.2], 623), Kingsvale (US, [15.2]). Titles: social proof, the
PvP type, a launch flag, the client or bot policy. Descriptions: a slogan line and a check list of claims (RubinOT);
emoji section headings for combat, progression and world (Koliseu); launch date, foundation, vision, systems,
commitments (Kingsvale, in English); greeting, website, uptime, features, events, commands (Gunzodus).

## Other Lists

| List | Focus | Size (2026-10-03) | Listing | Paid |
|---|---|---|---|---|
| https://otservers.org/en | English; measures servers itself; **exact versions** (15.11 = 5 servers) | 131 listed, 77 online, ~6,800 players | Free; must answer when added; ownership by an MOTD phrase; fields: name, address, port, website, country, exp, type, description (/en/servers/add) | Self-serve in USD (table below) |
| https://ots-list.org/ | English UI, many Polish servers | 192 online, ~6,000 players | Free; otservlist-like rules | "Starting soon" countdown and ads; prices not public |
| https://otservlist.com.br/en | Brazil (PT/EN/ES/PL), donation-funded | ~389 servers, ~13,300 players | /en/adicionar-ot | Behind Cloudflare; no prices seen |
| https://opentibialist.eu/ | EN/PL/PT/ES/SV/DE | ~78 servers, ~4,000 players | Free; must answer; **offline listings hidden, deleted after 3 days** | Highlight, Featured, Starting Soon; prices behind login |
| https://tibiaserverlist.com/ | English | 25 online, ~1,300 players | Free account | Ad slots 300×250, 728×90; prices behind login |
| https://gtop100.com/tibia-ot-servers | English vote top list (not status-checked) | lists 15.11 servers | Free | Premium $15 a month |
| https://otserverhub.org | EN/PL/PT-BR, **new** (OTLand, 3 Oct 2026) | no data yet | Free; ownership token | Featured, highlight, Starting Soon; no prices yet |
| https://tibialist.online/ | Brazil, mostly baiak; no 15.x filter | 52 servers | Free | BRL: yellow 50, home card 70, banner 768×60 70, a week |

Low value: tibiaotlist.com (stale scraper), otserv-list.com (stale). Dead: otslist.eu, otservlist.me,
list.tibiaking.com, otserv.topka.pl, ot-hub.com. Not readable: otservers.online, tibiaservers.net.
No Spanish-only list found: use mexico.otservlist.org and the Spanish interfaces.

**otservers.org prices (USD, self-serve, live without review):**

| Placement | Price |
|---|---|
| Launch countdown (exclusive; stays 3 days after the launch) | $10 the first day, then $4 a day, at most $150 |
| Highlight | $20 a week, $70 a month |
| Featured (3 slots) | $10 a week, $35 a month |
| Banner 468×60 | $15 a week, $50 a month |
| Banner 300×250 / 250×250 | $10 a week, $35 a month |
| Banner 160×600 | $12 a week, $40 a month |
| Banner 250×90 | $7 a week, $20 a month |
| Banner 125×125 | $5 a week, $15 a month |

## Forums

- **OTLand Server Gala** (rules edited 30 Jul 2026, https://otland.net/threads/board-rules-read-this-before-posting.126558/):
  **no advertising more than 7 days before the server opens to all players** (for us: from Sat 5 Dec 2026, 00:00
  US Eastern); **no alpha, beta or test servers**; threads wait in a moderation queue (can take days); one thread per
  server, own servers only; title `[Country] [Client version] Name` (live examples add the date and time); English
  only; address, port and client version as text; pictures as attachments or on imgur; no bare "bump" posts (news,
  pictures and trailers are fine).
- **OTLand Test Server Gala** (rules 26 Jul, edited 8 Sep 2026,
  https://otland.net/threads/board-rules-read-this-before-posting.305079/): for finding testers before the launch;
  title `[TEST or BETA][Country][Version] Name`; reasonably playable; other rules as above. **Our beta thread.**
- OTLand has no ads. Otservlist staff answer in its "Otservlist Discussion" board.
- **Polish boards (free):** torg.pl "Tematy serwerów" (https://torg.pl/tematy-serwerow/, 1k-12k views a thread),
  MPCforum "OTS - Publikacje serwerów" (https://www.mpcforum.pl/forum/1287-ots-publikacje-serwer%C3%B3w/). English
  posts are fine there for an English server; a short Polish line helps.
- **Brazil:** TibiaKing "Anuncie seu OTServer" (https://tibiaking.com/forum/153-anuncie-seu-otserver/): premium
  members only ($5 the first month, then $3.50), one topic per project, ~300-1,200 views.

## Other Paid Channels

- **Streamers:** no published rates anywhere. RubinOT has a Twitch team and a "Live Store" (watch-to-earn coins);
  Gunzodus lists streams automatically.
- **Google Ads:** high risk (copyright certification for game content; "Tibia" in ad text can be restricted after a
  complaint, https://support.google.com/adspolicy/answer/6018015, /6118). Not recommended.
- Meta ads and Discord ad sites: not checked.

## What This Changes for Us

1. The OTLand launch thread goes up on Sat 5 Dec (7 days before), the beta goes to Test Server Gala on 14 Nov.
2. otservlist: list the server once the VPS answers (the beta), keep the status port answering while closed
   (`/closeserver`, not a shutdown), buy the highlight from the launch (hidden at 500+ otherwise).
3. The countdown is text: no picture needed; book it early through the contact form.
4. Banners for the cost-per-click spots and otservers.org: 468×60 (animated allowed), 300×250, 250×250, 125×125,
   160×600, 250×90; tibiaserverlist 728×90.
5. **Check before listing (Phase 6):** what Canary v3.6.1's status port reports (online, unique, per IP, idle and
   exercise-training players) against otservlist's rules (4 per IP, no idle or trainers): a wrong count is an IP ban.
