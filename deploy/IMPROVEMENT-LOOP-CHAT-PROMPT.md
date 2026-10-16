# Prompt: the improvement loop chat (how we work: lessons that come back, the review that never ran, the cost of our own records)

Written 2026-10-16 by the next-chat research chat ("LunarisOT next-chat research: 2 quality tasks (prompts)"). The owner
asked whether the two quality chats (`deploy/QUALITY-GATE-CHAT-PROMPT.md`, `deploy/QUALITY-BACKLOG-CHAT-PROMPT.md`)
also cover "developing strategies or improvements and enhancements to optimize and more efficiently improve our coding,
that way we are consistently improving". They cover part of it, and both ran on the evening of 2026-10-15:

- the quality gate chat built `scripts\quality-gate.ps1` (7c3e1f6b; `-All` about 75 s), luacheck with a baseline
  (20ddb92b), the per-server lease in `run.ps1` (740e897d), and the gate's line in `CLAUDE.md` section 5 (fa5963db, the
  owner's yes). It handed the runners to R1 (`deploy/R1-RUNNER-GROUPING-CHAT-PROMPT.md`);
- the quality backlog chat closed L01, L05 and L14 (04cdba1e to 21589f9c). Its adversarial reviews caught two faults
  before their commits (L84, L85). It handed on to the second backlog chat
  (`deploy/QUALITY-BACKLOG-2-CHAT-PROMPT.md`).

Neither looked at the loop itself: why lessons come back, how the reviews keep running, what our records cost. The
outside model Sol (`deploy/SOL-STABILITY-PROMPT.md`) reviews code, not how we work. Measured on 2026-10-16, after
both quality chats' records (a snapshot):

- **Lessons come back.** 23 of the 85 lessons have a "Seen again" line, and 13 are still open:
  - L06 (tests changed the shared server) came back 4 times and is still open;
  - L19 (tool traps) and L31 (tests passing for the wrong reason) 3 times each;
  - L18 (bugs in upstream files we override) twice, still open.

  19 lessons have only a rule or a memory note as their prevention, the weakest kind (`CLAUDE.md` section 6). Tests,
  Lua and the Lunaris Client are the areas with the most lessons.
- **Records can claim a check that isn't there.** Until 2026-10-15, L25's index row named "the quality gate" as part
  of its prevention, and the gate didn't exist. The quality gate chat has since given nine lessons the check that now
  blocks each one (L06, L12, L13, L16, L18, L22, L25, L41, L55). The other lessons' claims were never checked against
  the runners.
- **The improvement loop has a gap:** the quality review night (`deploy/QUALITY-REVIEW-CHAT-PROMPT.md`, 2026-10-06)
  depended on the owner pasting it at bedtime. It never ran, and the findings it was meant to take sat nine days with
  owners like "a review night" or "a later chat".
- **Our records cost every chat time and usage:**
  - `deploy/LAUNCH-PLAN.md` is 973 KB. 28 table rows are over 5,000 characters, one is 27,871, and the Read tool
    refuses such rows, so every chat works around them;
  - the memory folder is 430 KB in 53 files (`canary-engine-pitfalls.md` 96 KB, `quest-bot-testing.md` 53 KB);
  - `MEMORY.md`, loaded into every session, is 16 KB, with index lines up to 752 characters;
  - `deploy/LESSONS.md` is 242 KB, and `CLAUDE.md` 20 KB;
  - 81 prompt files exist, each written from scratch.

  The owner weighs the weekly usage (memory `chat-prompt-kickoff`).
- **Tests are all or nothing:** the quest regression takes about 6.7 hours, and nothing maps a changed file to the
  smaller set of tests that covers it.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high**. It analyses, proposes and builds small tools. It touches no game code, no
  money path and no engine. Its changes to how every chat works go to the owner first. Fable 5.1 is not needed.
