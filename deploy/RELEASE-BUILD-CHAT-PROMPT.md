# Prompt: the release build chat (the launch packages and the VPS carry only what launches: D93, D99, D100)

Written 2026-10-07 by client chat 3 at the owner's request ("whats next? lets get a task for opus 5.5 extra that we
still need to get done"), with the owner's decisions of the same evening (D99: "we are holding off on our custom stuff.
we wont ship them to the vps as they wont be on launch. the only thing i want to keep is our custom map area with the
monster spawns as a hunting area for now"; D100: the Almanac of the Dark Orders launches too, on real Tibia monsters
and a real boss, reworked by C5, `deploy/quest-chats/C5-ALMANAC-REAL-CREATURES.md`). Everything below the line is the
prompt.

- **Model and effort:** Opus 5.5, **extra** effort. The decisions exist (D93, D99, D-S2.2, D-S1.14) and so do the
  tools (`tools/boss-sprites`, `deploy/ltc/client-assets.ps1`, `build-bundle.ps1 -ClientDir`); part A is a careful
  inventory, the rest is building and proving. If part A finds that Canary itself must change (C++) to run the release
  server, the chat stops and asks the owner to switch it to max for that step.
- **Order:** before the VPS deploy week (Sun 18 - Sat 24 Oct, `deploy/VPS-DEPLOY-CHAT-PROMPT.md`): until this is in,
  `build-bundle.ps1` puts all our custom content on the VPS and in every player's package, against D93 and D99. It can
  run beside the quest chats (they use servers 1 and 2; this chat needs a server only in part D, by agreement).
- **Owner:** needed for the first round of questions (about 5 minutes, after a 30-minute read-only inventory), maybe
  one more after part A. Nothing to try at the end: the VPS deploy chat uses the result.
- **Estimated work:** about 12-16 h (inventory and questions 1 h, A 3-4 h, B 2-3 h, C 3-4 h, D 2-3 h, E 1 h, F only
  if time).

**To start the chat, paste this** (Opus 5.5, extra effort; stay for the first questions, about 30 minutes in):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/RELEASE-BUILD-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages to the other chats, the reading list, the read-only inventory, then my questions), then do parts A to E in order (F only if time). Find out how things really work before changing them, prove each change with a test that fails on the old code, commit each part with its test before the next, never overwrite my copy of the client or the real server files, and talk to the other chats before you use a server. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 server, client 15.11, two clients:
the **Lunaris Client** (our official client, "Recommended": OTClient 4.1 with our modules, our own exe, our updater
and installer; memory `client-naming`, `otclient-ltc`) and CipSoft's **Standard Client** ("Classic Experience").
Launch Sat 12 Dec 2026, beta Sat 14 Nov, the VPS deploy in the week of 18 Oct. My words for this project: stability,
accuracy, quality, player immersion and Tibia identity. The rules for every chat are in `CLAUDE.md` (D85): read it
first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option first, plain words.

**Why this chat exists.** We built our own content on top of the real game, and both local test servers and
`client\assets` carry it so we can test it. But I decided it does not launch:
- **D99 (2026-10-07, my words):** "we are holding off on our custom stuff. we wont ship them to the vps as they wont be
  on launch. the only thing i want to keep is our custom map area with the monster spawns as a hunting area for now."
- **D100 (later the same evening, my words):** "i want to include the almanac of dark orders quest. but we will use
  monsters and a boss already in tibia ideally ones not used very much that way it feels a bit unique. must still be
  monsters and boss and loot that is appropriate for the level requirements." The chat C5
  (`deploy/quest-chats/C5-ALMANAC-REAL-CREATURES.md`) does that rework beside this chat.
- **D93:** the custom items are paused: all 26 Phase Regalia objects (ids 64000-64025) stay out of every package and
  off the VPS. Nothing is deleted.
- **D-S2.2:** art I haven't approved never reaches a tester or a player. **D-S1.14:** Antirra Grayhound's sprite is
  held (its sources carry a `"hold"`), not installed.

So the release carries the real game (CipSoft's 15.11 client files, the OTServBR map and datapack with our fixes and
systems) plus **our own Hall of Phases map** (`data-otservbr-global/world/custom/lunaris-hall-of-phases.otbm` and its
spawns) **and the Almanac of the Dark Orders quest, as C5 reworks it on real Tibia creatures and a real boss**. Held
(in the repo and on the local test servers, out of the release): the Almanac's custom creature types (moonbound
werehyaena, moonbound shaman, phase keeper, moonwailer, bound werehyaena, Antirra's echo) and Antirra Grayhound as a
creature with her Bosstiary race 10001, once C5 has replaced them; Antirra's sprite (held, D-S1.14); the Phase Regalia
(its 26 items, its code, its roll in the reward chest, its commands); and any other content of ours that I name in
your first question. Our systems and fixes (VIP and loyalty, the daily rewards, the boosts, the Helper, the Store, the
Moon Hunts, our engine diffs, the real Tibia quests we built or fixed, An Ancient Feud among them) are not "custom
stuff": they launch.

