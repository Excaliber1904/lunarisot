# Prompt for the website polish chat (Phase 5: RubinOT-level polish and the character page)

Written 2026-10-02 in the Phase 5 website chat for the owner to paste into a new chat (Opus 5.5, max effort).
Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): an Optional PvP server on Canary 3.6.1 (client
15.11) with a MyAAC 2.0 website, opening Sat 12 Dec 2026. This chat has one job, **website only**: make the site look
as polished and modern as RubinOT's (rubinot.com.br, our model server) while keeping our own identity, rebuild the
character page, give the home page a News Ticker and News section like RubinOT's, and replace the background with a
detailed, anime-style moonlit scene.

My words (2026-10-02): "I love our layout but for example Rubin ot's website have like a nice header design around its
edges and what should be centered is centered. ... We need to use modern designs like they do. ... I also want
character screen to display mounts like theirs do and the actual animated character to have its own box properly
implemented so it's not just floating where it currently is."

**Read first:** `deploy/WEBSITE-PLAN.md` (D-W1..D-W13 = D41: theme "Moonlit Parchment" D-W1, tagline D-W2, phone
layer D-W10, no outside requests D-W13; the RubinOT notes), `deploy/LAUNCH-PLAN.md` (Phase 5 rows, the Phase 5
findings, Owner to-do), `deploy/PATCHES.md` (section "MyAAC (website)": every patched core file and why) and the
memory notes website-page-design, website-capitalization, data-pages-must-add-up, rankings-and-player-text,
use-existing-resources, track-unfixed-findings, delegated-decisions and owner-reminders. At every 🛑 ask me with
AskUserQuestion, recommended option first, in plain words. One commit per change, every change tested, quality over
speed. Use subagents where they save time (the RubinOT study, the page audit, checking pages).

## Do not interfere with the other chats (hard rules)

- Other chats run at the same time: the **client chat** (`deploy/ltc/**`, `deploy/CLIENT-PLAN.md`,
  `deploy/tests/p4_otc_*`, `client/`, `otclient/`) and **tibiaot-ae** (I am playtesting An Ancient Feud on the live
  local server). Never edit their files. Never `git add -A` or `git add .`: stage only your own files
  (`git commit --only -- <files>`; for a shared doc such as LAUNCH-PLAN.md or PATCHES.md with another chat's
  uncommitted hunks, stage only yours with hash-object/update-index). Re-read a shared doc right before editing it.
  Commit with `tools\git\cmd\git.exe commit -F <file>` (UTF-8 without BOM).
- **No Canary restarts, no bots, no GOD commands, no game tests** (not `deploy\tests\p2_payments.ps1`, not
  `deploy\tests\run.ps1`). Read the game's tables freely; write only website tables (`myaac_*`), and settings only
  through `setup/myaac-bootstrap.php` (exact replacements, so my own edits are never overwritten).
- The website server is already running (`tools\php\php.exe -S 127.0.0.1:8080 -t website setup\php-router.php`).
  Open it as **http://localhost:8080** (pictures use the `site_url` host; under 127.0.0.1 the CSP blocks them). If it
  is not running, start your own and stop only that PID. Never stop php.exe by name.
- Never print passwords (scripts read the database password from `server/config.lua`; never echo it).
- **Inspiration, not copies:** never copy RubinOT's art, frames, fonts, icons or code, and no CipSoft website art
  (tibia.com frames and buttons). Every frame, ornament and icon is ours: CSS, small inline SVG, or pictures our own
  tools draw from the 15.11 client (as today). Ask before any download (🛑), except creature pictures from TibiaWiki
  (use-existing-resources).

## What exists today (build on it, don't rebuild it)

- **Theme:** `website/templates/tibiacom/` (MyAAC's template with our HTML) and `lunaris.css`: part 1 tokens `--lx-*`
  and components (`.lx-panel`, side boxes `.lx-sbox` with `.lx-sbox__head`, `.lx-box`, `.lx-card`, `.lx-grid`,
  `.lx-btn` with `--gold` for the main action, `.lx-steps`, `.lx-check`, `.lx-note`, `.lx-jump`, `.lx-table`,
  `.lx-sprite`); part 2 the phone layer up to 800 px (one column, sticky top bar, Menu button). Display font Uncial
  Antiqua (SIL OFL, in the template). The stylesheet link carries `?v=<file time>`. Three columns: menu left, content,
  boxes right (Players Online, Today's Boosted with a centred title, Top Levels, Join in 3 Steps, Founder Packs).
- **Pages:** landing (plugin lunaris-site: countdown, Join in 3 Steps, pillars, At a Glance), Server Info, creatures
  (`system/pages/monsters.php`: Show 50/100/200/300/All, all pictures animated), Moon Hunts, Hall of Fame,
  Highscores (plugin lunaris-rankings), Event Schedule and the Today's Boosted box (plugin lunaris-events,
  `templates/tibiacom/boxes/events.php`), shop pages (plugin lunaris-payments: VIP, Founder Packs, Buy Lunari),
  Downloads (lunaris-client), and MyAAC's own pages (characters, guilds, houses, online, last kills, bans, account
  pages) through `system/templates/*.html.twig`.
