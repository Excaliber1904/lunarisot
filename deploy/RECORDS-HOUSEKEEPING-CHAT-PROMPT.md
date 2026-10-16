# Prompt: the records housekeeping chat (three queued prompts brought to the checklist, the two big memory files split)

Written 2026-10-16 by the improvement loop chat (`deploy/IMPROVEMENT-LOOP-2026-10.md` parts C and D). Two pieces of the
owner's decisions are left for a chat of their own: the three queued prompts the prompt lint found in the old format
(part D.2), and the split of the two largest memory files by topic (D117, item 4). Everything below the line is the
prompt.

- **Model and effort:** Opus 5.5, **high** effort. Careful text work on records every chat reads: nothing may be lost
  or changed in meaning, and each step is checked by a tool. No code, no server.
- **Order:** part A first, **before Sun 18 Oct** (the VPS deploy week): the VPS deploy prompt is used then. Side by side
  with any chat; part B needs a quiet window (every chat reads the memory files at its start): agree it by message.
- **Owner:** a few minutes at the start (the to-dos); a 🛑 before each of part A's three prompts is written back (it
  changes another chat's prompt: show the diff in plain words), and one before part B's split goes live.
- **Estimated work:** about 4-6 h: part A 2-3 h, part B 2-3 h.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE RECORDS HOUSEKEEPING CHAT. Read deploy/RECORDS-HOUSEKEEPING-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board and your row, the reading list). Then do part A (the VPS deploy prompt first, before Sunday) and part B in order. Lose nothing: every fact you move is found again by a check, and every change to another chat's prompt comes to me first. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat keeps two kinds of records lean and
complete: the prompts the next chats start from, and the memory notes every chat reads. `CLAUDE.md` is the rulebook:
read it first.

**The rules:**

- No server, no bot, no client. Only free sources; every subagent's prompt says so.
- **Add, don't overwrite** (`CLAUDE.md` section 2): another chat's prompt is changed only with the owner's OK, and a fact
  is moved, never dropped.
- **Measure before you claim a saving:** sizes before and after, the count of facts found again.

## At the start

1. Title the session "LunarisOT records housekeeping". Read out the owner's to-dos
   (`tools\php\php.exe tools\improvement\records-view.php --owner-todo`).
2. `ListAgents`; `deploy/TEAM-BOARD.md`; your row (owns: the three prompts below while you edit them, the memory files of
   part B; uses: no server). Message a chat that runs one of the three prompts' tasks.
3. Read: `CLAUDE.md`; `deploy/QUALITY-STANDARDS.md` section 6 (the prompt checklist); `deploy/IMPROVEMENT-LOOP-2026-10.md`
   parts C and D; memory `MEMORY.md`, `chat-prompt-kickoff`; the `anthropic-skills:consolidate-memory` skill (part B).

## Part A: three queued prompts brought to the checklist

`tools\php\php.exe tools\improvement\prompt-check.php --files=<it>` names what each misses (2026-10-16):

1. **`deploy/VPS-DEPLOY-CHAT-PROMPT.md`** (the VPS week starts Sun 18 Oct): the title, the model line, order, owner, a
   kickoff in a text block, "At the start", the hand-over. Its "Where things stand (2026-10-04)" is a snapshot: check
   each fact against today's code and records (`deploy/DEPLOY.md`, `deploy/linux/install.sh`, the release build's
   rows, Sol T3's fixes of 2026-10-16) and write what changed. Its "Added 2026-10-16" section (15 findings) stays.
2. **`deploy/RECONCILIATION-CHAT-PROMPT.md`** (before 30 Oct): the model line, order, owner, the hand-over.
3. **`deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md`** (before 14 Nov): the model line, order, owner, a kickoff in the form, "At
   the start", the hand-over.

For each: add the missing parts above and below the line in the house form (`ENGINE-CHAT-N-PROMPT.md` is a model),
keep every line of its task as it is, show the owner the change in plain words (🛑), then write it, run the lint (it
must pass), remove its lines from `tools/improvement/prompt-check-baseline.txt` (the baseline only shrinks), and commit
each prompt alone.

## Part B: the two largest memory files split by topic (D117)

The memory folder (`C:\Users\svega\.claude\projects\C--Users-svega-TibiaOT\memory\`, outside git):
`canary-engine-pitfalls.md` (about 100 KB, read 168 times in past sessions) and `quest-bot-testing.md` (about 56 KB, 70
reads) are written by chat, not by topic: a chat that needs the NPC library's traps reads all of it.

1. **Measure first:** each file's size and its sections; list its facts (one line each) into a scratch file.
2. **Split by topic**, with the `anthropic-skills:consolidate-memory` skill as a guide, into files of about 10-20 KB
   each, for example `canary-pitfalls-npc-lib`, `canary-pitfalls-items-and-moves`, `canary-pitfalls-kv-and-saves`,
   `canary-pitfalls-login-and-events`, `canary-pitfalls-combat-and-timing`, `canary-pitfalls-client-and-protocol`; the
   old name stays as a short index of the parts (prompts and other notes name it). The same for `quest-bot-testing`.
3. **Check that nothing is lost:** every fact line of step 1 is found again in one part (a small PHP check, kept with
   the report), and every lesson number and commit the old file named is named again.
4. 🛑 The owner's OK, then in a quiet window (message every busy chat: they read these at their start) write the parts,
   the index files and their lines in `MEMORY.md` (at most about 150 characters each).
5. Record the sizes before and after in the report.

## At the end

- The report `deploy/RECORDS-HOUSEKEEPING-2026-10.md`: what changed, the sizes, the checks.
- The records: the session-log row; the board row to Finished; memory `tibiaot-project-basics` notes the new memory
  files.
- The next chats (`CLAUDE.md` section 2, D103): model, effort, a prompt file each.
