# Prompt for the launch kit chat (Phase 7: marketing copy, launch day, timeline)

Written 2026-10-03 in the website polish chat for the owner to paste into a new chat (Opus 5.5, max effort). It can
run at the same time as the Wheel of Destiny and login art chat (D52) and website chat 2
(`deploy/WEBSITE-CHAT2-PROMPT.md`): it writes documents and small scripts only. It changes no website code and writes
nothing to the database. Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): an Optional PvP Tibia 15.11 OT server on Canary,
on the real map, with our own website and our own client (the Lunaris Client, "our official client"; CipSoft's 15.11
client is the "Standard Client"). The launch is **Saturday 12 December 2026, 00:00 US Eastern** (05:00 UTC).

This chat prepares everything we need to announce the server, run the beta and open:
- the texts for the server lists, Discord, the website's news and social media;
- the banners;
- an ads plan;
- the launch-day runbook;
- a dated timeline.

When it is done, **the only things left are my inputs**: the support e-mail, the Discord invite, the website address,
the social accounts, the dates I approve and the ads I buy. **One command** then fills my inputs into every text.

**My bar for everything players read: clear, easy to understand and follow, good readability.**
- Plain words, short lines, the key point first, Title Case in headings.
- Exciting but honest; no cheesy taglines (memory website-capitalization).
- **Every fact true.** Take numbers from SERVER-INFO.md, the config and the tracker, checked by a script, never from
  memory.
- **Never promise anything the game doesn't do.**

## Read first