Today `deploy/build-bundle.ps1` (the VPS bundle and, with `-Domain`, the players' clients) takes `client\assets` as it
is and copies `deploy\server-overrides` whole: the server's `appearances.dat` with the 26 objects, `items.xml` with
their entries, the Phase Regalia's and the Almanac's scripts and registrations. The tracker's open item (Phase 4,
"Open item: the beta packages without art the owner hasn't approved", widened by D93 and D99) describes the need.

**What "done" means:** one command builds everything that reaches players (the Standard Client package, the Lunaris
Client zip, its signed update feed, the VPS bundle with its server files and datapack, the website's creature pictures)
from a **release list**: what launches of our own content (today: the Hall of Phases map and the Almanac as C5
reworks it, nothing else).
A check stops that build when anything held gets in. Proven by tests that fail on today's scripts, with the release
server started and a release client logged in and hunting in the Hall of Phases.

## At the start

1. Title your session "LunarisOT release build: what launches, packages and VPS". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** `deploy/build-bundle.ps1`, `deploy/ltc/client-assets.ps1`, `deploy/ltc/build-ltc.ps1` (only what the
     release needs), `tools/boss-sprites` (a release build), `deploy/linux/install.sh` (only if part A shows it must
     change), a release list and its check (new), new tests under `deploy/ltc/feasibility/` or `deploy/tests/`,
     `deploy/BOSS-SPRITES.md` (a release section), your rows in PATCHES, LAUNCH-PLAN and LESSONS;
   - **uses:** a scratch folder of your own (`deploy\out\release-chat\`), a Canary for the release server in part D
     (agreed with the chat that holds server 2, or with me), the login server on 8088 for client logins (never
     restart it).

   Message the chats whose area touches yours: whoever holds server 1 or 2 (part D's slot); the VPS deploy chat if it
   has started (its step 4 builds the bundle: it must wait for this chat's commits); **C5** (the Almanac's rework:
   agree which Almanac files launch and which custom files stay out, and the order of your commits); the quest chats
   (the Phase Regalia is C4's work: it stays in the repo, only the release leaves it out); any chat
   changing `build-bundle.ps1`, `build-ltc.ps1`, `tools/boss-sprites` or `world/custom/` (`git log -5` on each).
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md` and the lessons on packages, appearances, the Market, the datapack
     copies and tests (L06, L11, L12, L19, L25, and any the index ties to the boss-sprites tool, the Almanac or the
     Phase Regalia);
   - memory `boss-sprites-pipeline`, `otclient-ltc`, `vps-deploy-ops`, `map-and-content-tooling` (custom maps,
     `toggleMapCustom`), `quests-and-content-plan`, `canary-engine-pitfalls` (false Actions fall through; the Market
     price map never forgets an id), `tibiaot-project-basics`, `no-implicit-downloads`;
   - the decisions D84, D88, D89, D93, D99, D100, D-AL (the Almanac), D-QC (track B), D-S1.14, D-S2.1 to D-S2.7; the tracker
     rows "Open item: the beta packages without art the owner hasn't approved", "Findings (S2 Phase Regalia art)" (3),
     (4) and (9), "Findings (S1 boss sprites chat)" (4);
   - `deploy/BOSS-SPRITES.md` sections 4 (holds, `"serverMarket"`) and 6 (the tool, and which server files an install
     records); `deploy/QUESTS-AND-CONTENT-PLAN.md` (track B) and `deploy/quests/QUEST-REGISTER.md`;
   - the code: `deploy/build-bundle.ps1` (all of it), `deploy/ltc/client-assets.ps1`, `build-ltc.ps1` (`-ClientDir`,
     `-GameKeyFile`, `-Out`), `release-update.ps1`, `deploy/ltc/minimap/hidden-areas.tsv`, `deploy/linux/install.sh`
     (what it copies from the bundle: `server-overrides`, the creature pictures, the website's `files/`),
     `deploy/VPS-DEPLOY-CHAT-PROMPT.md` step 4.
4. **A read-only inventory first (about 30 minutes, nothing changed):** every piece of our own content that the
   release would carry today, so my questions are concrete. Our own quests and areas (track B in the quest register and
   `deploy/quests/`: the Almanac of the Dark Orders, the Phase Regalia, and the game content chat's quests, An Ancient
   Feud and any other design of ours: say which are ours and which are real Tibia quests we built or fixed), our own
   items, outfits, monsters, bosses and NPCs, their scripts and registrations in both datapack copies, and what the
   website and the marketing texts show of them. A table: what, where (files), launches or held (by D93/D99, or "to
   ask").
5. **🛑 Questions for me** (one round, plain words, with the table):
   - **What is "custom stuff"?** The table's "to ask" rows: for each, held at launch (recommended for everything of
     ours that is not a fix to the real game) or launches?
   - **The Hall of Phases on the minimap:** it launches with the Almanac (D100), so its parts open as the quest opens
     them; D89 keeps closed parts off the minimap until they open to players. Do its inner parts (behind the Gate and
     the Door of Phases) show from the launch (recommended: yes, they are open to players through the quest), or stay
     hidden?
   - **The release list:** an explicit list in the repo, each entry naming my decision (recommended), or another way?
   - Anything only I can do comes right after this round.

**Traps (read before part B):**
- **`build-bundle.ps1 -Domain` overwrites my copy of the client:** it runs `build-ltc.ps1 -Out deploy\out`, which
  rebuilds `deploy\out\LunarisClient` (my test-channel copy, build "2026-10-07 de215603"). Never run it as it is for a
  test: add an `-Out` for a scratch folder first.
- **It also signs a stable release with the real `stable-a` key** into `deploy\out\update`, whose serial only grows.
  Tests use the test channel and key, in a scratch feed; never sign a test release with `stable-a`.
- **No production game key on this PC yet** (`deploy\keys\game-key-production.txt` comes from the VPS at its
  install): `-Domain` refuses to build the clients without it. Test with a test key file (`build-ltc.ps1
  -GameKeyFile`) in a scratch copy, never a made-up file at that path.
- **The boss-sprites tool writes the real server files it recorded** (`server\data\items\appearances.dat` and
  `deploy\server-overrides\data\items\appearances.dat`) on install, uninstall and recover. Never run them on `client\`
  or with those files: work on a scratch copy of `client\` with `-client` and `-server` pointing at scratch copies, and
  check the real files' hashes before and after each test.
- **Locally nothing changes:** `client\assets`, both test servers and both datapack copies keep all our content
  (D93: "We don't have to delete things"). The release is built from them into scratch folders, never by deleting from
  them.
- `deploy\out\tibiaot-bundle.tar.gz` is what the VPS deploy chat uploads: a test bundle goes to your scratch folder.
- No downloads: Go builds and tests run with `GOPROXY=off` (memory `no-implicit-downloads`).

## Part A: exactly what reaches players, and how to leave the held content out

Map every path from this PC to a player or the VPS, with what each takes:
- the Lunaris Client players' build (`build-ltc.ps1` via `client-assets.ps1`), its signed update feed and its minimap
  files (our own map: the Hall of Phases is drawn from the server map, `hidden-areas.tsv`);
- the Standard Client package (`New-StandardClientStage`);
- the VPS bundle: `server-overrides` (the server's `appearances.dat`, `items.xml`, every script, library, NPC,
  monster and registration of the held content in both `data/` and `data-otservbr-global/`), the custom map files and
  `toggleMapCustom`, the creature pictures from `client\assets`, anything else;
- the website on the VPS: any page that lists items, creatures or quests from these files.

Then find out how the release server behaves without the held content: how Canary treats an item that `items.xml` names
but the server's `appearances.dat` lacks (read Canary's `Items` loading and our engine diffs; prove it on a scratch
server); which of the Almanac's files launch (C5's rework) and which held files they still reach (the custom creature
types, Antirra's type and race, C4's Phase Regalia code and its hook in `reward_chest.lua`); what the lib load lists,
the Quest Log catalog, the achievements, the Hall of Fame, the Moon Hunts and the startup scripts do when a held system
is missing.

The result, in the chat and as a short note for the tracker: what must change, and the ways to leave the held content
out of the release (for example: the bundle copies a release datapack that leaves out the held files and their
registrations; or the held systems stay in, switched off by one config line that the release sets; or a mix).
**🛑 If there is a real choice, ask me** with the evidence and your recommendation: the safest is the one where the
release server never loads held code at all. D93's rule holds for all of it: the repo keeps everything; only the
release leaves it out.

## Part B: the release list and the release copy of the client files

- The release list from my answers (where it lives, what each entry names: a source folder, a map, a datapack path),
  read by every step below; held content is everything of ours that is not on it.
- A `boss-sprites` way to build **only** what the list names on CipSoft's base files, into a scratch client folder,
  with the server copy of `appearances.dat` that goes with it. Today it must give back CipSoft's files byte for byte
  (the tool's uninstall already proves that round trip: reuse its checks). It refuses a list entry that is held or
  paused.
- Tests in the tool's own suite (`go test`), each failing first.

## Part C: every release artifact from the list, and the check that blocks

- `build-bundle.ps1`: an `-Out` (scratch builds), `-ClientDir` set to the release copy for every player package, the
  server's `appearances.dat` from the release build instead of `deploy\server-overrides\data\items\appearances.dat`,
  the release datapack chosen in part A, the Hall of Phases map and the Almanac as C5 reworked them, the creature
  pictures from the release copy, the minimap's hidden areas as I decided.
- **The check that stops the build** (before anything is packed):
  - an object id in the server's `appearances.dat` that the package's catalog lacks (S2's M5: a client without an
    object misreads the login's Market price list once such an item has a price);
  - any id of held content (today 64000-64025, Antirra's outfit, effects and race) in a package, the update feed, the
    server files, the bundle's datapack or the creature pictures;
  - any held script, NPC, monster, registration or Quest Log entry in the release datapack (the list of held paths and
    names comes from part A);
  - a release copy that differs from CipSoft's base where no list entry explains it.
- The VPS deploy prompt's step 4: add a dated line that it builds the bundle this way (add, don't rewrite: CLAUDE.md
  section 2).

## Part D: proof

- **A test that fails on today's scripts and passes after** (a runner of its own, in a test runner's list): it builds
  the bundle and both packages into a scratch folder from a scratch copy of `client\` and the datapack that carry all
  our content (as they do today), and checks that nothing held reaches any artifact, that the check stops a build when
  a held piece is let in on purpose, and that my copy (`deploy\out\LunarisClient`), `deploy\out\update` and the real
  server files are unchanged (hashes before and after).
- **The release server runs:** a Canary from the release server files and datapack (agreed with the server's chat, or
  a scratch copy on its own ports; ask me before you make a database), its log read from its start (by a byte mark):
  no new `[error]` or Lua error. A server-side test on it: the Almanac starts (Suhayla) and the Hall of Phases spawns
  C5's real creatures (if C5 is not done yet, say so, and show that the check stops a release that still uses a custom
  creature type); no held item, creature type, NPC, Quest Log entry, achievement or command exists (for example
  `/regalia`).
- **A release client on it:** a release Lunaris Client (test channel, test key) logs in with a test account, walks
  into the Hall of Phases and fights there, opens the Market and the Cyclopedia's item list (no held item listed; the
  login's price list read without errors), and logs out.
- `package-run.ps1`, `keys-run.ps1` on a release client, and the boss-sprites tool's suite stay green.
- **Adversarial review** before the commit of part C (the Critical class: what reaches players): a reviewer subagent
  with CLAUDE.md section 3 and the diff, asked to get a held piece into any artifact or to break the release server.
  Fix or record what it finds.

## Part E: the records

- `deploy/PATCHES.md`: a row per change. `deploy/BOSS-SPRITES.md`: a "Release" section (the list, the command, the
  check, what to do when I approve, pause or bring back something).
- `deploy/LAUNCH-PLAN.md`: the open item marked done where it is (struck, "fixed by <your chat> in <commit>, test
  <name>, <date>"); S2's (3) and (4) the same where they are covered; D99's and D100's "to confirm" settled; new
  findings with owner and severity (the website and marketing texts that present held content go to the website and
  marketing chats); a decision row for any new answer of mine (take the number right before you stage,
  `tools\php\php.exe tools\records-check.php` before and after); the session-log row; an Owner to-do only if I must
  do something.
- A lesson if something nearly broke (CLAUDE.md section 6); memory `boss-sprites-pipeline`, `vps-deploy-ops` and
  `quests-and-content-plan` (what launches).
- Stage only your lines in shared files (`tools\php\php.exe tools\git-stage-rows.php <edits.json>`), with the index
  empty before you stage; commit messages from a file; `$LASTEXITCODE` after every native command (L19).

## Part F (only if time): two small client items from the tracker

- Phase 5 "Findings (Astra 04 verify chat, round 2)" (7): `deploy/ltc/feasibility/twowin-run.ps1` takes the login
  address as a parameter (`-LoginUrl`, default 8088), so a new login server can be tested before it is installed.
- Phase 4 "Finding: a click on the character list's Latest News card is lost now and then" (with its "seen again" on
  the "Get VIP" link, and round 2's (6)): find the cause with real input (deep-run login, many runs at 1280 x 800);
  fix it, or add what you learned to the row.

## At the end

- Move your board row to "Finished"; tell the VPS deploy chat (if it exists) and every chat whose finding you closed.
- A short plain summary for me: what would have reached players before, what the release build does now, how the VPS
  deploy chat uses it, and anything I must decide.
