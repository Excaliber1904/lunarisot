# Prompt for the website chat (Phase 5, chat 1)

Written 2026-10-02 while the Lion Sanctum follow-up chat was running (owner: a complex task for a parallel chat that
does not get in its way). Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat starts **Phase 5: Website and brand**.
It is the first of two website chats. Phase 5 is still one untouched tracker row ("Theme, pages, security pass,
Discord structure + webhook bridge"), and it is on the way to the T-6 weeks date (31 Oct: announcement, Discord open,
Founder packs on sale). This chat first does what needs no art from me: the security pass, CipSoft's leftovers,
Discord, the landing and server-info pages. It also asks me the theme question. The full theme, the changelog,
support and the GM team page come in chat 2.

**COORDINATION: another chat is running. Read this before anything else.**
The Lion Sanctum follow-up chat is still working. It owns the one local Canary (`server\canary.exe`, ports
7171/7172), GOD, Bot Tester 1, Bot Tester 2 and their database rows until it says it is done: about 13:30 local time
(2026-10-02). Its NPC regression runs until about 12:15; then it restarts Canary and runs its final bot tests.

Until it says it is done:
- Do not start, stop or restart Canary. No `run.ps1`, `npc-regression.ps1`, `soak-test.ps1`, `start-all.ps1`,
  `stop-all.ps1`, `START-SERVER.bat`, `STOP-SERVER.bat`.
- Do not log any character in. No inserts or updates in the live game tables.
- Do not run `setup/myaac-bootstrap.php` or the seeded website tests (`p3_antibot_page`, `p3_halloffame_page`,
  `p3_login_screen`, `p3_highscores_page`, `p3_moon_hunts_page`, `p3_economy_page`, `p3_client_highscores`,
  `p2_store_balance`, `p2_payments`).
- Write nothing into `server/` or `deploy/server-overrides/` (its restarts would load it). This chat should not need
  them at all.
- Never stop php.exe by name: its bots run `setup/bot.php` under php.exe. Stop only your own PHP server, by its PID.

Allowed now:
- reading the database;
- your own website server. Port 8080 is free:
  `Start-Process tools\php\php.exe -ArgumentList '-S','127.0.0.1:8080','-t','website','setup\php-router.php'`;
- the browser pane or headless Edge;
- research and code;
- the read-only tests: `p4_downloads_page`, `pp5_creature_pages`, `p3_events_page` and the web crawl.

Before the first step that needs the game:
- Run ListAgents and ask the follow-up chat with SendMessage whether it is done. Wait for its yes.
- It is the chat this prompt came from. At 09:50 ListAgents listed it as `tibiaot-ae`. The idle "Ancient Feud quest
  and Lion Sanctum" session is not it.
- If you are not sure which session it is, ask me.

Its files. Do not touch:
- `deploy/LION-SANCTUM-*.md` (one has uncommitted changes now)
- `deploy/n3/ancient_feud.json`
- `data-otservbr-global/lib/quests/ancient_feud.lua`
- `scripts/quests/grimvale/*`
- `npc/domizian.lua`, `npc/daniel_steelsoul.lua`
- `data/scripts/creaturescripts/player/tibiaot_level_stats.lua`
- `deploy/tests/af*`, `lv*`, `pg*`, `p3_moon_hunts.lua`
- `npc-regression.ps1`, `run.ps1` and `n3_lib.lua` while they run

Shared files:
- `deploy/LAUNCH-PLAN.md`. Yours: the Phase 5 rows, Phase 5 findings and one session-log row. The "Current phase"
  line only at the end.
- `deploy/PATCHES.md`. Yours: the two MyAAC tables. The other chat adds rows at the end of the Canary table.
- Re-read the file right before each edit.
- Never `git add` them whole. Stage only your hunks: `git hash-object -w <temp file>`, then
  `git update-index --cacheinfo 100644,<blob>,<path>`.
- Never `git add -A` or `git add .`.
- The memory index (MEMORY.md) is shared too.

Decision numbers: the other chat may take D41. Call yours D-W1, D-W2... in `deploy/WEBSITE-PLAN.md`. Take the next
free D number only when you write the tracker row.

After it is done, other chats (client, Duelling Arenas, Narai) may want Canary and the bots next. Message before any
restart, and leave GOD and the bots exactly as you found them.

**Read first:**
- `deploy/LAUNCH-PLAN.md`:
  - the Phase 5 rows;
  - decisions D1 (tagline), D4 (PT/ES later), D7 (pillars), D8 (dates), D14, D15, D17, D18 (payments, Founder
    packs, rules), D16 (tibiacom: its "Tibia" art must go) and D22-D26;
  - the findings that point to Phase 5 (search the file for "Phase 5" and "Discord").
