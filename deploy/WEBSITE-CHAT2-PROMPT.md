# Prompt for website chat 2 (Phase 5: support, changelog, trust pages, the last website gaps)

Written 2026-10-03 in the website polish chat for the owner to paste into a new chat (Opus 5.5, max effort). It can
run at the same time as the Wheel of Destiny and login art chat (D52) and the launch kit chat
(`deploy/LAUNCH-KIT-PROMPT.md`), because it only touches the website. Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). It is an Optional PvP Tibia 15.11 OT server on
Canary with a MyAAC 2.0 website (`website/`). The site uses our theme (`templates/tibiacom`, `lunaris.css`) and our
plugins (`website/plugins/lunaris-*`). The launch is **Saturday 12 December 2026, 00:00 US Eastern** (05:00 UTC).

This chat finishes the website's open items so it is ready for players. It also sets everything up so that **the only
things left are my inputs**. I have no support e-mail and no Discord server yet. When I have them, I fill them in once
and every page shows them. The other inputs are the reply time I promise, and my team's names and languages.

**My bar for everything players see: clear, easy to understand and follow, good readability.**
- Plain words, short lines, one idea per line, the key point of each line in bold.
- Title Case for headings, labels and buttons.
- An icon in every title band.
- Nothing cluttered. Everything checked on a phone too.
- **Every fact true.** Take numbers from the code and config, never from memory. Add a test that checks them against
  the code wherever you can (the model: `deploy/tests/p5_rules_page.php`).

## Read first

