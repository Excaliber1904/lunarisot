# The owner's playtest of 2026-10-14: three chats

Written 2026-10-14 by the playtest planning chat. The owner played and listed eleven problems, and asked for them to be
grouped into three chats "that would best go together", each with a model, an effort, a detailed prompt, and which can
run together and in what order; and for the knowledge behind quests (structure, NPCs, dialogue, mechanics, rewards) to
be researched and kept in memory, "so we can be more efficient ... without creating half baked products".

Before writing the prompts the planning chat traced each problem in the code and researched real Tibia (six
investigations; the facts are in each prompt with file:line and sources). The knowledge is in memory
`tibia-quest-mechanics` (and the owner's rule on models and next chats in memory `chat-prompt-kickoff` and `CLAUDE.md`
section 2, D103).

## The eleven problems and where each goes

| # | The owner's words (short) | What the code shows | Chat |
|---|---|---|---|
| 1 | Equipping a higher-level item drops the old one on the ground | Upstream Canary moves the worn item out BEFORE the level check and never moves it back (`game.cpp:2341-2376`); real Tibia doesn't refuse such items at all | C |
| 2 | Show the spell's name in the Helper | The lists show the name; the slot pictures have no tooltip; some show a wrong picture (clientId 0) | B |
| 3 | `/i strong mana potion` makes nothing on GOD | Stackables go only into the main backpack or a new one that never gets placed when the main backpack is full; the effect plays anyway. *Correction (chat C, 2026-10-14): adding the stacks into the never-placed backpack succeeds (its top parent is itself), so the potions were made and lost silently, with no "Failed to add item" line. Fixed in 8e6caccb.* | C |
| 4 | "Quest log updated" after accepting or completing | Sent only for storages the catalog knows, at once (before the NPC's delayed line); never for KV-kept progress | A |
| 5 | Mission NPCs' text all at once (Daniel Steelsoul, Milos) | The NPC library sends the parts 0.3 s apart | A |
| 6 | Highlight the words that continue the talk in blue | Our dialogue source (s2ward) strips CipSoft's `{}`: ~4,150 of 4,189 N3 lines and our quest lines have none; the clients draw them fine | A (B checks the colours) |
| 7 | The Helper should retarget when its monster walks off screen | It targets monsters beyond the visible window and waits 3 s after any cancel | B |
| 8 | Milos doesn't take the notes | Kept by design (D-CS8), and the research found real Tibia likely keeps them too: the owner decides | A |
| 9 | The shadow bite plant in the Earth Elemental cave north of Edron | Missing (33156,31715,9, TibiaWiki); the design called it "not needed" | A |
| 10 | Respawn too fast | Our spawn times are stock, but 1,655 of 1,671 monsters respawn beside the players (not "blockable"); real Tibia waits until players are 7 squares away. *Correction (chat C, 2026-10-14): real Tibia's distance is 2 squares off the 15 x 11 screen (a player 8 squares across or 6 up or down blocks the respawn; 9 or 7 doesn't), not 7 squares. Fixed in 814a8d2d (D106).* | C |
| 11 | The Reward Wall doesn't look like Tibia (buttons, timer) | Never compared with a picture of CipSoft's window; the timer box is pushed right and not centred | B |
| 12 | (D104, the same day) Focus on the Lunaris Client; CipSoft's client only as a reference; its download off the Downloads page | Its card, steps, "both clients" line and checksum on the Downloads page; its zip built by `build-bundle.ps1`; about 25 marketing texts | B (part B5) |

## The three chats

| Chat | Prompt | Model and effort | Why this model | Owner needed | Estimate |
|---|---|---|---|---|---|
| **A**: NPC talk, the Quest Log message, The Curse Spreads (+ chat N1's two NPC-library traps) | [A-QUESTS-NPC-TALK.md](A-QUESTS-NPC-TALK.md) | **Opus 5.5, max** | The widest and longest (the library every NPC runs through, ~4,000 lines to restore, every quest's log message, new checks), but its causes are mapped and its tests and reviews carry the quality | Start: ~15 min (pacing try-out, the notes, the highlight rule); end: replay The Curse Spreads | 16-24 h |
| **B**: the Lunaris Client's Helper and Reward Wall, then the Lunaris Client as our only download (D104) | [B-CLIENT-HELPER-REWARD-WALL.md](B-CLIENT-HELPER-REWARD-WALL.md) | **Opus 5.5, extra** | Plan-driven client and website work; causes mapped | Start: ~10 min (questions, three Standard Client pictures); end: try the client, look at the Downloads page | 9-13 h |
| **C**: equipment that drops, the GM's /i, respawn | [C-ITEMS-GM-RESPAWN.md](C-ITEMS-GM-RESPAWN.md) | **Opus 5.5, max** | Engine (C++) item moves: the Critical class (items lost or copied), plus an engine respawn change | Start: ~10 min (the level rule, the respawn rule); end: try both in the game | 10-14 h |

**No chat needs Fable 5.1** (revised 2026-10-14, when the owner weighed the weekly usage). Fable is Anthropic's most
capable model for long, open-ended work, at about 2.5 times Opus 5.5's price per token. Here every cause is already
traced, and the quality comes from each chat's fail-first tests, regressions and adversarial reviews. A chat that
stalls on one step (a cause it cannot find after a real try) may be switched to Fable for that step in the model
picker, and back.

