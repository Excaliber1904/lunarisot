# Prompt for the VIP engine chat (VIP and Loyalty v2, step 4: the C++ perks)

Written 2026-10-05 in the website wording review chat, after steps 0-3 of `deploy/VIP-LOYALTY-PLAN.md` were built and
committed there. It is step 4 of the tracker's Phase 2 row "**VIP and Loyalty v2**" (D78). The plan allows this step
to be its own chat ("engine work, long builds"); the plan is the brief and holds every verified fact (file:line) and
test. About 4-6 hours. Everything below the line is the prompt.

**To start the chat, paste this** (Opus 5.5, extra effort: the plan is done, so this is plan-driven engine work, not
research). Stay a few minutes for the first question (g06):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/VIP-ENGINE-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section: my open to-dos, ListAgents, git status, the reading list, then my one question. After that, build the engine perks in its order, following its rules on sharing the server, builds, commits and records. Stability first: every diff small, tested, and the previous canary.exe kept for a rollback.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The server is not deployed yet (the VPS deploy is
planned for the week of 18-24 Oct); until then we refine it on this PC. At every 🛑 ask me with AskUserQuestion:
recommended option first, plain words.

## Why this chat

VIP and Loyalty v2 (D78, my decisions of 2026-10-04): loyalty from time and VIP bought, moon titles up to +50%, and new
VIP perks "slightly under" RubinOT's. My words: "if c++ changes are necessary to make it happen let's do it ... I'm more
concerned with proper functionality, stability and consistency to provide a solid player experience". The plan,
`deploy/VIP-LOYALTY-PLAN.md`, has five steps; the website wording review chat built steps 0-3:
- step 1, loyalty in the game: fe13b680 (records 618119a7), `deploy/tests/p2_loyalty_v2.ps1` 33/33;
- step 2, the VIP perks in Lua (+2.5% critical hit chance, familiars +25%, Full Protection): 04039044 (records
  2cb40399), `deploy/tests/p2_vip_perks.ps1`;
- step 3, the VIP & Loyalty page `/vip`: d205ea77 (records fc245847, 526f66df), `deploy/tests/p5_vip_loyalty_page.php`.

This chat builds **step 4: the four perks that need the engine**, as the plan's section 3.4 says, and the page then lists
them (it lists only what the game does).

## At the start

1. My open to-dos: read `deploy/LAUNCH-PLAN.md` "Owner to-do" and list them briefly (my standing rule).
2. `ListAgents`, then `git status` and `git log --oneline -8`. Other chats may be working beside you (the NPC looks
   follow-up chat, a review-pack chat): note their files and never touch them.
3. Read, in this order: `deploy/VIP-LOYALTY-PLAN.md` (all of it; sections 3.4, 5 "Step 4" and 6 are your spec), the
   memory notes on our engine build (`canary-engine-pitfalls`: "Our own Canary build exists now" and the forge and
   wheel entries), `deploy/canary/make-fix.ps1` and `build-canary.ps1` (their headers), `deploy/PATCHES.md` section "Our
   own engine build", and `data/libs/systems/vip.lua` (VIP as the game keeps it today).
4. 🛑 **g06** (one question): with the engine diffs, two small fixes found in step 1 (tracker findings (31), (32) of the
   website wording review chat): the Cyclopedia's Tibia Loyalist badges pass their amounts as `uint8_t` (1000 and 5000
   become 232 and 136, so Grade 3 comes before Grade 2), and looking at yourself the engine writes "You are a Eclipse
   Sage." (others see "an"). Recommended: fix both (`g06-loyalty-texts.diff`, a few lines). Other options: only the
   badges; neither (they stay findings).

## The work, in order

Each diff: `deploy/canary/make-fix.ps1 -Start -Name <name>`, edit the staged source, `make-fix.ps1 -Name <name>` (it
checks the whole chain of the 56 existing diffs), then `build-canary.ps1` (incremental, minutes) and its test. Keep the
previous `canary.exe` for a rollback (`build-canary.ps1 -Install` keeps the official exe as
`server\canary-official-3.6.1.exe`; also keep the last good build of our own). No new packets, no save-format change,
the 15.11 Standard Client and our Lunaris Client stay compatible.

1. **g01 VIP field** (`g01-vip-field.diff`): `Player::m_lunarisVipUntil` (`time_t`) and `isLunarisVip()` (later than now);
   filled at login from the account row (`accounts.vip_until`: load it with the account, `account_repository_db.cpp` /
   `AccountInfo`), and a Lua binding `player:setEngineVipUntil(t)` that `vip.lua` calls whenever VIP changes
   (`setVipUntil`, the account read in `accountData` when it refreshes, `syncVip`), so VIP bought on the website or
   ending while playing reaches the engine within the same two minutes as today. The login queue (g05) needs the value
   before the player is in the game: check where `isPremium()` is known in `WaitingList::clientLogin` and load
   `vip_until` there the same way.
