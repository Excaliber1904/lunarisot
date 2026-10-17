# Prompt H: CipSoft's redesigned NPC trade window in the Lunaris Client

Written 2026-10-16 by chat G (`G-NPC-TALK-AT-ONCE.md`, part G3), at the owner's request. At G3 the owner chose
CipSoft's NPC dialogue window and kept today's trade window for now: "Let’s keep todays trade as recommended, but I
want you to craft a detailed prompt that a new max chat can’t work on to get the redesigned trade window implemented
properly when I choose to have it done" (the owner's words, 2026-10-16; read as "can work on"). This is that prompt.
**Start it only when the owner says so.**

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort (the owner asked for a max chat). A trade moves gold and items: the
  Critical class (`CLAUDE.md` section 3). The window is client work, but every purchase and sale goes through the
  server, so the tests are real trades on a test server, with the database checked before and after, and an
  adversarial review before the commit.
- **Order:** after chat G's G3 commit (the NPC Dialog Window: `deploy/ltc/client/modules/game_npc_dialog/`,
  `deploy/ltc/fixes/talk-npc-window.diff`, the server gate in `data/modules/scripts/npc/npc_dialog.lua` and
  `data/scripts/creaturescripts/player/lunaris_npc_dialog.lua`). It builds on them. Check `git log` for the commit.
- **Side by side:** it can run beside datapack and quest chats. It changes the Lunaris Client's `game_npctrade`,
  `game_npc_dialog` and maybe `client_options`; any other client chat that holds those files goes first or agrees an
  order by message. The owner's client copy and the Downloads zip are rebuilt by one chat at a time.
- **Servers and bots:** server 2 for the client runs, with a test character of its own (as `npc-talk-run.ps1` makes
  "Talk Tester", whom `deploy/ltc/feasibility/npc-window-run.ps1` plays), never a bot another test uses; book every
  window by message.
- **Owner:** about 10 minutes at the start (the look and one or two choices, with pictures), about 15 minutes at the
  try-out (buy, sell, sell all at two NPCs).
- **Estimated work:** about 10-16 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/H-NPC-TRADE-WINDOW.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, then my questions with the pictures while I'm here), then do parts H1 to H4 in order. Check every mapped fact against the code and the sources before you build on it, prove each change with a test that fails on the old build, test every trade for real on a test server with the database checked before and after, get an adversarial review before the commit, and agree every server window and shared file with the chats that hold them. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack, client 15.11. The **Lunaris Client** (OTClient Redemption 4.1, built by `deploy/ltc/build-ltc.ps1`) is the
one client we ship and fix (owner D104). CipSoft's **Standard Client** is the reference for looks and behaviour. The
rules for every chat are in `CLAUDE.md`: read it first and follow it. At every 🛑, ask the owner with AskUserQuestion,
the recommended option first.

**This chat:** CipSoft's redesigned NPC trade (15.12 and later) in the Lunaris Client, beside the NPC Dialog Window that
chat G built, with every trade path tested for real.

## At the start

1. Your session title: "LunarisOT H: NPC trade window".
2. The owner's open to-dos: `tools\php\php.exe tools\improvement\records-view.php --owner-todo`, briefly.
3. `ListAgents`, `deploy/TEAM-BOARD.md`, your row (the files below, server 2 windows), messages to the chats whose areas
   touch yours (any client chat, any chat holding `game_npctrade`).
4. **Reading:**
   - `deploy/LESSONS.md` index; L76 and L81 (CipSoft's look measured, not guessed), L83 (shared tools), L58 (test builds
     never in `deploy\out\LunarisClient`), L02-L05 (money).
   - Memory `otclient-ltc` (all of it: the HTML engine traps, the fix diffs, real input, test builds), `tibiaot-project-basics`.
   - Chat G's records: `deploy/PATCHES.md` rows "talk-npc-window" and "game_npc_dialog", the D113 lines in
     `deploy/LAUNCH-PLAN.md`, and its investigation summary below.
5. 🛑 **The owner's questions** (after H1's research, with pictures side by side): see H1 step 3.

## What exists (chat G, 2026-10-16; check each line against the code before you build on it)

- **Today's trade window (kept by the owner at G3):** OTClient's "legacy" one, `modules/game_npctrade/templates/
  npctrade_legacy.otui` with `controllers/npc_legacy_ui.lua` (read the built copy in `deploy\out\LunarisClient\modules`;
  change it through a fix diff). It opens on the server's open-trade packet (0x7A, `onOpenNpcTrade`), closes on 0x7C,
  and sends `g_game.closeNpcTrade()` on its own close.