- **Pictures:** creatures `tibiaot_creature_image()` (`images/monsters/animated/`, 1,610 creatures, 1,573 animated,
  37 objects that are one frame in the game too); outfits and mounts `tibiaot_outfit_url($type, $addons, $head, $body,
  $legs, $feet, $trim)`: our `/outfit` (`plugins/lunaris-site/lib/Outfit.php`) draws a look once from the client
  with `tools/creatureimages` (Go; build with `tools\go\bin\go.exe`, `GOFLAGS=-mod=mod GOPROXY=off`), animated, into
  `images/outfits/` (`$trim = true` for icons; the full 64x64 picture for places that position it). Items
  `images/items/<id>.png`; store pictures `images/store/64/`. No outside picture hosts: the CSP's img-src is
  `'self' data:` (plugin lunaris-security). Keep it that way.
- **The character page today:** `system/pages/characters.php` + `system/templates/characters.html.twig` (MyAAC's,
  patched): the outfit is an absolutely positioned picture floating in a circle over the Character Information table
  (`margin-left:376px`); equipment slots; skills; deaths; account information; the account's characters; our own
  boxes added by `plugins/lunaris-rankings/hooks/character.php` (Hall of Fame, Moon Hunts).

## Part 1: study RubinOT, audit our site, pick a direction (🛑 before the rollout)

1. **Study RubinOT** at 1280 and 375 px: home/news, a character page, a Char Bazaar auction (its "Cosmetics" tab shows
   outfits and mounts as framed tiles; the character sits in its own framed square next to the item slots), the
   highscores, the side boxes (Boosted, Discord, Wiki), the left menu and the top strip (Discord, Instagram,
   Download, players online, language flags) under the centred logo. Decline cookie banners with the most private
   option. Look at one or two other polished OT sites too. Write what makes RubinOT feel polished, part by part, into
   `deploy/WEBSITE-PLAN.md` (new section "Polish: RubinOT study"): frames and their edges and corners, box title bands
   (icon, small caps, gold trim), what is centred, the top strip, framed menu buttons, tiles and cards, tabs, hover
   and focus states, spacing and type scale.
2. **Audit our site** page by page at 1280 and 375 (`scripts\page-check.ps1` saves screenshots; look at each one) and
   list what to change, page by page, in the same section.
3. **Build the direction** on a style guide first (a page only admins can open, or a static HTML file in `logs/`): the
   new frame, box title band, side box, buttons, menu, tiles, tabs and tables in our colours, then 2-3 real pages
   restyled (home with the News Ticker and News of Part 4, a character page, Moon Hunts), on the new background of
   Part 2b. Send me screenshots (SendUserFile) with 2-3 options where taste matters (the background and moon, the frame
   ornament, the title band, the menu buttons), recommended first. 🛑 Wait for my pick (if I am away
   and have delegated, take the recommended option and mark it "to confirm"). Record the picks as a new decision
   number in the tracker (the next free D number; D47 was the last on 2026-10-02, check again).

## Part 2: roll the design out to every page

- In `lunaris.css` (and the template's HTML where needed): an ornamental frame for main boxes and side boxes (our own
  corners and edges, gold trim on navy and parchment), a title band with an icon for every box, **centred titles and
  content where the content is centred** (decide one rule and apply it everywhere), a framed top strip (Download,
  players online, the server's state or the launch countdown, and Discord once I give the invite link: a setting that
  stays hidden until it is filled in), framed menu buttons with icons and clear hover/open states, refined buttons,
  tiles and cards, and `.lx-table` on every table MyAAC prints (online, guilds, houses, last kills, bans, account
  pages).
- **Modern details:** focus-visible outlines, smooth hover transitions (and none with prefers-reduced-motion),
  consistent spacing, no layout shift, lazy pictures, contrast AA for all text.
- **Keep:** the three-column layout, the moon logo and "LunarisOT" in Uncial Antiqua, the tagline "Real map. Fair
  play. No wipes.", our colours (navy, parchment, gold) unless I pick otherwise, and the phone layer, which must look
  just as good at 375 px.
- Light and fast: CSS and small inline SVG, no outside fonts or scripts, no big pictures.

## Part 2b: the background and the moon (I asked for it)

My words: "I want the background updated, I like the moon but it looks too cartoony, would like more of an anime style
cool looking moon. But make it similar to how rubin ot has it just with our own style and detailed."

