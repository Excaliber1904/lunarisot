# Prompt S1c: Antirra Grayhound into the game (the owner's review, then S1b's prepared step 3)

Written 2026-10-07 (morning) by the S1 chat at the owner's request, after S1b's night: her sprite, moon mark and card
draft are finished on scratch copies (D-S1.9 to D-S1.13, "to confirm"), and step 3 is prepared in
`deploy/quest-chats/S1B-STEP3.md`; nothing is installed yet. This chat finishes S1. Everything below the line is the
prompt.

- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: S1b's step 3 is an exact plan). Switch to **max** for
  step 5, the Standard Client login check (login code: the Critical class), then back.
- **Owner:** at the PC for step 1 (the review of her look, mark and card, with pictures), for the Standard Client
  login in step 4 (only the owner types into CipSoft's client) and for the login capture in step 5. The rest needs no
  owner once the look is confirmed.
- **Shared things:** server 1 for about 30-45 minutes (a restart, the Almanac regression with Bot Tester 1), agreed
  with the chats on it (quest lane 1 started "P0-D travel gates II" this morning); `client\assets` (every Lunaris
  Client build copies it: tell the chat holding `deploy/ltc`); server 2 shares `server\data\items` through a junction.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/S1C-ANTIRRA-INTO-GAME.md in full and follow it exactly: everything below the "---" line is your prompt. You finish S1: my review of Antirra Grayhound's sprite first, then putting her into the game from S1b's prepared plan. Start with its "At the start" section (my open to-dos, ListAgents, the reading list), then work through the steps in order, stopping at every 🛑 for my answer. I'm at the PC for the review and the Standard Client login.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary) with its own client
(the Lunaris Client, OTClient 4.1 based; the owner's main client) beside CipSoft's Standard Client. **Antirra
Grayhound, the finale boss of "The Almanac of the Dark Orders", has her own sprite now (outfit 4000, race 10001, her
Moon's Mark effect 1000), finished and checked on scratch copies by the S1b chat. This chat shows her to the owner,
then puts her into both clients and the game, proves it, and closes S1.** At every 🛑 ask the owner with
AskUserQuestion: the recommended option first, plain words, pictures where a picture decides.

## At the start

1. Briefly list the owner's open to-dos (memory: owner-reminders).
2. `ListAgents`; read `deploy/TEAM-BOARD.md`; add your row "LunarisOT S1c Antirra into the game". Message the chats
   your work touches before you touch it: the chats on server 1 (a restart), the chat holding `deploy/ltc` (if any),
   the chat on server 2, and whoever holds `deploy/login-server-overrides/` (the Astra 04 verify chat finished on
   2026-10-07: check the board; if no active chat holds it, it is the project's).
3. Read:
   - `deploy/quest-chats/S1B-STEP3.md` (all of it: the order, the tests, the prepared diff, the login check);
   - `deploy/BOSS-SPRITES.md` (sections 3, 6 and 7);
   - the tracker (`deploy/LAUNCH-PLAN.md`): the D-S1 row (D-S1.1 to D-S1.13), the rows "Findings (S1 boss sprites
     chat)" (with client chat 2's dated correction to (4)) and "Findings (S1b Antirra's sprite)", the pipeline row;
   - `deploy/quest-chats/S1-BOSS-SPRITES.md` (phase 3 step 4-5, Rules, At the end) and `S1B-ANTIRRA-SPRITE.md`;
   - memory: MEMORY.md, then boss-sprites-pipeline, canary-engine-pitfalls, quest-bot-testing, otclient-ltc,
     custom-creature-looks, ai-art-weave, lettering-straight-serious, tibiaot-project-basics;
   - `deploy/marketing/PRESENTING-NEW-AREAS.md` (D80: the card and the staged boss shot);
   - lessons L06, L12, L31 and L37 in `deploy/LESSONS.md`.

## Step 1: the owner's review (🛑)

- Show her as she is (S1b's pictures, scratch): `deploy\out\s1b\antirra-final-lineup-1x.png` and `-2x.png` (beside
  real bosses), `antirra-final-walks-2x.png`, `antirra-final-close-5x.png`, `antirra-final-mark-1x.png` and `-2x.png`,
  and the card `deploy/marketing/cards/antirra-grayhound/card.png`. Rebuild them with the tool's `render` if they are
  missing.
- Ask about D-S1.9 to D-S1.13 (the draft set, the palette, the finished sprite, the mark, the card). Name the two
  points S1b left for the owner: her mass (about 10% under the lich's; taller and slimmer) and her east side lit from
  the right (finding (1) of S1b; the recommended fix: a scripted rim-light pass on the east frames, then the review
  pictures again).
- Changes the owner asks for: make them with the pipeline (`art` helpers, `make_frames.php` in her drafts folder).
  PixelLab is there if a redraw is needed: 35 of the 60 approved generations are used; anything past 60 is a new quote.
- Record the answers in the D-S1 row (confirmed, or the change), then rebuild: `boss-sprites build` (0 failed).

## Step 2: the offline check with the final set

S1b checked both client windows with its first set only (finding (2) of S1b). Repeat them with the final build: CipSoft's
client offline (`deploy\out\s1-test\tools\std-start.ps1` with the stand-in web service) and the Lunaris Client
(`deploy\ltc\login-shot.ps1` with `deploy\out\s1b\ltc-probe-antirra.lua`). Agree the screen with the chat holding
`deploy/ltc` first (its real-input tests take focus).

## Step 3: into the game

Follow `deploy/quest-chats/S1B-STEP3.md` "The order" exactly: announce; install into `client\` with both server copies
(L12); `verify -installed client` and `diff` (only 4000 and 1000 added); apply the prepared datapack lines (both
copies; check first that C3's files did not change since 03:30: `git log -1 -- <file>`); restart server 1 (tell server
2's chat); the tests: fail first, `deploy\tests\quest-regression.ps1 -Only al` green, Bot Tester 1 back as it started,
the Canary log clean (no new `[error]`, no "blocked to prevent client crash"); commit (the two server `appearances.dat`
copies with a `deploy/PATCHES.md` row; the datapack lines with their tests, both copies); C3's playtest notes (an added
dated line: she wears her own look now).

## Step 4: the check in both clients (🛑 the owner logs into the Standard Client)

Her look in 4 directions, the Bosstiary card (name and sprite, not blank), the boosted-boss panel when she is boosted,
the mark, no crash. The Lunaris Client through a build from `client\assets` (agreed with the chat holding `deploy/ltc`,
or `deploy/ltc/build-ltc.ps1` into your own test folder); the Standard Client from a copy of `client` (the owner logs
in once). **Nothing ships to players** from this chat: the packaging fix (S1's finding (4), as client chat 2 corrected
it) must be in the build scripts before a Lunaris Client release or a Standard Client package carries her.

## Step 5: the Standard Client login check (D-S1.3; max effort)

- Learn what the Standard Client sends at login: the stand-in web service (`deploy\out\s1-test\tools\fakeweb`,
  `tools\php\php.exe -S 127.0.0.1:7392 router.php`), the owner types any login into the scratch Standard Client copy,
  `requests.log` shows the fields (passwords masked).
- If a field carries the asset version: build the check in `deploy/login-server-overrides/` if no active chat holds it
  (otherwise send the holder the exact proposal): compare it with the installed package's `assets.json.sha256`; an
  outdated Standard Client gets a clear message ("Your client is out of date. Download the new Standard Client at
  lunarisot.com/downloads."); the Lunaris Client is never refused by it. Critical class: a test that fails first, the
  login suite green, an adversarial review before the commit, a PATCHES row, the login server rebuilt and restarted on
  8088 only after the busy chats are told (every bot and client logs in through it), the VPS install updated.
- If no field carries it: 🛑 show the owner what the client sends and the options (for example a check on the client
  version, or a note on the downloads page only), with your recommendation.

## Step 6: the card and the staged boss shot (D80)

The card after the owner's OK (step 1), and the staged boss shot now that she is in the game (C3's
`deploy/tests/al_staged.lua`, the binding circle, her name and the mark, never how she is beaten), handed to W1 (the
website chat) with the exact files.

## At the end

- The tracker: the pipeline row done (with commits); D-S1.9 to D-S1.13 confirmed (or changed); the findings of S1 and
  S1b marked done where fixed (struck through, "fixed by S1c in <commit>, test <name>, <date>"); C3's handover (what
  changed in her files, what to retest); W1's (the card, the shot); a session-log row. Take numbers right before
  staging and run `tools\php\php.exe tools\records-check.php` before and after.
- `deploy/quest-chats/README.md`: S1 done.
- Memory: custom-creature-looks (Antirra's look: outfit 4000, the first LunarisOT boss sprite); boss-sprites-pipeline
  if you learned something.
- Stop the outfit renderer on port 7390 if no chat uses it; move your board row to "Finished"; a short summary in plain
  words with her picture and the card.
