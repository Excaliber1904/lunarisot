-- The level 8/9 guard (data/scripts/creaturescripts/player/tibiaot_level_stats.lua, LevelStats): the formula for every
-- vocation, the login check (Bot Tester 2 drifted to 190/100/480 in earlier p3_moon_hunts runs), a level 9 -> 8 drop
-- by removeExperience (the engine takes off only the no-vocation gains), the store inbox's capacity allowance kept,
-- staff and level 10+ untouched, the database row. Bot Tester 2 (paladin, level 8) ends at its start experience and
-- place with the formula's values. Needs 2 bots (run.ps1 -Bots 2 -Seconds 30 lv1_level_stats).
return function(t)
	local LS = LevelStats
	local bot = Player("Bot Tester 2")
	if not t.check(LS ~= nil and bot ~= nil and bot:getLevel() == 8 and bot:getVocation():getId() == 3, "the guard is loaded, Bot Tester 2 is online (level 8 paladin)") then
		return t.done()
	end
	local home, startExp = bot:getPosition(), bot:getExperience()
	local function stats(p)
		local capTotal = p:getCapacity()
		p:setCapacity(0)
		local base = capTotal - p:getCapacity()
		p:setCapacity(base)
		return string.format("%d/%d/%d", p:getBaseMaxHealth(), p:getBaseMaxMana(), base / 100)
	end

	-- the formula (base(8) = 185/90/470, the sample characters)
	local fake = { level = 0, voc = 0 }
	local probe = setmetatable({}, { __index = function(_, k)
		if k == "getLevel" then
			return function() return fake.level end
		elseif k == "getVocation" then
			return function() return Vocation(fake.voc) end
		end
	end })
	local function expect(level, voc)
		fake.level, fake.voc = level, voc
		local e = LS.expected(probe)
		return string.format("%d/%d/%d", e.health, e.mana, e.capacity / 100)
	end
	local cases = {
		{ 9, 3, "195/105/490" }, { 8, 3, "185/90/470" }, { 7, 3, "180/85/460" }, -- paladin 10/15/20
		{ 9, 1, "190/120/480" }, { 9, 2, "190/120/480" }, { 7, 1, "180/85/460" }, -- sorcerer, druid 5/30/10
		{ 9, 4, "200/95/495" }, { 9, 9, "195/100/495" }, -- knight 15/5/25, monk 10/10/25
		{ 1, 0, "150/55/400" }, { 9, 0, "190/95/480" }, { 1, 4, "150/55/400" }, -- no vocation; a knight at level 1
	}
	local wrong = {}
	for _, c in ipairs(cases) do
		local got = expect(c[1], c[2])
		if got ~= c[3] then
			wrong[#wrong + 1] = string.format("level %d %s: %s (want %s)", c[1], Vocation(c[2]):getName(), got, c[3])
		end
	end
	t.check(#wrong == 0, #wrong == 0 and "the formula: paladin 9/8/7 = 195/105/490, 185/90/470, 180/85/460; sorcerer 9 = 190/120/480; knight 9 = 200/95/495; monk 9 = 195/100/495; level 1 = 150/55/400" or table.concat(wrong, "; "))

	-- the login check already put Bot Tester 2 right (it logged in for this test)
	t.check(stats(bot) == "185/90/470", "Bot Tester 2 after its login: " .. stats(bot) .. " (the formula for a level 8 paladin)")

	-- staff and level 10+ are never touched
	t.check(not LS.check(t.player) and not LS.check(Player("Bot Tester 1")), "GOD (staff) and Bot Tester 1 (level " .. Player("Bot Tester 1"):getLevel() .. ") are left alone")

	-- a drift is put right; gear and the store inbox allowance stay on top
	local allowanceKey = "store-inbox-allowance"
	local oldAllowance = bot:kv():get(allowanceKey)
	bot:kv():set(allowanceKey, 300)
	bot:setMaxHealth(190)
	bot:setMaxMana(100)
	bot:setCapacity(48000)
	local changed = LS.check(bot)
	t.check(changed and stats(bot) == "185/90/473" and bot:getHealth() == bot:getMaxHealth(), "a drift of +5/+10/+10 with a store inbox allowance of 3 oz: put right to " .. stats(bot) .. ", health full")
	bot:kv():set(allowanceKey, oldAllowance or 0)
	LS.check(bot)
	t.check(stats(bot) == "185/90/470", "allowance back as it was: " .. stats(bot))

	-- 9 -> 8 by a script
	bot:addExperience(Game.getExperienceForLevel(9) - bot:getExperience(), false)
	t.check(bot:getLevel() == 9 and stats(bot) == "195/105/490", "level 9 by experience: " .. stats(bot) .. " (the vocation's gains)")
	bot:removeExperience(bot:getExperience() - startExp, false)
	local engineLeft = stats(bot)
	t.after(500, function(t)
		local bot = Player("Bot Tester 2")
		-- (R1, 2026-10-16: the engine took off only the no-vocation gains, 5/5/10, and left 190/100/480; server 2's engine
		-- of 2026-10-15 takes off the paladin's own and leaves 185/90/470. The guard's result, checked next, is the subject)
		t.check(bot:getLevel() == 8 and (engineLeft == "190/100/480" or engineLeft == "185/90/470"), "back to level 8 by removeExperience: the engine leaves " .. engineLeft .. " (the old engine took off only 5/5/10, the current one the vocation's gains)")
		t.check(stats(bot) == "185/90/470" and bot:getHealth() == bot:getMaxHealth() and bot:getMana() == bot:getMaxMana(), "a moment later the guard put it right: " .. stats(bot) .. ", health and mana full")
		bot:teleportTo(home)
		bot:save()
		local resultId = db.storeQuery("SELECT `level`, `experience`, `healthmax`, `manamax`, `cap` FROM `players` WHERE `id` = " .. bot:getGuid())
		local row = resultId and string.format("level %d, experience %d, %d/%d/%d", Result.getNumber(resultId, "level"), Result.getNumber(resultId, "experience"), Result.getNumber(resultId, "healthmax"), Result.getNumber(resultId, "manamax"), Result.getNumber(resultId, "cap")) or "no row"
		if resultId then
			Result.free(resultId)
		end
		t.check(row == string.format("level 8, experience %d, 185/90/470", startExp), "the database row after saving: " .. row)
		t.check(bot:getExperience() == startExp and bot:getPosition() == home, "Bot Tester 2 is back at its experience and place")
		t.done()
	end)
end
