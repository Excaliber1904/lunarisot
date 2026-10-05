# Prompt for the NPC looks follow-up chat (the audit's manual list)

Written 2026-10-05 by the game content chat for the owner to paste into a new chat. The NPC looks audit
(`deploy/NPC-LOOKS-AUDIT.md`, commit 6caa2e0e) fixed 492 looks and left 89 NPCs without an exact match, plus 32 item
looks and 26 NPCs without a TibiaWiki page. This chat researches each of them to the most accurate look. It changes only
NPC files (both copies), their tests and the records, so it can run beside other chats. Everything below the line is
the prompt.

**Model and effort:** Opus 5.5, **max** effort (open research, NPC by NPC: identifying creature types and outfits that
the automatic search could not find). Extra effort is enough if you only want the item looks and the no-page list.

**To start the chat, paste this.** Stay a few minutes for its first round of questions:

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/NPC-LOOKS-MANUAL-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents and the other chats, the reading list, one round of questions for me), then work through "The work, in order". Every look must end up exact by evidence or picked by me from pictures. Quality over speed: each batch tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), an Optional-PvP Tibia server (Canary v3.6.1 on the
15.11 client) that launches 2026-12-12. Until the deploy we refine it on this PC.

**My rule (2026-10-04):** every character look we cannot verify is researched and set to the most accurate version,
never "closest by eye". Use your resources and deep research whenever it comes into question. The NPC looks audit
(game content chat, 2026-10-05) compared every NPC with its TibiaWiki sprite pixel by pixel and fixed 492. **Your job is
what it could not settle:** the 89 NPCs on the report's manual list, the 32 item looks and the 26 NPCs without a
TibiaWiki page. For each one, end with either an exact match by evidence, a confirmation that ours is already right (with
the evidence), or my pick from pictures. Never just say "can't": find a way, or lay out the ways for me (memory:
offer-ways-not-limits).

Quality over speed. One commit per batch of NPCs, every change tested on the server, nothing called done until its
tests pass. At every 🛑 ask me with AskUserQuestion: recommended option first, plain words, pictures where it is about a
look.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders; the tracker's "Owner to-do").
2. `ListAgents`. Message the chats that use the local game server: who you are, which files you touch (NPC files in
   `server/data-otservbr-global/npc` and `deploy/server-overrides/data-otservbr-global/npc`, `deploy/tests/looks*`,
   `tools/npc-audit/npc-looks-verified.txt`, the report, your own tracker and PATCHES rows), and that you will ask before
   each Canary restart. The research itself needs no server: only the final checks do.