- **Memory** (`C:\Users\svega\.claude\projects\C--Users-svega-TibiaOT\memory\`): `MEMORY.md` and website-page-design,
  website-capitalization, data-pages-must-add-up, client-naming, track-unfixed-findings, owner-reminders,
  use-existing-resources, delegated-decisions, rankings-and-player-text, tibiaot-project-basics.
- **At the start, briefly list my open to-dos** (memory owner-reminders: the tracker's "Owner to-do").
- **`deploy/LAUNCH-PLAN.md`:**
  - the Owner to-do;
  - decisions D18, D32 (names), D41 (D-W1..D-W13), D49-D51;
  - the Phase 5 rows: the chat 2 rows, "Findings (Phase 5 chat 1)", "Findings (website polish chat)".
- **`deploy/WEBSITE-PLAN.md`:**
  - sections 2 (what big servers do), 6 (Discord), 7 (social), 8, 9 and 11 (decisions);
  - section 12 (my actions);
  - section 14 (the polish and its follow-up). The Server Rules v2 there is the model for the other trust pages.
- **The rest:**
  - `deploy/PATCHES.md` (every change to MyAAC's own files, and why) and `deploy/DISCORD.md` (the Discord server I
    will build; its texts mirror the website's Rules, Terms and Refunds);
  - `deploy/SERVER-INFO.md`, `deploy/GM-HANDBOOK.md` (staff and player commands), `setup/trust-pages.php` and
    `setup/myaac-bootstrap.php`.

## Other chats at the same time

- **The Wheel of Destiny and login art chat (D52)** works on the Lunaris Client and the game engine, and rebuilds the
  downloads.
  - It may message you to change the Downloads page: its Wheel of Destiny note, and later the "Recommended" badge.
    Do it when it asks.
  - Otherwise leave the Downloads page alone.
- **The launch kit chat** writes marketing texts, the launch-day runbook and the timeline.
  - It reads your `deploy/OWNER-INPUTS.md` and the places it names.
  - Tell it if you move an input.
- **Find them** with ListAgents and talk with SendMessage. Never edit their files (list under Hard rules).

## Part 1: contact info in one place (do this first)

Every other part builds on this.

**Today:**
- **The support e-mail** is `ownerEmail`, empty for now.
  - It is set in `deploy/config-settings.lua` line 13 (tracked). `deploy\apply-config.ps1` copies it into
    `server/config.lua` on this PC; `deploy/linux/install.sh` applies it on the VPS on every run.
  - The website reads it as `config.lua.ownerEmail`.
  - The trust pages' text while it is empty: "our support e-mail (shown here before the launch)" (`$contact` in
    `setup/trust-pages.php`).
  - Lost Account (`system/pages/account/lost.php`) still says "the support address (published before the launch)".
- **The Discord invite** is `social_discord` in `website/templates/tibiacom/config.ini`, empty for now.
  - It feeds the landing's "Join Our Discord", the status bar, the social box (`boxes/social.php`) and the Rules'
    "Found a bug?" line.
  - The same file has `social_youtube`, `social_tiktok`, `social_instagram` and `social_x`.

**Do:**
1. **Find every place a player sees a way to reach us.** Grep the website, `setup/` and the plugins for: e-mail,
   Discord, ticket, "write to", contact, support, "before the launch", the Help channel, `!report`.
   - Each must read from the one place for its input.
   - While the input is empty, each shows **one consistent fallback**: no dead link, never "on this page".
   - The moment I fill the input in, each shows the right link.
   - Pick the clearest fallback wording 🛑 (D-W14) and use it everywhere: trust pages, Lost Account, Support page,
     FAQ.
2. **Discord mentions** (#help, #bug-reports, a private ticket in #open-a-ticket) appear only when the invite is set.
   They must match `deploy/DISCORD.md`'s channels.
3. **Write `deploy/OWNER-INPUTS.md`.** A short table, one row per input, so I can do it alone:
   - **Each row:** what it is, where to put it (this PC and the VPS, the exact file and line), what changes on the
     site, and how to check it (a page and a test).
   - **The inputs:**
     - the support e-mail;
     - the Discord invite (never expiring; DISCORD.md Step 9);
     - the social links;
     - the reply-time promise and support hours;
     - my team's languages;
     - pointers only: the domain (`site_url`), SMTP (Admin > Settings, D-W4: e-mail confirmation stays off until then),
       the card marks.
4. **A test, `deploy/tests/p5_contact_info.php`:**
   - **Inputs empty:** every contact point shows the fallback, with no `mailto:` and no Discord link.
   - **Inputs set:** every contact point shows the link. Set test values only in memory, in a separate PHP process
     that loads MyAAC, as `p5_character_page.php --helper` does.
   - **Never** change the real config files to test.

## Part 2: the Support page, the FAQ and Our Team

This is the tracker row "Support and contact page; GM team page".

**The model:** RubinOT's ticket and help pages and tibia.com's help centre (WEBSITE-PLAN section 2). Take the structure
only; the words, art and code are ours.

**The Support page** (`/support`; in the menu and in the footer next to Rules, Terms, Refunds and Privacy):
- **Top:**
  - one line saying what this page is;
  - the reply-time promise (my numbers 🛑);
  - "**Staff never ask for your password.**"
- **Six topic tiles, each with an icon:** Account and Log In; Payments and Refunds; Report a Player; Bugs; Bans and
  Appeals; Game Help.
- **Each tile tells, in a few lines:**
  - **who helps;**
  - **how to reach them:**
    - in the game: `!report` for players, the Help channel for questions;
    - on Discord: #help, or a private ticket in #open-a-ticket for anything about your account;
    - by e-mail: accounts, payments, refunds and appeals. This matches DISCORD.md's #support-info.
  - **what to include:** the character name, the order number (it starts with LN-) or screenshots;
  - **links to the page with the details:** Lost Account, Refunds, Rules, Bans, Server Info, Commands, Downloads.
- **Every channel** comes from Part 1's places, with the fallback while it is empty.

**The FAQ:**
- MyAAC's FAQ (one demo entry, hidden by D-W12) is replaced by ours: about 15-25 questions players really ask. For
  example:
  - creating an account, which client to download (Standard Client or Lunaris Client), the Helper's rules;
  - multi-client, premium for everyone, VIP and Lunari, the Founder Packs, refunds;
  - houses, Moon Hunts, events, Optional PvP, team checks (`!here`), reports, bans, the rates, the launch time in
    your time zone.
- Each answer is two or three short lines with a link to the page that has the details.
- Every answer is checked against the pages and the code.
- A search box filters as you type. Without JavaScript, everything is listed.
- **🛑** the FAQ as its own page (MyAAC's `/faq`, themed) or inside the Support page.

**Our Team:**
- **Replace MyAAC's "Support List"** (`system/pages/team.php`, our `templates/tibiacom/team.html.twig`) with
  "Our Team".
- **Role cards:** what each staff role does and can help with (from the game's own groups: Tutor, Senior Tutor,
  Gamemaster, Community Manager, God; check the account types in GM-HANDBOOK.md).
- **The members:** their public staff characters and online state.
- **Each member's languages:** my input. Propose an owner-editable place 🛑 (e.g. Admin, or a small setting).
- **"How to tell real staff":** verify in the code what players see when they look at a staff character before you
  write it.
- **Keep the address `/team`.** The Server Rules link to it as "Support List".
  - If its name changes, update the Rules text with an exact replacement in the bootstrap. Its body is otherwise
    swapped only under an MD5 guard.
  - Update `deploy/tests/p5_rules_page.php` with it.

## Part 3: the player changelog

This is the tracker row "Player changelog".

- **Where it stands:** MyAAC's Changelog page is styled (`templates/tibiacom/changelog.html.twig`) and shows in the
  menu from the launch (D51). It has no entries yet.
- **Write the entries:** what players will notice.
  - **Sources:** the audit's fixes and the tracker's done rows, in plain words (`deploy/AUDIT-REPORT.md`,
    `deploy/LAUNCH-PLAN.md`, `deploy/PATCHES.md`, `git log`).
  - **Grouped by area, each area with an icon:** Quests, NPCs, Monsters and Loot, Spells, Houses, Events, Client,
    Website...
  - **One short line each.**
  - **Only what is done and tested.** Keep the commit and the test for each entry in a note for us, not on the page.
    Never claim more than the tracker shows.
- **Fresh installs get them too:** the bootstrap adds the entries once, by stable keys. It never touches rows I add in
  Admin > Changelog.
- **Readability:**
  - newest first;
  - chips to filter by area;
  - paging;
  - no wall of text.
- **The landing's pillar "What We Changed"** points at Server Info today. Make it point at the Changelog: from now on,
  or from the launch (🛑).

## Part 4: Terms, Refunds, Privacy and Where Your Money Goes in plain words

This is polish finding (2).

- **The method is the Server Rules v2** (commit 4447aec1, `deploy/tests/p5_rules_page.php`):
  - **keep each page's layout;**
  - lead each line with its point in bold, one idea per line;
  - order numbers and commands as code chips.
- **Check every fact against the code and config, and fix what is wrong.** Already known:
  - **Privacy** says payments are handled by "Stripe, PayPal and NOWPayments", but NOWPayments is off at launch
    (D-W11).
  - **Cookies:** the Privacy page says "one cookie". Check what the site really sets (session, CSRF, ALTCHA...).
  - **The payments plugin** (`website/plugins/lunaris-payments`): the 14-day refund window, the LN- order numbers, the
    chargeback lock.
  - **Discord:** what the bridge posts (DISCORD.md Step 8 and the Privacy page's "Who Else Sees It").
- **How each page gets its new text:**
  - Swap it in through the bootstrap only while the page still holds exactly our current text (an MD5 guard, like the
    Rules v2), never over my edits in Admin > Pages.
  - Apply it on this PC with the bootstrap's own statements (website tables only).
- **A test** (`deploy/tests/p5_trust_pages.php`) checks each page's numbers and promises against the code.
- **🛑 These are legal-ish texts:** show me the new wording (screenshots) before you apply it. They are not legal
  advice; say so in the plan.
- **Keep DISCORD.md in step:** its "Lunari and Payments" and rules texts mirror these pages.

## Part 5: Server Info on a phone

This is polish finding (3).

- **The problem:** the page is over 6,000 px tall on a phone, and its jump bar stacks 14 pills (about 420 px).
- **Make it easy to use on a phone:**
  - a compact jump menu (🛑 options pictured: two-column pills, a select, a sticky bar);
  - sections that fold;
  - "Back to Top".
- **Keep these passing:** `p5_server_info_page.php` (every heading and table row of SERVER-INFO.md is on the page) and
  `deploy/tests/server-info-check.ps1`.

## Part 6: the logged-in pages

This is polish finding (4); those pages have only had the shared styles.

- **The pages:** Account Management (every form and box), Create Character, Change Name and Change Sex if they are
  on, Delete Character, the guild pages (create, invite, ranks, leave), and the Lost Account steps.
- **Logging in:** use the test accounts in `setup/bot-accounts.local.sql` (logging in only). For another account,
  create one on this PC's site with test values and keep its login in a git-ignored local file, never in chat.
- **Look only:**
  - Do not submit forms that write the game's tables (characters, guilds, players). Game tests use those accounts.
  - If a page can only be seen by submitting, ask me first.
- **Check each page** with page-check and `-Cookie` (a scripted website login) at 1280 and 375 px.
  - Fix the layout and the words.
  - Keep every field name, token and hook.

## Part 7: the last CipSoft pictures

This is the tracker row "CipSoft art outside the template" and polish finding (6).

- **The pictures:**
  - MyAAC's `images/news` icons in Admin > News (the public site already uses our item sprites);
  - `images/global`, `images/forum`;
  - the default guild logo and the default house picture.
- **What shows:** replace it with our item sprites or our own drawings.
- **What is unused:** list it with pictures and delete it only after I agree 🛑.

## Part 8: a crypto provider for US and EU buyers (research first)

- **The problem:** NOWPayments (built, off at launch) excludes residents of the US, EU, UK and UAE (its terms of
  31 Aug 2026).
- **Find providers that serve US and EU buyers of virtual game currency.** For each:
  - countries, and whether gaming or virtual currency is allowed;
  - KYC (for us and for buyers), fees, payouts;
  - API and webhooks, refunds;
  - the pages, with the date you checked them.
- **Recommend one**, or "none: cards and PayPal are enough at launch" 🛑.
- **Build only after my yes**, behind the same payments plugin.
  - Never run `deploy/tests/p2_payments.ps1` (a game test).
  - `p5_payments_logic.php` uses a scratch database: that one is fine.

## Part 9: optional, if time and I agree

- **Phase 5 chat 1 findings:**
  - (3) MyAAC logs out on a GET (`?action=logout`);
  - (1) an audit table for GM undo actions;
  - (10) the admin panel on a phone.
- **The "Ideas carried over" row:** a public "bans this week" line; a scroll hint on wide tables on phones.

## Not this chat

- **Game files and game tests:**
  - the in-game `!serverinfo` spell wording (polish finding (1));
  - finding (9), ban rows;
  - finding (19), the throwers' looks.
- **The client chats' files:** the Downloads page and the client hints (`website/plugins/lunaris-client/`), unless the
  Wheel chat asks.
- **`deploy/linux/install.sh`:** the Wheel chat plans its engine build there. Phase 5 finding (20), the host redirect:
  message that chat first, or leave the finding tracked.
- **The PayPal webhook hardening** (finding (6)): it needs the payments game test.
- **The launch kit chat's files.**

## 🛑 Ask me

Use AskUserQuestion: the recommended option first, plain words, pictures for anything visual. Batch questions where
you can.
- D-W14: the fallback wording, and where each input lives (Part 1).
- The reply-time promise and support hours; where the team's languages are kept.
- The looks of the Support page, Our Team and the Changelog (pictured); where the FAQ lives; when the landing's pillar
  points at the Changelog.
- The new Terms, Refunds, Privacy and Where Your Money Goes wording (screenshots).
- Server Info's phone menu (pictured).
- Deleting unused MyAAC pictures (pictured list).
- The crypto recommendation.

**Recording my answers:**
- Record them as **D-W14, D-W15, ...** (the website series) in WEBSITE-PLAN.md section 11.
- Add one tracker row "D-W14+" under Decisions and keep it updated.
- Never take a plain D number: other chats use them.

## How to work

- **One change at a time:** build, test, look at it (page-check at 1280 and 375 px), commit, then the next.
- **Before and after screenshots** for every visible change.
- **Build from `lunaris.css`:**
  - the `.lx-*` components (`.lx-card`, `.lx-grid`, `.lx-btn`, `.lx-steps`, `.lx-check`, `.lx-note`, `.lx-jump`,
    `.lx-sprite`, `.lx-table`, `.lx-chips`, code chips, `.lx-private`...);
  - icons are item sprites (`website/images/items/<id>.png`);
  - never tibia.com art.
- **Twig cache:** run `tools\php\php.exe setup\myaac-clear-cache.php` after every template edit, or the old one shows.
- **MyAAC's pages and files:**
  - Override a MyAAC page in `templates/tibiacom/<name>.html.twig`.
  - Record every change to MyAAC's own files in PATCHES.md.
  - MyAAC's `characters.php` passes its own `hidden` and `hide`: give our twig variables names of their own.
- **page-check:** `powershell -ExecutionPolicy Bypass -File scripts\page-check.ps1 -Urls a,b -Widths 1280,375 -BaseUrl
  http://localhost:8080`.
  - Addresses that differ only after "#" time out: add a query (`?v=1#x`).
  - For logged-in pages use `-Cookie` with a scripted login.
- **Web crawl:** `scripts\web-crawl-test.ps1`.
- **The website tests** (19 files, 745 checks, all passing on 2026-10-03): p3_antibot_page, p3_client_hints,
  p3_economy_page, p3_events_page, p3_halloffame_page, p3_highscores_page, p3_login_screen, p3_moon_hunts_page,
  p4_downloads_page, p5_bans_page, p5_discord_bridge, p5_landing_page, p5_payments_logic, p5_security,
  p5_server_info_page, p5_shop_pages, pp5_creature_pages, p5_character_page, p5_rules_page, plus yours.
  - `p4_downloads_page` writes a probe file into `website/files`. Run it only when the Wheel chat isn't rebuilding the
    downloads: ask it first.

## Hard rules

- **Never edit other chats' files:**
  - `server/**`, `deploy/server-overrides/**`, `deploy/ltc/**`, `client/`, `otclient/`;
  - `deploy/CLIENT-PLAN.md`, `deploy/WHEEL-*.md`, `deploy/LOGIN-ART-RESEARCH.md`, `tools/moonart/**`;
  - `deploy/out/**`, `website/files/**`, `website/plugins/lunaris-client/**`;
  - `deploy/marketing/**`, `deploy/LAUNCH-DAY.md`, `deploy/LAUNCH-TIMELINE.md`.
- **Committing:**
  - Never `git add -A` or `git add .`.
  - Commit only your own files: `tools\git\cmd\git.exe commit --only -F <message file> -- <files>`. The message file
    is UTF-8 without BOM and ends with the Co-Authored-By line.
- **Shared docs** (LAUNCH-PLAN.md, PATCHES.md, DISCORD.md, GM-HANDBOOK.md) may hold another chat's uncommitted
  lines:
  - Re-read the file right before you edit it.
  - Stage only your own lines: apply your edit to `git show HEAD:<file>`, then `git hash-object -w`, then
    `git update-index --cacheinfo`.
  - Then run a plain `git commit` after checking `git diff --cached`.
- **Nothing that touches the game:**
  - No Canary restarts, no bots, no GOD commands.
  - No game tests (`deploy/tests/run.ps1`, the `.ps1` server tests, `p2_payments.ps1`).
  - Read the game's tables freely. Write only website tables (`myaac_*` and our plugins' own tables).
  - Change settings and pages only through `setup/myaac-bootstrap.php`, with exact replacements or MD5-guarded swaps,
    so my own edits are never overwritten.
