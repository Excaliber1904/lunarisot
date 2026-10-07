# S1b step 3, prepared: Antirra Grayhound into the game (not applied)

Written 2026-10-07 (overnight) by the S1b chat (`deploy/quest-chats/S1B-ANTIRRA-SPRITE.md`). The owner's overnight
limit kept `client\`, the server's `appearances.dat` and C3's files unchanged until the owner has seen her. This file
is the exact plan for the chat that does step 3 with the owner at the PC: what changes, in which order, and how it is
proven. Her look and mark wait for the owner's OK (D-S1.9 to D-S1.13 in `deploy/LAUNCH-PLAN.md`).

## Added 2026-10-07 by S1d (the newest; read this first)

- **Paused by the owner (D-S1.17):** "Let's give a pause on her install. Hold off completely. I want to test the quest
  out first", then "Just save her files but we won't be adding her or referencing her yet in the actual game".
  Nothing in this file is applied: no install, no datapack lines, no restart. Her files are saved: the approved frames
  (D-S1.16, 4bab5132; they replace the set this file names), the Moon's Mark, the card; both folders held (`"hold"`,
  220a0111).
- **When the owner resumes:** take both holds off in the install commit, build from the default `-src` (her three
  records join the 26 installed ones), then follow "The order" below with the tool at 57d8ceac or later; check C3's
  files again first (`git log -1`), as S1c's note says.

## Added 2026-10-07 by S1c (read this first)

- **The owner's review** (S1c, about 08:50-08:58): D-S1.9 to D-S1.13 confirmed; then **D-S1.14: the install waits
  for S1d's frames** (`deploy/quest-chats/S1D-ANTIRRA-QUALITY.md`). S1d's phase 3 follows "The order" below with its
  approved frames (a first install, not a re-install: nothing is in `client\` or the server). Her east-side light is
  S1d's; her card and the staged shot go to W1 after S1d's frames.
- **C3's files** were unchanged since before 03:30 at 08:45 (`git log -1`: `antirra_grayhound.lua` and
  `almanac_fight.lua` e8bd0e8c, `antirras_echo.lua` and `al5c_inner_hall.lua` 04b656e8, `al7b_mechanics.lua`
  b6b82ee4): the prepared diff applied then. Check again right before the install.
- **Announce the install also to client chat 3** ("LunarisOT client chat 3: two windows, redirects, package"): its part
  A changes what the packages copy from `client\assets` and checks the real files after the install. No Lunaris Client
  release and no Standard Client bundle until its part A is committed (`deploy/CLIENT-BETA-CHAT-PROMPT.md`, 8bcc595b).
- **The offline checks with the final set** ("What is ready", below): done by S1c at 08:50-08:51 (S1b's finding (2)
  fixed; pictures `deploy\out\s1c\`).
- **The Standard Client login check (D-S1.3): what is known, and the capture.**
  - CipSoft's `client.exe` keeps `assetversion`, `clienttype` and `clientversion` beside `email`, `password` and
    `stayloggedin` in its login strings: its login request very likely carries them. Their values are unknown until
    the owner logs in once.
  - The game connection's first packet carries an "assets hash identifier" (Canary reads and ignores it:
    `protocolgame.cpp`, `onRecvFirstMessage`). The Lunaris Client fills it with its `assets.json.sha256` (OTClient's
    `thingtypemanager.cpp`, or the word "appearancesHash" when the file is missing), and `deploy/ltc/build-ltc.ps1`
    (line 414) copies `client\assets.json.sha256` into every build. So both clients send the same hash for the same
    `client\` folder: any check on it must leave the Lunaris Client alone (in the web login it sends
    `"client": "lunaris"`; the Standard Client never does).
  - **The capture** (scratch, not in git; tested without a login): with the owner at the PC, run
    `& deploy\out\s1-test\tools\capture-login.ps1`. It starts the stand-in web service
    (`fakeweb\router-capture.php` on 127.0.0.1:7392: every request's fields and headers, with passwords, e-mails,
    tokens and cookies masked; a login gets one test character on 127.0.0.1:7399), the stand-in game world
    (`fakeweb\capture-game.php` on 7399: it sends Canary's challenge and logs only the packet's plain part, never the
    RSA block) and S1's scratch Standard Client. The owner types a made-up login, picks "Capture Test", presses Login.
    The script prints both logs beside the copy's and `client\`'s `assets.json.sha256` (the copy holds the final
    build, so its hash differs from `client\`'s: a captured value equal to the copy's proves the field tracks the
    asset set).
  - Then the check, if a field tracks the asset set: in `deploy/login-server-overrides/` (the web login; no active chat
    held it on 2026-10-07) comparing `assetversion` with the installed package's value, only when `client` is not
    "lunaris"; the message "Your client is out of date. Download the new Standard Client at
    lunarisot.com/downloads."; the Critical class (a test that fails first, the login suite, an adversarial review, a
    PATCHES row, the login server rebuilt and restarted on 8088 only after the busy chats are told, a real Lunaris
    Client login after it (lesson L36), the VPS install). The expected value must follow the package (S1d's frames
    change it), never a constant typed in by hand. If no field tracks it: the owner chooses (the S1c prompt, step 5).

## What is ready

- **Her sources:** `deploy/assets/lunaris/antirra-grayhound/` (64 frames, the slim second set after two art reviews;
  `object.json`: outfit 4000, race 10001 "Antirra Grayhound", boss) and the moon mark
  `deploy/assets/lunaris/antirra-moon-mark/` (effect 1000, redrawn after the review). The commits: the session-log row.
- **A build** in `deploy\out\boss-sprites\build-antirra3` (verify 316 checks, 0 failed). Rebuild it before the install
  if anything changed (`boss-sprites build -out deploy\out\boss-sprites\build`): the build is deterministic.
- **Offline checks:** the final build is installed in S1's scratch Standard Client copy (`verify -installed`: 317
  checks, 0 failed) and mirrored into the scratch Lunaris Client copy. Both clients were started offline with the first
  set (03:36-03:38; the same ids and file layout): CipSoft's client loaded the set ("Asset loading complete") and drew
  her in its Boosted Boss panel from our staticdata and sheets, with clean transparency; the Lunaris Client loaded both
  files and drew outfit 4000 in 4 directions (8 walking phases), effect 1000 (12 phases) and race 10001 "Antirra
  Grayhound" (look 4000). Pictures (scratch, not in git): `deploy\out\s1b\std-boosted-3x.png`,
  `deploy\out\s1b\ltc-antirra.png`. Repeat the two windows with the final set before the install (S1's
  `std-start.ps1`, `deploy\ltc\login-shot.ps1` with `deploy\out\s1b\ltc-probe-antirra.lua`; agree the screen with the
  client chat first: their real-input tests take focus).
- **The datapack and test changes:** the diff at the end of this file (made against HEAD of 2026-10-07 03:30; check
  that C3's files have not changed since: `git log -1 -- <file>`).

## The order (BOSS-SPRITES.md section 3, steps 6-9)

1. **Announce** (CLAUDE.md section 2): the chats on server 1 (a restart), client chat 2 or the client chat holding
   `deploy/ltc` (`client\assets` changes: every Lunaris Client build copies it; their packaging fix, finding (4) of S1,
   should be in before a build ships), the chat on server 2 (the folder `server2\data\items` is a link to server 1's).
2. **Install** (both datapack copies, L12):
   `tools\boss-sprites\boss-sprites.exe install -out deploy\out\boss-sprites\build -client client -server server\data\items\appearances.dat,deploy\server-overrides\data\items\appearances.dat`
   then `boss-sprites verify -installed client` and `boss-sprites diff <old appearances> <new appearances>` (only 4000
   and 1000 added).
3. **The datapack lines** (both copies, the diff below): her `lookType = 4000`, her echo's, and the mark sending
   `A.FIGHT.markEffect` (1000) once instead of the ice tornado twice; the burst stays `CONST_ME_MORTAREA`.
4. **Restart server 1** (Canary reads appearances.dat only at start); tell server 2's chat (it needs a restart too).
5. **The tests** (CLAUDE.md section 4):
   - fail first: with the old `almanac_fight.lua` and the new `al7b_mechanics.lua`, the new check fails (no
     `markEffect`, an ice tornado sent); with the new file it passes. `al5c_inner_hall` the same with the echo's look;
   - `deploy\tests\quest-regression.ps1 -Only al` green, Bot Tester 1 back as it started (`bot_snapshot.php compare`);
   - the Canary log from the test's start: no new `[error]`, no "blocked to prevent client crash".
6. **In both clients:** her look in 4 directions (walk her with `/m` and `/goto`, or C3's `al7b` scene), the Bosstiary
   card (name and sprite, not blank) and the boosted-boss panel when she is boosted, the mark, no crash. The Lunaris
   Client through a build from `client\assets`; the Standard Client: the owner logs in once.
7. **Commit** (one change per commit): both server `appearances.dat` copies with a `deploy/PATCHES.md` row; the
   datapack lines with their tests in the same commit (both copies); `client\` is not in git.
8. **C3's playtest notes:** `deploy/ALMANAC-PLAYTEST.md` and the owner to-do "Playtest The Almanac" say she wears the
   lich until her sprite: change that line to her own look (C3 is finished: an added dated line, no rewrite).

## The Standard Client login check (D-S1.3, finding (5) of S1)

- First learn what the Standard Client sends at login: start S1's stand-in web service
  (`tools\php\php.exe -S 127.0.0.1:7392 router.php` in `deploy\out\s1-test\tools\fakeweb`), the owner types any login
  into the scratch Standard Client copy, `requests.log` shows the fields (passwords masked).
- Then send the chat holding `deploy/login-server-overrides/` (the Astra 04 verify chat on 2026-10-07) the exact
  proposal: the field (expected: `assetversion` or `clientversion`, `src/api/models/payloads.go`), the expected value
  (the installed package's `assets.json.sha256`), the message ("Your client is out of date. Download the new Standard
  Client at lunarisot.com/downloads."), and its test. Don't edit that folder while another chat holds it.

## The card and the boss shot (D80, step 4)

- **The card draft:** `deploy/marketing/cards/antirra-grayhound/` (`card.png` 568 x 692, CipSoft's card size, and
  `card-2x.png`; `make-card.ps1` remakes both; `inset.php` the in-game inset). For W1 once the owner OKs it.
- **The staged boss shot** needs her in the game: after step 6, C3's `deploy/tests/al_staged.lua` (the tour client) in
  the binding circle with the party, her name and one signature effect (the mark), never how she is beaten.

## The prepared diff

```diff
diff --git a/server/data-otservbr-global/monster/quests/almanac/antirra_grayhound.lua b/(prepared) antirra_grayhound.lua
index a11ac0fc..fb17f8b6 100644
--- a/server/data-otservbr-global/monster/quests/almanac/antirra_grayhound.lua
+++ b/(prepared) antirra_grayhound.lua
@@ -4,8 +4,8 @@
 -- (15% less damage each, healing while three are lit), the bound pack at 80/60/40/20%, Moon's Mark from half health.
 -- Bosstiary: an archfoe with her own race id 10001 (far above CipSoft's ids; the owner, 2026-10-05: boostable like every
 -- archfoe; the Standard Client shows her Bosstiary and boosted-boss entries blank until her sprite ships). No Bestiary
