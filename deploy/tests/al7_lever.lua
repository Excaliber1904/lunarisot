-- The Almanac of the Dark Orders, the lever of the binding circle (design 3.10, 5.9, 8.6, 10.4; test al7_lever of
-- section 11): Antirra's Bosstiary entry (race 10001, an archfoe, both her types; the Hall of Fame lists her); the
-- lever's refusals with Bot Tester 1 and GOD on its skull slabs (in the inner hall: no monsters): alone ("You need 2
-- qualified players..."), below level 200 (BossLever's line), below stage 9 (ours, and the team line for the one who
-- pulled), not invited while the beta runs, on cooldown (BossLever's line with her own spelling); then the fight
-- starts (her type, the mirrors, the team in the circle, 20 hours under her race's key, nothing on the raceless key)
-- and, with a faked full moon, the full moon's type and the notice; the testers' "/almanac moon full|normal|auto"
-- (two hours, then the date again). The bot is taken out of the circle in the same
-- tick and Antirra removed. Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 al7_lever).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE
local GAP = 1000
local NAME = A.BOSS.name

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local lever = BossLever[NAME:lower()]
	if not t.check(lever ~= nil, "the lever is registered (BossLever \"antirra grayhound\")") then
		return t.done()
	end
	local botId, godId = bot:getId(), t.player:getId()
	local home, godHome = bot:getPosition(), t.player:getPosition()
	local record = AL.begin(bot)
	local messages = AL.captureMessages(bot)
	local godMessages = AL.captureMessages(t.player)
	local undoLevel
	local realFull = A.isFullMoon
	local raceKey = Player.bossCooldownScope(NAME)
	local cooldowns = { bot = bot:kv():get(raceKey), god = t.player:kv():get(raceKey), raceless = bot:kv():get("boss.cooldown.0") }
	local moonKv = { mode = kv.scoped(A.KV_SCOPE):get("moon"), untilTime = kv.scoped(A.KV_SCOPE):get("moon-until") }

	local function has(list, text)
		for _, m in ipairs(list.messages) do
			if m == text then
				return true
			end
		end
		return false
	end
	local function startsWith(list, text)
		for _, m in ipairs(list.messages) do
			if m:sub(1, #text) == text then
				return m
			end
		end
		return nil
	end
	local function clear()
		messages.clear()
		godMessages.clear()
	end
	local function place(puller, other)
		puller:teleportTo(A.POS.leverSquares[1])
		if other then
			other:teleportTo(A.POS.leverSquares[2])
		end
	end
	local function boss()
		local f = A.fight
		return f and Monster(f.bossId)
	end
	-- after a start: the bot and GOD out of the circle at once, Antirra and the fight gone, the 20 minutes stopped
	local function endFight(b, god)
		b:teleportTo(home)
		god:teleportTo(godHome)
		local m = boss()
		if m then
			m:remove()
		end
		A.bossClear()
		if lever.timeoutEvent then
			stopEvent(lever.timeoutEvent)
			lever.timeoutEvent = nil
		end
	end
	local function setCooldown(player, value)
		if value == nil then
			player:kv():remove(raceKey)
		else
			player:kv():set(raceKey, value)
		end
	end

	local steps = {
		function(t, b, god)
			local normal, full = MonsterType(NAME), MonsterType(A.BOSS.fullMoonType)
			t.check(normal and normal:raceId() == A.BOSS.race and (normal:bossRace() or ""):lower() == "archfoe" and normal:isRewardBoss() and normal:maxHealth() == 170000 and normal:experience() == 75000,
				"Antirra Grayhound: Bosstiary race 10001, an archfoe, a reward boss, 170,000 health, 75,000 experience")
			t.check(full and full:raceId() == A.BOSS.race and full:name() == NAME and full:maxHealth() == 200000 and full:experience() == 75000 and full:isRewardBoss(),
				"her full moon's type: the same race and name, 200,000 health, 75,000 experience")
			local hof = HallOfFame and HallOfFame.bosses[A.BOSS.race]
			t.check(hof ~= nil and hof.name == NAME and tostring(hof.class):lower() == "archfoe" and hof.reward == true, "the Hall of Fame lists her as an archfoe with a reward chest")
			t.check(raceKey == "boss.cooldown.10001", "her cooldown key is her race's: " .. tostring(raceKey))
			-- alone on the slabs
			A.setStage(b, S.BINDING)
			place(b, nil)
			clear()
			lever:onUse(b)
			t.check(has(messages, "You need 2 qualified players for this challenge.") and A.fight == nil, "alone: \"You need 2 qualified players for this challenge.\"")
		end,
		function(t, b, god)
			-- level 48
			place(b, god)
			clear()
			lever:onUse(b)
			t.check(has(messages, "All players need to be level 200 or higher.") and A.fight == nil, "level 48: \"All players need to be level 200 or higher.\"")
		end,
		function(t, b, god)
			undoLevel = AL.fake(b, "getLevel", 250)
			A.setStage(b, S.ALTAR)
			-- invited (the beta is checked before the stage: an uninvited tester hears the beta line)
			b:setStorageValue(A.STORAGE.BetaInvite, 1)
			place(b, god)
			clear()
			lever:onUse(b)
			t.check(has(messages, A.MSG.LEVER_NO_SUN) and A.fight == nil, "level 250, stage 8, pulling: \"The lever does not move for you. Antirra's circle is no place for one who carries no sunlight.\"")
			-- GOD pulls, the bot on the second slab
			place(god, b)
			clear()
			lever:onUse(god)
			t.check(has(messages, A.MSG.LEVER_NO_SUN) and has(godMessages, A.MSG.LEVER_TEAM_NO_SUN) and A.fight == nil, "GOD pulls: the bot's line, and GOD's \"The lever does not move. One of your team carries no sunlight.\"")
		end,
		function(t, b, god)
			A.setStage(b, S.BINDING)
			b:setStorageValue(A.STORAGE.BetaInvite, -1)
			t.check(A.betaGateActive(), "before the launch the beta gate is on")
			place(god, b)
			clear()
			lever:onUse(god)
			t.check(has(messages, A.MSG.BETA_CLOSED) and has(godMessages, A.MSG.BETA_CLOSED) and A.fight == nil, "stage 9, not invited: the beta line for both")
		end,
		function(t, b, god)
			b:setStorageValue(A.STORAGE.BetaInvite, 1)
			setCooldown(b, os.time() + 3600)
			place(god, b)
			clear()
			lever:onUse(god)
			local own = startsWith(messages, "You have to wait ")
			local team = startsWith(godMessages, "A member in your team has to wait ")
			t.check(own ~= nil and own:find("to face Antirra Grayhound again!", 1, true) ~= nil and team ~= nil and A.fight == nil,
				"on cooldown: \"" .. tostring(own) .. "\" (her own spelling), and the team line for GOD")
			setCooldown(b, nil)
		end,
		function(t, b, god)
			-- the fight starts (no full moon)
			A.isFullMoon = function()
				return false
			end
			place(god, b)
			clear()
			local before = os.time()
			lever:onUse(god)
			local m = boss()
			local f = A.fight
			local inCircle = b:getPosition() == A.POS.teamSquares[2] and god:getPosition() == A.POS.teamSquares[1]
			local cooldown = b:getBossCooldown(NAME)
			local raceless = b:kv():get("boss.cooldown.0")
			endFight(b, god)
			t.check(f ~= nil and not f.full and m ~= nil and m:getName() == NAME and m:getMaxHealth() == 170000 and m:getPosition() == A.POS.boss,
				"the lever: Antirra Grayhound (170,000 health) on the moon mosaic, a new fight")
			t.check(inCircle, "the team moved onto its squares in the circle")
			t.check(cooldown >= before + A.FIGHT.timeToFightAgain and cooldown <= os.time() + A.FIGHT.timeToFightAgain, "20 hours under her race's key")
			t.check(raceless == cooldowns.raceless, "the raceless key (boss.cooldown.0) untouched")
			t.check(not has(messages, A.MSG.LEVER_FULL_MOON), "no full-moon notice")
			t.check(b:getPosition() == home and A.fight == nil and boss() == nil, "the bot taken out in the same tick, Antirra removed")
		end,
		function(t, b, god)
			-- under the full moon
			A.isFullMoon = function()
				return true
			end
			setCooldown(b, nil)
			setCooldown(god, nil)
			place(god, b)
			clear()
			lever:onUse(god)
			local m = boss()
			local f = A.fight
			local lit = A.litMirrors()
			endFight(b, god)
			t.check(f ~= nil and f.full and m ~= nil and m:getName() == NAME and m:getMaxHealth() == 200000, "a full moon: her full moon's type (200,000 health, named Antirra Grayhound)")
			t.check(has(messages, A.MSG.LEVER_FULL_MOON) and has(godMessages, A.MSG.LEVER_FULL_MOON), "the lever's notice to both: \"The full moon looks down the shafts of the binding circle.\"")
			t.check(lit == 4, "her four mirrors lit at the start (" .. lit .. ")")
		end,
		function(t, b, god)
			-- the testers' moon: "/almanac moon full|normal|auto" (it ends by itself after two hours)
			A.isFullMoon = realFull
			local store = kv.scoped(A.KV_SCOPE)
			local ok1, text1 = A.staffCommand(god, "moon full")
			local full = A.isFullMoon()
			local _, status = A.staffCommand(god, "status")
			local ok2 = A.staffCommand(god, "moon normal")
			local normal = A.isFullMoon()
			store:set("moon", "full")
			store:set("moon-until", os.time() - 1)
			local expired = A.moonOverride() == nil and A.isFullMoon() == GrimvaleMoon.isFull()
			local ok3 = A.staffCommand(god, "moon auto")
			local bad = A.staffCommand(god, "moon blue")
			t.check(ok1 and full and text1:find("120 minutes", 1, true) ~= nil and status:find("The moon: full by a gamemaster", 1, true) ~= nil, "\"/almanac moon full\": the full moon for two hours, shown in the status")
			t.check(ok2 and not normal, "\"/almanac moon normal\": no full moon")
			t.check(expired, "an override that ran out is ignored (the date decides)")
			t.check(ok3 and store:get("moon") == nil and store:get("moon-until") == nil and not bad, "\"/almanac moon auto\" removes it; a wrong word is refused")
		end,
	}

	local cleaned = false
	local function cleanUp(t)
		if cleaned then
			return
		end
		cleaned = true
		A.isFullMoon = realFull
		local store = kv.scoped(A.KV_SCOPE)
		for key, value in pairs({ ["moon"] = moonKv.mode or false, ["moon-until"] = moonKv.untilTime or false }) do
			if value == false then
				store:remove(key)
			else
				store:set(key, value)
			end
		end
		if undoLevel then
			undoLevel()
		end
		godMessages.stop()
		messages.stop()
		local b, god = Player(botId), Player(godId)
		local m = boss()
		if m then
			m:remove()
		end
		A.bossClear()
		if lever.timeoutEvent then
			stopEvent(lever.timeoutEvent)
			lever.timeoutEvent = nil
		end
		if god then
			setCooldown(god, cooldowns.god)
			god:teleportTo(godHome)
		end
		if b then
			b:teleportTo(home)
			setCooldown(b, cooldowns.bot)
			local fixed = AL.finish(b, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
			t.check(b:kv():get(raceKey) == cooldowns.bot and b:getPosition() == home, "the bot's cooldown and place as before")
		end
		t.done()
	end
	addEvent(function()
		if not cleaned then
			cleanUp(t)
		end
	end, 30000)

	local function run(i)
		return function(t)
			if cleaned then
				return
			end
			local b, god = Player(botId), Player(godId)
			if not b or not god or i > #steps then
				if not b then
					t.check(false, "Bot Tester 1 stayed online")
				end
				return cleanUp(t)
			end
			local ok, err = pcall(steps[i], t, b, god)
			if not ok then
				t.check(false, "step " .. i .. ": " .. tostring(err))
			end
			t.after(GAP, run(i + 1))
		end
	end
	run(1)(t)
end
