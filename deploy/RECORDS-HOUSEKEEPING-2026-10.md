# Records housekeeping, October 2026: three queued prompts brought to the checklist, the two biggest memory notes split by topic

The records housekeeping chat ("LunarisOT records housekeeping"), 2026-10-16, from
`deploy/RECORDS-HOUSEKEEPING-CHAT-PROMPT.md` (the improvement loop's parts C and D; the owner's D117 and D118). No
server, bot, client or database was used.

## What needs you (the owner)

Nothing to decide. What you approved today:

- Part A: the three prompts, each before it was written back. You chose Opus 5.5 **max** for the VPS deploy chat (its
  old header said "Opus, high") and for the passwords chat (its old line said "the strongest model in the picker").
- Part B: the memory split going live, and two `MEMORY.md` lines only (not one per part).

The next chats are at the end.

## Part A: the three queued prompts

`tools\php\php.exe tools\improvement\prompt-check.php` on 2026-10-16, before: all three FAIL (17 required parts
missing, plus 3 estimate warnings). After: all three pass. Their 17 lines left `tools/improvement/prompt-check-baseline.txt`
(the baseline only shrinks). Each prompt was committed alone, after `scripts\quality-gate.ps1` passed on its staged
files ("PASS ... no new failure", about 139 s each).