2. **g02 proficiency** (`g02-vip-proficiency.diff`): `WeaponProficiency::addExperience`
   (`components/weapon_proficiency.cpp:738`): the experience x 1.08 when the owner `isLunarisVip()` (rounded as the
   engine rounds it; a constant next to the others, one place).
3. **g03 wheel cooldowns** (`g03-vip-wheel-cooldown.diff`): Gift of Life's total cooldown x 0.8
   (`components/wheel/player_wheel.cpp:3114`) and the five Avatar spells' cooldown x 0.8 (`combat/spells.cpp:830`,
   chosen by spell name: `spells/support/avatar_of_*.lua`); the client's cooldown display follows (it shows the
   condition's ticks): check both clients.
4. **g04 imbuements** (`g04-vip-imbuements.diff`): `ImbuementDecay::canDecayImbuement` (`imbuements/imbuements.cpp:488`):
   for a VIP holder no imbuement loses time in a protection zone (today only damage imbuements pause there, for
   everyone).
5. **g05 login queue** (`g05-vip-login-queue.diff`): `WaitingList::clientLogin` (`waitlist.cpp:69-128`) ranks by
   `isPremium()`, and everyone is premium here: VIP first, the order inside each group unchanged.
6. **g06** if I said yes (see "At the start").

**Tests** (the plan's section 5, step 4; `deploy/tests`, run with `run.ps1` through wrappers like `p2_vip_perks.ps1`
that put every changed value back):
- proficiency: the experience added for a VIP and a non-VIP bot (God command `weapon_proficiency.lua`), x 1.08;
- Gift of Life and the Avatar spells: the cooldown each sets for VIP and non-VIP, x 0.8;
- imbuements: a non-aggressive imbuement keeps its time in a protection zone for VIP and loses it for others;
- the login queue: `maxPlayers` lowered on this PC, VIP gets in first (put `maxPlayers` back with `apply-config.ps1`);
- g06: the badge amounts and "You are an Eclipse Sage.";
- then `scripts/soak-test.ps1` and the existing suites: `p2_store.ps1`, `p2_vip.ps1`, `p2_loyalty_v2.ps1`,
  `p2_vip_perks.ps1`, the wheel and forge suites (`deploy/PATCHES.md` names them), and the website set.

**After the tests pass** (the page lists a perk only once the game has it):
- `website/plugins/lunaris-payments/pages/vip.php`: the four perks as cards (+8% Weapon Proficiency, Wheel Cooldowns
  -20%, Imbuements Pause in Protection Zones, VIP First in the Login Queue), and `deploy/tests/p5_vip_loyalty_page.php`
  checks their numbers against the C++ constants;
- the same four in `deploy/SERVER-INFO.md` (VIP), `!serverinfo` (`talkactions/player/server_info.lua`), the Store's VIP
  description (`gamestore/catalog/premium_time.lua`), the client's VIP hint (`website/plugins/lunaris-client/lib/Hints.php`);
- `deploy/marketing/FACTS.md` + `check-facts.php`: `vip.proficiency`, `vip.wheel`, `vip.imbuements`, `vip.queue`
  (`check-facts.php --fix-lines` after);
- records: `deploy/PATCHES.md` (each diff in "Our own engine build"), the tracker's Phase 2 row (step 4 done, the
  commits, the tests), `deploy/VIP-LOYALTY-PLAN.md` (step 4 done), a changelog entry (`setup/changelog-entries.php`,
  then the bootstrap), the session log;
- the Linux build for the VPS follows the VPS deploy chat's workflow (`deploy/VPS-DEPLOY-CHAT-PROMPT.md`): note in the
  tracker that the VPS build must include g01-g05 (g06).

## Rules

- **Sharing this PC**: before every Canary restart and every build `ListAgents`, message the busy chats and wait for
  their go (the client launch chat builds too: tell it before a build). One `run.ps1` at a time; count the
  `setup\bot.php` processes first and print only the count, never command lines (they hold passwords). Never pipe or
  redirect `run.ps1`. Pick our canary.exe by path (`server\canary.exe`); the other one on this PC is my side project:
  leave it alone. Avoid 06:00-06:10 (the daily save).
- **Secrets**: never print or commit passwords, keys or tokens (`*.local.*`, `.env`, `key.pem`, `credentials.env`).
- **The VPS (135.148.136.8)**: never connect to it or change anything on it.
- **Never change** prices, rates, dates or rules beyond D78's own numbers; never weaken security.
- **Commits**: only your files; `deploy/LAUNCH-PLAN.md` and `deploy/PATCHES.md` are shared: change only your rows and
  stage them as exact blobs (`tools/git-stage-rows.php`); check `git diff --cached --name-only` before every commit;
  messages written to a BOM-less UTF-8 file and `git commit -F`, ending with the Co-Authored-By line.
- **Owner open items of D78** (not this chat's to decide): the two lines to word (loyalty, VIP) and Where Your Money
  Goes v3 (my legal read): tracker Owner to-do.
- Anything you find and don't fix goes into the tracker (my standing rule).
