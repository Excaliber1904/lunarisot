-- Phase 1: experience / skill / magic stages (data/stages.lua, owner decision D3) are active, cover every level
-- without gaps, match the published table, and reach the real formulas: Player:onGainExperience (a monster kill)
-- and Player:onGainSkillTries. Also the client's exp-rate display (rounded, follows the stage). Needs 2 bots.
local expected = {
	exp = { [1] = 50, [8] = 50, [9] = 80, [50] = 80, [51] = 60, [100] = 60, [101] = 40, [150] = 40, [151] = 30, [200] = 30, [201] = 15, [300] = 15, [301] = 12, [400] = 12, [401] = 8, [500] = 8, [501] = 5.6, [600] = 5.6, [601] = 4.8, [700] = 4.8, [701] = 4, [800] = 4, [801] = 3.2, [900] = 3.2, [901] = 2.4, [1000] = 2.4, [1001] = 1.6, [1200] = 1.6, [1201] = 1.2, [1400] = 1.2, [1401] = 1, [3000] = 1 },
	skill = { [10] = 10, [80] = 10, [81] = 7, [100] = 7, [101] = 4, [120] = 4, [121] = 2, [150] = 2 },
	magic = { [0] = 10, [80] = 10, [81] = 7, [100] = 7, [101] = 4, [120] = 4, [121] = 3, [130] = 3, [131] = 2, [150] = 2 },
}

local function checkTable(t, name, stages, values, from, to)
	local wrong = {}
	for level, rate in pairs(values) do
		local got = getRateFromTable(stages, level, nil)
		if got ~= rate then
			wrong[#wrong + 1] = string.format("%d: %s (want %s)", level, tostring(got), tostring(rate))
		end
	end
	t.check(#wrong == 0, name .. " stages match the table" .. (#wrong > 0 and (": " .. table.concat(wrong, ", ")) or ""))
	local gaps = {}
	for level = from, to do
		local got = getRateFromTable(stages, level, nil)
		if type(got) ~= "number" or got <= 0 then
			gaps[#gaps + 1] = level
			if #gaps > 5 then
				break
			end
		end
	end
	t.check(#gaps == 0, string.format("%s stages cover every level %d-%d%s", name, from, to, #gaps > 0 and (" (missing " .. table.concat(gaps, ", ") .. ")") or ""))
end

-- Canary runs data/events/scripts in its own Lua state; load the real file here for the call, then remove what it added.
local function withEventScripts(fn)
	local before = {}
	for k in pairs(Player) do
		before[k] = true
	end
	local ok, err = pcall(function()
		dofile("data/events/scripts/player.lua")
		fn()
	end)
	for k in pairs(Player) do
		if not before[k] then
			Player[k] = nil
		end
	end
	if not ok then
		error(err, 0)
	end
end

return function(t)
	t.check(configManager.getBoolean(configKeys.RATE_USE_STAGES), "rateUseStages is on")
	t.check(configManager.getNumber(configKeys.RATE_LOOT) == 1, "rateLoot is 1")
	checkTable(t, "experience", experienceStages, expected.exp, 1, 5000)
	checkTable(t, "skill", skillsStages, expected.skill, 0, 300)
	checkTable(t, "magic level", magicLevelStages, expected.magic, 0, 300)

	local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(a ~= nil and b ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	local stage = getRateFromTable(experienceStages, a:getLevel(), nil)
	t.check(a:getFinalBaseRateExperience() == stage, string.format("level %d bot: base rate %s = stage x%s", a:getLevel(), tostring(a:getFinalBaseRateExperience()), tostring(stage)))
	t.check(a:getBaseXpGain() == stage * 100, string.format("client exp display set at login: %d%%", a:getBaseXpGain()))

	-- the display at a decimal stage (level 550 = x5.6): 560%, not 559%
	local realGetLevel = Player.getLevel
	Player.getLevel = function(p)
		return p:getId() == a:getId() and 550 or realGetLevel(p)
	end
	local ok, err = pcall(Player.updateBaseXpGain, a)
	Player.getLevel = realGetLevel
	t.check(ok and a:getBaseXpGain() == 560, "exp display at x5.6 is 560% (" .. tostring(ok and a:getBaseXpGain() or err) .. ")")
	a:updateBaseXpGain()
	t.check(a:getBaseXpGain() == stage * 100, "exp display restored")

	-- a kill: Player:onGainExperience with the real formula (no boosted creature, no prey on a fresh bot)
	local monsterName = Game.getBoostedCreature():lower() == "rat" and "cave rat" or "rat"
	local monster = Game.createMonster(monsterName, Position(32314, 32123, 7), false, true)
	if t.check(monster ~= nil, "created a " .. monsterName .. " to be the killed monster") then
		local lowLevel = a:getLevel() <= 50 and configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP) or 0
		local boost = a:getXpBoostTime() > 0 and a:getXpBoostPercent() or 0
		local stamina = a:getFinalBonusStamina()
		local want = 100 * (1 + boost / 100 + lowLevel / 100) * stamina * stage
		withEventScripts(function()
			local got = a:onGainExperience(monster, 100, 100)
			t.check(math.abs(got - want) < 0.01, string.format("100 raw exp -> %s (stage x%s, low-level +%d%%, stamina x%s, boost +%d%%; want %s)", tostring(got), tostring(stage), lowLevel, tostring(stamina), boost, tostring(want)))
		end)
		monster:remove()
	end

	-- skill and magic tries
	withEventScripts(function()
		local sword = b:getSkillLevel(SKILL_SWORD)
		local swordRate = getRateFromTable(skillsStages, sword, nil)
		local got = b:onGainSkillTries(SKILL_SWORD, 7)
		t.check(got == 7 * swordRate, string.format("sword %d: 7 tries -> %s (x%s)", sword, tostring(got), tostring(swordRate)))
		local ml = b:getBaseMagicLevel()
		local mlRate = getRateFromTable(magicLevelStages, ml, nil)
		got = b:onGainSkillTries(SKILL_MAGLEVEL, 7)
		t.check(got == 7 * mlRate, string.format("magic level %d: 7 mana -> %s (x%s)", ml, tostring(got), tostring(mlRate)))
	end)
	t.check(Player.onGainExperience == nil, "the event functions were removed again")
	t.done()
end
