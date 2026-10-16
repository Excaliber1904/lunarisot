# Prompt: the second quality backlog chat (login events outside the quests, items that never decay, the leftovers)

Written 2026-10-15 by the quality backlog chat at its end (`deploy/QUALITY-BACKLOG-CHAT-PROMPT.md`, D103). Why this chat:

- **Twelve login events of ours and upstream's use a library straight** (lesson L70's class outside the quest folders):
  a Lua error there refuses every login. The quest audit's `pitfall-login-unguarded` covers the quest folders only.
  Finding (7) of "Findings (the quality backlog chat, 2026-10-15)" lists them.
- **Items scripts make with no decay started** (finding (108)'s rest, lesson L60): seven calls left, each to check
  against real Tibia first.
- **Small leftovers** of that chat's reviews: a stale VIP value without a time limit, the VIP tests' changes to the
  bots, Soul War's save hook.

None of these files is held by a running chat on 2026-10-15 (a snapshot: check `git status` and the board).

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high**: datapack Lua and website PHP like the first backlog chat; nothing moves
  money. Fable 5.1 is not needed.
- **Order:** it can start any time; side by side with the Lua fixes chat, engine chat N and the quest lanes, staying out
  of their files (below).
- **Servers and bots:** LuaJIT tests with stubs first (`deploy/tests/qb_lib.php` runs a check on the files as they are
  and on the files before a fix). Server 2 only in windows booked by message; throwaway testers, no lane's bot.
- **Owner:** none at the start; a 🛑 only if a fix would change words players see.
- **Estimated work:** about 6-8 h.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE SECOND QUALITY BACKLOG CHAT. Read deploy/QUALITY-BACKLOG-2-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section. Check every mapped fact against today's code before you build on it, prove each bug with a test that fails on the old code, commit each fix with its test before the next, both datapack copies in one commit. Book every server window by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack (`server\data`, `server\data-otservbr-global`, our changed files in `deploy\server-overrides`), our MyAAC
website (`website\`), MariaDB; the Lunaris Client (D104). The rules for every chat are in `CLAUDE.md` (D85): read it
first and follow it.

**The rules:** both datapack copies and a PATCHES row in one commit (L12); a test that fails on the old code first, in a
runner in the same commit (`systems-suite.ps1`'s no-server section takes standalone checks); `scripts\quality-gate.ps1`
before each commit; only free sources, no Firecrawl, PixelLab, Weave or any paid tool, and every subagent's prompt says
so; the Grep tool rooted at `server` finds nothing (search `server\data` and `server\data-otservbr-global` apart); a
shared tool (`run.ps1`, the suites, the gate) is changed in a scratch copy (L83); a fail-on-old run of a website page
waits a few seconds after the swap (PHP's opcache).

**Files you stay out of:** the Lua fixes chat's list (`deploy/LUA-FIXES-CHAT-PROMPT.md`: `data/libs/functions/*.lua`,
`data/events/scripts/player.lua`, the Store, `hireling.lua` and the rest it names); `deploy/canary/fixes/**` (engine
chat N); `data/npclib/**` and the NPC files of chats G and N2; the quest lanes' quest files; `deploy/ltc/**`; the
passwords chat's pages (`account/login.php`, `create.php`, `change-password.php`, the lost-account resets) if it runs.

## At the start

1. Title your session "LunarisOT quality backlog 2: login events, decay, leftovers". Read out the owner's open to-dos
   briefly (`deploy/LAUNCH-PLAN.md` "Owner to-do").
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (owns: the files below, your tests and runner rows, your
   rows in LAUNCH-PLAN, LESSONS, PATCHES; uses: server 2 in booked windows, throwaway testers).
3. Message the chats whose files touch yours (CLAUDE.md section 2's format): the Lua fixes chat if it runs (part A's
   `login.lua` lines, part B's items next to its lists).
4. Read: `CLAUDE.md`; `deploy/LESSONS.md`'s index and L06, L18, L60, L70, L84, L85; memory `canary-engine-pitfalls`
   (its section "The quality backlog chat (2026-10-15)"); in the tracker "Findings (the quality backlog chat,
   2026-10-15)" (1)-(11) and "Findings (P0-G Roshamuul repair ...)" (108); the first chat's tests to copy from:
   `deploy/tests/qb_login_guards.*`, `qb_field_decay.*`, `qb_vip_sync.*`, `qb_lib.php`.

## Part A: the twelve login events (finding (7), lesson L70)

1. Each `onLogin` of finding (7) looks its library up when it runs and calls it under `pcall` with a nil guard
   (aee6d383 shows how), logging each distinct error once a start: `creaturescripts/player/adventure_blessing.lua`,
   `login.lua` (its `TibiaOTWelcome` line), `lunaris_autoloot_option.lua`, `tibiaot_forge_prices.lua`,
   `tibiaot_hall_of_fame.lua`, `tibiaot_level_stats.lua`, `tibiaot_moon_hunts.lua`, `tibiaot_welcome.lua`,
   `systems/concoctions.lua`, `systems/phase_regalia.lua`, and the two `TOWNS_LIST` reads
   (`creaturescripts/customs/reward_exercise.lua`, `creaturescripts/others/login.lua`). Check each against today's
   file; a login event whose work must not be skipped (a reward, a saved state) logs its failure and says what was
   left undone.
2. A LuaJIT test per file (its library missing and throwing: the login goes through), like `qb_login_guards`.
3. Widen `pitfall-login-unguarded` (`tools/quest-audit/checks.php`, `qaCheckLoginGuard`) to `data/scripts` and the
   datapack's `creaturescripts`, with its test (`deploy/tests/qb_audit_login_guard.php`) and the baseline: 0 new.
4. `login.lua` is a shared hot path: the systems suite and one login-heavy quest group in a booked server 2 window,
   and the log read from the test's start.

## Part B: items that never decay (finding (108)'s rest, lesson L60)

For each of `actions/object/moonlight_crystals.lua:16-28` (four enchanted werewolf helmets),
`rottin_wood_and_married_men/actions_trap.lua:41` (captured merchant), `npc/a_sweaty_cyclops.lua:252` (cup of molten
gold: an NPC file, so only with chat N2's OK), `scripts/lib/register_actions.lua:368, 665` (piece of a shell, vial of
liquid silver), `chayenne_realm/actions_reward.lua:7` (dracoyle statue), `lions_rock/actions_lions_rock.lua:85` (lion's
mane flower): check in TibiaWiki (and its `Updates/` pages, L82) whether the item decays in real Tibia; where it does,
`item:decay()` as 28d5f89c did, with a test that the decay starts (LuaJIT) and, for one id, that it runs on the server
(`qb_field_decay_server.lua` shows how). Record the ones real Tibia keeps.

## Part C: the leftovers

1. **A stale VIP value without a time limit** (finding (9)): decide with the code (read `data/libs/systems/vip.lua`'s
   `readAccounts`) whether a value kept through an hour of failed reads should give the account `unknown` (nothing
   given or taken) instead; a LuaJIT test either way.
2. **The VIP tests change the bots** (finding (10), L06): `deploy/tests/p2_vip.ps1` gives Bot Testers 1 and 2
   distance skill tries and moves Bot Tester 2; it and `p2_vip_perks.ps1` leave the exercise exhaustion and Store
   purchase cooldown keys newer. Put back what they change on every exit path (snapshot the values, not hashes), and
   add both to a runner (`systems-suite.ps1 -WithRestarts` takes scripts with `Args`).
3. **Soul War's save hook** (finding (8)): `globalevent-ebb_and_flow_change_maps.lua:172` cancels the pool event its
   own start-up scheduled at any save; only if no quest lane holds Soul War: make the cleanup run at a shutdown save
   only, or record it for the next Soul War batch.

## Part D: records and hand-over

Each finding struck where it is ("fixed by the second quality backlog chat in <commit>, test <name>, <date>"); a lesson
for anything that slipped; L60 and L70's status lines; PATCHES rows; the board row to "Finished"; the next chats named
(CLAUDE.md, D103) with model, effort and a prompt file.