3. Read:
   - memory: MEMORY.md, then npc-looks-exact (the audit's method, results and lessons), quest-bot-testing (server
     sharing, staging shared files), tibiaot-project-basics, map-and-content-tooling (client data, sprite ids,
     appearance ids), npc-audit-sources (TibiaWiki API, CipSoft's data in the client), use-existing-resources,
     offer-ways-not-limits, track-unfixed-findings, owner-reminders;
   - `deploy/NPC-LOOKS-AUDIT.md` in full (the manual list by kind, the method, the thresholds);
   - the headers of `tools/npc-audit/look-audit.js` (the audit's browser matcher: standing pose, directions, per-part
     colours) and `tools/npc-audit/look-match.js`;
   - `tools/npc-audit/npc-looks-apply.php`, `npc-looks-list.php`, `npc-looks-test.php` (their headers);
   - `deploy/LAUNCH-PLAN.md`: the row "Findings (overnight chat, quest designs, 2026-10-04)", item (12).
4. One round of questions for me, only if something is unclear before you start (for example: may Canary-only NPCs
   without a TibiaWiki page keep their looks). Then start.

## The tools (all tested by the audit)

- **Our looks:** `tools\php\php.exe tools\npc-audit\npc-looks-list.php` (TSV: file, name, outfit, item look, mount).
- **The matcher:** open `https://outfit-images.ots.me/latest/outfit.php?id=128` in the browser pane and paste
  `tools/npc-audit/look-audit.js` into `javascript_tool` once (it defines `window.LA`). From that tab:
  - TibiaWiki's API answers with `origin=*`: `await LA.q('action=query&...')`. An NPC's sprite: its page in
    Category:NPCs (names match case-insensitively; "Willow" is "Willow (NPC)"), then `File:<page>.gif` via
    `prop=imageinfo&iiprop=url` (`prop=pageimages` skips GIFs). Images load with `referrerPolicy: 'no-referrer'`
    (`LA.loadWiki` does it and removes the green name drawn over the sprite).
  - `LA.quick` / `LA.quickStill` (our look on the walk frames / the standing pose), `LA.parts` (each paintable part's
    best colour and error), `LA.search` + `LA.fit` (another outfit type on the walk frames), `LA.fitStill` (addons and
    colours on the standing pose). Directions 1-4 (3 = south).
  - **Exact** = overlap at least 0.95 and the whole sprite within 5 on average (GIF noise is about 2). A part's colour
    changes only when it fits with an error of 5 or less over at least 10 pixels.
  - Empty `LA.cache` per NPC; start long loops without `await` and poll (a call stops after 45 s); return compact text,
    never whole lists. The browser blocks the https tab from calling 127.0.0.1: lists go in by paste.
  - Be gentle with outfit-images.ots.me: one request at a time (the audit made about 20,000).
- **Writing:** `tools\php\php.exe tools\npc-audit\npc-looks-apply.php <list> [--dry-run]`, lines
  `file|addons|head|body|legs|feet[|lookType]`: both copies together (refuses a pair that differs), a comment with the old
  values above the outfit. For item looks (`lookTypeEx`) edit both copies by hand the same way (comment with the old
  value), LF endings, `luajit -bl` (path in memory npc-looks-exact) on every changed file.
- **The in-game test:** add each verified file to `tools/npc-audit/npc-looks-verified.txt`, run
  `tools\php\php.exe tools\npc-audit\npc-looks-test.php` (regenerates `deploy/tests/looks2_npcs.lua`), restart, run
  `looks2_npcs` and `looks1_npcs` (no bot needed). For item looks add checks of `lookTypeEx` to a small test of your own.

## The work, in order

1. **The Isle of Destiny's three placeholders** (every new player meets them): **Druid Yandur**, **Raffael** and
   **Tylius** still wear Canary's female Noblewoman (140). Read each page's gender. Tylius: outfit 145 with two addons
   fits the shape exactly and body, legs and feet fit, but not the head (something may cover the head part: a hood or a
   hat from another addon): compare by eye zoomed in, try every addon set and the standing pose. Yandur and Raffael: no
   player outfit of their gender fits on the walk frames; try the standing pose, all directions, and outfits outside the
   player list (step 2).
2. **People in outfits outside the player list** (A Ghostly Guardian, Edron Guardsman, Dronk, Elbert, Eustacio,
   Fillias, Gnomfurry, Myra, Tamara, Wesley; Dream Butterfly is not a person): the client's appearance data lists every
   outfit id (memory map-and-content-tooling; `tools/appearanceids/`). Candidates: ids that are not in
   `server/data/XML/outfits.xml` (NPC-only outfits; the audit saw such ids on other NPCs: 1199, 1200, 1537-1543,
   1816-1820), ids other NPCs or creatures of the same kind use, TibiaWiki's notes. Rank them by shape on the standing
   pose first (one small render each), then fit the best few.
3. **Creature-shaped NPCs whose TibiaWiki sprite is not their current creature type or pose** (the report's first
   group: the dragons on 39, the cyclopes, the djinns on 80 and 51, King Tibianus, The Orc King, The First Dragon, The
   Empress and the rest). Find the creature from the NPC page (race, notes) and the creature pages; take candidate look
   types from Canary's monster files (`monster.outfit = { lookType = N }`, grep by the creature's name) and from other
   NPCs; compare on the standing pose, the walk frames and all four directions. Some TibiaWiki GIFs show an idle
   animation that the renders do not have: decode **every** frame of the TibiaWiki GIF (the audit used only the first)
   and compare each. **Rafzan** is known right (his idle animation, lifting his hat): confirm it that way and record it.
   **Strange Pipe** (look type 668 renders nothing usable): find out what it is on TibiaWiki.