- **Today:** a navy gradient with small stars and a wave at the bottom (`lunaris.css`), and the moon from the Lunaris
  Client's placeholder art (`templates/tibiacom/images/lunaris/moon.png`, `moon-128.png`, `moon-full.svg`) in the
  logo, the launch box and a few other places.
- **Wanted:** a full-page illustrated background like RubinOT's (their painted scene fills the page behind and around
  the three columns, with the logo centred at the top), in our own style: a detailed, **anime-style night scene** with a
  big moon (craters and seas in detail, a soft glow and halo, light on its rim), moonlit clouds, a starry sky in deep
  blues and violets, and a distant landscape in silhouette (mountains, a castle or a town on a hill, pines). Not
  cartoony: the painterly detail of the night skies in anime films.
- **The logo and launch box moon:** the same new moon, small. Check that it still reads at 64-96 px. 🛑 Ask me
  whether the logo's moon changes too (the favicon and the share picture `images/lunaris/share.png`, 1200x630, follow it).
- **How** (options with samples at the 🛑 in Part 1, recommended first): (a) we draw it ourselves in layered SVG and CSS
  (gradients, SVG filters for the moon's surface, layered clouds, stars): crisp at every size, small, with gentle motion
  such as twinkling stars or slowly drifting clouds (none with prefers-reduced-motion); (b) a picture from an image
  generator I approve (for example Canva's or Figma's, if connected), only under terms that allow commercial use,
  recorded in a SOURCES.txt next to it; 🛑 ask before using any outside service; (c) an artist I commission (my job;
  you fit the result in). Never RubinOT's art or any picture we have no rights to.
- **Fit:** on wide screens the scene shows around the columns and above them; the boxes stay readable (a dark veil
  behind the content where needed, text contrast AA). Phones get their own crop with the moon visible behind the top
  bar. Keep it light (a few hundred KB at most, modern formats with a fallback, from our own server, no layout shift).

## Part 3: the character page

- **A header card** for the character (my words: "I do want the char page to show characters current mounts and
  their equipment in a nice looking and organized way"), like RubinOT's auction header (the character's square next
  to its item slots):
  - the **animated outfit in its own framed box** (no absolute positioning), drawn **on the character's current
    mount** when it has one (real Tibia shows the rider on the mount), with the mount's name under it ("Mount: Jousting
    Eagle", or "No mount");
  - **the equipment beside it, organized like the game's inventory**: the ten slots in the client's layout (helmet,
    amulet, backpack, armor, right hand, left hand, legs, ring, boots, ammunition/quiver) as framed tiles with item
    sprites, each item's name on hover and for screen readers, empty slots shown as empty frames; on phones the box
    and the slots stack neatly;
  - then name, level, vocation, residence and online status.
- **Tabs** like RubinOT's auction page (vertical with icons on a wide screen, a row that scrolls sideways on phones,
  one shown at a time, and every section visible without JavaScript): General (information, account status, created,
  last login, house, guild, comment), Equipment (each equipped item listed with its sprite and name), **Outfits and Mounts**
  (everything the character owns as framed tiles with animated pictures, outfits with their addons, with counts like
  "Outfits 33" and "Mounts 22"), Skills, Deaths, Hall of Fame and Moon Hunts (our existing hook boxes), and the
  Characters on the account.
- **The data:** find where Canary 3.6.1 keeps the outfits and mounts a player owns and the mount they ride (player
  storage ranges `PSTRG_OUTFITS_RANGE_START` and `PSTRG_MOUNTS_RANGE_START`, the current mount
  `PSTRG_MOUNTS_CURRENTMOUNT`: see `server/src/creatures/players/player.cpp` and `player_storage.cpp`; or the KV store),
  and their names and looks (`server/data/XML/outfits.xml`, 252 outfits; `mounts.xml`, 236 mounts). Show only what is
  true for that character (data-pages-must-add-up). 🛑 Ask me whether the free outfits every character has are listed.
- **The drawing:** an outfit on its mount needs `tools/creatureimages` to draw the mount under the rider (the outfit's
  mounted pattern) like the client does: extend the tool and `/outfit` with a `mount` parameter (as the old outside
  service had) and keep `tibiaot_outfit_url()` compatible. Check the result against the real client on screen.
- **Privacy:** showing what a character owns is new on our site (tibia.com's character pages don't; its bazaar does).
  🛑 Ask me: shown for everyone, or a setting that lets players hide it.