| Prompt | Commit | Added | Changed in meaning (your OK) |
|---|---|---|---|
| `deploy/VPS-DEPLOY-CHAT-PROMPT.md` | ef962d62 | the "# Prompt" title; model, order (waits for the Sol T3 steward's three commits), owner, estimate, kickoff; "What changed since 2026-10-04"; "At the start"; a dated correction under its Rules; "At the end" | the model: Opus 5.5 max |
| `deploy/RECONCILIATION-CHAT-PROMPT.md` | d6114fb6 | model (Opus 5.5 extra, as its kickoff said), order (install.sh and DEPLOY.md shared), owner, estimate; one sentence at the end of its kickoff; "At the start" items 4-6; "At the end" | none |
| `deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md` | 7dbdd9b2 | who wrote it; model, order (the VPS for step 5; install.sh, the website's `system/`, login server 8088 shared), owner, an estimate of 10-14 h, a kickoff in the house form; "## Start" renamed "## At the start", with items 4-5; "At the end" | the model: Opus 5.5 max |

**Nothing of a task was lost.** A line check (`deploy/records/housekeeping-2026-10/prompt-keep-check.php`) found every
line of each old file again:

- the VPS prompt: 124 lines in order, the old title quoted in the header's note;
- the reconciliation prompt: 93 lines in order, the old kickoff inside the new one;
- the passwords prompt: 81 lines in order; the old model line and kickoff quoted word for word in the header's note,
  the old "## Start" in the new heading's note. One label line, "Kickoff message for the owner to paste into a new
  Claude Code chat:", gave way to the house form's "**To start the chat, paste this**".

**The VPS prompt's facts of 2026-10-04, checked against HEAD 20561f33** by a read-only subagent, then spot-checked here
(the diff count, `release-list.json`, D102, the cited line numbers):

- 118 engine diffs, not 56 or 84.
- The prompt's step 2 ("add the build-ours step to install.sh") was done on 2026-10-07 (635a9857).
- No APKs in the bundle since 2026-10-04 (11635cc1). The client launch chat is finished and holds nothing.
- The release still stops, but now because of D102. `release-list.json` line 22 still lists the scratched Almanac
  under `launch`, and release finding (7) needs your word before any bundle.
- Finding (12) is still open: the bundle takes some inputs from the working folder.
- `deploy\keys\game-key-production.txt` does not exist yet. Without it, `-Domain` skips the client and does not stop.
- D104 replaces the Rules' "D32/D59 client names"; DEPLOY.md line 84 still says "The two clients".
- `web-crawl-test.ps1` takes `-Base`.
- Five findings rows name this chat but were missing from its list.
- The Sol T3 steward's real-Ubuntu checks were written in from its message of 2026-10-16.
- Not checked live: the VPS and DNS (no network in this chat).

The reconciliation and passwords prompts' file and function references were checked too. One path had moved: the
login server's Go files are under `deploy/login-server-overrides/src/`.

## Part B: the two biggest memory notes split by topic (D117)

**Before** (2026-10-16): `canary-engine-pitfalls.md` 100,821 bytes (958 lines, written chat by chat: lines 1-548
unsorted, then a section per chat); `quest-bot-testing.md` 56,706 bytes (551 lines); `MEMORY.md` 7,912 bytes.

**After:** the two old names are short indexes. Each points to its parts by topic and to a "sources" file: where each
old chat block went, and the old index texts word for word.

| File | Bytes |
|---|---|
| `canary-engine-pitfalls.md` (the index) | 3,852 |
| `canary-pitfalls-npc-lib.md` | 9,467 |
| `canary-pitfalls-items-and-moves.md` | 17,006 |
| `canary-pitfalls-kv-and-saves.md` | 14,439 |
| `canary-pitfalls-scripts-and-events.md` | 14,846 |
| `canary-pitfalls-combat-and-bosses.md` | 14,393 |
| `canary-pitfalls-creatures-and-time.md` | 15,813 |
| `canary-pitfalls-client-and-protocol.md` | 7,556 |
| `canary-pitfalls-map-and-houses.md` | 7,847 |
| `canary-pitfalls-website-myaac.md` | 3,432 |
| `canary-pitfalls-build-tools-and-tests.md` | 10,909 |
| `canary-pitfalls-sources.md` | 9,420 (with the old `MEMORY.md` line and the archive note) |
| `quest-bot-testing.md` (the index) | 2,822 |
| `quest-bot-testing-bot-safety.md` | 16,128 |
| `quest-bot-testing-runners-and-servers.md` | 17,755 |
| `quest-bot-testing-fakes-and-handlers.md` | 19,719 |
| `quest-bot-testing-npcs-and-clients.md` | 10,178 |
| `quest-bot-testing-sources.md` | 4,859 (the same) |
| `MEMORY.md` | 7,871 (the two lines rewritten, 149 and 147 characters; the old lines kept word for word in the sources files) |

**Total size grows:** 157,527 bytes became 200,441 bytes. The growth is each bullet's source label (date and
chat), the section headings and the sources tables.

**A chat reads less:**

| Who | Before | After |
|---|---|---|
| A chat that needs one topic of the pitfalls (for example the NPC library) | 100.8 KB | the 3.9 KB index and one part (3.4-17 KB): about 13-21 KB |
| A bot test (the safety and runner parts) | 56.7 KB | 2.8 KB + 33.9 KB: about 37 KB |

That is about 80,000 bytes fewer for the first case, in every later call of that chat (`deploy/IMPROVEMENT-LOOP-2026-10.md`
C.1 explains why a start-of-chat read rides in every call).

**How it was split:**

- Both files were cut into sentences (a paragraph's lines joined, list marks taken off, cut after ". ", ".)", ".**" and
  the like).
- Each sentence was given a part and a section in a spec (`deploy/records/housekeeping-2026-10/cep.spec`, `qbt.spec`;
  1 rule a paragraph, or a sentence range where a paragraph mixed topics).
- `memsplit.php` wrote the parts from the spec. Each bullet keeps its paragraph's sentences in their order, with its
  source in front, for example "(2026-10-07, quest lane 1, P0-G)". It refuses a sentence given twice, or not given at
  all.
- The indexes, the intros and the sources tables were written by hand.

**The check that nothing was lost** (`deploy/records/housekeeping-2026-10/memsplit-check.php`):

- canary-engine-pitfalls: 567 of 567 sentences found again in the new files, word for word; its 19 lesson numbers and
  16 commit and exe hashes named again.
- quest-bot-testing: 310 of 310 sentences; its 7 lesson numbers and 8 hashes named again.
- Run on the scratch drafts, again on the files in the memory folder after the write, and again from the archived old
  files.
- `memsplit-check.php selftest <old file>` proves the check itself: it passes an unchanged copy and fails a copy with
  one changed word, one dropped hash or one changed lesson number (4/4 on each file).

The old files are kept unchanged in the memory folder as `archive/2026-10-16-split/*.before-split.txt` (SHA-256
8BAC34353BC4... and 01A3803398C2..., the same bytes as before the split), so the check can run again.

**Notes that name the old files keep working:**

- 55 repo files name `canary-engine-pitfalls` and 48 name `quest-bot-testing`; 14 memory notes name one of them. The
  old names stay, as the indexes.
- Some notes name a block by its chat: "its last block: engine chat M's part D" (`ENGINE-CHAT-N-PROMPT.md`), "the blocks
  'wheel review' ... and 'P0-E2'" (`ENGINE-KV-TITLES-CHAT-PROMPT.md`), "the livestream section" (`LESSONS.md`), "as
  canary-engine-pitfalls 'P0-G' says". These are found by searching the parts for that name, since each bullet starts
  with its source; the sources files list where each block went.
- References inside the notes ("the K14 note above", "the rule above") still point upward within the same part.

**The quiet window:** only the Sol T3 steward was busy. It was told before and after. The hashes of the two old files
and `MEMORY.md` were checked unchanged right before the write.

## The records

- The session-log row (`deploy/LAUNCH-PLAN.md`), the board row moved to "Finished".
- Memory `tibiaot-project-basics` names the new memory files. Memory `chat-prompt-kickoff` records that the three
  prompts pass, and how to lint a draft (`PROMPT_CHECK_ROOT`).
- No finding left open by this chat. No lesson: nothing went wrong. Two traps cost time:
  - the harness refuses a command with "Remove-Item" in it (already in memory);
  - `Set-Content -Encoding utf8` writes a BOM that the spec parser read as text (already in `CLAUDE.md`'s note on
    PowerShell 5.1).

## The next chats

| Chat | Model, effort | Prompt | When, beside whom |
|---|---|---|---|
| The VPS deploy chat | Opus 5.5, max: the live server's backups, restore, installer, firewall and SSH (saves, accounts, security) | `deploy/VPS-DEPLOY-CHAT-PROMPT.md` | From Sun 18 Oct, with you present. It waits for the Sol T3 steward's three commits, and for your word on release finding (7) before any bundle. Uses the VPS, Cloudflare and OVH's panel; no local server |
| The payments reconciliation chat | Opus 5.5, extra: plan-driven, and it only reads money | `deploy/RECONCILIATION-CHAT-PROMPT.md` | Before Fri 30 Oct. Beside the VPS chat: it agrees the `install.sh` order with it by message. Uses the local website, MariaDB and the payment mock |
| The passwords chat (D86) | Opus 5.5, max: accounts and logins, the Critical class | `deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md` | Before the beta (Sat 14 Nov), when you start it. Its step 5 waits for the VPS to run the site. Shares login server 8088 with every bot and client test, by message |

The reconciliation and passwords chats can run side by side; they touch different code, and both agree with the VPS
chat on `install.sh`. The memory split needs no follow-up chat.

*(2026-10-16, later the same day: the Sol T3 steward's three fixes are on main, so the VPS deploy chat's wait for them
is over: T3-01 c9215f76 (`restore.sh`), T3-03 abe74c3e (`backup.sh`, with `restore.sh`'s lock wording and
`install.sh`'s cron comment), T3-02 b7757fcb (`install.sh`'s website sync). The prompt's `git log -- deploy/linux/...`
lists exactly these three, checked. The steward writes its tracker row "Findings (Sol T3, 2026-10-16)" in its records
commit.)*

If another memory note grows past about 30 KB, the same tools split it in about an hour: `otclient-ltc` is 40 KB,
`tibiaot-market-strategy` 30 KB. That is yours to ask for, not a finding.