4. **The shape fits but the colours do not** (A Dwarven Ghost, Brom, Melfar, Uso, Farhilorn and Shirtalis Of The
   Summer and Winter Court, Tamed Lion, Vanys, Eirik, Fynn, Sirik, Arkulius, Huntsman, Mordecai, Oressa, Tigo,
   Shadowpunch): look side by side zoomed in; check whether a hood, hat or addon covers a paintable part, whether the
   TibiaWiki file is older than our client's sprite (the file page's history has the upload dates; an old sprite may
   simply be outdated: then our look may be right for 15.11), and translucent sprites (ghosts). Apply only parts that
   pass the per-part rule; the rest go to me with pictures.
5. **The 32 item looks** (`lookTypeEx`; the list is in the report): TibiaWiki's NPC page says what most of them look
   like ("Looks like an Angel Statue"); the item's page gives its ids (`itemid`). Our `lookTypeEx` must be one of them
   and the item's picture must match the NPC's sprite (compare the two TibiaWiki pictures pixel by pixel). The Oracle
   (2031) and The Destiny Seer (19131) were checked by hand on 2026-10-04.
6. **The 26 NPCs without a TibiaWiki page:** find their TibiaWiki name (`list=search`; for example the five Gnomish
   Operative files, Jack Drone, Orion, Runtel Blackspark), then match them like the rest. Canary's or our own NPCs
   (Battlemart, Imbuement Assistant, Test Server, The Lootmonger, Archery, Rashid of Island and the like) have no real
   look: list them for me with what they wear now (🛑 only if one looks out of place).
7. **New or changed NPCs since the audit:** compare `npc-looks-list.php` with `npc-looks-verified.txt`; check any NPC
   another chat added or changed since 2026-10-05 the same way.
8. **Domizian** keeps the Sun Priest with its first addon (my pick of 2026-10-02) unless I say otherwise.

**🛑 When there is no exact match:** show me TibiaWiki's sprite, ours and the two or three best candidates side by side
(an artifact page with the pictures, or the browser pane brought to the front), say what each one is, and ask with
AskUserQuestion (recommended first). Record "owner's pick" in the NPC file's comment and in the report.

## Rules

- **Not this chat's files:** Canary's C++ (`deploy/canary`), the login server, `deploy/config-settings.lua`, `key.pem`,
  `setup/`, `deploy/tests/run.ps1`, the client (`deploy/ltc`), `deploy/build-bundle.ps1`, `deploy/out`,
  `website/files`, the website's plugins. No .otbm edits.
- **The new server (135.148.136.8): never connect to it or change anything on it.**
- **Secrets:** never print or commit passwords, keys or tokens (`*.local.*`, `.env`, `key.pem`, `credentials.env`).
- **Downloads:** 🛑 before downloading anything, say the source, the files and their size. Reading TibiaWiki and the
  renders in the browser is not a download.
- **Sharing the server:** only one `run.ps1` at a time. Before each run count the php.exe processes whose command line
  contains `setup\bot.php` and print the count only, never the command lines (they hold passwords). Never pipe or
  redirect `run.ps1`: use Start-Process with output files and `-PassThru | Wait-Process`. Our canary.exe is
  `server\canary.exe`; the other canary.exe on this PC is my side project: leave it alone. Before each restart:
  `ListAgents`, ask the chats using the server and wait for their go. Avoid 06:00-06:10.
- **Commits:** `tools\git\cmd\git.exe`; check `git diff --cached --name-only` before every commit. `deploy/PATCHES.md`
  and `deploy/LAUNCH-PLAN.md` are shared: change only your own rows and stage only them with
  `tools\php\php.exe tools\git-stage-rows.php <edits.json>`, then a plain `git commit -F <message file>`
  (BOM-less UTF-8). Many NPC paths: `git add --pathspec-from-file=<file>`. Messages end with
  "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>". Never push.
- **Unfixed findings** go into `deploy/LAUNCH-PLAN.md` (memory: track-unfixed-findings).

## At the end

- `deploy/NPC-LOOKS-AUDIT.md`: each manual-list NPC's outcome (fixed with the evidence, confirmed right, or my pick),
  the item looks and the no-page list, the new totals.
- One PATCHES row (NPC files changed, the tests), the tracker: finding (12) of "Findings (overnight chat, quest designs,
  2026-10-04)" brought up to date, a session-log row with every commit, Owner to-do only for picks still open.
- Memory: npc-looks-exact (outcome and any new lessons) and its line in MEMORY.md.
- A short plain summary for me: what changed, what I picked, what is still open and why.