- Keep everything the page shows today working (MyAAC's options, our hooks, the signatures setting stays off), and
  keep the deaths wording ("Killed at level 47 by a schiach").
- **Tests:** `p3_halloffame_page.php` and `p3_moon_hunts_page.php` read the character page: keep them passing. Add
  `deploy/tests/p5_character_page.php`: the header card, the outfit box, the current mount (name and picture
  against the database), every equipment slot against the database (`player_items`), the tabs, owned outfits and mounts
  checked against the database for a test character, nothing escaped wrongly, and the phone layout.

## Part 4: the home page's middle: a News Ticker, then the News (I asked for it)

My picture of RubinOT's home page: `logs/reference/rubinot-news-ticker-and-news.jpg` (open it; it is not committed).
My words: "I also like this middle section for the news ticker and news after it, see if we can do something similar,
the countdown can stay but it'll go away after launch to open up space for this."

- **A News Ticker box** (title band with an icon, like every box): the latest short news, one row each: a small
  category icon, the date ("1 Oct 2026"), the title in bold in brackets, then the start of the text cut with "..." on
  one line, and a ">" at the end; the whole row is a link to that news; rows alternate softly and light up on hover.
  On phones: the date above the title, the text cut to one or two lines, no sideways scrolling. Use MyAAC's own
  tickers (news type "ticker", `system/pages/news.php`; setting `core.news_ticker_limit`) and/or the newest news
  titles: decide which and say why.
- **Then a News box:** the newest post featured (its icon and title, the text, pictures), older posts below or behind
  "Older News". Long posts are split into sections by **our own divider** (for example a thin gold line with a small
  moon in the middle: inline SVG or CSS, never RubinOT's vine and arrow), and lists look neat.
- **Category icons:** MyAAC's news icons (`images/news/`) may be tibia.com art (a Phase 5 finding: still to review);
  draw or pick our own (item sprites from the client work well, as on our other pages).
- **The countdown:** keep the launch box with the countdown on top until the launch moment (Sat 12 Dec 2026, 00:00 US
  Eastern, `plugins/lunaris-site/lib/Landing.php`). **At launch it goes away** (today it turns into "LunarisOT Is
  Open" with the players online: drop that; the top strip and the Players Online box already show the count), so the
  News Ticker and the News lead the page. Check both states (set the clock in a test, never the PC's clock).
- Where the other landing sections go (Join in 3 Steps, the four pillars, At a Glance, the Founder Packs while they are
  sold, D-W8): propose an order before and after the launch, with screenshots, at the 🛑 in Part 1.
- Update `deploy/tests/p5_landing_page.php` (before and after the launch) and add the ticker and news checks.

## Part 5: other improvements (my recommended list; confirm it with me at the 🛑 in Part 1)

1. **Today's Boosted** as two framed tiles (like RubinOT's Boosted box), title still centred.
2. **Highscores:** a podium for the top 3 with their animated outfits above the table; vocation filter chips.
3. **A Guides box** on the right linking our Library pages (Server Info, Creatures, Moon Hunts, Event Schedule), like
   RubinOT's Wiki box.
4. **Guilds and houses:** the guild logo in a frame and members in a modern table with outfits; houses as cards.
5. **A friendly 404 and error box** in the theme (Phase 5 finding (17): MyAAC's error box still names tibia.com's frame
   pictures in its HTML).
6. **Empty states** in plain words everywhere ("No deaths yet.", "Nobody online right now.").

Not in this chat: a Char Bazaar (Canary has none), more languages (D4, later), and the chat 2 rows already in the
tracker (player changelog, support page, crypto research), unless I add them.

## Rules for the work

- **Text:** Title Case for headings, labels, buttons, tabs and table heads; full sentences for running text; plain
  words; no slogan-speak; exact numbers (website-capitalization, rankings-and-player-text).
- **Security:** escape everything from the database, CSRF on every form, the CSP unchanged (no outside hosts), new
  settings through the bootstrap. Every MyAAC core file you change gets a row in PATCHES.md (MyAAC section) saying why.
- **After each part, all website checks:** every website test (`deploy\tests\p3_antibot_page.php`,
  `p3_client_hints.php`, `p3_economy_page.php`, `p3_events_page.php`, `p3_halloffame_page.php`,
  `p3_highscores_page.php`, `p3_login_screen.php`, `p3_moon_hunts_page.php`, `p4_downloads_page.php`,
  `p5_bans_page.php`, `p5_discord_bridge.php`, `p5_landing_page.php`, `p5_payments_logic.php`, `p5_security.php`,
  `p5_server_info_page.php`, `p5_shop_pages.php`, `pp5_creature_pages.php`, run with `tools\php\php.exe`),
  `scripts\web-crawl-test.ps1` (150 pages, 0 problems) and `scripts\page-check.ps1` on every menu page at 1280 and
  375 px (0 flagged, 0 outside requests). Clear MyAAC's cache after template changes
  (`tools\php\php.exe setup\myaac-clear-cache.php`).
- **Tracker:** one row per part in LAUNCH-PLAN.md (Phase 5) with commits and tests; anything not fixed on the spot
  goes into the Phase 5 findings; a D number for each decision I make.
- **At the end:** update the memory note website-page-design, and send me a short summary with before and after
  screenshots of the home page (before and after the launch), a character page and Moon Hunts at both widths.
