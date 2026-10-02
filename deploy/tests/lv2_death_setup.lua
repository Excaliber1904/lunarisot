-- The level 8/9 guard on a real death from level 8 to 7 (data/scripts/creaturescripts/player/tibiaot_level_stats.lua),
-- part 1 of 2:
--   run.ps1 -Bots 2 -Seconds 15 lv2_death_setup
--   run.ps1 -Bots 2 -Seconds 20 lv2_death_check
-- The engine's death path takes off the vocation's gains also from level 8 to 7 (a paladin 10/15/20), though level 8
-- was reached with the no-vocation ones (5/5/10). Bot Tester 2 (a level 8 paladin without items) dies outside the Thais
-- temple; everything a death changes is recorded here (in a global, the server keeps running) and part 2, after a
-- new login, checks the stats and puts everything back.
return function(t)
	local bot = Player("Bot Tester 2")
	if not t.check(bot ~= nil and bot:getLevel() == 8 and bot:getVocation():getId() == 3 and bot:getExperience() == Game.getExperienceForLevel(8), "Bot Tester 2 is online, a level 8 paladin at the level's first experience point") then
		return t.done()
	end
	local snap = { guid = bot:getGuid(), time = os.time(), exp = bot:getExperience(), home = bot:getPosition(), skills = {}, blessings = {} }
	for skill = SKILL_FIST, SKILL_FISHING do
		snap.skills[skill] = { level = bot:getSkillLevel(skill), tries = bot:getSkillTries(skill) }
	end
	snap.magic = { level = bot:getBaseMagicLevel(), spent = bot:getManaSpent() }
	snap.stamina, snap.soul = bot:getStamina(), bot:getSoul()
	for i = 1, 8 do
		snap.blessings[i] = bot:getBlessingCount(i)
	end
	-- its starting equipment stays: with five blessings or more nothing drops (Blessings.PlayerDeath); below level 21
	-- the adventurer's blessing gives them all at login
	snap.items = 0
	for slot = CONST_SLOT_HEAD, CONST_SLOT_AMMO do
		if bot:getSlotItem(slot) then
			snap.items = snap.items + 1
		end
	end
	LevelStatsDeathTest = snap
	if not t.check(#bot:getBlessings() >= 5 and bot:getSkull() == SKULL_NONE, string.format("Bot Tester 2 has %d blessings and no skull: its %d equipped items cannot drop", #bot:getBlessings(), snap.items)) then
		return t.done()
	end

	bot:teleportTo(Position(32312, 32122, 7))
	t.check(not Tile(bot:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE), "Bot Tester 2 stands outside the temple (no protection zone)")
	doTargetCombatHealth(0, bot, COMBAT_PHYSICALDAMAGE, -5000, -5000, CONST_ME_NONE)
	t.after(1500, function(t)
		local resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n` FROM `player_deaths` WHERE `player_id` = %d AND `time` >= %d", snap.guid, snap.time))
		local deaths = resultId and Result.getNumber(resultId, "n") or 0
		if resultId then
			Result.free(resultId)
		end
		t.check(deaths == 1, string.format("Bot Tester 2 died (%d death row)", deaths))
		t.done()
	end)
end