- `deploy/LAUNCH-PROMPT.md`: "Phase 5" (the spec) and hard rule 7 (copy the model, never the art, text or code).
- `deploy/PATCHES.md`: the MyAAC sections.
- `deploy/SERVER-INFO.md`, `deploy/DEPLOY.md`, and the nginx block in `deploy/linux/install.sh`.
- Memory notes: website-page-design, data-pages-must-add-up, ingame-text-style, canary-engine-pitfalls (its MyAAC
  lines), use-existing-resources, track-unfixed-findings.

**Found while writing this prompt** (2026-10-02; check again):
- The whole tibiacom template is tibia.com art, not only the logo:
  - background and statues;
  - the newcomer box;
  - the menu, login and button text gifs;
  - the box frames;
  - the footer "Layout by CipSoft GmbH." (`templates/tibiacom/index.php` line 435).
- `templates/tibiacom/config.ini` has `network_facebook = "tibia"` and `network_twitter = "tibia"`. Every page
  loads Facebook's SDK and Twitter's widgets and shows CipSoft's own pages.
- `basic.css` has `min-width: 1000px` and no `@media` rules: the site does not work on a phone.
- The nginx block in `install.sh` has no security headers, no admin allow-list and no `limit_req`.
- MyAAC is 2.0-alpha.
- Our plugins: lunaris-payments, lunaris-gm, lunaris-rankings, lunaris-events, lunaris-client, account-create-hint,
  email-confirmed-reward.

**How to work.** Like the previous chats:
- Show me the plan first.
- Ask me at every 🛑 with AskUserQuestion: recommended option first, plain words.
- One commit per change.
- Every change tested.
- Quality over speed.

Use parallel agents where it helps: the research areas, one security reviewer per plugin, the Discord bridge. One
agent owns each shared file: `setup/myaac-bootstrap.php`, `templates/tibiacom/index.php` and `basic.css`,
`deploy/linux/install.sh`, `LAUNCH-PLAN.md`, `PATCHES.md`. Check every finding again before it goes in a report.

Do the parts in this order. If the chat runs long, stop after a finished part and leave the rest as tracker rows.

**Part 1 - research and the plan.**
- Our site today: every page at 1280 and 375 px, with screenshots. List every piece of CipSoft or tibia.com art and
  text left, and every stock MyAAC page we don't want.
- Competitors, for structure only (our own words and art):
  - rubinot.com and wiki.rubinot.com (landing, guide, server info, support);
  - Aurera;
  - Gunzodus;
  - tibia.com.
- Discord layouts of big OT servers: channels, roles, rules, onboarding.
- MyAAC: the security fixes in its repository since 2.0-alpha. Make a ported / not ported list with priorities, like
  `deploy/upstream/`.
- Captcha options (Cloudflare Turnstile, hCaptcha, reCAPTCHA, self-hosted ALTCHA): privacy, cost, keys, what we
  would download.
- Discord webhook rules: rate limits, 429 `retry_after`, editing one message for the online count.
- Firecrawl credits are low: use WebFetch and WebSearch.

Write it into `deploy/WEBSITE-PLAN.md`, dated, with the sources listed. Then 🛑 the menu:
- the theme direction: 2-3 directions with mockups;
- the brand placeholder and the tagline (D1);
- the captcha;
- the Discord structure and which events it gets;
- our own social accounts;
- the landing-page content;
- e-mail confirmation (needs SMTP and a domain, D1);
- PT/ES (D4, later).

**Part 2 - security pass.**
- Run `/security-review` over `website/plugins`. Start with lunaris-payments (webhooks, signatures, amounts, refunds,
  locks), then the other plugins and the patched core files in the PATCHES MyAAC table. Look for:
  - SQL built from input;
  - missing CSRF checks;
  - XSS (twig `|raw`);
  - admin checks;
  - open redirects;
  - file paths.
- Fix the findings, each with a test.
- MyAAC settings, through `setup/myaac-bootstrap.php`:
  - a login attempt limit;
  - an account-creation limit per IP;
  - session cookies HttpOnly and SameSite (Secure on HTTPS);
  - CSRF on.
  Edit it now; run it only after the go-ahead.
- Remove CipSoft's Facebook and Twitter embeds now.
- nginx in `install.sh`:
  - security headers: a Content-Security-Policy that does not break MyAAC's inline scripts or the admin panel
    (report-only first if needed), frame-ancestors, nosniff, Referrer-Policy, and HSTS only with HTTPS;
  - an opt-in admin allow-list (`--admin-ip`);
  - `limit_req` on login, account creation and `/admin`.
  Re-runs stay safe. `tools\shellcheck\shellcheck.exe` clean. SSH, fail2ban jails, backups and monitoring are
  Phase 6 (its own chat): not here.
- New test `deploy/tests/p5_security.php`:
  - headers (the PHP-level ones locally);
  - cookie flags;
  - CSRF refusal;
  - login lockout;
  - SQL and XSS probes on every form.
  What only HTTPS can show is checked on the VPS later: write it in the tracker.