--- entry. TEMPORARY LOOK: the lich (99), her stand-in until her own sprite comes from the custom boss sprites pipeline
--- (D-QC27, D-AL30; the tracker's row "Custom boss sprites pipeline"); her echo by the lectern wears the same.
+-- entry. Her look: her own sprite, outfit 4000 (LunarisOT's first; the custom boss sprites pipeline, D-QC27, D-AL30,
+-- deploy/BOSS-SPRITES.md; S1b 2026-10-07); her echo by the lectern wears the same.
 -- Two monster types, one boss: "Antirra Grayhound" and, under the full moon (the server-save days 12-14, read when the
 -- lever is pulled), "Antirra Grayhound Full Moon" (named Antirra Grayhound in game: 200,000 health, spells x1.25, the
 -- same race, loot and experience). Both are made here, in this order, so the Bosstiary's race 10001 always names the
@@ -25,7 +25,7 @@ local function antirra(typeName, health, spellFactor)
 	monster.description = "Antirra Grayhound"
 	monster.experience = 75000
 	monster.outfit = {
-		lookType = 99, -- TEMPORARY stand-in (see above)
+		lookType = 4000, -- her own sprite (see above)
 	}
 
 	monster.bosstiary = {
diff --git a/server/data-otservbr-global/monster/quests/almanac/antirras_echo.lua b/(prepared) antirras_echo.lua
index e65f6118..7986915a 100644
--- a/server/data-otservbr-global/monster/quests/almanac/antirras_echo.lua
+++ b/(prepared) antirras_echo.lua
@@ -1,8 +1,8 @@
 -- LunarisOT (2026-10-05): Antirra Grayhound's echo (The Almanac of the Dark Orders, mission 5: her image by the lectern
 -- that speaks and fades after five seconds, and her unseen voice behind a wing's seal; deploy/quests/
 -- almanac-of-the-dark-orders.md 3.7, 3.8; lib/quests/almanac_hall.lua). Not a fight: it cannot be attacked, never
--- moves, gives nothing. TEMPORARY LOOK: the lich (99), Antirra's stand-in until her own sprite comes from the custom
--- boss sprites pipeline (D-QC27, D-AL30; the tracker's row "Custom boss sprites pipeline"), as the boss's.
+-- moves, gives nothing. Her look: Antirra's own sprite, outfit 4000 (the custom boss sprites pipeline, D-QC27, D-AL30,
+-- deploy/BOSS-SPRITES.md; S1b 2026-10-07), as the boss's.
 local mType = Game.createMonsterType("Antirra's Echo")
 local monster = {}
 
@@ -10,7 +10,7 @@ monster.name = "Antirra Grayhound"
 monster.description = "Antirra Grayhound"
 monster.experience = 0
 monster.outfit = {
-	lookType = 99, -- TEMPORARY stand-in (see above)
+	lookType = 4000, -- Antirra's own sprite (see above)
 }
 
 monster.health = 1
diff --git a/server/data-otservbr-global/lib/quests/almanac_fight.lua b/(prepared) almanac_fight.lua
index 3924a45a..d10a5b5b 100644
--- a/server/data-otservbr-global/lib/quests/almanac_fight.lua
+++ b/(prepared) almanac_fight.lua
@@ -32,6 +32,7 @@ A.FIGHT = {
 	markEveryFull = 9,
 	markDelay = 3000, -- ms from the mark to the burst
 	markDamage = { 600, 900 }, -- the burst (both variants)
+	markEffect = 1000, -- her Moon's Mark (LunarisOT effect 1000, deploy/BOSS-SPRITES.md): fills over the 3-second warning
 	beamEvery = 2, -- seconds: the mirrors' beams
 	timeToFightAgain = 20 * 60 * 60,
 }
@@ -329,14 +330,9 @@ function A.moonMark(boss)
 	local target = candidates[math.random(#candidates)]
 	local pos = target:getPosition()
 	target:sendTextMessage(MESSAGE_GAME_HIGHLIGHT, A.MSG.MARK)
-	pos:sendMagicEffect(CONST_ME_ICETORNADO)
-	local bossId = boss:getId()
-	addEvent(function()
-		if Monster(bossId) then
-			pos:sendMagicEffect(CONST_ME_ICETORNADO)
-		end
-	end, A.FIGHT.markDelay / 2)
-	addEvent(A.markBurst, A.FIGHT.markDelay, bossId, pos)
+	-- LunarisOT (S1b): her own sigil, 12 frames of 250 ms, the whole warning (was the ice tornado, sent twice)
+	pos:sendMagicEffect(A.FIGHT.markEffect)
+	addEvent(A.markBurst, A.FIGHT.markDelay, boss:getId(), pos)
 	return target, pos
 end
 
diff --git a/deploy/tests/al7b_mechanics.lua b/(prepared) al7b_mechanics.lua
index b7a1c133..76c8448e 100644
--- a/deploy/tests/al7b_mechanics.lua
+++ b/(prepared) al7b_mechanics.lua
@@ -56,6 +56,13 @@ return function(t)
 		end
 		return realSay(self, text, ...)
 	end)
+	-- the magic effects sent on squares (Moon's Mark: her own sigil, effect 1000, once; S1b)
+	local effects = {}
+	local realEffect = rawget(Position, "sendMagicEffect")
+	rawset(Position, "sendMagicEffect", function(self, effect, ...)
+		effects[#effects + 1] = { x = self.x, y = self.y, z = self.z, effect = effect }
+		return realEffect(self, effect, ...)
+	end)
 	local function hasSaid(text)
 		for _, s in ipairs(said) do
 			if s == text then
@@ -230,10 +237,21 @@ return function(t)
 			messages.clear()
 			local pos = A.POS.teamSquares[3]
 			local target
+			effects = {}
 			AL.visit(b, pos, home, function(v)
 				target, markPos = A.moonMark(m)
 			end)
 			t.check(target ~= nil and target:getId() == b:getId() and markPos == pos and has(A.MSG.MARK), "Moon's Mark on the bot's square: \"Moonlight gathers under your feet!\"")
+			local sigils, tornadoes = 0, 0
+			for _, e in ipairs(effects) do
+				if e.effect == A.FIGHT.markEffect and e.x == pos.x and e.y == pos.y and e.z == pos.z then
+					sigils = sigils + 1
+				end
+				if e.effect == CONST_ME_ICETORNADO then
+					tornadoes = tornadoes + 1
+				end
+			end
+			t.check(A.FIGHT.markEffect == 1000 and sigils == 1 and tornadoes == 0, string.format("the mark shows her own sigil (effect %s) once on the square (%d) and no ice tornado (%d)", tostring(A.FIGHT.markEffect), sigils, tornadoes))
 			healthBeforeMark = b:getHealth()
 		end,
 		function(t, b)
@@ -335,6 +353,7 @@ return function(t)
 		end
 		cleaned = true
 		rawset(Creature, "say", realSay)
+		rawset(Position, "sendMagicEffect", realEffect)
 		A.isFullMoon = realFull
 		messages.stop()
 		local m = boss()
diff --git a/deploy/tests/al5c_inner_hall.lua b/(prepared) al5c_inner_hall.lua
index 87595933..6e5d8ef8 100644
--- a/deploy/tests/al5c_inner_hall.lua
+++ b/(prepared) al5c_inner_hall.lua
@@ -88,7 +88,7 @@ return function(t)
 				t.check(messages.messages[1] == A.MSG.LECTERN_FROST and A.stage(bot) == S.ECHO and e ~= nil and echoSaid[1] == A.VOICE.echo[1],
 					string.format("stage 5: the frost, Antirra's echo by the lectern (%s) says \"%s\", stage %d", e and e:getPosition():toString() or "none", tostring(echoSaid[1]), A.stage(bot)))
 				local o = e and e:getOutfit()
-				t.check(o and o.lookType == 99, "the echo wears Antirra's stand-in look (the lich, until her own sprite)")
+				t.check(o and o.lookType == 4000, "the echo wears Antirra's own sprite (outfit 4000)")
 			end),
 			act("again on stage 6", function(t, bot)
 				messages.clear()
```