- **Order:**
  - It can start now, side by side with R1, the second quality backlog chat, the Sol steward chats, the Lua fixes
    chat, engine chat N and the quest and client chats. It touches no game, website, test or runner file.
  - Part D's lint and part E's `-Suggest` mode go into `scripts/quality-gate.ps1`. The quality gate chat has finished;
    R1 extends the gate today (68c371b7). Agree with R1 by message who adds them and when.
  - Part E's map is built from the runners as R1 leaves them: read R1's board row and agree the timing.
  - Before you edit `CLAUDE.md`, `deploy/QUALITY-STANDARDS.md` or `deploy/LESSONS.md`, check `git status` and the last
    6 hours' commits (`CLAUDE.md` section 2). Several chats add to them every day.
  - Part C's move of the records happens only after the owner's yes, in a quiet window agreed with every busy chat.
- **Owner:** a few minutes at the start (the to-dos), then three 🛑 rounds of decisions (about 10 minutes each):
  - part B: the review cadence;
  - part C: the records' structure;
  - part F: every change to `CLAUDE.md`.
- **Estimated work:** about 8-11 h. Part A 2-3 h, part B 1 h, part C 2-3 h (more if the owner wants the move done in
  this chat), part D 1-2 h, part E 1-2 h, part F 1 h.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE IMPROVEMENT LOOP CHAT. Read deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the messages to the chats it names, the reading list). Then do parts A to F in order. Parts A and B are read only. Every change to how all chats work (CLAUDE.md, the records' structure, the review cadence) comes to me first as a proposal with the recommended option, and nothing in another chat's files changes without my OK. Measure before you claim a saving. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`):

- Canary v3.6.1 with our engine diffs; the OTServBR datapack with our overrides;
- our MyAAC website, our Go login server, MariaDB;
- client 15.11: the Lunaris Client is the one we ship (D104).

Live payments start Fri 30 Oct, the beta Sat 14 Nov 2026, the launch Sat 12 Dec. Several chats work on this tree every
day (`deploy/TEAM-BOARD.md`).

This chat, **the improvement loop chat**, improves how we work, not the game:

- why our lessons come back, and what would stop them;
- how the review loop keeps running without anyone remembering to start it;
- how a chat spends less of the owner's usage reading our own records;
- how prompts and tests get chosen well every time.

My words, 2026-10-06 (D85): "The goal is to continue improving so future tasks are more efficient and effective
without producing issues." And 2026-10-16: "developing strategies or improvements and enhancements to optimize and more
efficiently improve our coding, that way we are consistently improving". The rules for every chat are in `CLAUDE.md`:
read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option first, plain words.

**The rules:**

- **No servers, no bots, no clients:** this chat runs no game test.
- **Proposals before changes.** Anything that changes how every chat works goes to me first, each with its
  recommended option, what it costs and how it is undone:
  - `CLAUDE.md` (my rulebook, D85);
  - `deploy/QUALITY-STANDARDS.md`;
  - the structure of `deploy/LAUNCH-PLAN.md`, `deploy/LESSONS.md` or the memory folder;
  - a scheduled run.
- **Another chat's records are added to, never rewritten** (`CLAUDE.md` section 2). A lesson's status line is
  corrected with a dated line and the evidence, and the chat that wrote it is told.
- **Measure before you claim a saving:** sizes, characters, line lengths, the time of a command. A record never claims
  more than is true.
- **The gate before every commit:** `scripts\quality-gate.ps1` (`CLAUDE.md` section 5); every tool you add has a test
  in a runner and a seeded failure that proves it (L31).
- **Only free sources**; no Firecrawl, PixelLab, Weave or other paid tool, and every subagent's prompt says so.
- **Tool traps:** git is `tools\git\cmd\git.exe`; the Grep tool rooted at `server` finds nothing; read
  `LAUNCH-PLAN.md`'s long rows with PowerShell (`$l = Get-Content deploy\LAUNCH-PLAN.md -Encoding UTF8; $l[<n-1>]`, in
  chunks), since the Read tool refuses them.

## At the start

1. Title your session "LunarisOT improvement loop: lessons, reviews, records, prompts". Read out the owner's open
   to-dos briefly (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row:
   - **Owns:** the report `deploy/IMPROVEMENT-LOOP-2026-10.md`, any new tool under `tools/improvement/`, your rows in the
     records;
   - **Uses:** no server, bot or client.
3. Message, in `CLAUDE.md` section 2's format:
   - **R1** ("LunarisOT R1: every test in a runner"), if it runs: it holds the runners and extends the gate. Agree who
     adds part D's lint and part E's `-Suggest` mode, and when part E's map can read the runners;
   - **the second quality backlog chat** and **the Sol steward chats**, if they run: an FYI, no overlap (you touch no
     game, website or test file, and Sol reviews code, not process);
   - **the Astra 03 verify chat** ("Website accounts review round 2"): its board row still holds `CLAUDE.md`,
     `QUALITY-STANDARDS.md`, `LESSONS.md`, `TEAM-BOARD.md` and `QUALITY-REVIEW-CHAT-PROMPT.md` (since 2026-10-05; it
     looks stale: tell the owner, don't delete it);
   - every busy chat before part C's dry run, and again before any move.
4. Read:
   - `CLAUDE.md`; `deploy/QUALITY-STANDARDS.md`; `deploy/LESSONS.md` (the index in full, then every lesson with a "Seen
     again" line and every open one);
   - `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` (what the review night was, and why it never ran);
   - memory `MEMORY.md`, `rules-quality-lessons-team`, `chat-prompt-kickoff`, `track-unfixed-findings`,
     `owner-reminders`, `tibiaot-project-basics`;
   - three of the best recent prompts as models: `deploy/ENGINE-CHAT-N-PROMPT.md`, `deploy/LUA-FIXES-CHAT-PROMPT.md`,
     `deploy/playtest-fixes/G-NPC-TALK-AT-ONCE.md`;
   - what the two quality chats did and handed on: their records commits 559ab69f and 21589f9c, lessons L83-L85,
     `tools/quality-gate/` (the gate's checks, its known failures, the luacheck baseline), and the prompts of the
     chats they started: `deploy/R1-RUNNER-GROUPING-CHAT-PROMPT.md`, `deploy/QUALITY-BACKLOG-2-CHAT-PROMPT.md`. Take
     none of their work;
   - the top of `deploy/SOL-STABILITY-PROMPT.md` (its tracks), so part B's cadence counts Sol's reviews in;
   - `tools/records-check.php` and `tools/git-stage-rows.php`: what any change of the records' format must keep working.

## Part A: the lessons as data (read only)

1. **Classify all 85 lessons** (and any added since) in one table:
   - the area;
   - why it got through: no test of that kind, a missing rule, a wrong idea of how Canary, MyAAC or OTClient behaves,
     a process gap, or a tool trap;
   - how often it came back;
   - its prevention's strength (a check that blocks, a rule, a memory note);
   - whether that check really exists and a runner calls it today: open the file and find the runner row.
2. **For every lesson that came back or is still open:**
   - why its prevention didn't hold (a rule nobody reads at the moment it matters, a check that runs only by hand, a
     check with a gap);
   - the strongest practical prevention now: a gate check, a quest-audit check, a tools-suite test, a template line;
   - who builds it.
3. **Records that claim more than is true** (as L25's row did until the gate existed): a dated correction line on
   each, with the evidence, and the chat told.
4. **The ranked list "rules that should become checks"**, with each check's design (what it scans, how it is proven to
   fail, its runner) and its owner: R1 for runner-shaped checks, the chat that owns the area for the rest, or this chat
   in part D for tools that hold no other chat's files.

## Part B: a review loop that runs by itself

1. **Why the review night never ran,** from the records: it needed the owner at bedtime, and its prompt was a
   snapshot of 2026-10-06 (the busy chats, their windows), stale by the next day.
2. 🛑 **Propose a cadence** that doesn't depend on anyone remembering. Options to weigh, each with its cost in usage:
   - a standing review prompt that reads a queue file, not a dated snapshot: the review prompt rewritten as a living
     one (the Astra 03 verify chat's file: with my OK);
   - a gate or records check that lists, at every chat's start, the findings older than N days whose owner is
     "a review night", "a later chat" or "the next chat that ...";
   - a scheduled run (a Claude Code scheduled task): only with my explicit yes. It is a standing configuration, and
     the scheduled-task tools ask for it.

   Recommend one, with what it costs a week.
3. **The unowned findings today:** a list of every tracker item whose owner names no chat that exists or is queued,
   with its age. The research of 2026-10-15 found dozens; the two quality chats took some and gave their own findings
   owners (their rows "Findings (the quality gate chat, 2026-10-15)" and "Findings (the quality backlog chat,
   2026-10-15)"). Give the rest an owner proposal, or a recorded "won't fix" with its reason, for my OK.

## Part C: the cost of reading our own records (the owner's weekly usage)

1. **Measure what a chat start costs today:** the bytes and approximate tokens of `CLAUDE.md`, `MEMORY.md`, and the
   reading list a typical prompt gives (the lessons index, a findings row, two memory files). Also count how often the
   Read tool refuses a `LAUNCH-PLAN.md` row (28 rows over 5,000 characters on 2026-10-15).
2. 🛑 **Propose a structure** with its before-and-after numbers, for example:
   - findings one item per line, in a findings register like the lessons index, with finished items moved to a dated
     archive file;
   - the session log archived by month;
   - memory index lines at most about 150 characters, with the details inside the files;
   - the largest memory files split by area (`canary-engine-pitfalls.md` 96 KB, `quest-bot-testing.md` 53 KB). The
     `anthropic-skills:consolidate-memory` skill can help.

   Say what every tool that reads the records needs (`records-check.php`, `git-stage-rows.php`, the gate's table check,
   the prompts that name rows by title), and how a chat finds a moved item (a stub line where it was).
3. **A dry run only:** a tool (`tools/improvement/records-split.php`) that writes the new structure into a scratch
   folder, with a check that nothing is lost: every item and every number is found again in the output. The real move
   happens only after my yes, in a window agreed with every busy chat, because every chat edits `LAUNCH-PLAN.md` and
   `git-stage-rows.php` needs exact text. It is done by this chat at its end or by a follow-up chat, as I choose.

## Part D: prompts and hand-overs

1. **A prompt checklist** from the best recent prompts and from what went wrong in others. For example:
   - the files to stay out of;
   - server windows booked by message;
   - "check every mapped fact against today's code";
   - owner-present steps first;
   - the kickoff in a text block;
   - the model and effort with one line on why;
   - the side-by-side and order lines;
   - fail-first tests.

   Add it to memory `chat-prompt-kickoff` and, with my OK, as a short section in `QUALITY-STANDARDS.md`.
2. **A prompt lint** (`tools/improvement/prompt-check.php`): a new `deploy/*PROMPT*.md` or prompt folder file has the
   kickoff, the model and effort line, the order and side-by-side lines, an "At the start" section, and the `---` line.
   Prove it fails on a prompt with a part removed. Then run it on the 81 existing prompts and report, without changing
   them. It goes into the gate (agree with R1 who adds it).

## Part E: which tests for which change

1. **A map from paths to the tests that cover them**, built from the runners' rows and the test files' headers. For
   example:
   - `data/npclib/**` → `npc-regression.ps1`;
   - `login.lua` → the systems suite and the login tests;
   - a quest's files → its `quest-regression.ps1 -Only <key>` row;
   - `website/system/**` → `website-suite.ps1`.

   Note where no test covers a path.
2. **A smoke tier for the shared hot paths**, under about 20 minutes on one server: which existing tests to put in it,
   as a proposal for R1 and the runners' owners. Don't edit their runners.
3. **The map into the gate:** a `-Suggest` mode of `scripts/quality-gate.ps1` that prints, for the changed files, the
   server-tier commands to run. Agree with R1 who builds it; it only prints, it never runs them. Change the gate in a
   scratch copy and test it through its path override, never in place while other chats run it (lesson L83).

## Part F: the report, the decisions, the hand-over

1. **The report** `deploy/IMPROVEMENT-LOOP-2026-10.md`, in plain words:
   - at the top, what needs me;
   - then parts A-E: what was measured, what was built, what is proposed;
   - each proposal with its recommended option.
2. 🛑 **My decisions:** each one I take becomes a D row (the next free number, read right before you stage; L25).
   Every `CLAUDE.md` change goes in with my OK only, staged alone.
3. **The lessons:** a dated status or "Seen again" line where part A found one wrong or stale; a new lesson for the
   review night that never ran (a process gap), with its sweep: other prompts that depend on someone remembering to
   start them.
4. **The tracker:** the session-log row, Owner to-do lines only for what only I can do, and findings with their owners.
5. **The board row** to "Finished"; the next chats named (CLAUDE.md, D103) with model, effort and a prompt file. At
   least name the records move (part C) if I approve it and it isn't done here.
