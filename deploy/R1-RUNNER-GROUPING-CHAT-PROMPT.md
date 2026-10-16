# Prompt: R1, the beta readiness chat (every test in a runner, the risky ones fixed first)

Written 2026-10-15 by the quality gate chat ("LunarisOT quality gate: the gate, luacheck, runners, test tools") at the
end of its task (owner D103: the next chats, each with its model, effort and prompt). Why this chat now:

- **301 tests in `deploy/tests` are in no runner** (the gate's check "orphans", `tools/quality-gate/known-orphans.txt`):
  a test no runner calls stops protecting us (CLAUDE.md section 4, lesson L06). One already failed unseen for ten days
  (`p5_name_corpus`, fixed in 1600a85f).
- **23 of them can change or hang a shared server** if a runner called them as they are: stubs left on an error, an
  UPDATE of the real boosted pair, edits of server 1's `config.lua`, a depot fill that hung server 2 on 5 Oct.
- **The proposal is written:** `deploy/tests/RUNNER-GROUPING.md` (a9f99894): each orphan, the runner it fits, its run
  line, bots and server, the 23 to fix first with their file:line, the obsolete ones (D93, D102, D66). R1 decides.
- **The beta is Sat 14 Nov.** The regressions that run before it should cover what we built.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high**. Tests and runners, no money path, no engine, no client C++; the risk is a test
  that changes a shared server or a bot, which the test hygiene rules, a snapshot before and after, and a booked window
  per server carry. Fable 5.1 is not needed. It is long (about 12-16 h): work in parts and commit each part; a second
  session continues from the board row and the tracker if the first one ends.
- **Order:** it can start now. **Side by side with** any chat that does not hold the runners below; it uses servers 1
  and 2 and Bot Testers 1-10 in booked windows only.
- **Owner:** a few minutes at the start (the to-dos); a 🛑 for each test to retire (section 16 of the proposal).

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as R1, THE BETA READINESS CHAT. Read deploy/R1-RUNNER-GROUPING-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the messages, the reading list). Then do parts A to E in order. Book every server and bot window by message first, snapshot every bot you touch, and run scripts\quality-gate.ps1 before every commit. At the end, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack (`server\data`, `server\data-otservbr-global`; our files also in `deploy\server-overrides`), our MyAAC website,
our Go login server, MariaDB, the Lunaris Client (D104). The beta is Sat 14 Nov 2026, the launch Sat 12 Dec.

This chat, **R1, the beta readiness chat**, puts every test that still protects something into a runner, fixes the
tests that would hurt a shared server first, and retires the obsolete ones with the owner's OK. It adds no game feature
and changes no game file.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option
first, plain words.

**The rules for this chat:**

- **Before every commit:** `powershell -ExecutionPolicy Bypass -File scripts\quality-gate.ps1` (the staged files);
  before your hand-over `-All`. When you add a test to a runner, take its line out of
  `tools/quality-gate/known-orphans.txt` in the same commit (the gate reports it "gone" otherwise).
- **Runners you may edit:** `tools-suite.ps1`, `website-suite.ps1`, `engine-suite.ps1`, `systems-suite.ps1`,
  `login-suite.ps1`, `release-suite.ps1`, and the gate's server-tier list (`tools/quality-gate/gate.php`
  `$SERVER_TIER`), each only while no other chat holds it (`git status`, the board, the 6-hour rule).
  **Not yours:** `quest-regression.ps1` (the quest chats) and `npc-regression.ps1` (its next holder: chat G or N2):
  send their holders the rows (RUNNER-GROUPING.md sections 11 and 12) and record them in the tracker.
- **A shared tool is changed in a scratch copy** and tested through its test's path override, and reaches the working
  tree only at its announced commit (lesson L83). A runner's own test, if it has one, runs before its commit.
