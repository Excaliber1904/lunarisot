<!-- The improvement loop chat, 2026-10-16: a read-only subagent's list, a snapshot of deploy/LAUNCH-PLAN.md as read that day. Sampled and spot-checked by the chat (part B.3 of deploy/IMPROVEMENT-LOOP-2026-10.md); nothing in it changes a record by itself: each proposal waits for the owner's OK. -->

# Part B: open findings with no living owner (snapshot of `deploy/LAUNCH-PLAN.md`, read 2026-10-16)

Read-only research. Source: the 64 rows of `deploy/LAUNCH-PLAN.md` whose first cell starts with "Findings" (lines 341 to
778), each split into its numbered items. Items struck through (`~~`), or marked Done / Fixed / "fixed by", were skipped.
Rows whose status cell says "done" (L341, L342, L696, L756) were skipped whole (one doubt about L696, below). Other
phase-table rows that carry numbered items (for example "N2 follow-ups", L477) were **not** read: out of this part's
scope.

## Counts

| Class | Meaning | Open items |
|---|---|---|
| A | the owner text names a chat that exists or is queued (a quest lane batch with a file counts) | 90 |
| A* | the owner text is vague ("the next engine chat", "a Lua chat", "the next client chat", "the item data audit"...) but a queued chat's prompt file names the item and takes it | 70 |
| B | the owner (a decision, or an action only the owner can take) | 44 |
| C | vague or dead: no chat queued for it, no owner at all, a phase name, "a note"/"recorded", or a chat that finished without handing it on | 283 |
| | **total open items read** | **487** |

- **C items older than 7 days** (dated 2026-10-08 or before): **226** for certain. Eighteen more have a date I could
  not pin: the P0-G2 row (10 items) and P0-F's (135)-(141) and (144) (8 items) are dated "2026-10-08 to 2026-10-14"
  with no date on the item. If they are from the first day, the count is 244. The other 39 C items are 0-2 days old.
- **A* split:** 40 of the 70 are engine chat M's items that `deploy/ENGINE-CHAT-N-PROMPT.md` lists (parts A-D). Seven
  are Lua items that `deploy/LUA-FIXES-CHAT-PROMPT.md` lists. The rest are taken by the prompts of chat V1, chat V2, R2,
  the third quality backlog chat (QB3), the client findings chat ("client chat 4"), the passwords chat and the
  two-handed weapons chat.
- **Two more queued chats** found beyond the list I was given, both with a prompt file and no "Finished" row:
  - **the passwords chat**: `deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md`, D86. Tracker row L665 says "todo (before the
    beta, 14 Nov; its own chat)". Its prompt also takes "items (6) to (9) of ... Findings (Astra 04 verify chat), the
    login server's Low follow-ups".
  - **M1**: `deploy/quest-chats/M1-REAL-AREAS.md`. Tracker L743 says "todo ... needs D-QC3/4/5". Doubt: it waits for
    owner decisions.
  - X1 (`X1-HUNT-EXTENSIONS.md`, "if time") and T1 (`T1-BETA-TRIAGE.md`, quest triage in the beta) also exist; I
    proposed neither as an owner.
- **Engine chat N's prompt does not list:**
  - the reward wall chat's (18);
  - the quality gate chat's (9);
  - playtest chat C's (148)-(151);
  - engine chat M's (174) and (199) (routed elsewhere).

  All of these are in the C table.

## C items

The "Age" column is in days at 2026-10-16. "None" in the owner column means neither the status cell nor the item names
anyone. "M1?" means the proposal depends on whether M1 is really queued (see the doubt above). "Not in its prompt" means
the proposed chat's prompt file does not list the item. Each line says "close" where I found the item already fixed or
settled elsewhere: it only needs striking where it stands, with the evidence named.

