# Prompt: the weekly review chat (a standing prompt: it reads the queue and today's records, never a dated snapshot)

Rewritten 2026-10-16 by the improvement loop chat as the owner's D115 (`deploy/IMPROVEMENT-LOOP-2026-10.md` part B). Its
first version (b1df0e5d, 2026-10-06, the Astra 03 verify chat) was an overnight review that needed the owner to start
it at bedtime; it never ran, and lesson L87 records why. That version's research is in the tracker row "Findings
(quality review 2026-10-06)" and in git (`git show b0da5b8c:deploy/QUALITY-REVIEW-CHAT-PROMPT.md`). This prompt holds
no list of busy chats, findings or windows: it finds them each week in the records. Everything below the line is the
prompt.

- **Model and effort:** Opus 5.5, **high** effort. The work is reading records against today's code, giving owners,
  small record fixes and a move of old rows: judgement, not deep engine reasoning. If a finding it takes is in the
  Critical class (money, items, progress, accounts, logins, saves), it hands it to a chat with a prompt instead of
  fixing it here.
- **Order:** once a week, side by side with every chat. It uses no server, bot or client. It changes only records,
  prompts' "Added by the weekly review" sections and its own report; never a file another chat holds (`CLAUDE.md`
  section 2). The move of old rows (part B) waits for a quiet window agreed by message with every busy chat.
- **Owner:** about 5 minutes to start it (the Owner to-do line "Weekly review"), then one 🛑 round at its end, about 10
  minutes: the findings only the owner can decide, and any "won't fix" it proposes.
- **Estimated work:** about 3-6 h, most of it part A.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE WEEKLY REVIEW CHAT. Read deploy/QUALITY-REVIEW-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board and your row, the queue). Then do parts A to F in order. Check every finding against today's code before you act on it, change nothing another chat holds, and bring me the decisions only I can make in one round at the end. When you finish, set the next review's date in my to-do line and tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack with our overrides, our MyAAC website, our Go login server, MariaDB, the Lunaris Client (D104). This chat is
**the weekly review**: it keeps the improvement loop turning (owner D85: "continue improving so future tasks are more
efficient and effective without producing issues"), so that nothing found stays without an owner, the records stay
true and small, and the lessons' preventions are what they say. `CLAUDE.md` is the rulebook: read it first.

**The rules:**

- **No server, no bot, no client.** A finding that needs a server test goes to a chat that books one.
- **Add, don't overwrite** (`CLAUDE.md` section 2). A finding you find fixed is struck where it stands with the commit
  and the evidence (the standing OK); a record that is wrong gets a dated correction line, the original kept. A "won't
  fix" needs the owner's OK (one batch, part F).
- **A record never claims more than is true.** Write what you checked: the commit, the file:line, the test.
- **Only free sources;** no Firecrawl, PixelLab, Weave or other paid tool, and every subagent's prompt says so.
- **Tool traps:** git is `tools\git\cmd\git.exe`; read the tracker through `tools\php\php.exe
  tools\improvement\records-view.php` (`--owner-todo`, `--findings`, `--stale`, `--row=<words of its title>`); the gate
  before every commit (`scripts\quality-gate.ps1`).

## At the start

1. Title the session "LunarisOT weekly review <date>". Read out the owner's open to-dos briefly
   (`records-view.php --owner-todo`), with their sources.
2. `ListAgents`; read `deploy/TEAM-BOARD.md`; add your row (owns: the records' rows you add, the "Added by the weekly
   review" sections, your report `deploy/reviews/weekly/REVIEW-<date>.md`; uses: no server).
3. Read: `CLAUDE.md`; `deploy/LESSONS.md`'s index; the last weekly report (`deploy/reviews/weekly/`) if one exists;
   memory `rules-quality-lessons-team`, `track-unfixed-findings`, `chat-prompt-kickoff`.
4. Run `tools\php\php.exe tools\improvement\records-view.php --stale` (the queue) and keep its count for the report.

## Part A: the queue (findings whose row names no living owner)

For each item the queue lists, oldest first:

1. **Check it against today's code** (it may be fixed, moved or obsolete since it was written): `git log -S`, the file,
   the test. Use read-only subagents for a long queue (one per area), each told: free sources only, never print a
   secret, start no server.
2. **Give it a living owner**, in one dated line at the end of the row's status cell: "*<date>, the weekly review:
   (N) <owner>.*". The owner is one of:
   - a chat that runs or is queued, whose prompt then gets the item in an "Added <date> by the weekly review" section
     (row title, number, one line); or
   - "closed: <evidence>" when it is fixed (the standing OK); or
   - "the owner decides" (part F's list); or
   - "won't fix: <reason>", proposed in part F's batch, written only after the owner's OK.
3. Run the queue again: the count after goes in the report beside the count before.

## Part B: the records' rolling move (D117)

1. `tools\php\php.exe tools\improvement\records-split.php --out=<a scratch folder> --today=<today>`: the session-log rows
   and the board's Finished rows older than 7 days, into monthly files. It must end "OK: every row and number is found
   again".
2. Message every busy chat (`ListAgents`): which files, for how long; wait for a quiet window (no other chat with
   uncommitted lines in `deploy/LAUNCH-PLAN.md` or `deploy/TEAM-BOARD.md`: `git status`).
3. Write the move: copy the dry run's files over the repository's, check `git diff` shows only the moved rows and the
   stubs, relabel the gate's known table problems it names (`deploy/tests/quality-gate-known.txt`),
   `tools\php\php.exe tools\records-check.php`, the gate, one commit.

## Part C: the lessons since the last review

For each lesson added or "seen again" since the last report:

- its prevention is named as what it is: "a check the gate runs" (it blocks), "by hand" (a runner that needs a server),
  "a rule", "a memory note", or "proposed" (`CLAUDE.md` section 6, D118); a dated correction where it is not;
- the index row matches the body (status, "seen again" cases);
- a prevention "proposed for the owner" goes to the owner in part F.

## Part D: the prompts

`tools\php\php.exe tools\improvement\prompt-check.php` (all prompts). For each queued prompt (a prompt file whose chat has
no Finished board row):

- a part it misses: tell its writer if it runs, or fix it with the owner's OK in part F;
- its facts older than 7 days ("Where things stand (<date>)", commits, findings it names): check the main ones against
  today's code, and add a dated "Checked <date> by the weekly review" line with what changed.

## Part E: the gate and the to-dos

- `powershell -ExecutionPolicy Bypass -File scripts\quality-gate.ps1 -All` (about 90 s): any new failure goes to its
  area's chat; "gone" lines in the known lists and baselines are taken out in their own commit.
- The owner's to-dos older than 14 days (`records-view.php --owner-todo`): read the oldest out in part F and ask which
  still matter (lesson L87's sweep: the quest playtests waited from 2026-10-04).

## Part F: the report, the decisions, the hand-over

1. **The report** `deploy/reviews/weekly/REVIEW-<date>.md`, short: the queue before and after, what was closed, given an
   owner, moved; the lessons and prompts corrected; what needs the owner.
2. 🛑 **The owner's round** (AskUserQuestion, recommended option first): the "owner decides" findings, the proposed
   "won't fix" batch, the oldest to-dos. Each decision becomes a D row (the next free number, read right before you
   stage; `tools\php\php.exe tools\records-check.php` before and after).
3. **The records:** the session-log row; the Owner to-do line "Weekly review" with the next date (seven days on); the
   board row to Finished.
4. **The next chats** (`CLAUDE.md` section 2, D103): each follow-up the week's work needs, with model, effort and a
   prompt file.