- **Servers:** one run per server (the lease in `run.ps1` enforces it since this task's start). Book server 1 or 2 by
  message with every busy chat that uses it, with the time and the bots. Read the Canary log from each run's start: a
  new `[error]` fails the run (L06). Never `-Restart` a server another chat uses; never across 06:00 (the daily save).
- **Bots:** `bot_snapshot.php save` before your first run of a session, `compare` after each group (every bot a group
  touches, not only Bot Tester 1: the proposal's "Bot snapshots" note).
- **Only free sources**; no Firecrawl, PixelLab, Weave or other paid tool; every subagent's prompt says so.
- **Tool traps:** memory `tibiaot-project-basics` and `quest-bot-testing`; lesson L19.

## At the start

1. Title your session "LunarisOT R1: every test in a runner". Read out the owner's open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (owns: the runners above while you hold them, the tests you fix,
   `known-orphans.txt`, `RUNNER-GROUPING.md`; uses: servers 1 and 2, Bot Testers 1-10, in booked windows).
3. Read: `CLAUDE.md` sections 2-6; `deploy/tests/RUNNER-GROUPING.md` in full; lessons L06, L07, L15, L31, L62, L69, L83;
   `deploy/quest-chats/BATCH-RULES.md`; the tracker's "Findings (the quality gate chat, 2026-10-15)" (2), (11), (12),
   (13) and "Findings (quality review 2026-10-06)" (16).
4. Run `scripts\quality-gate.ps1 -All` once: the list may have changed since the proposal (other chats add tests).

## Part A: fix first (RUNNER-GROUPING.md section 15)

For each of the 23: read the test, fix what makes it unsafe (a stub restored in a `pcall`/`finally` on every path, a
real row written back as it was read, a config change on a copy or server 2 only, a bounded loop), and prove it the
CLAUDE.md way: the fix's check fails on the old test file (a copy), passes on the new. Tests of the quest chats' files
are theirs: send the line instead, and record it. Include the `/test` guard's blind spot (finding (2) of the quality
gate chat's row): a test that rebinds a global name (`addEvent`, `Creature`) is put back by the harness too, with a
test like `tools_test_guard.php`'s (`server\data\scripts\talkactions\god\tibiaot_test.lua`, both copies, announced
before it is written into `server\`).

## Part B: the offline and website groups

Sections 2-8 of the proposal: tools-suite, the install and ops checks (the server tier's list), the scratch-database
group, the website suites (read only, `-WithBots`, a new `-WithWrites` group one at a time), login-suite. Run each group
once after adding it, with its announcements.

## Part C: the server groups

Sections 9 and 10: engine-suite and systems-suite (server 2). First the wrappers that hard-code server 1 get a
`-Server` option, and the suites snapshot every bot their tests use. Add them in small groups; run each group in a
booked window; a test that fails is fixed (yours) or recorded with its owner (another chat's). The lease for a whole
suite run: finding (12) of the quality gate chat's row (one line in each suite you hold).

## Part D: proposals, obsolete, helpers

- Sections 11 and 12: send the quest chats and the holder of `npc-regression.ps1` their rows, one message each, and
  record them in the tracker.
- Section 16: 🛑 the owner decides each obsolete test (retire it, or keep it as a record and list it in
  `known-orphans.txt` with the reason).
- Section 14 (tools and generated data): a "tool" kind the scan skips (a header line or a folder), with a seeded test in
  `tools_quality_gate.php` and a mutation in `tools/quality-gate/mutation-check.php`.

## Part E: records and hand-over

- The tracker: strike what you fixed ("fixed by R1 in <commit>, test <name>, <date>"); the quality gate chat's (11) and
  (12), the quality review's (16) and (18) where they are done; your own findings with owners and severity.
- Lessons: a "Seen again" on L06 for each case you fix; a new lesson for anything that slipped.
- `RUNNER-GROUPING.md`: a dated status line per section (done, sent, open).
- Board row to "Finished"; the next chats (CLAUDE.md, D103).
