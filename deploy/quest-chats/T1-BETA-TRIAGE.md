# Prompt T1: daily quest triage during the beta (14-30 Nov)

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` section 10; order of all chats:
`deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort.
- **Order:** once a day during the beta (a new chat each day, or the same chat continued), after the 06:00 save.
- **Side by side:** beside the beta-time batch chats (P0 endgame verifies, P1); it hands bigger fixes to them instead of
  doing them. It uses the server only for short reproductions.
- **Owner:** reads the daily summary; answers its 🛑 questions.
- **Estimated work:** about 1-3 h a day.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/T1-BETA-TRIAGE.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section, then triage today's reports in order of severity, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: reproduce before you fix, and record everything.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The beta is running (Sat 14 Nov - Mon 30 Nov).
Testers report quest and content problems through `!report`, the Discord bug channel and GMs. **This chat turns
today's reports into fixes or tracked work**, so the quest register stays the truth and nothing reported gets lost.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; note which batch chats are running today (they take the bigger fixes in their quests).
3. Read: `deploy/quest-chats/BATCH-RULES.md`; the register; the tracker's "Quests and custom content" section and
   yesterday's T1 session-log row; `deploy/QUESTS-PLAYTEST.md`.
4. Collect today's reports: `!report` entries (Admin > Anti-Bot / reports, or the database table the GM tools use), the
   Discord bug channel (if the bridge stores them; otherwise ask me to paste them), GM notes, the startup and runtime
   logs since the last save (Lua errors, warnings).

## The work

1. Group the reports by quest or piece; drop duplicates; keep the reporter's words.
2. Severity: **blocker** (a step can't be done, a crash, a reward lost, an exploit or duplicate), **wrong** (differs from
   real Tibia or from our design), **polish** (text, looks).
3. For each: reproduce (a test or a GM check), then
   - a small, safe fix now (with its test, PATCHES row, commit) if it is in no running batch's files;
   - otherwise a precise note to the batch chat that owns the quest (SendMessage) and a tracker row;
   - exploits and duplicates: 🛑 tell me at once (the beta's economy watch, D24, and GM steps).
4. Update the register rows (a VERIFIED quest with a confirmed blocker goes back to PARTIAL or BROKEN).
5. Hunt extensions and the Almanac: collect the testers' hunt-analyser numbers against X1's plan and the design; propose
   balance changes (🛑 me) inside the guardrails.

## At the end (each day)

- A session-log row (reports in, fixed, handed over, open); the tracker rows; the register.
- A short daily summary for me: blockers, what was fixed, what waits, any decision for me.
