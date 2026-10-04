# Prompt for the website wording review chat (clear, friendly, no clutter)

Written 2026-10-04 by the quest research chat for the owner to paste into a new chat. It reviews every word players
read on the website (pages, menus, buttons, messages, e-mails), writes a report with exact before/after proposals for the
owner to approve, then applies only what the owner approves. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort for the review (phases 1-3: writing judgment on every page); switch to
  **extra** for phase 4 (applying the approved changes) if you like.
- **Side by side:** website-only and review-first, so it does not get in the way of the game chats (the client launch
  chat, the game content chat) or the C1 design chat. Don't run it beside another **website** chat. It never touches
  files another chat has unsaved changes in (it checks `git status` first).
- **Owner:** stay for the first few minutes (the start questions), then come back for the review round (phase 3).
- **Estimated work:** about 4-6 h for the review and report, 3-6 h to apply.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/WEBSITE-WORDING-REVIEW-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, git status, the reading list, the start questions), then do the phases in order: inventory, review, the report and my review round, and only then apply what I approve. Quality over speed: every proposal exact, true and checked on the page.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The website (MyAAC 1.x with our `tibiacom` theme
and our plugins `website/plugins/lunaris-*`) is built and looks good; the owner now wants **a thorough quality check of
its wording**: every text must be easy to understand, friendly to new players, free of repetition, and free of clutter
that adds nothing. This chat **reviews first and changes nothing until the owner approves**: it writes a report with
exact before/after proposals, the owner decides, then it applies the approved changes and proves the site still works.

The owner's words: "make sure things are understandable and there is no redundant information. We are new player
friendly but we also don't want clutter that is not adding to the quality of content we present ... enhancing the
delivery of wording we give on our website ... identify [optimizations] and let me know so I can review with the
recommendations." Standing goals for the site: good security, clear organisation, less clutter, up-to-date information.
At every 🛑 ask with AskUserQuestion: recommended option first, plain words.

## At the start

1. Briefly list the owner's open to-dos (memory: owner-reminders; the tracker's "Owner to-do").
2. `ListAgents`. Tell busy chats you are a website wording chat (no game server restarts). Ask any **website** chat
   that is active to pause or tell you its files.
3. `git status`: list the website and marketing files other chats have unsaved changes in (at the time of writing, the
   game content chat had changes in `deploy/marketing/*` and new pictures in `website/images/monsters/`). You may
   **review** those texts but you **apply nothing** to such a file until its owner has committed.
4. Read:
   - memory: MEMORY.md, then website-page-design, website-capitalization, data-pages-must-add-up, say-lunarisot,
     client-naming, android-paused, rankings-and-player-text, layout-readable-symmetrical, security-enables-features,
     ingame-text-style (for contrast: the website is not bound to 30-letter lines), canary-engine-pitfalls (the MyAAC
     parts: closures, the twig cache, `is_string` guards, CSP), tibiaot-project-basics;
   - `deploy/WEBSITE-PLAN.md` (the site's structure and decisions D-W1..D-W22), `deploy/SERVER-INFO.md` (the Server Info
     page's source), `deploy/marketing/FACTS.md` and `check-facts.php` (the facts every text must agree with),
     `deploy/OWNER-INPUTS.md`, the tracker's Phase 5 rows, D41, D49-D51, D59, D66, D-L10, and **D-QC16** (our "works as
     in the real game" claim, `deploy/QUESTS-AND-CONTENT-PLAN.md` section 13).
5. 🛑 **Start questions** (one AskUserQuestion call): (a) spelling: keep the site's current convention (find out which
   it is: American "color/center" or British "colour/centre") or switch, recommended: keep whichever the site mostly
   uses, consistently; (b) how much to cover: every public and logged-in page plus e-mails (recommended) or public pages
   only; (c) D-QC16: include the landing pillar's claim in this review and fix it here if approved (recommended: yes;
   the quest foundation chat Q0 then skips that part).

## Phase 1: inventory (no changes)

Build the list of everything a player reads, with the source of each text:
- Every page: the landing, news, Server Info, Rules, Terms, Refunds, Privacy, Where Your Money Goes, Support (with the
  FAQ), Our Team, Changelog, Events, Moon Hunts, Hall of Fame, Highscores, Livestreams, Downloads, the shop pages (Coins,
  VIP, Founder Packs), creature pages, character pages and privacy, guilds, houses, bans, the 404 page, account creation,
  login, the account pages (Game Logins, password, e-mail), and any page in the menu (`website/templates/tibiacom/menus.php`)
  you find by crawling (`scripts/web-crawl-test.ps1`).
