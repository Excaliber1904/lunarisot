# Prompt F: Hunting Tasks in the Lunaris Client (only if the owner says yes)

Written 2026-10-15 by chat D at its end (CLAUDE.md section 2, owner D103), from its finding (10) (tracker "Findings
(D: CipSoft's look)"): our server has CipSoft's Hunting Tasks on (`taskHuntingSystemEnabled = true`), CipSoft's client
shows them as the Prey window's second tab (the owner's picture `deploy\out\playtest-b\std-d2\prey-04-tasks.png`), and
the Lunaris Client, the one client we ship (D104), has no way to see or play them. **Run it only after the owner's yes**
(the Owner to-do of 2026-10-15). Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. Client C++ in both directions of a game protocol (what the server
  sends, what the client sends), a new tab in an existing window, and rewards (hunting task points, a slot unlocked in
  the Store): the Critical class's care (progress and points), an adversarial review before the commit.
- **Order:** before or after prompt E, never beside it in the same files: both change `game_prey`. If E runs first,
  build on its window; if F runs first, E builds on F's tab.
- **Owner:** the yes first; at the end to try a task in the game.
- **Estimated work:** about 8-12 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/F-CLIENT-HUNTING-TASKS.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section, then do parts F1 to F3 in order. Read what the server sends and expects in Canary's own code before you write a byte, prove each part with a test that fails on the old build, have the change reviewed adversarially before its commit, and book your server windows by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, client 15.11.
The **Lunaris Client** (OTClient Redemption 4.1, `deploy/ltc/`, our exe `C:\ltcb\bin` with C++ fixes
`deploy/ltc/cxx/c1-c15`, made with `make-cxx-fix.ps1`) is the one client we ship (D104); CipSoft's Standard Client is
the reference. The rules for every chat are in `CLAUDE.md`: read it first and follow it. At every 🛑 ask the owner.

## What chat D found (2026-10-15; check every point in the code)

- **The server:** `server/src/server/network/protocol/protocolgame.cpp` sends the hunting tasks' data (0xBA basic data:
  the races and their difficulty, the options' kills and rewards; 0xBB each slot's state: locked, inactive, a choice of
  creatures, a full list, active with kills, completed) and reads the client's 0xBA (`parseTaskHuntingAction`: slot,
  action, upgrade, race); `server/src/io/ioprey.cpp` holds the rules; `config.lua` `taskHunting*` the prices and times.
- **The client:** `src/client/protocolgameparse.cpp` `parseTaskHuntingBasicData` reads 0xBA into nothing (or, with the
  15.20 feature `GameTaskboard`, into the soul seals of the newer Task Board) and `parseTaskHuntingData` reads 0xBB into
  nothing; `protocolgamesend.cpp` has no 0xBA sender. `modules/game_taskboard` is the 15.20 Task Board (bounties,
  weekly tasks, a shop), not 15.11's Hunting Tasks.
- **CipSoft's look:** `prey-04-tasks.png` (three slots like Prey's: "Selected: <creature>", the 3 x 3 grid, "Amount:"
  100 or 200, the list reroll, the wildcard pick, a claim button; the locked slot "Unlock permanently"; the footer's
  hunting task points), `-05`, `-06` (hovers). CipSoft's words in `client\bin\client.en.qm` (memory `otclient-ltc` has
  chat D's reader).

## At the start

1. Title "LunarisOT F: Hunting Tasks". The owner's open to-dos briefly. `ListAgents`, `deploy/TEAM-BOARD.md`, your row
   (files: a new C++ fix c16 in `deploy/ltc/cxx/`, `game_prey` through a new fix diff, a test runner; uses: the exe
   build `C:\ltcb` (announce it: every chat's test clients copy that exe; keep the c15 exe in `C:\ltcb\bin-c15`), a
   server window).
2. Read `CLAUDE.md`, lessons L81, L76, L58, L10; memory `otclient-ltc` (C++ fixes c13-c15: how a packet reaches Lua,
   the rollback copy), `canary-engine-pitfalls`; PATCHES c15's row (a client C++ fix with its test).

## F1. The protocol (C++ c16)

Hand 0xBA's and 0xBB's fields to Lua (`g_game.onTaskHuntingBasicData`, `g_game.onTaskHuntingData`, as c15 hands the
Reward Wall's state), keeping the 15.20 path as it is; add `g_game.sendTaskHuntingAction(slot, action, upgrade, raceId)`
writing exactly what `parseTaskHuntingAction` reads. A LuaJIT or offline test of the bytes, and the old exe failing it.

## F2. The tab

The Prey window's "Hunting Tasks" tab as CipSoft draws it (the method of `PATCHES` "The Exaltation Forge as CipSoft
draws it"; if prompt E has rebuilt the window, its tab bar). Every action CipSoft's offers: choose a creature, the list
reroll (gold), the pick from the full list (wildcards), the amount, cancel, claim; the points in the footer.

## F3. Tests

A runner on a server (a test character of its own, its rows copied and put back, as `forge-run.ps1`): each state the
server can send, each action, the points before and after a claim, a relog in the middle of a task, two clicks at once
on claim (the server must give the reward once). The adversarial review (CLAUDE.md 5) before the commit.

## Done

As prompt E's "Testing and the definition of done": tests that fail before, the build's guards, Canary's log clean,
the owner's copy, the Downloads zip and the test builds rebuilt, records, the next chats.
