# Prompt: the website stability 2 chat (guild deletion and the bank, guild pages, the cloud T4 round's rest)

Written 2026-10-21 by the cloud steward for T4 at its end (`deploy/SOL-STEWARD-CHAT-PROMPT.md` part B, D103), from the
cloud's T4 round (`deploy/reviews/cloud/t4-findings-r1.md`, the steward's `t4-verdicts-r1.md`) and the tracker's
Phase 5 row "Findings (cloud T4, 2026-10-21)". Why this chat:

- **A guild deleted on the website takes its bank with it** (T4-15, Medium): `delete_guild()` deletes the row and its
  `balance`, with no record; Canary keeps a loaded guild in memory while members are online and saves its balance
  with a plain `UPDATE ... WHERE id`, so a deposit made meanwhile is lost too. The owner decided (D119, 2026-10-20).
- **Guild pages: a nick longer than the column, one query per member** (S-03, T4-16) and three smaller points the round
  left (S-01, S-02, T4-17).
- **The cloud's ten improvements**, each only with a test that shows the cost or the fault first.

None of these files is held by a running chat on 2026-10-21 (a snapshot: check `git status`, the board and the
6-hour rule first).

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** for part A (money, the Critical class, an upstream function every guild
  deletion goes through), then **high** for parts B-D (the owner switches the effort in the model picker after part A's
  commit). Fable 5.1 is not needed.
- **Order:** any time; side by side with the VPS deploy chat (it holds `deploy/linux/**`), the third quality backlog
  chat and the quest lanes, staying out of their files. If the passwords chat or the reconciliation chat runs, stay out
  of the account and payment pages.
- **Servers and bots:** offline tests first (PHP CLI with the SQLite stand-in `deploy/tests/cloud_t4_lib.php`, run with
  `-d extension=pdo_sqlite`). The local website (8080) and MariaDB for the website suites and a race test with a second
  database connection (`QUALITY-STANDARDS.md` 3.4). A game server only for part A's in-game check (a member online
  while the leader deletes), in a window booked by message, with throwaway testers (`setup/em_tester.php --name`),
  never a lane's bot or the owner's Test Character (id 1724).
- **Owner:** none at the start (D119 is decided, with its two sentences); a 🛑 for any other words players see.
- **Estimated work:** part A about 2-3 h, part B 1-2 h, part C 2-3 h, part D 2-4 h.

