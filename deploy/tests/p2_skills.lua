-- Skills and skill gain for every vocation (owner request 2026-09-28), against TibiaWiki (Formulae, Regeneration):
--   * the engine's tries / mana needed per level for every vocation and skill (vocation constants in
--     data/XML/vocations.xml; the Elite Knight had fist and distance swapped, the Monk 4 wrong constants)
--   * regeneration and hit points / mana / capacity per level for every vocation
--   * a real skill-up through Player:addSkillTries / addManaSpent (skill stages included) for each vocation:
--     exactly the needed tries give the next level, one try less does not. Bot Tester 1 is put back afterwards.
-- Run: run.ps1 -Bots 1 p2_skills
local SKILL_BASE = { [SKILL_FIST] = 50, [SKILL_CLUB] = 50, [SKILL_SWORD] = 50, [SKILL_AXE] = 50, [SKILL_DISTANCE] = 30, [SKILL_SHIELD] = 100, [SKILL_FISHING] = 20 }

-- TibiaWiki "Vocation Constants (b)": magic, club/sword/axe, fist, distance, shielding, fishing
local WIKI = {
	none = { 3.0, 2.0, 1.5, 2.0, 1.5, 1.1 },
	knight = { 3.0, 1.1, 1.1, 1.4, 1.1, 1.1 },
	paladin = { 1.4, 1.2, 1.2, 1.1, 1.1, 1.1 },
	sorcerer = { 1.1, 2.0, 1.5, 2.0, 1.5, 1.1 },
	druid = { 1.1, 1.8, 1.5, 1.8, 1.5, 1.1 },
	monk = { 1.25, 1.4, 1.1, 1.5, 1.15, 1.1 },
}
-- TibiaWiki Regeneration (per hour -> amount per ms tick) and Formulae (hit points, mana, capacity per level)
local VOCATIONS = {
	[0] = { "None", WIKI.none, hp = { 1, 12000 }, mana = { 2, 6000 }, gain = { 5, 5, 10 } },
	[1] = { "Sorcerer", WIKI.sorcerer, hp = { 1, 12000 }, mana = { 2, 3000 }, gain = { 5, 30, 10 } },
	[2] = { "Druid", WIKI.druid, hp = { 1, 12000 }, mana = { 2, 3000 }, gain = { 5, 30, 10 } },
	[3] = { "Paladin", WIKI.paladin, hp = { 1, 8000 }, mana = { 2, 4000 }, gain = { 10, 15, 20 } },
	[4] = { "Knight", WIKI.knight, hp = { 1, 6000 }, mana = { 2, 6000 }, gain = { 15, 5, 25 } },
	[5] = { "Master Sorcerer", WIKI.sorcerer, hp = { 1, 12000 }, mana = { 2, 2000 }, gain = { 5, 30, 10 } },
	[6] = { "Elder Druid", WIKI.druid, hp = { 1, 12000 }, mana = { 2, 2000 }, gain = { 5, 30, 10 } },
	[7] = { "Royal Paladin", WIKI.paladin, hp = { 1, 6000 }, mana = { 2, 3000 }, gain = { 10, 15, 20 } },
	[8] = { "Elite Knight", WIKI.knight, hp = { 1, 4000 }, mana = { 2, 6000 }, gain = { 15, 5, 25 } },
	[9] = { "Monk", WIKI.monk, hp = { 1, 7000 }, mana = { 2, 4000 }, gain = { 10, 10, 25 } },
	[10] = { "Exalted Monk", WIKI.monk, hp = { 1, 5000 }, mana = { 2, 3000 }, gain = { 10, 10, 25 } },
}

local function constantFor(row, skill)
	if skill == SKILL_FIST then
		return row[3]
	elseif skill == SKILL_DISTANCE then
		return row[4]
	elseif skill == SKILL_SHIELD then
		return row[5]
	elseif skill == SKILL_FISHING then
		return row[6]
	end
	return row[2] -- club, sword, axe
end

local SKILL_NAMES = { [SKILL_FIST] = "fist", [SKILL_CLUB] = "club", [SKILL_SWORD] = "sword", [SKILL_AXE] = "axe", [SKILL_DISTANCE] = "distance", [SKILL_SHIELD] = "shielding", [SKILL_FISHING] = "fishing" }