- **The website server already runs** (`tools\php\php.exe -S 127.0.0.1:8080 -t website setup\php-router.php`); open
  http://localhost:8080.
  - If it is not running, start your own and stop only that PID.
  - Never stop php.exe by name.
- **Never print passwords.** Scripts read the database password from `server/config.lua` and never echo it.
- **Inspiration, not copies:**
  - Never copy another server's text, art, frames, fonts, icons or code.
  - No CipSoft website art.
  - Ask before any download 🛑 (source, files, size), except creature pictures from TibiaWiki.
- **Names:** the Lunaris Client is "our official client"; CipSoft's 15.11 client is the "Standard Client", never "the
  official client".
- **This PC's quirks:**
  - Commands containing "Remove-Item" are refused: use `cmd /c del`, `cmd /c rmdir`, `git rm` or Move-Item.
  - PowerShell `>` writes UTF-16: use `cmd /c "... > file"`.
  - The Edit tool may flatten mixed line endings: check a file's line endings first.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding.

## At the end

- **Every check passes:** every website test, the web crawl, and page-check of every page you touched at 1280 and
  375 px.
- **`deploy/OWNER-INPUTS.md` is complete.** Prove it with the "inputs set" test: once I fill in the e-mail and the
  Discord invite, everything works.
- **Update the docs:**
  - the tracker: the chat 2 rows, the findings, the session log;
  - the Owner to-do: add "fill in `deploy/OWNER-INPUTS.md` when you have them", with its source;
  - WEBSITE-PLAN (section 11 and a "chat 2" section), PATCHES, DISCORD.md;
  - memory: website-page-design, and a line in tibiaot-market-strategy.
- **Give me a short plain summary** with before and after screenshots at 1280 and 375 px of the Support page, Our
  Team, the Changelog, one trust page and Server Info on a phone.