**To start the chat, paste this** (Opus 5.5, max effort for part A):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE WEBSITE STABILITY 2 CHAT. Read deploy/WEBSITE-STABILITY-2-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board, the reading list). Then part A (a guild's bank on deletion, D119) with a test that fails on the old code and an adversarial review before its commit; tell me to switch you to high effort after it; then parts B, C and D in order. Check every mapped fact against today's code first, one fix per commit with its test in a runner. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack, our MyAAC website (`website/`, PHP 8.3, Twig, MariaDB), our Go login server; the Lunaris Client (D104). The
VPS deploy is the week of 18 Oct 2026, live payments Fri 30 Oct, the beta Sat 14 Nov, the launch Sat 12 Dec; no wipes
after the launch. The rules for every chat are in `CLAUDE.md` (D85): read it first and follow it.

**The rules:** a test that fails on the old code first, registered in a runner in the same commit (an offline one in
`deploy/tests/tools-suite.ps1`, where `deploy\tests\cloud_t4_*` run with `pdo_sqlite`; one that needs the website in
`website-suite.ps1`); `scripts\quality-gate.ps1` before every commit (its `-Suggest` names the server-tier tests);
`tools\php\php.exe -l` on every changed PHP file; `setup\myaac-clear-cache.php` after a template change; the website
suites after a change to `system/` or `index.php` (L09); a PATCHES row (website section) per fix; an adversarial review
(a subagent with `CLAUDE.md` section 3 and the diff) before every commit that moves money or touches accounts or GM
actions; only free sources, no Firecrawl, PixelLab, Weave or any paid tool, and every subagent's prompt says so; a
shared runner is changed in a scratch copy first (L83); never pipe a test into `Select-Object -First` (L07).

**Files you stay out of:** `deploy/linux/**` (the VPS deploy chat); the account pages, the login server and the
payments plugin while the passwords or the reconciliation chat runs; `deploy/canary/fixes/**` (engine chat N); the
datapack files another chat holds (the board, `git status`). **Check every mapped fact against today's code:** this
prompt is a snapshot of 2026-10-21.

## At the start

1. Title your session "LunarisOT website stability 2: guild bank, guild pages". Read out the owner's open to-dos
   briefly (`tools\php\php.exe tools\improvement\records-view.php --owner-todo`).
2. `ListAgents`; read `deploy/TEAM-BOARD.md`; add your row (owns: the files below as you change them, your tests and
   runner lines, your rows in LAUNCH-PLAN, LESSONS, PATCHES; uses: the local website and MariaDB, one booked game
   server window in part A). Message the chats whose files sit next to yours.
3. Read: `CLAUDE.md`; `deploy/QUALITY-STANDARDS.md` 1, 2.1, 2.3, 3.1, 3.4, 3.5, 4.2; `deploy/LESSONS.md`'s index and
   L02, L03, L05, L14, L96, L97, L98; `deploy/reviews/cloud/t4-findings-r1.md` and `t4-verdicts-r1.md`; the tracker's
   Phase 5 row "Findings (cloud T4, 2026-10-21)" and D119; memory `canary-engine-pitfalls` (its guild and save parts)
   and `tibiaot-project-basics`; the cloud T4 tests to copy from: `deploy/tests/cloud_t4_lib.php`,
   `cloud_t4_guild_cleanup_get.php`, `cloud_t4_guild_arrays.php`, `cloud_t4_houses_list.php`.

## Part A: a guild's bank on deletion (T4-15, D119; Medium; max effort)

- **The fault:** `delete_guild()` (`website/system/functions.php`, upstream MyAAC) deletes the ranks, the members' rank
  and the guild row, its `balance` with it, with no record; callers `guilds/delete_guild.php` (the leader),
  `delete_by_admin.php`, `cleanup_guilds.php`. Canary saves a loaded guild's balance with `UPDATE guilds SET balance
  = ... WHERE id = ...` (`IOGuild::saveGuild`, called for every loaded guild at the save and by `Game::removeGuild`;
  `deploy/out/canary-build/canary/src/io/ioguild.cpp`, `game/scheduling/save_manager.cpp`): a guild loaded while
  members are online keeps a newer balance in memory than the row.
- **The owner's decision (D119, 2026-10-20, "Refuse while gold or online"):** the website refuses to delete a guild
  whose bank holds gold, or while one of its members is online. The words players see, as the owner approved them:
  "Withdraw the guild's gold first." and "A member is online: try again when all are offline."
- **The fix:** in `delete_guild()` itself, so every caller is covered; check-then-act as one step (L03): the row is
  deleted only by a statement that holds the conditions (`DELETE ... WHERE id = ? AND balance = 0 AND NOT EXISTS
  (SELECT 1 FROM players_online o JOIN guild_membership m ON m.player_id = o.player_id WHERE m.guild_id = ?)`, then
  its row count) or under a named lock, before the ranks and members are touched; the callers show the right sentence.
  Read how each caller uses the answer (`return false` today means "not found").
- **The tests:** offline (the SQLite stand-in): gold in the bank, a member online, an empty offline guild deleted as
  before; a race (`QUALITY-STANDARDS.md` 3.4: a second connection deposits or logs a member in between the check and
  the delete); one in-game check on a booked server with throwaway testers: a member online deposits, the leader tries
  the website. Each fails on today's code first.
- **The adversarial review** before the commit (money). The cleanup (`cleanup_guilds.php`) now asks first (T4-10).

## Part B: three small faults (Low each)

1. **S-03, a guild nick longer than its column:** `guild_membership.nick` is `varchar(15)` (`server/schema.sql`), while
   `Validator::guildNick` allows 3 to 40 characters (`website/system/src/Validator.php`): a nick of 16-40 letters is
   refused by MariaDB's strict mode (a blank 500 on `guilds/change_nick.php`) or cut. Prove it first (a test against
   MariaDB, or read the server's `sql_mode`); then the limit at 15 where the nick is checked, and the page's own text
   only if it names a length (a 🛑 if words change).
2. **S-02, staff accounts in the rankings:** `website/plugins/lunaris-rankings/lib/Highscores.php` leaves out staff by
   `group_id < 4` only; `tibiaot_public_player_sql()` (`system/functions_custom.php`, its comment says the highscores
   use it) and the page's "Not Listed: Staff characters" also leave out staff accounts (type 4+). Use the helper's rule
   in the lists' sources (a JOIN on `accounts`), with a test; today no character of group < 4 sits on a staff account,
   so nothing changes on the page now.
3. **S-01, the game's raise against a GM's review:** `AntiBot.raise` (`data/libs/systems/anti_bot.lua` 207-239, both
   copies) reads a flag's status, then updates it without `AND status = <read>`: a raise that read "cleared" can turn a
   GM's "Banned", saved in between from the website, back to "open". A conditional UPDATE (and its row count) with a
   LuaJIT test with stand-ins (`deploy/tests/p5_name_rules_game.php` shows how); only if no chat holds the file.

## Part C: the guild pages' queries and one index (Low)

1. **T4-16:** `website/system/pages/guilds/show.php` 99-127 (a query per rank, `OTS_Player::load()` per member),
   `website/templates/tibiacom/guilds.view.html.twig` 52 (`getGuildNick()` per member), 58 and 92 (`getPlayerLink()`
   per member and invitation), `guilds/list.php` 24-37 (about 3 queries per guild): a 200-member guild is about 600-800
   queries per view, uncached, for any visitor. One query for the members with their nick and rank, links as
   `houses.php` builds them since fb7339ea; a test that counts the queries (MyAAC's `Queries done`, as
   `deploy/tests/p5_astra03.php` reads it) fails on today's page first. Clear the cache after the template change.
2. **T4-17:** `website/plugins/lunaris-rankings/lib/HallOfFame.php` `ofCharacter()` 183, 190 (`NOT EXISTS ... o.id <
   m.id` on `lunaris_hof_marks`, whose only index starting with `subject` is `(subject, player_id)`). `EXPLAIN` it on
   MariaDB first; only if it scans, add `(subject, voided_at, id)` (and the vocation's) from `setup/myaac-bootstrap.php`,
   idempotent, as the bootstrap's other game-table indexes, with `p5_bootstrap_indexes.php`'s pattern.

## Part D: the cloud's improvements (each only with a test that shows the fault or the cost first)

From `t4-findings-r1.md` "Improvements", the website's ones (1 and 3 are the VPS deploy chat's):

- (2) the online count on every page without the list of every online id (`status.php` 117, the theme's top strip,
  `Highscores::box()` asking for all ids);
- (4) the forum and gallery "Page Not Found" by the resolved file (`router.php` 367);
- (5) the Bans list's about 5 queries per row (`bans.php` 179-214);
- (6) the Creatures page's up to 10,000 `is_file` calls per view (`monsters.php` 124-145);
- (7) `/outfit` answering at once while another drawing runs (`Outfit.php` 136-145) instead of waiting up to 5 s;
- (8) `headers.php`'s fallback needing `payments.local.php` (`Security.php` 55, 77): out of scope while the
  reconciliation chat holds the payments files;
- (9) `Captcha.php` 110's `CREATE TABLE IF NOT EXISTS` on every check, into the bootstrap;
- (10) the Discord bridge: `Store.php` 4 and `deploy/DISCORD.md` say "nothing posts twice" (it is at-least-once), the
  `notice:pause:<time>` keys never pruned (`Feeds.php` 77, `Bridge.php` 202), a `--once` run past 60 s.

Drop any that the test shows is not worth it, and say so in the tracker row.

## The traps of the work

- The gate's offline tests may fail for another chat's datapack edit in progress (two copies differing): read the
  failing line before you blame your change; the gate checks your staged files.
- `git-stage-rows.php` for every shared record (LAUNCH-PLAN, PATCHES, LESSONS, the board); `git diff --cached
  --name-only` empty before you stage; commit messages from a file (`git commit -F`).
- A commit hash in a record comes from `git log`, never completed by hand from a shorter one (the cloud steward for T4
  wrote 38cc06d0 for 38cc06d1).
- The local website serves the working tree: your edit is live on 8080 the moment you save it.

## At the end

- Your board row to "Finished"; strike what you fixed in the tracker's "Findings (cloud T4, 2026-10-21)" row ("fixed
  by the website stability 2 chat in <commit>, test <name>, <date>"); a dated line where you dropped one.
- The records: PATCHES rows; lessons (a new class, or "Seen again" on L97, L98, L14, L03); `tools\php\php.exe
  tools\records-check.php` before and after; numbers taken right before you stage (L25).
- The next chats, each with model, effort and a prompt file (D103).