return function(t)
	-- constants for every vocation and skill, at skill 11 and 30 / magic level 1 and 20 (higher levels overflow the engine's
	-- 64-bit tries for b = 2 or 3; the engine keeps b as a 32-bit float, so compare to a millionth, not exactly)
	local function close(got, expected)
		return math.abs(got - expected) <= math.max(1, expected * 1e-5)
	end
	for id = 0, 10 do
		local want = VOCATIONS[id]
		local voc = Vocation(id)
		local wrong = {}
		if not voc or voc:getName() ~= want[1] then
			t.check(false, "vocation " .. id .. " is " .. want[1] .. " (" .. tostring(voc and voc:getName()) .. ")")
		else
			for skill, base in pairs(SKILL_BASE) do
				local b = constantFor(want[2], skill)
				for _, level in ipairs({ 11, 30 }) do
					local expected = math.floor(base * b ^ (level - 11))
					local got = voc:getRequiredSkillTries(skill, level)
					if not close(got, expected) then
						wrong[#wrong + 1] = string.format("%s %d: %d tries (want %d, b=%s)", SKILL_NAMES[skill], level, got, expected, tostring(b))
					end
				end
			end
			for _, ml in ipairs({ 1, 20 }) do
				local expected = math.floor(1600 * want[2][1] ^ (ml - 1))
				local got = voc:getRequiredManaSpent(ml)
				if not close(got, expected) then
					wrong[#wrong + 1] = string.format("magic %d: %d mana (want %d, b=%s)", ml, got, expected, tostring(want[2][1]))
				end
			end
			t.check(#wrong == 0, want[1] .. ": skill and magic level constants match TibiaWiki" .. (#wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))
			local regen = voc:getHealthGainAmount() == want.hp[1] and voc:getHealthGainTicks() == want.hp[2] and voc:getManaGainAmount() == want.mana[1] and voc:getManaGainTicks() == want.mana[2]
			t.check(regen, string.format("%s: regeneration %d hp / %d ms, %d mana / %d ms (want %d / %d, %d / %d)", want[1], voc:getHealthGainAmount(), voc:getHealthGainTicks(), voc:getManaGainAmount(), voc:getManaGainTicks(), want.hp[1], want.hp[2], want.mana[1], want.mana[2]))
			local cap = voc:getCapacityGain()
			local gains = voc:getHealthGain() == want.gain[1] and voc:getManaGain() == want.gain[2] and (cap == want.gain[3] * 100 or cap == want.gain[3])
			t.check(gains, string.format("%s: per level +%d hp, +%d mana, capacity %s (want %d, %d, %d oz)", want[1], voc:getHealthGain(), voc:getManaGain(), tostring(cap), want.gain[1], want.gain[2], want.gain[3]))
		end
	end

	-- live skill-ups: the real path (engine + onGainSkillTries with the skill stages)
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local skills = { SKILL_FIST, SKILL_CLUB, SKILL_SWORD, SKILL_AXE, SKILL_DISTANCE, SKILL_SHIELD }
	local saved = { vocation = p:getVocation():getId(), magic = p:getBaseMagicLevel(), manaSpent = p:getManaSpent(), skills = {} }
	for _, skill in ipairs(skills) do
		saved.skills[skill] = { p:getSkillLevel(skill), p:getSkillTries(skill) }
	end
	local ok, err = pcall(function()
		for _, id in ipairs({ 0, 1, 2, 3, 4, 8, 9, 10 }) do
			p:setVocation(Vocation(id))
			local voc = p:getVocation()
			local problems = {}
			for _, skill in ipairs(skills) do
				local need = voc:getRequiredSkillTries(skill, 11)
				local rate = getRateFromTable(skillsStages, 10, configManager.getNumber(configKeys.RATE_SKILL))
				p:setSkillLevel(skill, 10)
				p:addSkillTries(skill, math.ceil(need / rate) - 1)
				local before = p:getSkillLevel(skill)
				p:addSkillTries(skill, 1)
				local after = p:getSkillLevel(skill)
				if before ~= 10 or after ~= 11 then
					problems[#problems + 1] = string.format("%s: %d -> %d with %d tries at x%s (need %d)", SKILL_NAMES[skill], before, after, math.ceil(need / rate), tostring(rate), need)
				end
			end
			local needMana = voc:getRequiredManaSpent(1)
			local mlRate = getRateFromTable(magicLevelStages, 0, configManager.getNumber(configKeys.RATE_MAGIC))
			p:setMagicLevel(0)
			p:addManaSpent(math.ceil(needMana / mlRate) - 1)
			local mlBefore = p:getBaseMagicLevel()
			p:addManaSpent(1)
			if mlBefore ~= 0 or p:getBaseMagicLevel() ~= 1 then
				problems[#problems + 1] = string.format("magic: %d -> %d with %d mana at x%s (need %d)", mlBefore, p:getBaseMagicLevel(), math.ceil(needMana / mlRate), tostring(mlRate), needMana)
			end
			t.check(#problems == 0, voc:getName() .. ": each skill and magic level goes up exactly when the needed tries are reached (stages applied)" .. (#problems > 0 and (": " .. table.concat(problems, "; ")) or ""))
		end
	end)
	-- put Bot Tester 1 back
	p:setVocation(Vocation(saved.vocation))
	for _, skill in ipairs(skills) do
		p:setSkillLevel(skill, saved.skills[skill][1], saved.skills[skill][2])
	end
	p:setMagicLevel(saved.magic, saved.manaSpent)
	t.check(ok, "the live skill test ran without errors" .. (ok and "" or (": " .. tostring(err))))
	local restored = p:getVocation():getId() == saved.vocation and p:getBaseMagicLevel() == saved.magic
	for _, skill in ipairs(skills) do
		restored = restored and p:getSkillLevel(skill) == saved.skills[skill][1]
	end
	t.check(restored, "Bot Tester 1's vocation, skills and magic level are back")
	t.done()
end