- On each page: headings, body text, labels, buttons, menu entries, badges, tooltips, alt texts, table headers, empty
  states, form errors and success messages, the page `<title>` and meta description.
- The e-mails players get (account, password, purchase and refund mails: `p5_password_mails` and the payments plugin
  show where) and on-screen notices (maintenance, countdown, Today box, news ticker).
- **Where each text lives** (this decides how a change is made and how it reaches the VPS): plugin PHP
  (`website/plugins/lunaris-*/lib/*.php`, `pages/*.php`), twig templates (`website/templates/tibiacom/`,
  `website/system/templates/`), MyAAC database pages seeded by migrations (e.g. `website/system/migrations/45.php`
  with `30-rules.txt`), Markdown sources (`deploy/SERVER-INFO.md` through `ServerInfo.php`), admin settings
  (Admin > Settings), generated data (events, rankings, creature data).
- Screenshots of every page at 1280 and 375 px (`scripts/page-check.ps1 -UrlFile <list> -Widths 1280,375`), kept in
  `logs/wording-review-<date>/` for the report.

## Phase 2: review (no changes)

Check every page against this list (13 checks), and the site as a whole:
1. **Purpose in five seconds:** the heading and the first line say what the page is for and who it is for.
2. **Plain words:** short sentences, active voice, no jargon a new player would not know; game terms explained once
   (or linked to where they are explained): Lunari, VIP, premium, Moon Hunts, Moon Marks, Hall of Fame, Founder Packs,
   Optional-PvP, loyalty, blessings, the two clients.
3. **No redundancy:** the same fact said twice on one page; the same facts repeated across pages (give each fact one
   home and link to it); repeated calls to action; badges or notes that restate the heading.
4. **No clutter:** sections, sentences, badges or images that add nothing for the reader; filler; cheesy taglines
   (memory: website-capitalization); walls of text that should be a list or a table; too many buttons.
5. **Consistency:** one word for one thing (a glossary: "Lunaris Client" (our official, Recommended) vs "Standard
   Client" (Classic Experience), never "official" for CipSoft's; "LunarisOT", never "Lunara"; "character" not "char";
   "Lunari" for the coin), Title Case for headings, labels and buttons, one date and time format (US Eastern for times),
   numbers written the same way, one spelling convention.
6. **True and current:** every number, date, price, rate and claim matches the code, the config, `SERVER-INFO.md` and
   `FACTS.md` (rates, launch and beta dates, prices, counts such as Hall of Fame bosses); nothing promises what we don't
   have (D-QC16: "Quests, NPCs and bosses work as in the real game" is not true yet; no phone app: D66); data pages add
   up and say they are a snapshot where they are.
7. **The new player's path:** from the landing a newcomer understands what LunarisOT is, how to create an account,
   which client to download and why, what to do first in the game, and where to get help, without dead ends or
   contradictions. Walk it as a stranger would and note every stumble.
8. **Scannable:** a clear heading order, short paragraphs, lists and tables where they help, bold used sparingly,
   descriptive link texts ("Download the Lunaris Client", never "click here").
9. **Tone:** friendly, confident and honest; no hype, no pressure to buy, the "earned, never sold" spirit; money pages
   calm and exact.
10. **Messages that help:** error and empty-state texts say what happened and what to do next; button labels are a few
    words and say the action.
11. **Phone:** texts read well at 375 px (long words, long buttons, tables that wrap badly).
12. **Trust pages (Terms, Refunds, Privacy, Where Your Money Goes, Rules):** clearer wording only; **never change what
    they mean**. Anything that would change a rule, a right or a duty is a separate item marked "changes meaning: needs
    the owner's legal read" (the owner has a to-do for a legal read before real money).
13. **No technical wording in player text.** Commands, code, file hashes, file paths, protocol or engine words don't
    belong in what every player reads: most players, even adults who know Tibia well, don't code. Say what to do in
    plain words; keep a technical detail only if it truly helps some players, and then out of the way (a closed
    "For advanced players" section with `<details>`, which needs no script and keeps our CSP, or an FAQ entry). The
    security purpose stays; only the delivery changes (memory: security-enables-features).

