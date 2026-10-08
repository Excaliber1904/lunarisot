# Player Reports: Finding, Fixing and Announcing Problems

The owner's rule (2026-10-04): if players hit a crash or an error, they can report it, it is recorded in a way that
lets us analyse and fix it fast, we stay organized and on top of it, and fixes that players notice go into the
changelog in clear, plain words.

## 1. How players tell us

- **After a crash.** The Lunaris Client saves what went wrong. At the next start it asks once: "Send a Report?"
  (Send Report / Don't Send). Nothing is sent without that click.
- **After a close that was not normal** (the client stopped without a crash report, e.g. Windows ended it at once):
  the same question, with the client's last log only.
- **Report a Problem**, any time: Options > Help > Report a Problem. The player writes what went wrong; the client's
  recent log is included unless they untick it.
- **Every report gets a number** (LR-XXXXXX), shown to the player for support and Discord.
- Players without the client, or with the Standard Client: the website's Support page and Discord.

## 2. What a report holds, and what it never holds

| Holds | Never holds |
|---|---|
| What went wrong: the crash's place in the program (as module+offset) and a small crash file (each thread's place and registers, the module list without folders; no game data, no memory beyond what finds the place); or the player's own words | A password, a Remember Me token, a payment detail |
| The client's recent log (e-mail addresses and long codes are taken out on the PC first) | The player's IP address: the server keeps only a daily-changing hash, to spot floods, and neither nginx nor the login server logs the address of a report |
| Client version and build, Windows version, processor, memory, graphics card and driver, screen size | Files from the PC other than the client's own log and crash files; folder names (they hold the Windows user name) |

The player chooses each time; the question after a crash says it sends "a small snapshot of the client at that
moment". Reports, and their lines in the index (with the player's first words), are kept **90 days**, then deleted;
`reports.ps1` keeps a copy on this PC to the same 90 days.

## 3. Where reports go

- The client sends them over HTTPS to our login server: `https://<domain>/client-report`
  (`deploy/login-server-overrides/src/api/client_report.go`; nginx route in `deploy/linux/install.sh`).
- On the VPS: `/opt/tibiaot/login-server/reports/` (`<date>/<number>.json`, `<number>.dmp` for crashes, and
  `index-<month>.tsv`, one line per report). On this PC: `login-server\reports\`.
- Limits: 2 MB a report; 5 per address in 10 minutes, 20 a day (an IPv6 address counts by its /64); 3,000 a day in
  all; 1 GB stored a day, 10 GB in all, and none while the disk has under 15% free (the database shares it). A report
  the server can't take then waits on the player's PC and goes at the next start.
- What reaches the index (and the staff Discord post) is cut to safe letters: the crash's place must look like
  `LunarisClient.exe+0x1a2b` or `0x1a2b`, else "unknown"; the build keeps letters, digits, space and `. + - _`.
  `reports.ps1` prints every field of a report as safe text too (a report is written by whoever sends it).
- The debug files that turn crash addresses into function names are kept on this PC only, one folder per build:
  `%USERPROFILE%\LunarisOT-symbols\` (filled by `deploy\ltc\build-otc.ps1`). **Back it up with the signing keys**: a
  crash from a build whose debug files are lost can only be read as numbers.

## 4. The daily routine (beta and launch weeks; weekly after)

1. Copy the reports from the VPS (until a sync script exists):
   `scp -r root@<vps>:/opt/tibiaot/login-server/reports logs\reports`
2. The summary: `powershell -ExecutionPolicy Bypass -File deploy\ltc\reports.ps1 -Dir logs\reports -Days 7`
   - **Crashes by cause**: the same signature means the same cause. Most first. A new signature after a release
     means that release brought it.
   - **Problem reports**: the newest first, with their first words.
3. One report in full: `deploy\ltc\reports.ps1 -Dir logs\reports -Show LR-XXXXXX` (the crash's frames with function
   names and source lines, the log's errors and its last lines).
4. Each real problem gets **one row** in `deploy/LAUNCH-PLAN.md` (Findings), with:
   - what players see, in plain words;
   - the signature or the report numbers, and how many;
   - the cause once known;
   - the fix's commit, its test, and the release that ships it.
5. Fix the cause (not only the symptom), add a test that fails without the fix, run the suites.
6. Release it (`deploy/ltc/release-update.ps1`); its notes come from `setup/releases.json` (section 5).
   (The release build chat, 2026-10-08: the players' channel is built by `deploy\build-bundle.ps1 -Domain`, which signs
   it too; `release-update.ps1 -Channel stable` on its own refuses a client without the release check's stamp, D101.
   Upload `deploy\out\update-upload`: `deploy/DEPLOY.md` step 5.)
7. Tell the players who reported it (Discord, by report number) once the release is out.

Server problems (Canary stopping, the login server, the website) are watched by the VPS health check
(`deploy/linux/healthcheck.sh`, posts to the staff Discord channel); they follow steps 4 to 7 the same way.

## 5. The changelog: clear, short, accurate, for players

One source: `setup/releases.json` (the client's What's New, signed with the update, and the website's Changelog).
The release step refuses an entry that breaks these rules.

**Write what players saw and what is different now.** Players don't read code. Each entry is one fact, 160 letters
or fewer, in the area players know (Client, Quests, NPCs, ...).

| Instead of | Write |
|---|---|
| Fixed nil Position cast in uiitem.lua | Fixed: the client could close when you clicked an item in the Exaltation Forge. |
| Various bug fixes and stability improvements | (Name each fix players would notice; leave out what they never saw.) |
| Fixed exception in the HTTP module | Fixed: the login screen could say "no connection" while you were online. |
| Refactored the Helper's targeting | The Helper now picks the nearest monster first. |
| Fixed a crash | Fixed: the client could close while opening a large depot. |

Rules the release step checks:
- No program words players don't use: Lua, C++, nil, null, exception, opcode, packet, callback, module, minidump,
  crash dump, PDB, DLL, API, JSON, heap, segfault, assert, refactor, regression.
- No catch-alls ("various fixes", "minor improvements", "bug fixes", "stability improvements", "performance
  improvements"): say what got better.
- Plain letters (Latin-1 at most), no links or markup, 160 letters or fewer, Title Case for titles.

What belongs in it: anything a player could notice (a crash that is gone, a window that works, a balance change).
What does not: internal tools, tests, code tidying, server-side fixes nobody could see.

Accuracy: say exactly what changed and where ("could close when ..." not "never crashes"). If a fix is partial, say
what it covers. A player's report that led to a fix can be thanked in the release's intro ("Thank you for your
reports.").
