# Prompt W1: the website's LunarisOT Exclusive and Real Tibia Quests pages

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` section 9; order of all chats:
`deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort (plan-driven website work in our existing theme).
- **Order:** two stages. **Stage A (teaser) by Sat 31 Oct**, for the announcement on Tue 3 Nov: needs C2's screenshots.
  **Stage B (full pages) by Fri 13 Nov**, for the beta: needs C3 (and X1 if built). The same prompt runs twice; the
  tracker row says which stage is next.
- **Side by side:** a website chat: no game server restarts; runs beside any game chat. Not beside another website chat
  on the same plugin.
- **Owner:** a look at the pages before they go live.
- **Estimated work:** stage A about 3-4 h, stage B about 6-8 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/W1-WEBSITE-PAGES.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, which stage is next), then build that stage, following the website rules it lists. Quality over speed: pages that are clear, true and checked at 1280 and 375 px.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): the website is MyAAC with our tibiacom theme and
our plugins (`website/plugins/lunaris-*`). The quest plan adds two kinds of pages: **LunarisOT Exclusive** (our own
content: the flagship questline "The Almanac of the Dark Orders", hunt extensions) and **Real Tibia Quests** (how many
real quests we have verified, from the register). Competitors show custom content with pictures (RubinOT's event pages,
Aurera's before/after GIFs); we do it in our own clean style, and we only claim what is built and tested.

My words: stability, accuracy, quality, player immersion and Tibia identity; for the site: good security, clear
organisation, less clutter, up-to-date information. At every 🛑 ask me with AskUserQuestion: recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message any website chat (shared plugins, caches).
3. Read: memory website-page-design, website-capitalization, data-pages-must-add-up, say-lunarisot,
   security-enables-features, canary-engine-pitfalls (the MyAAC parts: closures, twig cache, `is_string`, CSP);
   `deploy/QUESTS-AND-CONTENT-PLAN.md` sections 5, 9; `deploy/content-research/E-competitors.md` section 4 (page
   patterns); `deploy/WEBSITE-PLAN.md`; the design's website part (`deploy/quests/almanac-of-the-dark-orders.md`);
   the screenshots in `deploy/marketing/screens/`; `deploy/marketing/FACTS.md` (the facts sheet and `check-facts.php`).
4. Which stage is next (the tracker's W1 row): A (teaser) or B (full pages).

## Stage A: the teaser (by Sat 31 Oct)

- A "LunarisOT Exclusive" card or short page: "Coming at launch", the Almanac's one-line hook, two or three real
  screenshots (from C2), the level range, "Earned in game, never sold". Badges beside or under pictures, never over.
- Where it shows: the landing (one card, not clutter) and/or a news item; 🛑 ask me which.
- If the announcement texts (`deploy/marketing/discord/01`, `news/01`) should mention it, propose the one line and keep
  `FACTS.md` + `check-facts.php` true; the launch kit's rules apply (memory: say-lunarisot).

**What launches (the release build chat, 2026-10-08; D93, D99, D100, D101; the owner: "No antirra release planned so
fix it"):** present only what launches. No Antirra Grayhound (her name, sprite, Moon's Mark or boss card,
`deploy/marketing/cards/antirra-grayhound/`), no Phase Regalia, none of the Almanac's custom creatures, and none of
the staged pictures that show them (`almanac-staged-hunt.png`, `almanac-staged-lectern.png`, `almanac-staged-boss.png`;
`deploy/marketing/screens/almanac/SOURCES.txt`). The Almanac page and its boss card show the Almanac as C5 reworks it,
on real Tibia creatures and a real boss (`deploy/quest-chats/C5-ALMANAC-REAL-CREATURES.md`). The Hall of Fame's boss
count is 243 (`deploy/marketing/FACTS.md`, `hof.bosses`).

## Stage B: the full pages (by Fri 13 Nov)

1. **LunarisOT Exclusive hub:** icon-led cards (RubinOT-wiki style in our theme: memory website-page-design), one per
   piece (the Almanac, each hunt extension), with picture, level and team badges, a one-line hook, reward icons.
2. **The Almanac page:** requirement strip (level, team size, start NPC and place), short lore, a screenshot per area,
   the boss card in plain words (health, elements, what to watch out for), rewards; hints, not spoilers, until the
   spoiler date (D-QC12: walkthroughs four weeks after release); a small location map (the map editor's minimap export
   of the area, or a marked crop).
3. **Hunt extension pages** (if X1 built them): before/after pictures, level range, creatures, how to get there.
4. **Real Tibia Quests page:** fed by the register (`deploy/quests/QUEST-REGISTER.md` at build time, or a small JSON the
   site reads): the number of real quests VERIFIED, by tier, the newest restored ones, a plain explanation of what
   "verified" means; totals must add up with the rows and say they are a snapshot with its date (memory:
   data-pages-must-add-up). Never claim more than the register shows.
5. Images: originals from `deploy/marketing/screens/`, scaled 2x or 3x nearest-neighbour, lossless or high-quality WebP,
   with sizes set; AI art (Weave) only for key art and only with my OK per run (memory: ai-art-weave), never as a fake
   game screenshot.
6. Menu: where the pages live (🛑 ask me), Title Case labels.

## Rules

- Website only: `website/` (our plugin or a new `lunaris-content` plugin) and `website/files` for the pictures; no
  game files, no config, no client.
- Security: no new forms; CSP stays enforced (no inline scripts); every page body in a closure; `is_string` guards on
  inputs; contact only via `lunaris_contact()`.
- Clear the MyAAC caches after template/plugin changes (`setup/myaac-clear-cache.php`); page-check at 1280 and 375 px
  (`scripts/page-check.ps1` or headless Edge); the website tests and crawl (`scripts/web-crawl-test.ps1`) stay green;
  add a page test.
- Commits: one per stage; stage only your files; tracker and PATCHES rows.

## At the end

- The tracker's W1 row (stage done, next stage), a session-log row, the changelog entry if the site's changelog lists
  new pages; `deploy/quest-chats/README.md`.
- A short summary in plain words with the page links (local) and screenshots of the pages.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (website wording review chat)` (13): a beta-aware home page step for 14-30 Nov and 4-7 Dec (N-13).