## Order and side by side

- **All three can run side by side.** They change different files: A the datapack (NPC library, NPCs, quests,
  quest-audit checks), B the Lunaris Client (`deploy/ltc`), C the engine and two datapack files (`player.lua`'s move
  check, the `/i` script). Start them a few minutes apart so each sees the others on the board: **C first** (a player
  can lose items today; its engine slot must be booked early), **then A, then B**.
- **They share the two test servers with the quest lanes** (lane 1 on server 1, lane 2 on server 2): every window is
  agreed by message. A needs the longest ones (the full N3 regression is about 105 minutes); B a few minutes per suite
  (the Helper suite on server 1 takes over GOD's `/test`; the Reward Wall suite on server 2); C one test window and the
  engine install (both servers restart).
- **Waits:** C's engine build goes after the livestream viewer chat commits its engine diff `f05` (agree the order);
  A's quest-audit and N3 changes are agreed with the quest lanes, whose own NPCs they skip; A uses B's keyword-colour
  check (B4).
- **The owner's time:** about 35 minutes at the starts (C, then A, then B), then a play-through at each end.
- **Afterwards:** each chat names its own follow-up chats (CLAUDE.md "The next chats"). Expected: verifying our other
  quests built before the lane process (from A), the soft level rule if C splits it off.

## Kickoffs (also at the top of each prompt)

**C** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/C-ITEMS-GM-RESPAWN.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, then my two decisions while I'm here), then do parts C1, C2 and C3 in order. Check every traced fact against the code before you build on it, prove each bug with a test that fails on the old code, commit each fix with its test before the next, get an adversarial review before each engine commit, and agree the engine build and every restart with the chats that use the servers. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

**A** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/A-QUESTS-NPC-TALK.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the quest lanes, the reading list, then my three decisions and the pacing try-out while I'm here), then do parts A1 to A6 in order. Check every mapped fact against the code and the sources before you build on it, prove each bug with a test that fails on the old code, commit each part with its tests before the next, and agree every server window and shared file with the chats that hold them. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

**B** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/B-CLIENT-HELPER-REWARD-WALL.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, my questions in one round, then the Standard Client pictures while I'm here), then do parts B1 to B5 in order. Check every mapped fact against the code before you build on it, prove each bug with a test that fails on the old build, commit each fix with its test before the next, and book your server windows with the quest lanes by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

## After the three chats: prompt D (added by playtest chat B, 2026-10-15)

Playtest chat B finished B1-B5 (8e7d2cdb, d8e1d88f, 3ef3865e and c0d84c52, f8c32140, e2c18a19). Its findings
need one more client chat: `D-CLIENT-CIPSOFT-LOOK.md` (the Reward Wall's missed-day lines, the other
CipSoft-modelled windows compared with CipSoft's pictures, three small points). It can run beside chat A (other
files); it needs server 2 for short runs, agreed with the chat that holds it, and the owner for about 15 minutes at the
start (pictures).

**D** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/D-CLIENT-CIPSOFT-LOOK.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, my questions in one round, then the Standard Client pictures while I'm here), then do parts D1 to D3 in order. Check every mapped fact against the code before you build on it, prove each bug with a test that fails on the old build, commit each fix with its test before the next, and book your server windows by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

## After chat A: prompt G (added by playtest chat A, 2026-10-15)

The owner still found NPC answers too fast with A1's 2 s pause (D107). Research found that real Tibia sends every part
of an answer at once since update 10.36 (2014), and that CipSoft's later NPC dialogue window is already in OTClient 4.1
and Canary, shut for 15.11. The owner chose D113: the server says every part at once, the Lunaris Client gets a reading
aid (the window and/or an optional reveal), and OTServBR's lines that join CipSoft's parts are split. Prompt
`G-NPC-TALK-AT-ONCE.md`; it goes before chat N2 (both change the NPC library) or in an order the two agree. Lesson L82.

**G** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/G-NPC-TALK-AT-ONCE.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the chats it names, the reading list, then my two questions while I'm here), then do parts G1 to G4 in order. I'm needed again at G3 to try the reading aid, and at the end. Check every mapped fact against the code and the sources before you build on it, prove each change with a test that fails on the old code, commit each part with its tests before the next, and agree every server window and shared file with the chats that hold them. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```


## After chat G: prompt H, when the owner chooses (added by chat G, 2026-10-16)

At G3 the owner kept today's trade window beside the new NPC dialog window and asked for a prompt for a later max chat
that builds CipSoft's redesigned trade window "when I choose to have it done". Prompt `H-NPC-TRADE-WINDOW.md`: start it
only on the owner's word. It builds on chat G's G3 commit (the window module `game_npc_dialog`, `talk-npc-window.diff`,
the server's window gate). It moves gold and items, so its trades are tested for real on server 2 with the database
checked before and after, and get an adversarial review before the commit.

**H** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/H-NPC-TRADE-WINDOW.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, then my questions with the pictures while I'm here), then do parts H1 to H4 in order. Check every mapped fact against the code and the sources before you build on it, prove each change with a test that fails on the old build, test every trade for real on a test server with the database checked before and after, get an adversarial review before the commit, and agree every server window and shared file with the chats that hold them. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```