- **Memory** (`C:\Users\svega\.claude\projects\C--Users-svega-TibiaOT\memory\`): `MEMORY.md` and:
  - tibiaot-market-strategy (the research: otservlist's numbers, the competitors, the budget);
  - website-capitalization, client-naming, data-pages-must-add-up, ingame-text-style (for any in-game text);
  - track-unfixed-findings, owner-reminders, use-existing-resources, delegated-decisions.
- **At the start, briefly list my open to-dos** (memory owner-reminders: the tracker's "Owner to-do").
- **`deploy/LAUNCH-PLAN.md`:**
  - decisions D1 (the name), D4 (Portuguese and Spanish later), D8 (the date, the budget, T-6/T-4/T-2), D18 (rules),
    D32 (client names), D38 (livestream bonus) and D41 (D-W5 Discord, D-W7 social, D-W8 landing);
  - the Phase 6, 7 and 8 rows;
  - **every note that says "LAUNCH-DAY", "launch day", "at the launch", "launch week" or "beta", in any row** (grep
    them all);
  - Phase 5 chat 1's findings (11) and (12): others' world names, and Gunzodus opening a new world on 31 Oct, our
    announcement date.
- **The facts:** `deploy/SERVER-INFO.md` (rates and features, the source for every text).
- **`deploy/DISCORD.md`:** the channels, roles, texts and placeholders `[website]` and `[support e-mail]`.
- **The other plans:**
  - `deploy/WEBSITE-PLAN.md` sections 6-8 and 12;
  - `deploy/EVENT-CALENDAR.md`, `deploy/GM-HANDBOOK.md`;
  - `deploy/OWNER-INPUTS.md` (written by website chat 2; it may not exist yet).
- **The website, read only, at http://localhost:8080:** the landing, Server Info, VIP, Founder Packs, Buy Lunari,
  Moon Hunts, Hall of Fame, Events, Livestreams, Downloads, the Rules.

## Other chats at the same time

- **The Wheel of Destiny and login art chat (D52):** the client, the engine and the client's art.
- **Website chat 2:** the website, the Support page, the trust pages, `deploy/OWNER-INPUTS.md`, and DISCORD.md's
  texts.
- **You write only:**
  - `deploy/marketing/**`, `deploy/LAUNCH-DAY.md`, `deploy/LAUNCH-TIMELINE.md`;
  - your own rows in the tracker.
- **If something is wrong** on the website, in DISCORD.md or in the game, message the chat that owns it (ListAgents,
  then SendMessage) or add a tracker finding. Don't fix it yourself.

## Part 1: the facts sheet (first, because every text quotes it)

- **`deploy/marketing/FACTS.md`:** every fact the texts use, each with its source (file and line, or page). It covers:
  - the name and tagline ("Real map. Fair play. No wipes.", D-W2), the world type;
  - the clients: Standard Client, Lunaris Client, Android;
  - the rates and stages, premium for everyone;
  - VIP perks and prices, the Founder Packs and when their sale ends;
  - Moon Hunts, the Hall of Fame, the events;
  - the Helper's rules, multi-client (2), livestreams (+5%), no wipes after the launch.
- **The launch moment in each time zone** our players live in: US Eastern, US Pacific, Brazil (São Paulo), Mexico
  City, Poland, the UK and Portugal, Germany.
  - Compute them with PHP's DateTimeZone, never by hand.
  - Discord's timestamp is `<t:1797051600:F>`, as in DISCORD.md.
- **`deploy/marketing/check-facts.php`:** checks those numbers against their sources (config, SERVER-INFO.md, the
  payment offers, the landing's launch time), so a changed rate shows up.
  - Plain PHP, read only.
  - It never prints the database password; read config values from `deploy/config-settings.lua` where you can.

## Part 2: the server lists

- **Research the lists our players use.** otservlist.org first (the memory's numbers: Brazil 48%, Poland 16%, US 13%,
  Mexico 7%). Then the others that matter for 15.x real-map servers in those countries, and OTLand's advertising
  board.
- **For each list:**
  - the rules (what is allowed, tags, required fields, how votes, countdowns and highlights work);
  - banner sizes and formats;
  - prices, with the page and the date you checked. Re-check D8's numbers: a 5-day otservlist countdown about €450 at
    €90 a day, a first-month highlight and featured slot about €115.
- **Our listing for each list:** name, short line, long description, tags and links. The long description covers the
  rates, the features, what sets us apart and the launch time. English first; Portuguese (Brazil) and Spanish only if
  I agree 🛑 (D4 keeps the website English for now).
- **Banners in the sizes the lists need, from our own art:**
  - **Our art:** the night scene, the moon, the share picture `website/templates/tibiacom/images/lunaris/share.png`.
  - **The fonts:** Marcellus SC and Uncial Antiqua (`website/templates/tibiacom/*.ttf`, OFL).
  - **Your own script** in `deploy/marketing/banners/`: HTML rendered by headless Edge, the way
    `tools/moonart/share.html` is. Don't edit `tools/moonart`: the Wheel chat may use it.
  - **An animated countdown banner** if a list takes one.
  - Show me the banners as pictures 🛑.
- **`deploy/marketing/ADS-PLAN.md`:** what to buy, where, when, and what it costs (dated). I approve 🛑 and I pay.
  Never buy, sign up or post anything yourself.

## Part 3: Discord announcements

- **The texts for #announcements and #events, for every step of the timeline:**
  - the announcement (T-6 weeks), T-4, T-2, the beta;
  - every day of the last week;
  - launch day: the countdown, "We Are Live", the first hours;
  - the first week: events, the first Hall of Fame records.
- **Each text:**
  - Discord-sized: under 2,000 characters, headings and bullets.
  - DISCORD.md's placeholders `[website]` and `[support e-mail]`, plus `[invite]` where needed.
- **They must agree with DISCORD.md's channels and rules.** Don't edit DISCORD.md (website chat 2 keeps it in step
  with the website); tell that chat if something there is wrong.
- **A short message inviting OT streamers and creators** (the Livestreams page, the Content Creator role). Promise
  only what exists.

## Part 4: the website's news drafts

- **The news posts for the same steps,** as Markdown drafts in `deploy/marketing/news/`, each with:
  - a title;
  - a category: General, Community, Updates, Events or Technical;
  - a short body in our style;
  - one picture idea.
- **How the site uses them:**
  - From the launch, the website shows the news first (D51).
  - The Discord bridge posts each news item to #announcements (D-W6). Write them with that in mind.
- **Don't add them to the database.** I (or a website chat) publish them in Admin > News on the dates in the timeline.

## Part 5: social media

- **The accounts (D-W7):** Discord is the hub, YouTube (trailer, guides) and TikTok (short clips) come at the
  announcement; Instagram and X later.
- **Write:**
  - the profile texts (bio, links);
  - the first 10 posts for each account;
  - a trailer script with a shot list of what I capture in the game with the Lunaris Client;
  - 10 short-clip ideas, each with its caption and hashtags.
- **A creator kit:**
  - the fact sheet;
  - the logo and the moon;
  - which screenshots to take;
  - the rules for streaming (`!livestream`).
- **Research** what works for OT servers (structure only; never copy).

## Part 6: the launch-day runbook (`deploy/LAUNCH-DAY.md`)

- **Hour by hour,** from the day before to 72 hours after the launch.
  - **Each step says:** who does it (me, a GM, a chat), the exact command or page, how to check it worked, and what to
    do if it fails.
  - **Easy to follow under pressure:** numbered steps with checkboxes.
- **Collect every launch-day item already in the tracker, citing its row.** At least:
  - **Clean-up:**
    - wipe the test characters and "Test Guild";
    - purge `lunaris_payments.sandbox = 1` rows; never run the public site in sandbox mode;
    - empty the Hall of Fame (the SQL in Phase 3 chat 3 finding (1));
    - start #deaths fresh if beta deaths reached Discord.
  - **Settings:**
    - tune `AntiBot.settings` and `Economy.settings` from the beta (Phase 3 chat 2 finding (2));
    - Discord verification High in launch week (DISCORD.md);
    - the five places that hold the launch moment must agree (WEBSITE-PLAN section 8).
  - **The VPS:**
    - after plugin changes, clear MyAAC's route cache (Phase 3 chat 1 finding (1));
    - the host redirect (Phase 5 finding (20)).
  - **What happens by itself at the launch:**
    - the Founder Packs are delivered;
    - the website shows the news first and the Changelog in its menu (D51).
- **🛑 Whether the beta's characters are wiped at the launch or kept.** The Terms say "The beta before the launch may be
  reset".
- **Check every SQL statement against the schema with read-only queries** (count what it would touch). Never run
  anything that writes.
- **Problems:**
  - the cases: downtime, a crash, a rollback, a queue, a DDoS, a payment provider down, a bug that copies items;
  - for each: who decides, the message templates (Discord, website news, an in-game broadcast) and the GM commands
    (GM-HANDBOOK.md).
- **The first week:** the daily checks (anti-bot review, economy, Hall of Fame, tickets) and the first events
  (EVENT-CALENDAR.md).

## Part 7: the timeline (`deploy/LAUNCH-TIMELINE.md`)

- **Dated, from today (3 Oct 2026) to four weeks after the launch:**
  - **D8's milestones:**
    - T-6, 31 Oct: the announcement. Gunzodus opens a new world that day: 🛑 keep the date or move it.
    - T-4: 14 Nov.
    - T-2: 28 Nov.
  - **The closed beta and the stress-test weekend:** propose dates 🛑.
- **Work backwards from each step:** what must exist by then.
  - For the announcement: the website on its domain, the Discord server, the social accounts.
  - For the beta: the VPS and the downloads on the domain.
  - Take these from the tracker:
    - the Phase 5 sign-off, the Phase 6 host purchase and VPS setup, the load tests, the upstream sync by 31 Oct;
    - the Wheel chat's work;
    - my to-dos.
  - **Flag anything that can't make its date.**
- **The marketing steps** (lists, ads, Discord, social, news), launch day, and the first month (Phase 8: the weekly
  rhythm, adding the event calendar's next month).
- **A checklist I can tick,** with who does each item.

## Part 8: one command fills in my inputs

- **Every text uses placeholders:** `[website]`, `[support e-mail]`, `[invite]`, `[youtube]`, `[tiktok]`, ...
- **`deploy/marketing/fill.php`:**
  - **Where it reads my inputs:** from the same places the website reads them, as `deploy/OWNER-INPUTS.md` lists them.
    Today:
    - the support e-mail: `ownerEmail` in `deploy/config-settings.lua`;
    - the invite and the social links: `website/templates/tibiacom/config.ini`;
    - the website address: an argument, until the domain exists.
  - **Never ask me to type the same input twice.**
  - **What it writes:** ready-to-paste copies in `deploy/marketing/out/`, plus DISCORD.md's code blocks filled in
    (read DISCORD.md, never edit it).
  - **What it reports:** every placeholder still empty.
- **Decide 🛑 whether `out/` is committed or git-ignored.**

## 🛑 Ask me

Use AskUserQuestion: the recommended option first, plain words, pictures for anything visual. Batch questions where
you can.
- The languages of the listings and posts.
- The banners (pictured) and the ads plan (what, where, when, cost).
- The announcement date (31 Oct, the same day as Gunzodus' new world) and the beta and stress-test dates.
- Whether the beta's characters are wiped at the launch.
- Anything in the runbook only I can decide.

**Recording my answers:**
- Record them as **D-L1, D-L2, ...** (the launch series) in `deploy/marketing/README.md`.
- Add one tracker row "D-L1+" under Decisions.
- Never take a plain D number: other chats use them.

## How to work

- **The order:** the facts first, then the texts, then the runbook and the timeline. Show me drafts as you go.
- **`deploy/marketing/README.md`** says what is where, in what order to use it, and how to fill in my inputs.
- **Research:** use web search for current facts (list rules, prices), and keep the links and dates in the files.

## Hard rules

- **Write only your files:**
  - `deploy/marketing/**`, `deploy/LAUNCH-DAY.md`, `deploy/LAUNCH-TIMELINE.md`, and your own tracker lines;
  - no website code, no game files, nothing in another chat's area.
  - **The other chats' areas:** `website/**`, `setup/**`, `server/**`, `deploy/server-overrides/**`, `deploy/ltc/**`,
    `client/`, `otclient/`, `tools/moonart/**`, `deploy/out/**`, DISCORD.md, WEBSITE-PLAN.md, OWNER-INPUTS.md,
    CLIENT-PLAN.md, `deploy/WHEEL-*.md`.
- **The database:** nothing written. Read-only queries only, to check the runbook's SQL.
- **Nothing that touches the game:** no Canary restarts, no bots, no GOD commands, no game tests.
- **Nothing outside this PC:**
  - Never post, sign up, buy or send anything anywhere: everything stays a draft for me.
  - Ask before any download 🛑 (source, files, size). The fonts and our art are already here.
- **Committing:**
  - Never `git add -A` or `git add .`.
  - Commit only your files: `tools\git\cmd\git.exe commit --only -F <message file> -- <files>`. The message file is
    UTF-8 without BOM and ends with the Co-Authored-By line.
- **LAUNCH-PLAN.md** may hold other chats' uncommitted lines:
  - Re-read it right before you edit it.
  - Stage only your own lines: apply your edit to `git show HEAD:<file>`, then `git hash-object -w`, then
    `git update-index --cacheinfo`.
  - Then run a plain `git commit` after checking `git diff --cached`.
- **Never print passwords.** Scripts that need the database read its password from `server/config.lua` and never
  echo it.
- **Inspiration, not copies:**
  - Never copy another server's text, art, banners or videos.
  - No CipSoft art or logos.
  - No "Tibia" in our names. Where a full description is given, say we are not affiliated with CipSoft GmbH (as the
    website's footer does).
- **Names:** the Lunaris Client is "our official client"; CipSoft's 15.11 client is the "Standard Client".
- **This PC's quirks:**
  - Commands containing "Remove-Item" are refused: use `cmd /c del`, `cmd /c rmdir`, `git rm` or Move-Item.
  - PowerShell `>` writes UTF-16: use `cmd /c "... > file"`.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding.

## At the end

- **Every file is in place,** `check-facts.php` passes, and `fill.php` runs, listing only my missing inputs.
- **The tracker:**
  - the Phase 7 rows "Timeline checklist (owner-dated)" and "`deploy/marketing/` copy, `deploy/LAUNCH-DAY.md`";
  - the session log;
  - the Owner to-do: the dates to confirm and the ads to buy, with their sources.
- **Memory:** a line in tibiaot-market-strategy.
- **Give me a short plain summary:**
  - what is ready;
  - what needs my inputs or decisions;
  - the banners as pictures;
  - the timeline's next three dates.