**Part 3 - CipSoft's art out, the theme started.** After my theme answer:
- A placeholder LunarisOT logo in type: Uncial Antiqua (already in the template, OFL) with the moon drawn by
  `deploy/ltc/make-placeholder-art.ps1`. Reuse its output; don't edit it (the client chat owns it).
- Text gifs made from the OFL font, as `headline.php` already does.
- Our own boxes instead of the newcomer and premium boxes ("join in 3 steps", Founder packs).
- Background and statues replaced or removed.
- The "Layout by CipSoft GmbH." credit goes only together with the last of their art.
- A phone layer (`@media`) if I pick it.
- About 15 plugin pages use tibiacom's classes (`.InnerTableContainer`, `.green`, `.button`). Check every page at
  1280 and 375 px with screenshots and a JS check that nothing overflows its box.
- Clear `system/cache/twig` and the route cache after every template or plugin change.
- The Downloads page (`plugins/lunaris-client`) belongs to the client chat (its "Downloads page v2"): only brand
  and template changes there.

**Part 4 - Discord.**
- `deploy/DISCORD.md`: channels, roles, permissions, rules in plain words (from the rules page, D18), onboarding,
  staff channels.
- A bridge on the website side (no Lua, no Canary restart): a PHP job in a plugin folder, e.g.
  `website/plugins/lunaris-discord/`. A new file under `tools/` needs a `.gitignore` whitelist line.
- What the bridge reads from the database and posts:
  - news (`myaac_news`);
  - deaths above a level (🛑 which level);
  - Hall of Fame firsts (`lunaris_hof_*`);
  - the online count, as ONE edited message;
  - to a staff webhook: the weekly economy summary (D24) and the anti-bot review flags (D22).
- A sent-ledger table, so nothing posts twice.
- Backoff on 429.
- Webhook URLs in a git-ignored local file (check with `git check-ignore -v`), never in git or chat.
- A local mock receiver like `deploy/tests/payments-mock`.
- A test with fixture rows in a scratch database, never the live game tables before the go-ahead.
- `install.sh` runs it every minute, only when the URL file exists.
- I create the Discord server and the webhooks; until then, the mock.

**Part 5 - landing page and server info.**
- The landing page:
  - the four pillars (D7) in plain words;
  - "join in 3 steps";
  - a countdown to 2026-12-12 00:00 server time (D8);
  - the live online count;
  - the Discord button (a placeholder until I give you the invite);
  - the Founder packs (D17).
  RubinOT's structure is the model; the words and art are ours.
- Server info from `deploy/SERVER-INFO.md`, so the two can't drift. 🛑 how: read from the file, or a test that
  compares them.
- Check both at 1280 and 375 px.

**Only if time is left:**
- a changelog for players: the audit fixes and the tracker in plain words ("every quest works");
- support and contact;
- a GM team page.
Otherwise they become chat 2 rows.

**When the game server is first needed:** only after the go-ahead (about 13:30), for:
- the seeded website tests;
- `p2_payments.ps1`, if lunaris-payments changed;
- the bootstrap run;
- one bridge run against the mock with real rows (a news post, the online count).
Put every row back afterwards.

**Checks before you finish:**
- web crawl 0 problems (`scripts\web-crawl-test.ps1` on your 8080);
- `p5_security` and the bridge test green;
- every website test green (the seeded ones after the go-ahead);
- if `install.sh` changed: shellcheck clean and `deploy/tests/install-settings-check.ps1` green;
- every page checked at 1280 and 375 px.

**At the end:**
- PATCHES rows (MyAAC tables);
- the tracker: the Phase 5 row split into done and chat 2 rows, findings, a session-log row;
- memory notes;
- a short plain summary: done and tested, open and why, and what I need to decide or do (Discord server, captcha
  keys, art, domain and SMTP).

**Hard rules (as always):**
- No engine C++, no `.otbm` edits, no 15.13+ packets.
- If a datapack change turns out to be needed, it waits for the go-ahead. It goes into both `server/` and
  `deploy/server-overrides/` (`tools\copy-to-overrides.ps1`) with a PATCHES.md row.
- 🛑 before any download (captcha library, fonts, icons): tell me the source, files, size and licence. We host our
  own copies.
- Never copy RubinOT's, Aurera's, Gunzodus' or tibia.com's art, text or code: the model only.
- Never sign up for services, create the Discord server, post anything, or put real keys or webhook URLs in git or
  chat: I do those.
- Test accounts are in `setup/`: never print passwords. Read the database password from `server/config.lua`; never
  print it.
- MyAAC: plugin page bodies in a closure; in-page anchors with the page path (`<base href>`).
- Commit with `git commit -F` and a BOM-less UTF-8 message file, staging only your own files and hunks. After
  editing a file with mixed line endings, check `git diff --stat`.
- Website pages: scannable, icon-led, RubinOT's wiki and guide as the model, totals that add up, plain words, short
  lines.
- Anything not fixed on the spot goes into the tracker as a finding.