- **OTClient's redesigned trade:** `controllers/npc_trader.lua`, `controllers/npc_options.lua`,
  `templates/game_npctrader.html` (the trade is the right half of OTClient's own dialogue window, `uiwindow` 600 px
  wide when trading). The module picks it with the feature `GameNpcWindowRedesign` (133): `game_npctrader.lua:19`,
  `self.legacyMode = not g_game.getFeature(GameNpcWindowRedesign)`, which `modules/game_features/features.lua` turns on
  only from version 1513. Every trade event is routed by `legacyMode` (`game_npctrader.lua:24-61, 128-213`).
- **Chat G's dialogue window is not OTClient's:** chat G built its own side-panel window
  (`deploy/ltc/client/modules/game_npc_dialog/`) and kept the module in legacy mode (`talk-npc-window.diff` makes a 0x1C
  open no trade window). Turning the feature on would bring OTClient's dialogue window back beside chat G's: do not
  switch it on as it is. The trade must join chat G's window, or open as its own window as CipSoft's does (H1 decides
  from the sources).
- **What the redesign lacks or does differently (chat G's investigation, code reading; check each):**
  - no Sell All button (`sellAll()` exists for bots only, `npc_trader.lua:555-597`);
  - no weight or capacity shown; `totalWeight` is computed but unused; it never listens to capacity or inventory
    changes (`npc_trader.lua:263-311`);
  - the buy price leaves out the backpacks' cost when buying in backpacks (`npc_trader.lua:305`; the legacy window
    adds 20 gold a backpack, `npc_legacy_ui.lua:250-266`);
  - its close never sends 0x7C (`onCloseNpcTrade` never calls `g_game.closeNpcTrade()`);
  - "Gold Coin" always: the C++ reads the trade's currency id and name and drops them
    (`C:\ltcb\src\src\client\protocolgameparse.cpp`, `parseOpenNpcTrade`: `msg->getU16(); // currency`,
    `msg->getString(); // currency name`). Two of our NPCs trade for tokens: Cledwyn (`npcConfig.currency = 22516`) and
    Yana (22721), `data-otservbr-global/npc/cledwyn.lua:29`, `yana.lua:35`. Check what TODAY's window shows there too:
    the player's money comes from `getTotalMoney()` (bank and gold) for version 1281 and later (`parsePlayerGoods`), so
    a token trade may show the wrong amount in both windows.
  - sell lists all items with unsellable ones greyed; amount limits differ (buy 100, or 10,000 for stackables; sell
    everything owned).
- **The window's own line to type in (optional, the owner decides at the start):** CipSoft's window has "Type here to
  chat"; chat G left typing in the console's NPCs tab, because OTClient's side panels take no keyboard (keys go only
  down a chain of focused widgets, and `GameSidePanel` and `MiniWindow` are `focusable: false`). G3's review found
  seven ways a focus change made at run time lost the game's typing (memory `otclient-ltc`, chat G's note). If the
  owner wants the line, design it so none of them can happen, and prove each with real keys (`real-input.ps1`): a relog
  in the middle of a talk, a click on the window's buttons or text then typing, Escape then a click on the line, Enter
  in WASD mode (its key-down, then its press), a minimized window, the window dragged to another panel, a modal box
  open, the talk's end.
- **The server:** Canary's shop (`npc:openShopWindow`, `Npc::onPlayerBuyItem` / `onPlayerSellItem`, the engine's
  money handling with our engine fixes in `deploy/canary/fixes/`, chat M's m08 and the gold fixes). Read the money and
  item paths and their engine tests (`deploy/tests/em_gold*`, `em_trade*`) before you rely on them.
- **The 250 ms exhaust (chat G's live test, 2026-10-16):** a word to an NPC, a purchase and a sale each set the
  player's UI exhaust, and the next of them within 250 ms is refused with "You are exhausted." (`Game::playerSpeakToNpc`,
  `playerBuyItem`, `playerSellItem`, `Player::isUIExhausted`). In G3's runs a label bought about 0.3 s after the click
  on "trade" was not bought, and a "bye" 0.1 s after a purchase was not answered; each worked a second later (the cause
  read from this code, not seen in a message). A window that sends two things at once (a word, then a purchase) must
  wait, or the second is lost.

## H1. CipSoft's trade, written down

