-- run.ps1 -Server 2 -Bots 2 -Seconds 15 lv2_death_setup, then run.ps1 -Server 2 -Bots 2 -Seconds 20 p0e2_level_death_check
-- P0-E2 (2026-10-05), D4 (`i04-level-eight-gains`): a real death from level 8 to 7 takes back the no-vocation gains
-- the engine gave level 8. The database row the death saved (before this login's Lua guard) must hold the level 7
-- values 180/85/460 (the old engine's death path left 175/75/450). Then everything the death changed is put back, as
-- lv2_death_check does (part 1 is lv2_death_setup, unchanged).
return function(t)
	local snap = LevelStatsDeathTest
	local bot = Player("Bot Tester 2")
	if not t.check(snap ~= nil and bot ~= nil, "part 1 ran (no restart since) and Bot Tester 2 logged in again") then
		return t.done()
	end
	local function stats(p)
		local capTotal = p:getCapacity()
		p:setCapacity(0)
		local base = capTotal - p:getCapacity()
		p:setCapacity(base)
		return string.format("%d/%d/%d", p:getBaseMaxHealth(), p:getBaseMaxMana(), base / 100)
	end
	local function row()
		local resultId = db.storeQuery("SELECT `level`, `experience`, `healthmax`, `manamax`, `cap`, `maglevel`, `manaspent`, `skill_dist`, `skill_dist_tries`, `skill_shielding`, `skill_shielding_tries`, `stamina`, `soul` FROM `players` WHERE `id` = " .. snap.guid)
		if not resultId then
			return "no row"
		end
		local text = string.format("level %d, experience %d, %d/%d/%d, magic %d (%d), distance %d (%d), shielding %d (%d), stamina %d, soul %d", Result.getNumber(resultId, "level"), Result.getNumber(resultId, "experience"), Result.getNumber(resultId, "healthmax"), Result.getNumber(resultId, "manamax"), Result.getNumber(resultId, "cap"), Result.getNumber(resultId, "maglevel"), Result.getNumber(resultId, "manaspent"), Result.getNumber(resultId, "skill_dist"), Result.getNumber(resultId, "skill_dist_tries"), Result.getNumber(resultId, "skill_shielding"), Result.getNumber(resultId, "skill_shielding_tries"), Result.getNumber(resultId, "stamina"), Result.getNumber(resultId, "soul"))
		Result.free(resultId)
		return text
	end

	-- what the death left, saved at the logout after it (before this login's check)
	local deathRow = row()
	t.check(deathRow:find("level 7,", 1, true) ~= nil and deathRow:find(", 180/85/460,", 1, true) ~= nil, "the database row the death saved holds the engine's level 7 values 180/85/460: " .. deathRow)
	local lost = snap.exp - bot:getExperience()
	t.check(bot:getLevel() == 7 and lost > 0, string.format("the death took %d experience: level %d", lost, bot:getLevel()))
	t.check(stats(bot) == "180/85/460", "after the new login: " .. stats(bot) .. " (the formula for a level 7 paladin; the engine's death path leaves 175/75/450)")

	-- everything back
	bot:addExperience(snap.exp - bot:getExperience(), false)
	for skill, s in pairs(snap.skills) do
		bot:setSkillLevel(skill, s.level, s.tries)
	end
	bot:setMagicLevel(snap.magic.level, snap.magic.spent)
	bot:setStamina(snap.stamina)
	bot:addSoul(snap.soul - bot:getSoul())
	bot:teleportTo(snap.home)
	db.query(string.format("DELETE FROM `player_deaths` WHERE `player_id` = %d AND `time` >= %d", snap.guid, snap.time))
	local skillsOk, blessOk = true, true
	for skill, s in pairs(snap.skills) do
		skillsOk = skillsOk and bot:getSkillLevel(skill) == s.level and bot:getSkillTries(skill) == s.tries
	end
	for i = 1, 8 do
		blessOk = blessOk and bot:getBlessingCount(i) == snap.blessings[i]
	end
	t.check(bot:getLevel() == 8 and stats(bot) == "185/90/470" and bot:getHealth() == bot:getMaxHealth(), "level 8 again by experience: " .. stats(bot) .. ", health full")
	t.check(skillsOk and bot:getBaseMagicLevel() == snap.magic.level and bot:getManaSpent() == snap.magic.spent, "skills and magic level back as before the death")
	t.check(blessOk, "the blessings did not change (adventurer's blessing below level 21)")
	bot:save()
	local saved = row()
	local want = string.format("level 8, experience %d, 185/90/470, magic %d (%d), distance %d (%d), shielding %d (%d), stamina %d, soul %d", snap.exp, snap.magic.level, snap.magic.spent, snap.skills[SKILL_DISTANCE].level, snap.skills[SKILL_DISTANCE].tries, snap.skills[SKILL_SHIELD].level, snap.skills[SKILL_SHIELD].tries, snap.stamina, snap.soul)
	t.check(saved == want, "the database row after saving: " .. saved)
	local resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n` FROM `player_deaths` WHERE `player_id` = %d AND `time` >= %d", snap.guid, snap.time))
	t.check(resultId and Result.getNumber(resultId, "n") == 0, "the test's death row is gone")
	if resultId then
		Result.free(resultId)
	end
	LevelStatsDeathTest = nil
	t.done()
end