**The owner's own example (make it item W-01):** the Downloads page's "Important" box
(`website/plugins/lunaris-client/pages/downloads.php`, about line 125) says: "Only download clients from this page. To
check a download, open PowerShell in its folder and run Get-FileHash <file name>: the code it shows must match the
SHA-256 code on the card." Every card also shows a raw "SHA-256: ..." line (about line 75), and
`deploy/marketing/discord/06-last-week.md` (about line 35) repeats it. The owner: players won't understand this unless
they code. Propose: one plain safety line in the box (for example "Only download the client from this page. Other
sites can hide harmful programs in fake copies."), the hash codes and the PowerShell steps moved into a closed
"For advanced players: check your download" section (or the FAQ), and the Discord line reworded or dropped. Mention a
stronger plain promise only when it is true: once the client and Setup are code-signed (D72, the owner's sign-up is in
progress), Windows shows our publisher name when they open, and the page can say so then. Then look for every other
text like it on the site (the Game Logins page, account security texts, error messages, Server Info, the Support FAQ).

## Phase 3: the report and the owner's review round

Write `deploy/WEBSITE-WORDING-REVIEW.md`:
- **Summary:** the ten changes that help players most, in one line each.
- **Site-wide recommendations:** the glossary (one term per thing), facts that live in several places and their one
  home, menu and page labels, pages or sections to merge or drop, the spelling and format conventions.
- **Per page:** a short verdict, then numbered items (W-01, W-02, ...) each with: where (page, section, source file and
  line), the **current text**, the **proposed text** (exact, ready to paste), why (which check above), priority (**High**:
  wrong, misleading or confusing for a new player; **Medium**: repetition or clutter; **Low**: polish), and what else it
  touches (tests that assert the text, `FACTS.md`, marketing texts, a database page, translations if any).
- **Not wording, but noticed:** layout or design ideas (for a later website chat), broken links, wrong pictures, bugs:
  a list, not changes.
- Screenshots referenced where they help (before, and a quick mock of after if it is a layout question).

Then 🛑 **the review round** (two AskUserQuestion calls at most): (1) approve all High items as proposed (recommended),
review them one by one, or skip; (2) the same for Medium; (3) Low: apply all or skip; (4) each site-wide recommendation
with a real trade-off (merging or dropping a section, the glossary choices) as its own question. The owner may also edit
the report and say "apply the report as edited". "Go with your recommendations" means: apply every item the report marks
recommended, nothing marked "needs the owner's legal read".

## Phase 4: apply what was approved

- Change each text **at its source** (plugin PHP, twig, the migration or seed file for database pages, `SERVER-INFO.md`,
  admin defaults), never only in the database, so the VPS gets the same text on install. If a database page's live copy
  must change on this PC too, use the same path the migrations use.
- Keep `FACTS.md` and `check-facts.php` true; marketing texts (`deploy/marketing/`) only where the owner approved it and
  the file has no other chat's unsaved changes.
- Update the website tests that assert exact texts (`deploy/tests/p5_*.php` and others: grep for the old wording), and
  add assertions for the important new wording (the D-QC16 line, the glossary terms on key pages).
- Clear the MyAAC caches (`setup/myaac-clear-cache.php`), page-check every changed page at 1280 and 375 px, run the web
  crawl (`scripts/web-crawl-test.ps1`) and the whole website test set; all green (state the counts).
- If D-QC16's landing line was approved and done here, mark that part done in the tracker's D-QC row so the Q0 chat
  skips it.

## Rules

- **Website only:** `website/` (texts, templates, plugin texts), `deploy/SERVER-INFO.md`, `deploy/marketing/FACTS.md`
  and approved marketing texts, the website tests, the tracker and PATCHES rows. No game files, no client, no config,
  no engine.
- **Wording, not redesign:** no new features, no layout rebuilds (only as recommendations), no new pictures or AI art.
- **Never change** prices, rates, dates, rules or legal meaning (only how they are said); never weaken security (CSP,
  closures, `is_string` guards stay as they are).
- Data pages stay accurate and add up (memory: data-pages-must-add-up).
- No secrets printed or committed. Don't print php.exe command lines (other chats' bots carry test passwords in them).
- Commits: one per page group, staging only your files (memory: tibiaot-project-basics); `deploy/LAUNCH-PLAN.md` and
  `deploy/PATCHES.md` are shared: change only your rows.

## At the end

- The tracker: a Phase 5 row "Website wording review" (report, what was applied, commits, test counts), anything left
  as a finding, a session-log row; the Owner to-do for any "needs the owner's legal read" items.
- The player changelog only if the site's changelog lists website changes (check how it is used).
- Memory: website-page-design or website-capitalization (the glossary and conventions the owner chose).
- A short summary in plain words: what changed on which pages, what was left and why, the decisions still open.