1. **The sources (free ones only; a download needs the owner's OK with its name, source and size):**
   - TibiaWiki: `Updates/15.12.c7d92c` ("A new NPC dialogue interface makes conversations more convenient and
     immersive"; its gallery has one picture, "NHU T2 dialogue1.png", a bank talk without a trade),
     `Updates/15.13.6a3f05` (the Yes, No and Bye buttons; NPCs engaged with the attack clicks; the NPC tab no longer
     opens), the NPC trade pages and their pictures, the news archive (CipSoft's news 8541 and 8543, "A New Helping
     Hand"). TibiaWiki's API works where page fetches are refused: `api.php?action=parse&page=<page>&prop=wikitext`.
   - tibia.com is behind a bot check: never bypass it.
   - The owner may take pictures in a 15.12+ Standard Client if one can reach a 15.12 server; ask, never assume.
   - OTClient's redesign copies CipSoft's look (its art: `game_npctrade/assets/images/`): use it as a lead, not as
     proof.
2. **Write down** (a file in `deploy/`, e.g. `deploy/NPC-TRADE-WINDOW.md`): where CipSoft's trade shows (inside the
   dialogue window or its own), its parts (the list, search, sort, amount, price, the buy and sell tabs, Sell All,
   weight, capacity, the currency), what it does at "bye", at walking off, with two NPCs, and what is unknown.
3. 🛑 **The owner's choices**, with the pictures side by side (lookcheck's `side.ps1`): the look (CipSoft's as far as
   the sources show it; the recommended option), anything the sources leave open (for example Sell All, which
   CipSoft's 15.11 has: keep it, recommended), and whether the window gets its own line to type in (above).

## H2. The window

- **Small diffs** (`deploy/ltc/make-fix.ps1`; a fix of a file another fix already changes must sort after it:
  `talk-npc-window.diff` changes `game_npctrade/controllers/npc_dialog.lua`, so a name after "talk-npc-window", e.g.
  `trade-npc-window.diff`; chat G's overlay module `game_npc_dialog` changes in `deploy/ltc/client/`).
- **Each lack above fixed or kept by the owner's choice:** Sell All, weight and capacity (and their refresh), the
  backpacks' price, the close packet, the currency (the C++ diff only if Lua cannot read it: D65; a `deploy/ltc/cxx`
  diff then, with its PATCHES row and the rollback exe kept, memory `otclient-ltc`).
- **CipSoft's look measured** with `deploy/ltc/lookcheck` (L76, L81): an offline probe (chat G's
  `lookcheck/npprobe/` shows how to open a module's window offline), then the window's own suite with real numbers at
  every size before the commit.
- **Options:** if the owner wants a way back to today's window, an Options setting `options-lunaris.diff`'s way.
- **The Standard Client** never gets a packet it cannot read (chat G's gate: 0x1C only after "window:1").

## H3. Tests (each fails on the old build; a test build in its own `-Out`)

- **A client runner on server 2** (as `npc-window-run.ps1`: a scene on the server, a test mod in the client, a test
  character of its own, as `npc-talk-run.ps1` makes "Talk Tester", never a bot another test uses), with the
  character's gold, bank and items read from the database before and after each trade, everything the test changes
  put back, and the server log read from the run's start (L06). Each purchase, sale and word at least a second after
  the one before, as a player's: Canary refuses one within 250 ms of the last ("You are exhausted.", see above). A new
  test character gets the server's welcome window at each login until it is answered, and that window grabs the
  keyboard (every key goes to it, whatever has the focus): answer it first, as `npc_window_test.lua` does (Escape,
  then Escape on Customise Character), and check `g_ui.isKeyboardGrabbed()` with the focus chain (memory
  `otclient-ltc`, chat G's notes).
  - buy one, buy many, buy stackables, buy in backpacks (the backpacks' price);
  - sell one, sell many, Sell All (with and without equipped items);
  - not enough gold; a full backpack; no capacity (the server's refusals shown, nothing lost or made);
  - Cledwyn's and Yana's tokens (the currency shown and taken right);
  - the window at "bye", at walking off, with two NPCs, with the trade open when the talk ends;
  - a relog during a trade; two trades in a row at two NPCs.
- **Pure logic** (prices, amounts, capacity) standalone with LuaJIT where it can be taken out (as
  `deploy/ltc/feasibility/npc_talk_pacing_test.lua` does for the console), and in `build-ltc.ps1` step 4e if it can
  block a build.
- **The guards:** `check-styles.ps1`, `check-lua.ps1`, `quality-gate.ps1`.
- **Every test in a runner** in the same commit (the NPC regression's client part, as chat G's
  `npc-window-run.ps1`).

## H4. Review, records, hand-over

- **Adversarial review** before the commit (Critical class): a reviewer subagent with `CLAUDE.md` section 3 and the
  diff, asked to break it (gold or items made or lost, two clicks, a relog, a packet the client cannot read, the
  Standard Client).
- **🛑 The owner's try-out:** buy, sell and sell all at a merchant and at Cledwyn or Yana in the Lunaris Client.
- **Records:** PATCHES rows; the tracker (Phase 4 client row, an Owner to-do with what to try); a lesson if something
  slipped (`deploy/LESSONS.md`); memory `otclient-ltc` (the trade's traps).
- **Rebuild** the owner's client copy and the Downloads zip (agreed with any other client chat), and the test builds
  the suites use.
- **The next chats** (`CLAUDE.md` section 2): model, effort, prompt file and kickoff.
