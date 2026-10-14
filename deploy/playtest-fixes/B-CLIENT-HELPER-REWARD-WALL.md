# Prompt B: the Lunaris Client's Helper and Reward Wall (the owner's playtest, 2026-10-14)

Written 2026-10-14 by the playtest planning chat at the owner's request ("include the name of the spell in the ingame
helper ... have the helper switch to nearest target again when a monster moves off screen ... reward wall still doesn't
look like real tibia. close and history buttons too big. time until next server save is not centered. review again and
do quality check and fixes."). Later the same day the owner decided D104: "I want the focus of work to be on our
lunaris client. Since that is our main client that is the focus. The tibia client we can keep to have that as a resource
that will help us reference for features, updates and fixes but the main fixes and focus on functional and stability
will be to our main lunaris client. We will remove the tibia original client download from the downloads page ... I
want to waste less effort going into a client we won't be using": part B5. The planning chat mapped the code first
(file:line below, read 2026-10-14): check each fact again before you build on it. The overview of all three playtest
chats is `deploy/playtest-fixes/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort. The causes are mapped and the work is client Lua, styles and
  tests in a known module, then a website and release sweep (plan-driven); no engine, no money.
- **Order:** side by side with chats A and C (`README.md`). It needs short server windows only (the Helper suite on
  server 1, the Reward Wall suite on server 2, each a few minutes), agreed with the quest lanes.
- **Owner:** needed at the start for about 10 minutes: one round of questions, then three pictures from the
  Standard Client (the Reward Wall, the Helper's place, an NPC talk). Again at the end to look at the new client.
- **Estimated work:** about 9-13 h (B1-B4 6-9 h, B5 3-4 h).

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/B-CLIENT-HELPER-REWARD-WALL.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, my questions in one round, then the Standard Client pictures while I'm here), then do parts B1 to B5 in order. Check every mapped fact against the code before you build on it, prove each bug with a test that fails on the old build, commit each fix with its test before the next, and book your server windows with the quest lanes by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, client 15.11
with two clients: the **Lunaris Client** (our official client: OTClient Redemption 4.1, built by
`deploy/ltc/build-ltc.ps1` from upstream zips + `deploy/ltc/upstream/*.diff` + our `deploy/ltc/fixes/*.diff` + the
overlay `deploy/ltc/client/`; the owner's copy is `deploy\out\LunarisClient`) and CipSoft's **Standard Client**.
Beta Sat 14 Nov, launch Sat 12 Dec 2026. The owner's words: stability, accuracy, quality, player immersion, Tibia
identity. The rules for every chat are in `CLAUDE.md`: read it first and follow it. At every 🛑 ask the owner with
AskUserQuestion: recommended option first, plain words.

This chat fixes what the owner found in the Lunaris Client while playing:

- **B1.** The Helper should show each spell's name.
- **B2.** The Helper should switch to the nearest monster when its target walks off the screen.
- **B3.** The Reward Wall should look like CipSoft's: the Close and History buttons are too big, and the time until the
  next server save is not centred. Do a full quality pass of the window against a picture of CipSoft's.
- **B4.** A check for chat A: the Lunaris Client draws NPC keywords the way the Standard Client does.
- **B5.** D104: the Lunaris Client is the only client we offer. CipSoft's Standard Client leaves the Downloads page,
  the release bundle and every text that offers it; it stays on this PC only as our reference.

**The owner's focus (D104, 2026-10-14):** fixes, features and stability go into the Lunaris Client. CipSoft's client is
a reference to compare with (as in B3 and B4), never a second product: spend no effort on problems only it has.

## At the start

1. Title your session "LunarisOT B: Helper and Reward Wall". Read out the owner's open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** `deploy/ltc/client/modules/game_lunaris_helpers/*`, `deploy/ltc/fixes/rewardwall.diff` (or a new fix
     after it), `deploy/ltc/feasibility/helper_suite.lua`, `helper-run.ps1`, `rewardwall_test.lua`,
     `rewardwall-run.ps1`, `deploy/tests/p4_helper_suite.lua`, `deploy/tests/rw_wall_scene.lua`; for B5
     `website/plugins/lunaris-client/*` (the Downloads page), `website/plugins/lunaris-client.json`,
     `deploy/build-bundle.ps1` (the Standard Client's zip), `deploy/linux/install.sh` if it places that zip, the
     marketing texts in `deploy/marketing/` with `FACTS.md` and `check-facts.php`; your rows in LAUNCH-PLAN, PATCHES
     and LESSONS;
   - **uses:** server 1 for `helper-run.ps1` (about 8 minutes: it drives GOD's `/test` and Bot Tester 9, so no other
     `run.ps1` may run on server 1 meanwhile), server 2 for `rewardwall-run.ps1` (about 5 minutes), the test builds
     `deploy\out\helper2` and `deploy\out\rewardwall`.
   - Message quest lane 1 (server 1) and quest lane 2 (server 2) to agree each window before you use it, and chats A
     and C (`deploy/playtest-fixes/README.md`) with your row. `git status` and `git log --since="6 hours ago"` on your
     files: another chat's uncommitted lines or a recent commit make a file theirs (message first).
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L26-L30 (client input, layouts at 1020 x 644), L43, L50 (a
     box measured with every text the code can put in it), L19;
   - memory `otclient-ltc` (whole: build and fix tools, the Helper's pitfalls, real input, the HTML engine's traps, the
     Reward Wall note), `layout-readable-symmetrical`, `ingame-text-style`, `tibiaot-project-basics`,
     `chat-prompt-kickoff`; for B5 `client-naming` (D104), `website-page-design`, `website-capitalization`,
     `website-wording-glossary`, `data-pages-must-add-up`, `vps-deploy-ops` (the release bundle);
   - `deploy/QUALITY-STANDARDS.md` 3.9 (layout checks in the Lunaris Client);
   - the reward wall chat's records: `deploy/REWARD-WALL-DEATHS-SUMMONS-CHAT-PROMPT.md`, its Phase 3 rows in
     `deploy/LAUNCH-PLAN.md` ("The reward wall chat", "Findings (the reward wall chat)"), PATCHES' rewardwall row.
4. **🛑 One round of questions** (with the pictures from step 5 if the owner prefers to show rather than tell):
   - **B1:** where the name is missing. Today every spell list already shows the name ("Light Healing", not "exura")
     and the slot's picture shows only the icon with no tooltip. Recommended: each list entry shows "Name (words)"
     where it fits, and every spell picture gets a tooltip with the name, the words, the mana and the level.
   - **B2:** confirm the rule. Recommended: the Helper only targets monsters the player can see on the game window;
     when its target leaves that window (or the server says "Target lost."), it attacks the nearest visible monster
     at once; the 3-second pause stays only after the player cancelled the attack himself (Escape, a click).
   - **B3:** whether to match the Standard Client's Reward Wall pixel for pixel where OTClient can (recommended), and
     anything else on the window that looked wrong to the owner.
5. **While the owner is here (about 5 minutes, the Standard Client on our server):** ask for three pictures, saved by
   the owner into `deploy\out\playtest-b\` (git-ignored, like the rest of `deploy\out`):
   - the Reward Wall open beside a shrine, the game window at 1280 x 800 if the owner can set it, nothing hovered;
   - the same with a bonus hovered, so you see the info box;
   - an NPC talk with highlighted keywords (Milos or Daniel Steelsoul in Edron, after "hi"), for B4.
   CipSoft's client is the reference for B3 and B4; TibiaWiki's "Daily Reward System" pictures are a second one.

## B1. The spell's name in the Helper

What the planning chat found (`deploy/ltc/client/modules/game_lunaris_helpers/`):

- Every spell list (heal slots, Caster slots, haste and shield, cures, mana training) is built by `choices()`
  (`window.lua:361-391`); the option text is `spell.name` (`:367`, through `fillCombo` `:393-404`).
- The slot's picture (`showSlot`, `:271-286`) sets only an icon from `Spells.getSpellByWords(value)`; its only
  tooltip is the "Drag a ... here" hint (`:473`).
- Names come from `HelperData.spells` (`helper_data.lua:1209` on, keyed by words, each with `name`), generated by
  `deploy/tests/p4_helper_data.lua` from the datapack: never edit `helper_data.lua` by hand; regenerate it.
- **Side bug:** some upstream `SpellInfo` entries have `clientId = 0` (Ultimate Healing, `gamelib/spells.lua:39`); 0 is
  true in Lua, so `showSlot`'s check (`:281`) passes and the slot draws clip 0, a wrong picture. Fix it with B1.
- The combo is 206 px wide (`helpers.otui:18-25`): "Intense Wound Cleansing (exura gran ico)" will not fit. Measure
  every name the lists can hold (L50) and pick a layout that fits all of them: wider combo, two lines, or a tooltip.

Build what the owner chose, with a test in `helper_suite.lua` that reads the drawn text and the tooltip of every slot
and list (and `layout_text_fits` at 1280 x 800 and 1020 x 644).

## B2. A new target when the old one walks off the screen

What the planning chat found (`engine.lua`):

- `pickMonster` (`:626-658`) takes candidates from `g_map.getSpectators(pos, false)` (`:629`), nearest first by
  default (`settings.lua:35`, distance `:566`). A candidate (`:604-607`) must be a live, visible, same-floor, reachable
  monster that is not ignored and not in someone else's fight. **Nothing checks that it is on the game window.**
- `getSpectators` covers the client's aware range, which is one square wider than the drawn window on the right and
  the bottom (`map.cpp:806-812`, `resetAwareRange`; check the exact sizes yourself). So a monster just off the window
  stays a candidate, and a hurt target is kept whatever its place (`:718`: `candidate(...) or health < 100`).
- `autoTarget` (`:707-748`) picks only when `g_game.getAttackingCreature()` is nil (`:713`). When the target leaves
  the client's view, OTClient's `Creature::onDisappear` cancels the attack, but `g_map.getCreatureById` still finds the
  creature (known creatures are kept), so `cancelledAt` is set (`:733-734`) and `:738` blocks every new pick for 3 s:
  the code treats "walked off the screen" like "the player pressed Escape" (comment `:731`).
- Nothing handles the server's "Target lost." (`onTextMessage`, `:1009-1050`).

Fix (as the owner confirmed): candidates only on the visible game window (take its size from the game map widget,
not a constant); when the target leaves it, drop it and pick the nearest visible one in the same think; the pause only
after the player's own cancel. Tests in the Helper suite (server half `p4_helper_suite.lua`): two monsters, the target
moved out of view by the server half: the Helper attacks the other within one think and never the one off the
window; the player's Escape still pauses; a hurt target that walked off is dropped. The suite never covered a target
leaving the screen: say so in the lesson.

## B3. The Reward Wall as CipSoft draws it

What the planning chat found:

- The window is upstream `modules/game_rewardwall/` (html, css, lua, `styles/*.otui`, `images/`), changed only by
  `deploy/ltc/fixes/rewardwall.diff` (no overlay files). The built copy is in
  `deploy\out\LunarisClient\modules\game_rewardwall\`.
- The reward wall chat (2026-10-07/08) fixed the texts, the hover box and the rules, and judged "like Tibia" by the
  texts only: **nobody compared the window with a picture of CipSoft's**, and no such picture is in the repo. The
  64 x 20 buttons were that chat's own choice (`rewardwall.diff`, css `.close-button`, `.history-button`; built css
  `:217-230`; html `:106-107`).
- The timer is `<div id="timeLeft" class="resting-area-time">` (html `:15`) inside `restingAreaInfo` (a 108 px
  vertical box, css `:28-32`); `.resting-area-time` (css `:43-49`) is 22 x 28 with `margin-left: 30` and no
  `text-align`, and the layout stretches it ("22x14 in 78x28" in
  `deploy\out\rewardwall\LunarisClient\lunarisclient-rewardwall.log`): its text is drawn from the left of a box pushed
  30 px right.
- `rewardwall_test.lua` (`:464-512`) checks only that the timer's text fits and that the buttons are at least 30 px
  wide: no centring and no maximum size.

What CipSoft's window looks like (the planning chat's research, 2026-10-14; pictures from 2017-2020 only, all with the
same layout: check them against the owner's 15.11 picture, which wins):

- Title "Reward Wall". A "Resting Area Bonuses" panel: the streak box (a ribbon with the streak number, a status bar
  under it), then six bonus tiles for days 2-7, the locked ones grey with their day number.
- A "Daily Rewards" panel: seven boxes in a row (the 7th the experience tile), a status bar under each (a green tick,
  a lock, or a joker cost), a thin progress track under the row. Then a premium line with a "Premium" button, then a
  large description box.
- The bottom bar: the joker count and the Instant Reward Access count with a small Store button on the left; small
  **"History"** and **"Close"** buttons side by side on the right (about 40 x 20 px each, estimated from screenshots).
- **The countdown is not a line of its own:** it is a small gold bar under ONE box: under the next reward you can
  claim ("08:29" under the 6th box, 2018), or under the streak box (the 2017 teaser, "22:59").
- Pictures: https://tibia.fandom.com/wiki/File:SU_2017_Teaser_Reward_Wall.png (538 x 491),
  https://www.tibiawiki.com.br/images/a/ae/201_streak.png (537 x 488, 2018), and two tibiaqa.com pictures of the 12.60
  window and its bottom bar (`?qa=blob&qa_blobid=10467640904840276901`, `?qa=blob&qa_blobid=5475839019657595453`).
  Open them in the browser pane to look; saving a copy is a download (🛑 ask the owner first, BATCH-RULES
  "Downloads"). Only free sources: no Firecrawl or other paid tool without the owner's OK on a quote (CLAUDE.md).

Do:

1. Measure the Standard Client's picture (from step 5): window size, every button's size and place, the timer's box
   and its text's centre, the reward boxes, the bonus row, fonts and colours. Write the numbers into a short table in
   your PATCHES row or the test's header.
2. Change the css/html (in a fix diff after `rewardwall.diff`) so the Lunaris Client matches. Mind OTClient's HTML
   traps (memory `otclient-ltc`: text nodes take the box's full width, `*if` builds hidden branches, the flex pass).
3. A layout test in `rewardwall_test.lua`: each button's size and place within 1-2 px of the measured numbers, the
   timer's drawn text centred in its box (centre to centre within 1 px), every text inside its box (L50: with every
   text the code can put there, a long countdown too), at 1280 x 800 and 1020 x 644 (L29).
4. Then a quality pass of the whole window against the picture (spacing, alignment, symmetry: the owner's rule in
   memory `layout-readable-symmetrical`). List every difference you leave, with its reason, for the owner.
5. Show the owner both pictures side by side before you commit (owner at the end, or the 🛑 the README names).

## B4. NPC keywords in the Lunaris Client (for chat A)

Chat A puts the `{keyword}` highlights back into the NPCs' lines. The upstream console draws them (`game_console`
`getHighlightedText`, colour #1f9ffe, clickable) and `deploy/ltc/fixes/npc-text-keywords.diff` cleans the text over the
NPC's head. TibiaWiki "NPCs Channel": NPC text cyan #5FF7F7, the player's own text #9F9FFE, highlighted keywords
#1F9FFE (the "darker blue" the owner means). Check against the owner's Standard Client picture: the NPC's text colour,
the keyword colour, the click, the text over the head. Fix a difference if there is one (with a test), and message chat
A what you found. (15.12 replaced the NPCs channel with a dialogue window; 15.11, ours, still uses the channel.)

## B5. The Lunaris Client is the only client we offer (D104)

Do this last, after B1-B4 are committed (its Downloads zip is the client you just built). What the planning chat found
(2026-10-14):

- **The Downloads page** (`website/plugins/lunaris-client/pages/downloads.php`): the Standard Client's card
  (`:95-97`, "Classic Experience", D59), the "Pick Your Client" box and its intro (`:101`), the step "Pick a client
  above." (`:106`), the line "Both clients work with the same account and characters." (`:118`), and its checksum in
  the "Important" box (`:136-139`). `lib/Downloads.php:18` maps `'official'` to `LunarisOT-client.zip`.
  `website/plugins/lunaris-client.json`'s description names both clients.
- **The release bundle** (`deploy/build-bundle.ps1`): it stages the Standard Client (`:293`), sets our game key in its
  `client.exe` (`deploy/patch-standard-client.ps1`, `:308`), runs the release check on its files (`:311-314`) and zips
  `LunarisOT-client.zip` with its checksum (`:316-320`; listed at `:63`). Stop building and shipping it; check
  `deploy/linux/install.sh` and the release docs (`deploy/BOSS-SPRITES.md` section 9, `deploy/DEPLOY.md`) for the zip.
  Keep `patch-standard-client.ps1` and the owner's local copy working: it stays our reference. This also means we
  stop handing out CipSoft's files ourselves.
- **The marketing texts:** about 25 files in `deploy/marketing/` name the Standard Client (the creator kit, the
  Discord announcements and "pick your client" post, the OTLand and otservlist listings, the news, posts and clips;
  `out/` holds the generated copies). Change the sources, regenerate `out/` with the tool that made it (check how:
  `fill.php`), and add the old claim to `check-facts.php` so it fails if it comes back (as D78's words did, L55).
- **Elsewhere:** `website/plugins/lunaris-rankings/pages/livestreams.php:91` badges a stream "Standard Client" (keep
  or drop: a stream from CipSoft's client can still exist; decide and say why); the Lunaris Client's own texts, the
  FAQ, Server Info, the GM handbook, the Support page: search the repo for "Standard Client", "Classic Experience",
  "both clients", "pick a client" and judge each (a record of history stays as it is; a text players read changes).
- Mind the owner's website rules (memories above): Title Case, plain words, a scannable page, page checks at 1280 and
  375 px, the Twig cache cleared (`tools\php\php.exe setup\myaac-clear-cache.php`), `deploy/tests/website-suite.ps1`.
- **Show the owner the new Downloads page before you commit** (1280 and 375 px pictures).

## Testing and the definition of done

- Every fix has a test that fails on the old build (build the old client into a scratch `-Out`, never into
  `deploy\out\LunarisClient`; lesson L58) and passes on the new one, in a runner in the same commit.
- `helper-run.ps1` whole suite and `rewardwall-run.ps1` pass; the build's own guards pass (`check-styles.ps1`,
  `check-lua.ps1`); the Canary log of each server window is clean from your start mark (L06).
- B5: `php -l` on changed PHP, `deploy/tests/website-suite.ps1`, `deploy/marketing/check-facts.php`, the page checks;
  `build-bundle.ps1` run only into a scratch `-Out` (lesson L58), and every test that calls it run after your change.
- Your own diff read line by line (CLAUDE.md 5). No Critical-class change is expected here; if one turns up, an
  adversarial review first.
- At the end: rebuild the owner's copy (`deploy\out\LunarisClient`, with `-Exe C:\ltcb\bin\otclient_gl_x64.exe`) and
  the Downloads zip, and the test builds the suites use (`helper2`, `rewardwall`; memory `otclient-ltc`), from your
  last commit (a "+" in the label means uncommitted changes: commit first).
- Records: PATCHES rows; the tracker's Phase 4 rows (your chat's row, "Findings (B: Helper and Reward Wall)"), D104
  marked built (a dated line in its row: your commits); an Owner to-do "try the new client and look at the Downloads
  page" with what to look at; a lesson in `deploy/LESSONS.md` (the reward wall was judged
  by its texts, never by a picture of CipSoft's window; the Helper suite never moved a target off the screen: what
  check now blocks each); `tools\php\php.exe tools\records-check.php` before and after; the session log; your board
  row to "Finished".
- **The next chats** (CLAUDE.md section 2, owner 2026-10-14): end by telling the owner which chats should follow (if
  any), each with its model (Opus 5.5 or Fable 5.1), effort, a prompt file and a kickoff, and what can run side by
  side.