| Row (short) | (N) | Summary | Sev | Date | Age | Owner as written | Proposed owner + why |
|---|---|---|---|---|---|---|---|
| L400 Ph3 chat 1 | (2) | 30 item-shaped quest creatures have no picture | - | 2026-09-30 | 16 | "in Phase 5 if wanted" | won't fix unless the owner wants it (optional) |
| L400 Ph3 chat 1 | (4) | the launch entry's hour is the server save until the real launch hour is set | - | 2026-09-30 | 16 | "until Phase 7 sets the real launch hour" | VPS deploy chat (launch runbook). Doubt: which "entry" is meant |
| L419 Ph3 chat 2 | (1) | weekly economy summary and review flags to a staff Discord channel | - | 2026-09-30 | 16 | "Phase 5 Discord bridge" | owner decides (a feature; no Discord chat queued) |
| L419 Ph3 chat 2 | (2) | tune AntiBot/Economy thresholds with real play; the load test's one IP raises flags | - | 2026-09-30 | 16 | "Phase 7 beta" | owner decides (beta tuning; T1 does quest triage only) |
| L419 Ph3 chat 2 | (4) | guild bank moves and house trades are not in the transfer log | - | 2026-09-30 | 16 | none | Lua fixes chat (datapack money logging, beside its (182) trade log); not in its prompt |
| L426 Ph3 chat 3 | (1) | empty the Hall of Fame at the launch | - | 2026-09-30 | 16 | "LAUNCH-DAY (Phase 7)" | close: already in `deploy/LAUNCH-DAY.md` lines 159-161 |
| L426 Ph3 chat 3 | (2) | post Hall of Fame firsts to the public Discord | - | 2026-09-30 | 16 | "Phase 5 Discord bridge" | owner decides (feature) |
| L426 Ph3 chat 3 | (3) | the tibiacom template is not responsive on phones | - | 2026-09-30 | 16 | "Phase 5" | won't fix: likely obsolete, since the site uses our lunaris theme with phone checks. Doubt: not re-measured |
| L426 Ph3 chat 3 | (4) | keep the loyalty points-per-premium-day settings at 0 (underflow) | note | 2026-09-30 | 16 | none | won't fix: a config note; keep it |
| L426 Ph3 chat 3 | (5) | more quests for the Hall of Fame | - | 2026-09-30 | 16 | "once N4/N5 quest work lands" | owner decides (Hall of Fame scope) |
| L426 Ph3 chat 3 | (6) | guild rankings with #7a | - | 2026-09-30 | 16 | none | owner decides (feature idea) |
| L426 Ph3 chat 3 | (8) | "Realm First!" titles idea (C++, blocked) | idea | 2026-09-30 | 16 | none | won't fix (blocked, D65) |
| L435 Ph3 chat 4 | (2) | Nimmersatt's Breeding Ground opens only through 20 Years a Cook | - | 2026-10-01 | 15 | "-> N4/N5, then reopen the hunt" | quest lanes, batch P2-F (20 Years a Cook) |
| L435 Ph3 chat 4 | (4) | Lower Ingol's access storage is never set | - | 2026-10-01 | 15 | "the deeper floors wait for the rest of The Cradle of Monsters" | quest lanes, batch P2-J1 (Cradle of Monsters) |
| L435 Ph3 chat 4 | (5) | several hunts' entrances are easier than real Tibia (Azzilon, Marapur, Feaster, Soul War, Falcon Bastion) | - | 2026-10-01 | 15 | "decide in N4/N5" | quest lanes, each quest's batch (P0-J1, P0-J2, P2-J3 ...) |
| L435 Ph3 chat 4 | (6) | tune kill counts, `expShare` and shop prices | - | 2026-10-01 | 15 | "Phase 7 beta" | owner decides (beta tuning) |
| L435 Ph3 chat 4 | (7) | screenshots of Orion's spot; the outfit service crops some outfits | - | 2026-10-01 | 15 | "Phase 5 ... if wanted" | won't fix unless wanted |
| L435 Ph3 chat 4 | (9) | test bots outside a protection zone stay online 10+ minutes | note | 2026-10-01 | 15 | none | won't fix: a test-writer note (memory `quest-bot-testing`) |
| L438 Reward wall | (2) | the daily reward's history row is written outside the player's save | Low | 2026-10-07 | 9 | "a Phase 3 or Store chat" | Lua fixes chat (L05 class: reward and its record split); not in its prompt |
| L438 Reward wall | (4) | Go and Lua read odd `globalServerSaveTime` strings differently | Low | 2026-10-07 | 9 | "the next login-server chat" | passwords chat (the next chat that changes the login server); or record (the shipped value agrees) |
| L438 Reward wall | (7) | the Store's temple-teleport distance is unknown; ours refuses only on the temple square | Low | 2026-10-07 | 9 | "the next Store chat" | won't fix until a source gives the distance |
| L438 Reward wall | (8) | Store refusals that could be known before payment come after it (crash window) | Low | 2026-10-07 | 9 | "a Phase 3 or Store chat" | Lua fixes chat (part B5 already works in `payForOffer`); not in its prompt |
| L438 Reward wall | (9) | `useStaminaXpBoost`'s KV read once a minute per player; boost KV 1-2 min high | Low | 2026-10-07 | 9 | "a Phase 3 or Store chat" | Lua fixes chat (hot path L14, `player.lua`); not in its prompt |
| L438 Reward wall | (13) | `player_deaths` gained two columns (old snapshots differ) | note | 2026-10-07 | 9 | "a note" | won't fix: a note |
| L438 Reward wall | (18) | Cyclopedia Recent Deaths name a summon by its master and say "(soloed)" | Low | 2026-10-07 | 9 | "the next engine chat" (not in engine chat N's prompt) | owner first (to-do "Engine chat M's hand-over" (2): real Tibia's words), then engine chat N |
| L438 Reward wall | (21) | the login server logs `[ERRO]` when a client leaves after the gRPC answer | Low | 2026-10-07 | 9 | "the next login-server chat" | passwords chat (login server, L17) |
| L481 Overnight designs | (1) | Inigo answers "rookgaard" with nothing for level 10+ (CipSoft has a line) | minor | 2026-10-04 | 12 | none ("Found then, not fixed (minor)") | N2 (NPC talk); not in its prompt |
| L481 Overnight designs | (2) | Isle of Destiny leftovers: Party Skeletons hit harder, sword 17109 has no `weaponType`, no PZ/bank limit on the Isle | - | 2026-10-04 | 12 | status: "game content chat" (finished) | V2 (it verifies the Isle of Destiny route); not in its prompt by number |
| L481 Overnight designs | (3) | The Curse Spreads design leftovers (Full Moon curse storage, topics, research notes) | - | 2026-10-04 | 12 | status: "game content chat" (finished) | close after a check: The Curse Spreads was VERIFIED by playtest chat A (1591af4c); what is left is chat A's (17), (18). Doubt |
| L481 Overnight designs | (7) | titles re-stamped at login; position actions on walkable squares | minor | 2026-10-04 | 12 | "the next engine round (D65)", "a later audit" | close: the titles were fixed by P0-E2 i01 7f8f8127 (row L756 (32)); the position actions are P0-F's (113) class (audit check `pitfall-position-action`) |
| L481 Overnight designs | (9) | `n3_lib` parks Bot Tester 1 beside NPCs among monsters | - | 2026-10-04 | 12 | none ("Fix later") | N2 (it holds the N3 tests; QB1's (4) gave it n3's parking already); not in its prompt |
| L539 Lion Sanctum | (5) | Halif, Mugluf and Asima have a second spawn outside the world | - | 2026-10-02 | 14 | "= N2 follow-up (8)" (the old NPC batch row L477, "doing", no chat) | owner decides (an NPC placement check no queued chat holds; today's N2 is NPC talk) |
| L540 LS follow-up | (11) | An Ancient Feud kill tests and `p3_moon_hunts` keep the shielding tries and proficiency they give | - | 2026-10-02 | 14 | none | V2 for `af5_kills`/`af8_full`/`af11_boss_kill` (it runs the af row); R2 for `p3_moon_hunts` (its part A takes it) |
| L557 Forge/engine audit | (1) | Canary's performance rewrite waits for a Canary upgrade | - | 2026-10-03 | 13 | "later chats (D39's Canary upgrade, the owner's call on client C++)" | owner decides (D39; no upgrade chat queued) |
| L557 Forge/engine audit | (2) | never apply #4021/#3982's protocol line alone | rule | 2026-10-03 | 13 | same | won't fix: a standing rule |
| L557 Forge/engine audit | (3) | upstream #4080, #4134, #4073, #4098 notes | - | 2026-10-03 | 13 | same | close in part: engine chat K ported #4080, #4098, #4134 (board: 630f6fac, ea49ef5d, ec3a60eb); the rest are watch notes |
| L557 Forge/engine audit | (5) | the wheel: d01's supreme cooldown step, b10's last-gem rule | - | 2026-10-03 | 13 | same | owner decides (the wheel was signed off) |
| L557 Forge/engine audit | (6) | forge history loaded whole at login; a failed history save aborts the player save; results lose attributes | - | 2026-10-03 | 13 | same | engine chat N (save class); not in its prompt. Sol T1 reads the e* diffs |
| L557 Forge/engine audit | (7) | client crash: `UIAnchorLayout::updateWidget` recursion (helper2 dumps) | - | 2026-10-03 | 13 | same | client findings chat (client crashes); not in its prompt |
| L557 Forge/engine audit | (8) | Gnomprona's four lone exaltation forge pieces open the forge | - | 2026-10-03 | 13 | same | quest lanes, batch P0-N (Gnomprona), after a real-Tibia check |
| L557 Forge/engine audit | (9) | OTClient's Smart-Click/Classic loot pick-up is a no-op | - | 2026-10-03 | 13 | same | client findings chat (a Lunaris Client bug); not in its prompt |
| L557 Forge/engine audit | (10) | Canary's log dates have day and month swapped | - | 2026-10-03 | 13 | same | close: fixed by engine chat K in 3bdb3a9f (row L758 (58)) |
| L557 Forge/engine audit | (12) | Fiendish creatures drop a flat 3-7 slivers | - | 2026-10-03 | 13 | same ("D62: kept") | won't fix (D62) |
| L557 Forge/engine audit | (13) | the HTML forge window takes ~7 s for 300 pairs | - | 2026-10-03 | 13 | same | won't fix (real inventories are far smaller) |
| L557 Forge/engine audit | (14) | a window built in the same frame as a resize lays out for the old size | - | 2026-10-03 | 13 | same ("players don't meet it") | won't fix |
| L557 Forge/engine audit | (15) | the server takes a convergence fusion's core options from a modified client | - | 2026-10-03 | 13 | same | engine chat N (values from client packets); not in its prompt |
| L557 Forge/engine audit | (16) | no normal transfer to the donor's own kind (real Tibia unverified) | - | 2026-10-03 | 13 | same | owner decides after research |
| L581 Wheel review | (1) | a save's answer after a 1.1 s+ round trip can come from an older wheel message | - | 2026-10-04 | 12 | "later chats (client chat; the next Canary upgrade, D39)" | client findings chat; not in its prompt |
| L581 Wheel review | (2) | alike gems count as the same gem (no effect) | - | 2026-10-04 | 12 | same | won't fix (no effect) |
| L581 Wheel review | (3) | a preset name saved before the fix that starts with "n:" loses letters | - | 2026-10-04 | 12 | same | won't fix (legacy names only) |
| L581 Wheel review | (4) | the test-only preview mode would send real messages | - | 2026-10-04 | 12 | same ("players cannot reach it") | won't fix |
| L581 Wheel review | (6) | the Cyclopedia sums resistances; the magic shield total is no real size | - | 2026-10-04 | 12 | same ("display only") | won't fix (display only) |
| L581 Wheel review | (7) | a gem row edited in the database indexes arrays unchecked | - | 2026-10-04 | 12 | same | engine chat N (hardening); not in its prompt |
| L581 Wheel review | (8) | `removeItemCountById` can take fragments in part before failing (a07 refund misses them) | - | 2026-10-04 | 12 | same | engine chat N (items); not in its prompt |
| L581 Wheel review | (9) | how the Standard Client sends the Fragment Workshop's mod id | - | 2026-10-04 | 12 | same | won't fix (D104: the Standard Client is a reference only) |
| L581 Wheel review | (10) | the client's wheel parser reads counts unchecked (refuted as unreachable) | - | 2026-10-04 | 12 | same | won't fix (guard it when the parser changes) |
| L581 Wheel review | (11) | Divine Grenade explodes after a step into a protection zone (refuted) | - | 2026-10-04 | 12 | same | won't fix |
| L581 Wheel review | (12) | five archfoes drop gems into the corpse; no NPC trades fragments | - | 2026-10-04 | 12 | same | doubt: fragment offers were added later (row L481 (8)); the archfoes part: owner decides |
| L581 Wheel review | (13) | Nature's Embrace's supreme mod: -5 s or -10 s | - | 2026-10-04 | 12 | same | owner decides (research) |
| L581 Wheel review | (14) | parts checked by review only | note | 2026-10-04 | 12 | same | won't fix (note) |
| L581 Wheel review | (15) | a character at 0 maximum health stays dead but online | - | 2026-10-04 | 12 | same | engine chat N; not in its prompt |
| L581 Wheel review | (16) | the Helper's auto-skinning missed a one-hit kill | - | 2026-10-04 | 12 | same | client findings chat (the Helper; chat B finished) |
| L584 Client launch research | (12) | `game_shop/serverSIDE` and `otclientrc.lua` still ship in the client | - | 2026-10-04 | 12 | "doing (client launch chat)" (finished; "Still open: (12) in part") | client findings chat; not in its prompt |
| L584 Client launch research | (15) | "Inspect" hidden; the engine work E-e (0xCE handler) stays open | - | 2026-10-04 | 12 | same ("the engine work E-e stays open") | owner decides (a feature, D70) |
| L584 Client launch research | (16) | "Move to Obtain Containers" is a no-op | - | 2026-10-04 | 12 | same ("Still open") | client findings chat |
| L584 Client launch research | (17) | the wheel suite was kicked by the 25 packets/s limit (cause not analysed) | - | 2026-10-04 | 12 | same ("not analysed") | client findings chat |
| L584 Client launch research | (19) | Android joystick 50 packets/s; OpenSSL finds no roots | - | 2026-10-04 | 12 | none | won't fix (D66 Android paused) |
| L584 Client launch research | (22) | the Treasure Found screenshot moment comes from one chest only | - | 2026-10-04 | 12 | "For the game content chat" (finished) | Lua fixes chat (one call in the shared quest-chest helper); not in its prompt |
| L620 Release build | (4) | the client's minimap is drawn from `server\`'s working copy, not the commit | Low | 2026-10-08 | 8 | "the client chats" | client findings chat (it rebuilds the owner's copy); not in its prompt |
| L620 Release build | (5) | `release-check` lets every sheet of ours through once one object launches | Low | 2026-10-08 | 8 | "the chat that launches our first object" | won't fix now: nothing of ours launches (D93, D102; owner 2026-10-08 "No antirra release planned") |
| L620 Release build | (6) | the release build's scratch tree may rebuild `tools\` exes through a junction | Low | 2026-10-08 | 8 | "the quality review" | VPS deploy chat (it runs the release build); or won't fix |
| L620 Release build | (7) | `almanac_fight.lua` names race 10001; the release check stops the bundle on it | Medium | 2026-10-08 | 8 | "C5" (will not run: D102) | owner decides: D102 scratched C5, but the release check still stops the VPS bundle on this (row L807). The VPS deploy chat needs the owner's word |
| L620 Release build | (10) | six `install-*-check.ps1` tests and `release-suite.ps1` that nothing runs | Low | 2026-10-08 | 8 | "the quality review" | close in part (the quality gate lists them, 7c3e1f6b); the VPS deploy chat runs them before its install |
| L620 Release build | (11) | `make-installer.ps1`'s default `-Client` path is one no build makes | Low | 2026-10-08 | 8 | "the client chats" | client findings chat; not in its prompt |
| L623 B Helper/RW | (4) | the other CipSoft-modelled windows were never compared with CipSoft's pictures | Medium | 2026-10-14 | 2 | "under way (chat D's D2)" (chat D finished) | in part prompt E (E1 Prey, E2 the Store); the Cyclopedia and the Bosstiary: client findings chat or a prompt after E |
| L623 B Helper/RW | (6) | the marketing facts' Hall of Fame boss count is behind the site (`check-facts` fails) | Low | 2026-10-14 | 2 | "the next chat that updates the marketing facts" | VPS deploy chat (its prompt runs `check-facts.php`) |
| L625 D CipSoft look | (5) | a stray carriage-return byte in a PATCHES row | Low | 2026-10-15 | 1 | "the owner or chat B" (chat B finished) | E (it writes the client's PATCHES rows): a one-byte records fix |
| L658 Ph5 chat 1 | (6) | PayPal webhooks: certificate chain not checked; fetch the capture before crediting | - | 2026-10-02 | 14 | none ("build it with the owner's PayPal sandbox account") | reconciliation chat (payments, before 30 Oct; design `deploy/PAYPAL-WEBHOOKS.md`) |
| L658 Ph5 chat 1 | (7) | NOWPayments' tolerance would send underpaid deposits to review | note | 2026-10-02 | 14 | none | won't fix: a note (NOWPayments off at launch) |
| L658 Ph5 chat 1 | (9) | one ban row per account: `/ban` overwrites a chargeback lock | - | 2026-10-02 | 14 | none ("datapack + plugin") | reconciliation chat (its prompt checks payment locks against `account_bans`), with the `/ban` part |
| L658 Ph5 chat 1 | (11) | RubinOT and tibia.com also use moon world names | note | 2026-10-02 | 14 | none | won't fix: a marketing note |
| L658 Ph5 chat 1 | (12) | Gunzodus opens a world on 31 Oct | note | 2026-10-02 | 14 | none | won't fix: a note |
| L658 Ph5 chat 1 | (13) | `discordWebhookURL` stays empty | note | 2026-10-02 | 14 | none | won't fix: a note |
| L658 Ph5 chat 1 | (15) | Apple's and Stripe's asset servers reset this PC's connections | - | 2026-10-02 | 14 | none ("optional") | won't fix (optional) |
| L658 Ph5 chat 1 | (19) | throwers and pillars all look like object 2190 | - | 2026-10-02 | 14 | none ("check their looks (datapack)") | owner decides (a creature-looks check; no queued chat holds monster looks) |
| L659 Astra 03 | (2) | a report's file is named from the client's target name; the duplicate check never matches | - | 2026-10-05 | 11 | "A datapack chat." | Lua fixes chat: the path part is engine chat M's (213), its part C; add the duplicate check |
| L659 Astra 03 | (3) | two test failures from before the fixes (`p5_name_corpus`, `p5_rules_page`) | - | 2026-10-05 | 11 | none | close: `p5_name_corpus` fixed by the quality gate chat (1600a85f, board); `p5_rules_page` heals at the bootstrap's next run. Doubt: not re-run |
| L660 Astra 03 r2 | (1) | the website's login lock counts parallel tries as one (X-02) | Low | 2026-10-05 | 11 | "Phase 5, before the website goes public" | passwords chat (it changes the website's login checks, D86); not in its prompt |
| L660 Astra 03 r2 | (2) | `p5_trust_pages.php` matches `Payments.php`'s old code shape | - | 2026-10-05 | 11 | none | reconciliation chat (Payments.php's area). Doubt: may be fixed since |
| L661 Astra 03 r3 | (1) | one e-mail address can land on two accounts (X-03): needs a UNIQUE key | Low | 2026-10-05 | 11 | "Before the VPS deploy (its database starts empty)" | VPS deploy chat (bootstrap before the first player); same as L679 (15) |
| L662 Astra 04 r1 | (2) | the login screen's public data per request; a data race on two numbers (B-02) | Low | 2026-10-07 | 9 | none ("before the stress test, 4-7 Dec") | passwords chat (login server); its prompt takes only (6)-(9) |
| L662 Astra 04 r1 | (4) | login health metrics (B-05) | - | 2026-10-07 | 9 | "(Phase 6 monitoring)" | VPS deploy chat (monitoring) |
| L662 Astra 04 r1 | (5) | a countdown after failed logins: a seconds field, then the client (B-06) | low | 2026-10-07 | 9 | "the next login-server chat, after the D86 chat ... (a client chat)" | passwords chat for the field, then the client findings chat |
| L662 Astra 04 r1 | (10) | A-07's rest: refuse a foreign `Sec-Fetch-Site` in nginx's `/login.php` block | Low | 2026-10-07 | 9 | "(the server setup's chat)" | VPS deploy chat (nginx) |
| L662 Astra 04 r1 | (13) | a late token login loses its Lunaris block with an error line | Low | 2026-10-07 | 9 | "the next login-server chat" | passwords chat |
| L662 Astra 04 r1 | (15) | a browser build of the client would be refused | constraint | 2026-10-07 | 9 | none ("a constraint, not a bug") | won't fix (constraint note) |
| L663 Astra 04 r2 | (5) | a login server just started answers 3001 for about a second | Low | 2026-10-07 | 9 | "the next login-server chat" | passwords chat |
| L663 Astra 04 r2 | (8) | the recovery-key reset's message is checked by its source only | Low | 2026-10-07 | 9 | "the website's next chat" | passwords chat (it changes both lost-account resets, D86) |
| L664 Astra 04 r3 | (2) | a clock that steps back reopens A-12 for a moment | Low | 2026-10-08 | 8 | "the next login-server chat" | passwords chat |
| L664 Astra 04 r3 | (4) | MyAAC's paid recovery key pays once for two keys (off here) | Low | 2026-10-08 | 8 | "the website's next chat" | won't fix while it is off; fix before anyone turns it on |
| L664 Astra 04 r3 | (7) | `db-copy.php` copies every trigger into server 2's database | Low | 2026-10-08 | 8 | "whoever next changes `db-copy.php`" | R2 (server 2 test tooling); not in its prompt |
| L664 Astra 04 r3 | (10) | a missing `previous_session` column fails token logins for up to a minute | Low | 2026-10-08 | 8 | "the next login-server chat" | passwords chat |
| L664 Astra 04 r3 | (11) | devices nobody holds stay working (accepted) | Low | 2026-10-08 | 8 | "Low, accepted" | won't fix (accepted; client chat 4's prompt A6 says leave it) |
| L664 Astra 04 r3 | (12) | a login stall under 10 s leaves no trace | Low | 2026-10-08 | 8 | "the next login-server chat" | passwords chat, or with B-05's metrics (VPS deploy chat) |
| L666 Website polish | (1) | `!serverinfo`'s Spells section has the old words | - | 2026-10-02 | 14 | "in a game chat" | Lua fixes chat (datapack text, both copies; with L679 (8)) |
| L666 Website polish | (5) | after a cache clear the first /downloads takes 3.3 s; keep that cache on the VPS | - | 2026-10-02 | 14 | none | VPS deploy chat |
| L666 Website polish | (7) | the polish commits' messages name the wrong D numbers | note | 2026-10-02 | 14 | none | won't fix (history) |
| L670 Ph5 chat 2 | (1) | crypto lines for four pages when Stripe's crypto goes live | - | 2026-10-03 | 13 | "When Stripe's crypto goes live (D-W18)" | owner decides (crypto stays off for now) |
| L670 Ph5 chat 2 | (3) | the changelog was seeded once and goes stale | - | 2026-10-03 | 13 | none | owner decides (staff process) |
| L670 Ph5 chat 2 | (4) | `csp-report.log` holds this PC's preview reports | note | 2026-10-03 | 13 | none ("safe to ignore") | won't fix |
| L672 Website background | (3) | a 4:3 window cuts the moon's right edge a little | - | 2026-10-03 | 13 | none | won't fix (by design) |
| L672 Website background | (4) | the stars and fog stay live; the clouds no longer drift | note | 2026-10-03 | 13 | none | won't fix (note) |
| L679 Wording review | (3) | while mail is off a recovery key can't be used (N-3) | - | 2026-10-04 | 12 | none | owner decides (SMTP) |
| L679 Wording review | (5) | Change Info's country list order and old names (N-5) | - | 2026-10-04 | 12 | none | owner decides (an account page; no queued chat; Sol T4 leaves the account pages out) |
| L679 Wording review | (6) | the weekend events end on 8 Mar 2027 (N-6) | - | 2026-10-04 | 12 | "game chat, N-6" | owner picks the events, then the Lua fixes chat |
| L679 Wording review | (7) | Server Info's "Updated" is the file's save time on the VPS (N-7) | - | 2026-10-04 | 12 | none | VPS deploy chat |
| L679 Wording review | (8) | in-game "colours" x4 and `!serverinfo`'s "follows Tibia" line (N-8) | - | 2026-10-04 | 12 | "game chat, N-8" | Lua fixes chat (datapack texts) |
| L679 Wording review | (9) | test characters in public lists until the launch-day wipe (N-9) | - | 2026-10-04 | 12 | none ("the launch-day wipe") | VPS deploy chat (launch runbook). Doubt: may be in LAUNCH-DAY.md |
| L679 Wording review | (10) | bosses lack "Where to Find It"; loot chances only on hover (N-10) | - | 2026-10-04 | 12 | none | owner decides (website feature); Sol T4 reads these pages |
| L679 Wording review | (11) | "Download" twice; links end in » and › (N-11) | - | 2026-10-04 | 12 | none | owner decides (wording) |
| L679 Wording review | (13) | a beta-aware home page step for 14-30 Nov and 4-7 Dec (N-13) | - | 2026-10-04 | 12 | none | W1 (its stage A, the teaser, by 31 Oct); not in its prompt |
| L679 Wording review | (14) | "Stay Logged In" ends after ~24 idle minutes on the VPS (`gc_maxlifetime`) | - | 2026-10-04 | 12 | none | VPS deploy chat |
| L679 Wording review | (15) | `accounts.email` has no unique key | - | 2026-10-04 | 12 | "Phase 6" | VPS deploy chat (same as L661 (1)) |
| L679 Wording review | (17) | DISCORD.md "Closed in our favour?" (UK spelling) | - | 2026-10-04 | 12 | "when the Discord texts are next edited" | won't fix until then |
| L679 Wording review | (18) | Admin > Payments' note "Founder pack cancelled" | - | 2026-10-04 | 12 | none | reconciliation chat (the payments admin page) |
| L679 Wording review | (22) | the name filter's trade-offs, on purpose | note | 2026-10-04 | 12 | none | won't fix (by design, D76) |
| L679 Wording review | (23) | MyAAC's Edit page refuses names with digits (test accounts only) | - | 2026-10-04 | 12 | none | won't fix |
| L679 Wording review | (24) | the guild pages' own messages were never reviewed | - | 2026-10-04 | 12 | none ("with the owner's OK") | owner decides (a wording pass) |
| L679 Wording review | (25) | public free text is not checked by the name rules | - | 2026-10-04 | 12 | none ("needs its own design") | owner decides |
| L679 Wording review | (26) | Create Character shows no name-rules help line | - | 2026-10-04 | 12 | none | owner decides (an account page) |
| L679 Wording review | (27) | research items not adopted | note | 2026-10-04 | 12 | none | won't fix (note) |
| L679 Wording review | (28) | "Report Character Name" only writes a file nobody reads | - | 2026-10-04 | 12 | "(a game chat)" | Lua fixes chat (the same report handler as (213) in `player.lua`) |
| L698 Quality review | (5) | the economy snapshot's 8 full scans share the game's one connection | Low | 2026-10-06 | 10 | "review night"; "measure ... in the load test" | owner decides (the Phase 6 load test; engine chat N's soak test could measure it) |
| L698 Quality review | (6) | `login.lua` 142's daily-reward read at every login | Low-Medium | 2026-10-06 | 10 | "cache it (review night)" | Lua fixes chat (hot path L14; run `login.lua`'s regression); not in its prompt |
| L698 Quality review | (9) | the Store's "Home Offers" branch never runs | Low | 2026-10-06 | 10 | "review night"; "settle it" | Lua fixes chat (the Store); not in its prompt |
| L698 Quality review | (11) | `TibiaOTRestingBonuses`, `HOF.excluded` are not emptied at logout | Low | 2026-10-06 | 10 | "recorded 2026-10-15" | won't fix (bounded by the daily restart) |
| L698 Quality review | (15) | `[error]` from `Monsters::getMonsterType` on character-name checks | Low | 2026-10-06 | 10 | "review night or their owners" | Lua fixes chat (beside QB1's (1), the Store name check) |
| L698 Quality review | (16) | tests that hurt the shared server (`math.random` swaps, a double callback, `n3_lib`, kept tries) | Low-Medium | 2026-10-06 | 10 | "Owners: quest chats, C3, client chats" (C3 finished) | R2 (`p3_moon_hunts`, test hygiene), V2 (af5/af11), N2 (`n3_lib`). Doubt: R1's `/test` guard (9f297572) may cover part |
| L699 Quality gate | (3) | `setup-server2.ps1:127` and `release-server-run.ps1:181` overwrite their logs (L13) | Low | 2026-10-15 | 1 | "the next chat that changes the test tools" | R2 (test tools); not in its prompt |
| L699 Quality gate | (4) | berserk, mastermind and bullseye potions share one condition id | Low-Medium | 2026-10-15 | 1 | "a chat on items and game rules" | Lua fixes chat (it edits `potions.lua` for K's (2)), after real-Tibia research |
| L699 Quality gate | (8) | other undefined names, harmless or latent | note | 2026-10-15 | 1 | "a note" | won't fix (in the luacheck baseline) |
| L699 Quality gate | (9) | the generated globals need a rerun after an engine update | Low | 2026-10-15 | 1 | "the next engine chat" (not in engine chat N's prompt) | engine chat N (a step if it adds a class); or won't fix (procedure note) |
| L699 Quality gate | (10) | the quest audit reads the newest startup log | note | 2026-10-15 | 1 | "a note" | won't fix |
| L699 Quality gate | (12) | `quest-regression.ps1`, `npc-regression.ps1` take the lease per call | Low | 2026-10-15 | 1 | "the next chat that changes the test tools"; R1: "stay with their holders" | quest lanes (quest-regression) and G or N2 (npc-regression) |
| L700 R1 | (1) | ten creature pages have no picture of their own | Low | 2026-10-16 | 0 | "a website chat, with the owner for the held creatures" | owner decides on the six held (D102), then W1 for the four in-game ones |
| L700 R1 | (2) | Bot Tester 4 is level 51 with no blessings in both databases | note | 2026-10-16 | 0 | "a note (the Bot Testers' keepers)" | R2 (it snapshots and restores Bot Testers 1-4 and 10) |
| L700 R1 | (3) | the orphan scan counts a test as in a runner when any file names it | Low | 2026-10-16 | 0 | "the next chat that changes the quality gate" | owner decides (no queued chat changes `tools/quality-gate`) |
| L701 QB1 | (3) | the login server answers `UNSUPPORTED_REQUEST_TYPE` to the Standard Client | Low | 2026-10-15 | 1 | "the next login-server chat (record only)" | won't fix (D104) |
| L702 QB2 | (11) | what `pitfall-login-unguarded` cannot see | Low | 2026-10-15 | 1 | "recorded" | won't fix (a known limit of the check) |
| L702 QB2 | (13) | the resting helmets may show 0 time in the Lunaris Client | Low | 2026-10-15 | 1 | "a client chat" | client findings chat; not in its prompt |
| L703 Engine K | (3) | notes from part A's review (KV) | none urgent | 2026-10-07 | 9 | "notes" | won't fix (notes) |
| L703 Engine K | (6) | research notes (Sand Vortex killable, Faceless Bane's numbers, YalahariHealth) | note | 2026-10-07 | 9 | "notes" | won't fix (notes; Faceless Bane's numbers are D30's class) |
| L703 Engine K | (10) | `players_record` is written as an absolute value | Low | 2026-10-07 | 9 | "recorded (upstream's)" | won't fix (only tests and hand edits raise it) |
| L703 Engine K | (11) | notes from part B's review | note | 2026-10-07 | 9 | "notes" | won't fix (notes) |
| L703 Engine K | (13) | Canary's connection flood rule and the login server's busy answer trip the bot tools | Low | 2026-10-07 | 9 | "the next chat that changes the bot tools" | R2 (bot tools); not in its prompt |
| L713 Livestream | (2) | the Standard Client is untested on f05's paths | Low | 2026-10-14 | 2 | none ("stays untested", D104) | won't fix (D104) |
| L713 Livestream | (4) | a theoretical race: a parallel packet reaching a joining viewer | Low | 2026-10-14 | 2 | "Re-check when merging upstream changes" | won't fix (not reachable today; its other race is M's (214), in engine chat N part D) |
| L713 Livestream | (5) | `d3_livestream.ps1` is in no runner | Low | 2026-10-14 | 2 | none | R2 (runners). Doubt: no runner or `known-orphans.txt` line names it (searched `deploy\tests`, `scripts`) |
| L713 Livestream | (6) | the owner's client copy is from before c13 | Low | 2026-10-14 | 2 | "the next client rebuild takes c13" | close after a check: chat D's build 55222982 (2026-10-15) came later. Doubt |
| L713 Livestream | (7) | `tibia-protocol.php`'s `readFrame` loses a frame's length on a timeout | Low | 2026-10-14 | 2 | "For the next chat that changes the bot tools" | R2 (bot tools); not in its prompt |
| L717 Launch kit | (1) | the status port: set `maxPlayers` after the load test and the x1 rates it reports | - | 2026-10-03 | 13 | "a game chat changes `config-settings.lua`" | VPS deploy chat (config before the otservlist listing, 14 Nov) |
| L717 Launch kit | (2) | otservlist shows 15.11 as [15.1] | - | 2026-10-03 | 13 | "accepted for now" | won't fix (accepted; D39) |
| L717 Launch kit | (5) | DISCORD.md said "Lunara" | - | 2026-10-03 | 13 | "told website chat 2" (finished) | close: no "Lunara" left in `deploy/DISCORD.md` (searched) |
| L717 Launch kit | (6) | no event before the launch, so the Full Moon clip moves | note | 2026-10-03 | 13 | none ("the clip moved after the launch") | won't fix (settled) |
| L717 Launch kit | (7) | the pages show "Crypto" in test mode; check the VPS shows only live providers | - | 2026-10-03 | 13 | none ("check on the VPS") | VPS deploy chat |
| L747 Quest research | (5) | quest chest messages: a double full stop, "a" before vowels, three "too heavy" wordings | - | 2026-10-04 | 12 | "-> one shared helper (P0-E)" (P0-E done) | close after a check: the override of `quest_reward_common.lua` no longer has "Weighing". Doubt |
| L747 Quest research | (6) | items.xml slot bugs (44636 on the feet, 22132 in the necklace slot) | - | 2026-10-04 | 12 | none | close after a check: `deploy/tests/p0e7_item_slots.lua` exists and QB2 redid the werewolf helmets (02c850e2). Doubt |
| L747 Quest research | (9) | about 100 real items with no source | - | 2026-10-04 | 12 | "-> their quests/areas" | quest lanes (each batch) |
| L747 Quest research | (13) | Canary's imbuement storage check bug (inactive) | - | 2026-10-04 | 12 | "(D-QC21)" | won't fix (inactive by D-QC21) |
| L747 Quest research | (14) | Winterlight Solstice's map is loaded by nothing | - | 2026-10-04 | 12 | "(D-QC23)" | won't fix (D-QC23) |
| L747 Quest research | (16) | Grimvale's Paradise Lost part is in no design or batch | - | 2026-10-04 | 12 | "in no design or batch" | owner decides (no batch file names it; needs MAP-015's tile) |
| L747 Quest research | (17) | the map editor resets spawn times on save | note | 2026-10-04 | 12 | "diff the monster XML after every save" | won't fix (procedure note) |
| L750 C4 Regalia | (3) | beta balance: Hunter's Calm is the weakest perk | - | 2026-10-07 | 9 | "the beta" | won't fix (D93: no Phase Regalia at release) |
| L750 C4 Regalia | (4) | beta balance: Moonfall's moonlight sizing | - | 2026-10-07 | 9 | "the beta" | won't fix (D93) |
| L750 C4 Regalia | (9) | eleven CipSoft items differ from 15.11 (soulgarb ... the five Soul weapons) | - | 2026-10-07 | 9 | "the item data audit" (row L754, no chat or prompt) | owner decides: start the "Item data audit" row (L754); CipSoft items, so not obsolete by D93 |
| L750 C4 Regalia | (11) | damage undercount after an idle boss; a ledger row whose piece is gone | low | 2026-10-07 | 9 | "recorded" | won't fix (D93) |
| L750 C4 Regalia | (13) | `af11_boss_kill` gives Bot Tester 1 the kill's proficiency | low | 2026-10-07 | 9 | none | V2 (it runs the af row) |
| L750 C4 Regalia | (18) | Canary's login price list never drops an id until a restart | Low | 2026-10-07 | 9 | "recorded" | won't fix (D93; `pr9_trade` is out of the runners, D114) |
| L750 C4 Regalia | (19) | `pr9_trade`/`pr12_bow_shot` have their own runners | Low | 2026-10-07 | 9 | "recorded" | won't fix (D93, D114) |
| L751 onHealthChange | (7) | `monsterStorage` never drops an entry and loops on every call | Low | 2026-10-07 | 9 | "recorded" | Lua fixes chat (an unbounded global table, CLAUDE.md section 3); not in its prompt |
| L753 S2 art | (4) | never a Market price for a piece while an old client can log in (M5) | Medium | 2026-10-07 | 9 | "C4's step 4 (taken, ca29dea9), S1e and client chat 3" (S1e not to start, chat 3 finished) | won't fix (D93 holds the pieces; `release-check` stops a build whose server knows an object a package lacks) |
| L753 S2 art | (7) | `client\assets` keeps base appearances; two tools read the first file found | Low | 2026-10-07 | 9 | "project code (owners finished)" | E (its part E2, the Store, uses `store-catalog-check.ps1`); not in its prompt |
| L755 Q0 | (18) | the quest audit's baseline (a standing process) | - | 2026-10-05 | 11 | none | won't fix (a process, not a fault) |
| L755 Q0 | (25) | a `reset = true` keyword reaches `NpcHandler:say` twice | note | 2026-10-05 | 11 | none ("Nothing to fix.") | won't fix (same as chat A's (6), with N2) |
| L757 P0-E2 chat | (39) | things left as they are (features or harmless) | - | 2026-10-05 | 11 | none ("Left as they are") | won't fix (decided) |
| L757 P0-E2 chat | (42) | leaked 7.7 server files were not used | note | 2026-10-05 | 11 | none ("Not used, on purpose") | won't fix (note) |
| L758 Engine J | (44) | our Bosstiary holds 242 bosses against about 300 in 15.11 | - | 2026-10-05 | 11 | "-> a data batch" (none exists) | owner decides (a data batch; FACTS.md `hof.bosses` follows) |
| L758 Engine J | (59) | promoted soul regeneration: 15 or 16 s | - | 2026-10-05 | 11 | none ("kept") | won't fix (kept) |
| L758 Engine J | (61) | two permanent titles given wrongly by old exes (test characters only) | Low | 2026-10-05 | 11 | none | won't fix (the launch wipe clears them) |
| L758 Engine J | (64) | notes (save async, `/reload`, "all" titles) | note | 2026-10-05 | 11 | "Notes" | won't fix (notes) |
| L758 Engine J | (65) | `run.ps1 -Server 2 -Restart` cannot sync a changed login server | Low | 2026-10-05 | 11 | "the next chat that changes the server-2 tooling" | close: the same fault was fixed by the quality gate chat in 740e897d (reward wall row (15)) |
| L759 C1 Almanac design | (3) | "use with" needs CipSoft's multi-use flag (a design rule) | - | 2026-10-05 | 11 | none (status "(3)-(7) todo") | won't fix (a rule; now the audit's `pitfall-use-target`) |
| L759 C1 Almanac design | (4) | a house decoration needs CipSoft's wrap or take flag | - | 2026-10-05 | 11 | none | won't fix (a rule; D102: no custom items) |
| L759 C1 Almanac design | (5) | custom achievements must be secret | - | 2026-10-05 | 11 | none | won't fix (D102) |
| L759 C1 Almanac design | (6) | the Darashia Wyrm Hills miss real Tibia's night werehyaenas | - | 2026-10-05 | 11 | "C3 builds them with the Almanac" (C3 finished) | doubt: C3 built the hills (test `al4_hills`); if not, quest lanes (real Tibia content, not D102's) |
| L760 C3 Almanac build | (4) | `al0_map`'s stair walk passes spawns (risk to Bot Tester 1) | low | 2026-10-05 | 11 | "C2's test" (C2 finished) | R2 (bot-safe tests); or won't fix while the Hall of Phases tour is not run |
| L760 C3 Almanac build | (6) | old split commits may hold misplaced lines | - | 2026-10-05 | 11 | "every chat that split commits" | won't fix (a one-time check; tool fixed in dbddddc7) |
| L760 C3 Almanac build | (7) | FACTS.md: 18 source-line warnings | - | 2026-10-05 | 11 | "the marketing chat" (none queued) | VPS deploy chat (it runs `check-facts.php`); values still right |
| L760 C3 Almanac build | (9) | kill tests leak weapon proficiency (`af8_full`, `gm5_kills`, `vdt4_sabotage` ...) | - | 2026-10-05 | 11 | "the owners of the listed tests" | V2 (`af8_full`), V1 (`vdt4_sabotage`), R2 for the rest |
| L761 C2 Almanac map | (7) | the VPS forces `toggleMapCustom = false` | - | 2026-10-05 | 11 | "Phase 6" | close: `deploy/linux/install.sh` turns custom maps on since 2026-10-07 (its lines 381-382) |
| L762 P0-A2 | (50) | the ship's creature product rule is not built | - | 2026-10-06 | 10 | "-> a later chat" | quest lanes (a Dawnport pass) |
| L762 P0-A2 | (52) | Dawnport leftovers (second "key" answers, chests, texts) | - | 2026-10-06 | 10 | "(P3 polish)" | quest lanes (a P3 batch) |
| L763 P0-B | (53) | the Blue Valley's floors 6 and 5 lack CipSoft's parts | low | 2026-10-06 | 10 | "For a map chat" | M1? (the quest research chat's (11) lists the Blue Valley for M1) |
| L763 P0-B | (54) | 257 Blue Valley objects have no name | low | 2026-10-06 | 10 | "For an items chat" | QB3 (items.xml); not in its prompt |
| L763 P0-B | (55) | `cond and nil or x` lines in foods, potions and the god talkactions | low | 2026-10-06 | 10 | "for a datapack and a client chat" | Lua fixes chat (L16 class); not in its prompt |
| L763 P0-B | (56) | five tests step the bot with `Creature:move` | low | 2026-10-06 | 10 | "FYI for their chats" | won't fix (FYI; no result is wrong) |
| L764 S1 | (5) | the Standard Client login check (D-S1.3) | - | 2026-10-07 | 9 | status: "not needed, D104" | won't fix (D104); strike it |
| L764 S1 | (6) | a chat cannot get a new MCP tool while it runs | note | 2026-10-07 | 9 | "every chat that plans a new tool" | won't fix (note in memory) |
| L765 S1b | (1) | Antirra's east side is lit from the right | low | 2026-10-07 | 9 | "the owner (D-S1.11), then ... S1d" (S1d finished) | won't fix (Antirra held: "No antirra release planned", 2026-10-08; D102) |
| L766 S1d | (1) | a build manifest's `race` is never checked | Low | 2026-10-07 | 9 | "S1 pipeline (the next boss-sprites change, or S1d if time)" | won't fix now (D102: no custom bosses); with the next boss-sprites change |
| L766 S1d | (2) | the removal checks compare only with the client's manifest | Low | 2026-10-07 | 9 | same | won't fix now (D102) |
| L766 S1d | (3) | holds are matched by kind:id only | Low | 2026-10-07 | 9 | same | won't fix now (D102) |
| L766 S1d | (4) | `main.go`'s command wiring has no test | Low | 2026-10-07 | 9 | same | won't fix now (D102) |
| L766 S1d | (5) | her walking frames float and bob unevenly | Low | 2026-10-07 | 9 | "S1d" (finished) | won't fix (Antirra held, D102) |
| L766 S1d | (6) | the walking frames carry the glow's first frame | Low | 2026-10-07 | 9 | "S1d" (finished) | won't fix (Antirra held, D102) |
| L766 S1d | (7) | a Market id can't name another object of ours | note | 2026-10-07 | 9 | "the next boss-sprites change" | won't fix (note) |
| L766 S1d | (8) | the build report shows no Market ids | Low | 2026-10-07 | 9 | "the next boss-sprites change" | won't fix now (D102) |
| L767 P0-C1 | (70) | Yaman's and Haroun's extraction trades: no permission check, worn items first | Medium | 2026-10-07 | 9 | "a later djinn or NPC chat" | N2 (NPC code, money and items); not in its prompt |
| L767 P0-C1 | (71) | no level 40 door at the Orc King | Low | 2026-10-07 | 9 | "a map chat" | M1? or quest lanes |
| L767 P0-C1 | (73) | Quest Log place names are OTServBR's | Low | 2026-10-07 | 9 | "fix when a source shows the log" | won't fix (no source) |
| L768 P0-D | (77) | `player:addMoney` loses gold that doesn't fit (the other 19 calls) | Medium | 2026-10-07 | 9 | "a later NPC or economy chat" | Lua fixes chat (money: one shared helper); not in its prompt |
| L768 P0-D | (81) | old item ids in test characters mid-quest | Low | 2026-10-07 | 9 | "recorded only" | won't fix |
| L768 P0-D | (82) | Zoltan says nothing in three places | Low | 2026-10-07 | 9 | "when a source shows them" | won't fix (no source) |
| L768 P0-D | (84) | Nargor's floor 6 (and 5) lacks the western rim | Low | 2026-10-07 | 9 | "a map chat" | M1? |
| L768 P0-D | (85) | no N3 topics for six Shattered Isles NPCs | Low | 2026-10-07 | 9 | "a later N3 chat" | quest lanes (the N3 tool); or N2 |
| L768 P0-D | (86) | the mammoth goes after one drink (TibiaWiki: three) | Low | 2026-10-07 | 9 | "the Barbarian Test's next pass" | quest lanes (no batch names a second pass) |
| L768 P0-D | (87) | methods called on a plain Use's target in 7 Action scripts | Medium | 2026-10-07 | 9 | "each quest's batch, or one chat with a shared guard" | quest lanes (P0-J1 Soul War, P0-L1 Secret Library ...), or the Lua fixes chat for a shared guard |
| L768 P0-D | (89) | Sven's silences and N3 words in sentences | Low | 2026-10-07 | 9 | "recorded only" | won't fix |
| L769 P0-C2 | (92) | Killing in the Name of... leftovers; Grizzly lacks ~38 topics | Low | 2026-10-07 | 9 | "the next Killing in the Name of... change; chat N1 for the topics" (N1 folded into chat A, finished) | quest lanes (no batch named); N2 for the topics |
| L769 P0-C2 | (93) | The Travelling Trader leftovers | Low | 2026-10-07 | 9 | "recorded only" | won't fix |
| L769 P0-C2 | (94) | Elgar's and Murim's trade windows sell nothing | Medium | 2026-10-07 | 9 | "chat N1 (NPC shops)" (finished) | N2 (NPC files); not in its prompt |
| L769 P0-C2 | (95) | The Postman Missions' leftover hints and topics | Low | 2026-10-07 | 9 | "chat N1" (finished) | N2, or quest lanes |
| L769 P0-C2 | (97) | `pp1_royal_guards` fails inside the full NPC regression | Low | 2026-10-07 | 9 | "whoever runs the full NPC regression next" | G or N2 (the holders of `npc-regression.ps1`) |
| L769 P0-C2 | (98) | the regressions change Bot Tester 1 (shielding, storages, proficiency) | Low | 2026-10-07 | 9 | "those tests' owners (L06)" | R2 (bot leaks), with the quest lanes |
| L770 P0-G | (99) | the Roshamuul Cistern's rooms our map lacks | Low | 2026-10-07 | 9 | "a map chat" | M1? |
| L770 P0-G | (102) | older tests raise Bot Tester 1's proficiency (af4, vdt4, cs3, dp1, dp3) | Low | 2026-10-07 | 9 | "those tests' owners" | V2 (`af4_ritual`), V1 (`vdt4_sabotage`), quest lanes or R2 for the rest |
| L770 P0-G | (105) | a transformed Umbral piece keeps its own attributes | Low | 2026-10-07 | 9 | "recorded" | won't fix (CipSoft's way unknown) |
| L770 P0-G | (106) | 323 NPCs' transcripts sit in s2ward sub-folders | Low | 2026-10-07 | 9 | "the N-chats' audit (`tools/npc-audit`) reads the sub-folders too" | N2 (the NPC audit); or won't fix |
| L770 P0-G | (107) | Lower Roshamuul's Sandomo marks and Maun's words | Low | 2026-10-07 | 9 | "N4" | won't fix (no recorded lines); or quest lanes |
| L770 P0-G | (108) | items scripts make with no decay: calls with an id in a variable | Medium | 2026-10-07 | 9 | "a sweep chat" | QB3 (L60/L86 class); not in its prompt |
| L770 P0-G | (109) | a test that replaces a global table or number keeps it | Low | 2026-10-07 | 9 | none ("Still open") | R2 (test hygiene); not in its prompt |
| L771 P0-G2 | (123) | `setup/bot.php` has no "@usewith" | Low | 10-08..14 | 2-8 | "the quality chat" | R2 (bot tools); not in its prompt |
| L771 P0-G2 | (124) | no plural in items.xml for four stackable quest items | Low | 10-08..14 | 2-8 | "the item data chat or the owner (the words are ours)" | owner decides the words, then QB3 |
| L771 P0-G2 | (127) | no relog test for Upper Roshamuul's storages | Low | 10-08..14 | 2-8 | "the quality chat if wanted" | won't fix (optional) |
| L771 P0-G2 | (128) | `NpcHandler:say` with a plain string is not cancelled; `[error]` | Low | 10-08..14 | 2-8 | "the NPC library's chat (playtest chat A)" (finished) | G (its G1 changes how `NpcHandler:say` sends) |
| L771 P0-G2 | (129) | Upper Roshamuul's floor-6 gap | Low | 10-08..14 | 2-8 | "a map chat" | M1? |
| L771 P0-G2 | (130) | the bookcase room's west stairs are a one-square pocket | Low | 10-08..14 | 2-8 | "a map chat if wanted" | M1? or won't fix |
| L771 P0-G2 | (131) | Han's skeleton and the bone piles keep dropped items | Low | 10-08..14 | 2-8 | "known" | won't fix |
| L771 P0-G2 | (132) | the Dream Warden outfit is premium | Low | 10-08..14 | 2-8 | "record for that day" | won't fix (`freePremium` is on) |
| L771 P0-G2 | (133) | the client's minimap paints the cave right only from its next build | Low | 10-08..14 | 2-8 | "the client or release chat's next build" | client findings chat (its end rebuilds the owner's copy). Doubt: a later build may have it |
| L771 P0-G2 | (134) | characters with old Sandomo counts get the entry at their next deed | Low | 10-08..14 | 2-8 | "known" | won't fix |
| L772 P0-F | (111) | Gail greets with OTServBR's template; the frayed plants | Low | 2026-10-08 | 8 | "an NPC chat for Gail, the plants recorded only" | N2 for Gail (not in its prompt); the plants won't fix |
| L772 P0-F | (113) | actions registered on walkable squares block potions there | Low | 2026-10-08 | 8 | "each quest's batch, or one sweep" | quest lanes (each batch; in the audit's baseline) |
| L772 P0-F | (115) | kill credit by `mostDamageKiller` in 70 files | Medium | 2026-10-08 | 8 | "a review night or the quest chats" | quest lanes (each batch), beside the Lua fixes chat's `onDeathForParty` (QB1 (5)) |
| L772 P0-F | (118) | `p5_name_rules_game.php` is in no runner | Low | 2026-10-08 | 8 | "the name rules' owner or a review night" | close after a check: the quality gate's offline-tests check names it (`deploy/tests/tools_quality_gate.php` 255-259). Doubt |
| L772 P0-F | (119) | Timira's and the Magma Bubble's rooms never send players out | Low | 2026-10-08 | 8 | "a boss chat" | quest lanes, batch P2-J3 (Marapur, Timira) / P0-N (Primal Ordeal) |
| L772 P0-F | (135) | the Nykri River's boats and bridges are not protection zones | Low | 10-08..14 | 2-8 | "a map chat" | M1? (a map edit) |
| L772 P0-F | (136) | junk can cover a small boat's middle parts (typed `teleport`) | Low | 10-08..14 | 2-8 | "a map or items chat" | QB3 (items.xml types); not in its prompt |
| L772 P0-F | (137) | Urmahlullu's fight is OTServBR's, not TibiaWiki's | Medium | 10-08..14 | 2-8 | "a boss chat" | owner decides (no batch file names Urmahlullu) |
| L772 P0-F | (138) | three Kilmaresh map notes | Low | 10-08..14 | 2-8 | "a map chat" | won't fix (notes); or M1? |
| L772 P0-F | (139) | Issavi's sheep rule is not checked | Low | 10-08..14 | 2-8 | "an NPC chat" | N2; not in its prompt |
| L772 P0-F | (140) | the Crowned Tree is not Kilmaresh's | Low | 10-08..14 | 2-8 | "N4 or an NPC chat" ("Low; records") | won't fix (a records note) |
| L772 P0-F | (141) | a module field assigned twice: a luacheck check to add | Low | 10-08..14 | 2-8 | "tools" | owner decides (no queued chat changes the gate) |
| L772 P0-F | (143) | the Cobra Bastion's basement gates are not real Tibia's | Medium | 2026-10-14 | 2 | "research, then a map chat" | quest lanes (Cobra Bastion is P0-F's, done) or M1? |
| L772 P0-F | (144) | Duke Krule's elemental transformation is not built | Medium | 10-08..14 | 2-8 | "a boss chat" | owner decides (Grave Danger's batch P0-F is done; no batch names it) |
| L774 Playtest C | (148) | past 65,535 items on a square an item is dropped silently | Low | 2026-10-14 | 2 | "recorded by engine chat M ... the next engine chat if one appears" | won't fix (no player path) |
| L774 Playtest C | (149) | an equip exchange onto a square that passes items on | Low | 2026-10-14 | 2 | same | won't fix (no player path) |
| L774 Playtest C | (150) | `Monster:setSpawnPosition` doesn't attach its monster | Low | 2026-10-14 | 2 | same | won't fix (no caller keeps the monster) |
| L774 Playtest C | (151) | the equip hotkey refuses a bow while a shield is worn | - | 2026-10-14 | 2 | "engine chat M" (finished); item: "the owner's call" | owner decides, then engine chat N |
| L774 Playtest C | (152) | 45 datapack lines ignore `addItemEx`'s answer | Low | 2026-10-14 | 2 | "the next quality review night" | Lua fixes chat (with its (177), batch adds); not in its prompt |
| L774 Playtest C | (157) | TibiaWiki's disambiguated pages were not read for the respawn list | Low | 2026-10-14 | 2 | "the next refresh of the respawn list" | won't fix until a refresh |
| L774 Playtest C | (158) | tools delete test characters while a server runs; their keys come back | Low | 2026-10-14 | 2 | "the next quality review night" | R2 (test tools); deleting the orphan sets is the owner's call |
| L775 P0-H1 | (159) | characters the old task code left half-recruited | Low/Medium | 2026-10-14 | 2 | "the release chat, then the owner" (release build chat finished) | VPS deploy chat (count them before the release), then the owner |
| L775 P0-H1 | (160) | Warzone 1's raid restarts after 30 minutes (TibiaWiki: 10) | Low | 2026-10-14 | 2 | "a later quest chat" | quest lanes (P0-H3 holds the warzones) |
| L775 P0-H1 | (161) | Gnominus takes the gold, the beer may fall | Low | 2026-10-14 | 2 | "recorded (Low)" | won't fix |
| L775 P0-H1 | (162) | small texts no source settles | Low | 2026-10-14 | 2 | "recorded (Low)" | won't fix |
| L775 P0-H1 | (163) | a mission with a description sends "questlog updated" at every change | Low | 2026-10-14 | 2 | "the quest library's owner" | Lua fixes chat (the shared `quests.lua`, then the quest regression); not in its prompt |
| L775 P0-H1 | (168) | small things no source settles | Low | 2026-10-14 | 2 | "recorded (Low)" | won't fix |
| L776 Engine M | (174) | a house square that changes floor may let a Store item out | Low | 2026-10-14 | 2 | "a map chat" | engine chat N (with (173), the Store routes): a map check |
| L776 Engine M | (199) | the client shows the "Error" box twice for an untradeable offer | Low | 2026-10-14 | 2 | "a client chat (the Lunaris Client)" | client findings chat; not in its prompt |
| L776 Engine M | (206) | a negative range in `Game.getSpectators` | Low | 2026-10-14 | 2 | "a note (no caller)" | won't fix |
| L778 Playtest A | (16) | Menesto has no spawn on our map | Low | 2026-10-14 | 2 | "a Dawnport or map chat" | quest lanes (Dawnport), or M1? |
| L778 Playtest A | (18) | The Curse Spreads' basin look, stone piles, three books | Low | 2026-10-14 | 2 | "a map chat, then a books chat" | M1? or quest lanes |

## A items whose named chat has finished (orphaned)

These are the C rows above whose owner text names a chat that already ran (the board's Finished table or the session
log), or one that will not run:

- **The client launch chat:** L584 (12), (15), (16), (17). Its status still says "doing (client launch chat)"; client
  chat 3 checked them on 2026-10-07 and handed nothing on.
- **The game content chat:**
  - L481 (2) and (3), whose status is "doing ... game content chat, 2026-10-04";
  - L584 (22).
- **C5** (will not run: D102): L620 (7). The VPS bundle still waits for it.
- **Chat D:** L623 (4), "under way (chat D's D2)". Prompt E took Prey and the Store only.
- **Chat B:** L625 (5), "the owner or chat B".
- **The launch kit chat:** L672 (2), "moves them on the owner's yes". It is counted under B, since the owner's yes comes
  first.
- **Website chat 2:** L717 (5). Already fixed: DISCORD.md has no "Lunara".
- **C3:** L698 (16)'s "C3" part; L759 (6).
- **C2:** L760 (4), "C2's test".
- **S1e and client chat 3:** L753 (4).
- **S1d:** L765 (1); L766 (5), (6).
- **Chat N1** (folded into playtest chat A, finished):
  - L769 (92), (94), (95);
  - L772 (111) (the item text says "chat N1 for Gail").
- **Playtest chat A:** L771 (128), "the NPC library's chat (playtest chat A)".
- **Engine chat M:** L774 (151).
- **The release build chat:** L775 (159), "the release chat".
- **The old NPC batch "N2 follow-ups"** (row L477, "doing", no chat): L539 (5).

Named chats that are queued but whose content a later decision made obsolete (counted as A):

- **W1, by D93** (no Phase Regalia at release): L750 (5)-(7).
- **W1, by D102** (the Almanac scratched): L760 (1), (2), the Almanac's pictures. L761 (6), presenting the Hall of
  Phases, stays live (D102 keeps the Hall of Phases).

Named queued chats whose prompt does not list the item (counted as A; their owners may not know):

- **The Lua fixes chat:** the quality gate chat's (5) and (14); R1's (7).
- **N2:** the quality gate chat's (1), the speech bubbles.
- **W1:** P0-A2's (49), "Start on Dawnport".
- **The VPS deploy chat:**
  - the release build chat's (1)-(3) (its prompt names only (12));
  - QB2's (9);
  - Astra 04 round 2's (4);
  - chat D's (3).
- **The passwords chat:** QB1's (6) and the quality review's (13) (`create.php:89`, `:221`). Its prompt has no
  `create.php` line.

## Doubts

- **L696** "Findings: command bugs" is marked done, but its item (3) ends with "🛑 Owner: `!livestream` gives +15%
  experience while streaming without a password ... keep?". The livestream viewer work came later; it is not counted
  here.
- **L753 (5):** a note at the end of item (6) says "deleting them stays the owner's call". I read it as belonging to (5)
  and counted (5) as B.
- **"Close after a check":** I did not run anything.
  - The items marked "close" rest on the file reads named in the row.
  - Those marked "Doubt" rest on a search that may have missed a rename: L747 (5) and (6), L713 (6), L772 (118),
    L659 (3), L481 (3).
- **M1:** every "M1?" proposal assumes M1 is a live chat. Its tracker row says it needs D-QC3/4/5 first.
