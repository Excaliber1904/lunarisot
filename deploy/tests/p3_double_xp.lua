-- Phase 3: Double XP and Double Skill events work like real Tibia (TibiaWiki, Double Experience and Skill Events).
-- Double XP adds +100% of the base next to the XP boost and the low-level bonus ((1 + 1 + 0.5) x stamina, not
-- Canary's (1 + 0.5) x 2 x stamina); the client's rate display shows the real rate; Double Skill doubles every skill
-- and magic level but not fishing. The event is simulated by setting the rates Canary sets at start-up
-- (SCHEDULE_EXP_RATE / SCHEDULE_SKILL_RATE). Needs 2 bots.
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

-- what the client shows (ProtocolGame::AddPlayerStats): base + (low-level + boost) x floor(base / 100), before stamina
local function clientTotal(player)
	local base = player:getBaseXpGain()
	local event, lowLevel, boost = player:getAdditiveExperienceBonuses()
	local boostShown = player:getXpBoostTime() > 0 and player:getXpBoostPercent() or 0
	return base + (math.floor(lowLevel * 100 + 0.5) + boostShown) * math.floor(base / 100)
end

return function(t)
	local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(a ~= nil and b ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	local savedExp, savedSkill = SCHEDULE_EXP_RATE, SCHEDULE_SKILL_RATE
	local savedBoostTime, savedBoostPercent = a:getXpBoostTime(), a:getXpBoostPercent()
	local monsterName = Game.getBoostedCreature():lower() == "rat" and "cave rat" or "rat"
	local monster = Game.createMonster(monsterName, Position(32314, 32123, 7), false, true)

	local ok, err = pcall(function()
		assert(monster, "could not create a " .. monsterName)
		local stage = a:getStageRateExperience()
		local lowLevel = a:getLevel() <= 50 and configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP) / 100 or 0
		local function kill(event, boost)
			SCHEDULE_EXP_RATE = event
			a:setXpBoostPercent(boost > 0 and boost or savedBoostPercent)
			a:setXpBoostTime(boost > 0 and 3600 or 0)
			local got
			withEventScripts(function()
				got = a:onGainExperience(monster, 100, 100)
			end)
			return got, a:getFinalBonusStamina()
		end
		local function near(x, y)
			return math.abs(x - y) <= math.max(0.01, y * 0.002)
		end
		local lowText = string.format("low-level +%d%%", lowLevel * 100)

		local got, stamina = kill(100, 0)
		local want = 100 * (1 + lowLevel) * stamina * stage
		t.check(near(got, want), string.format("no event: 100 raw exp -> %.1f (stage x%s, %s, stamina x%s; want %.1f)", got, tostring(stage), lowText, tostring(stamina), want))

		got, stamina = kill(200, 0)
		want = 100 * (2 + lowLevel) * stamina * stage
		t.check(near(got, want), string.format("Double XP: 100 raw exp -> %.1f (want (1 + 1 + %s) x stamina x stage = %.1f)", got, tostring(lowLevel), want))
		t.check(near(clientTotal(a), stage * 100 * (2 + lowLevel)), string.format("Double XP: the client shows %d%% (real %d%%)", clientTotal(a), stage * 100 * (2 + lowLevel)))

		got, stamina = kill(200, 50)
		want = 100 * (2 + lowLevel + 0.5) * stamina * stage
		local canary = 100 * (1 + lowLevel + 0.5) * 2 * stamina * stage
		t.check(near(got, want), string.format("Double XP + XP boost: 100 raw exp -> %.1f (want (1 + 1 + %s + 0.5) = %.1f; Canary gave %.1f)", got, tostring(lowLevel), want, canary))
		t.check(near(clientTotal(a), stage * 100 * (2 + lowLevel + 0.5)), string.format("Double XP + XP boost: the client shows %d%% (real %d%%)", clientTotal(a), stage * 100 * (2 + lowLevel + 0.5)))

		got, stamina = kill(100, 50)
		want = 100 * (1 + lowLevel + 0.5) * stamina * stage
		t.check(near(got, want), string.format("no event + XP boost: 100 raw exp -> %.1f (want %.1f, as before)", got, want))
		a:updateBaseXpGain()
		t.check(a:getBaseXpGain() == math.floor(stage * 100 + 0.5), string.format("no event: the client's base rate is the stage again (%d%%)", a:getBaseXpGain()))

		-- Double Skill: every skill and magic level, not fishing
		SCHEDULE_SKILL_RATE = 200
		withEventScripts(function()
			for _, s in ipairs({ { SKILL_SWORD, "sword", 2 }, { SKILL_DISTANCE, "distance", 2 }, { SKILL_MAGLEVEL, "magic level", 2 }, { SKILL_FISHING, "fishing", 1 } }) do
				SCHEDULE_SKILL_RATE = 100
				local normal = b:onGainSkillTries(s[1], 10)
				SCHEDULE_SKILL_RATE = 200
				local event = b:onGainSkillTries(s[1], 10)
				t.check(event == normal * s[3], string.format("Double Skill: %s 10 tries -> %s (normal %s)", s[2], tostring(event), tostring(normal)))
			end
		end)
	end)

	SCHEDULE_EXP_RATE, SCHEDULE_SKILL_RATE = savedExp, savedSkill
	a:setXpBoostPercent(savedBoostPercent)
	a:setXpBoostTime(savedBoostTime)
	a:updateBaseXpGain()
	if monster then
		monster:remove()
	end
	t.check(ok, "test ran: " .. tostring(err or "ok"))
	t.check(Player.onGainExperience == nil, "the event functions were removed again")
	t.done()
end
