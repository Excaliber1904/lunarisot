-- LunarisOT (owner, 2026-10-02): a guard for the engine's level 8/9 quirk (Canary v3.6.1 player.cpp, upstream main
-- too). Levels 2-8 add the no-vocation gains (5 health, 5 mana, 10 capacity) and level 9 and up the vocation's.
-- Player::removeExperience lowered the level first and then checked "level <= 8", so losing level 9 took off only the
-- no-vocation gains; a death always took off the vocation's gains, also from level 8 to 7. Both left the base health,
-- mana and capacity wrong for good (a paladin kept +5/+10/+10 after 9 -> 8 by a script and lost 5/10/10 for good after
-- 8 -> 7 by a death).
-- Fixed in our engine since 2026-10-05 (P0-E2, deploy/canary/fixes/i04-level-eight-gains.diff, owner D42). The guard
-- stays on purpose: it puts right characters that drifted before i04 (at their next login) and covers a rollback to
-- an older exe; with i04 it finds nothing to change, so any "[LevelStats]" line in the log means the engine drifted
-- somewhere new (worth a look).
--
-- For players at level 9 or lower the base values are set from the formula:
--   level >= 8: base(8) + vocation gain * (level - 8)
--   level <  8: base(8) - no-vocation gain * (8 - level)
-- base(8) = the sample characters every new character is made from (185 health, 90 mana, 470 capacity; Dawnport's
-- Player.changeVocation agrees: 150/55/400 at level 1 plus seven no-vocation gains). It runs at login (a death always
-- ends in a new login), after a level-up and right after any experience loss (no event fires after a level drop).
-- Only the base values change: gear, conditions and the wheel stay on top, and the store inbox's capacity allowance
-- (Player.syncStoreInboxCapacity) stays part of the base capacity. Staff are skipped.
LevelStats = {
	MAX_LEVEL = 9,
	BASE8 = { health = 185, mana = 90, capacity = 470 },
}

--- The base health, mana and capacity (capacity in the engine's 1/100 oz) a player of this level and vocation has.
function LevelStats.expected(player)
	local level = player:getLevel()
	local gain = level >= 8 and player:getVocation() or Vocation(0)
	local steps = level - 8
	return {
		health = LevelStats.BASE8.health + gain:getHealthGain() * steps,
		mana = LevelStats.BASE8.mana + gain:getManaGain() * steps,
		capacity = LevelStats.BASE8.capacity * 100 + gain:getCapacityGain() * steps,
	}
end

--- Puts the base values right. Returns true when something changed.
function LevelStats.check(player)
	if not player or player:getLevel() > LevelStats.MAX_LEVEL then
		return false
	end
	local group = player:getGroup()
	if group:getAccess() or group:getId() >= 4 then
		return false
	end

	local want = LevelStats.expected(player)
	want.capacity = want.capacity + (Player.getStoreInboxAllowance and player:getStoreInboxAllowance() or 0)

	-- setCapacity sets the base, getCapacity adds gear, conditions and the wheel: the base is the difference
	local capTotal = player:getCapacity()
	player:setCapacity(0)
	local capBase = capTotal - player:getCapacity()
	local health, mana = player:getBaseMaxHealth(), player:getBaseMaxMana()
	if health == want.health and mana == want.mana and capBase == want.capacity then
		player:setCapacity(capBase)
		return false
	end

	local fullHealth = player:getHealth() >= player:getMaxHealth()
	local fullMana = player:getMana() >= player:getMaxMana()
	player:setCapacity(want.capacity)
	player:setMaxHealth(want.health)
	player:setMaxMana(want.mana)
	if fullHealth then
		player:addHealth(player:getMaxHealth() - player:getHealth())
	end
	if fullMana then
		player:addMana(player:getMaxMana() - player:getMana())
	end
	logger.info(string.format("[LevelStats] %s (level %d, %s): base health/mana/capacity %d/%d/%d -> %d/%d/%d", player:getName(), player:getLevel(), player:getVocation():getName(), health, mana, capBase / 100, want.health, want.mana, want.capacity / 100))
	return true
end

local login = CreatureEvent("TibiaOTLevelStatsLogin")

-- (the second quality backlog chat, 2026-10-15; finding (7), lesson L70: a Lua error in any login event refuses the
-- login, CreatureEvents::playerLogin; so the check is looked up when the event runs and called under pcall, and each
-- distinct failure is logged once a start or reload (at most 20), with what was left undone)
local loggedErrors, loggedCount = {}, 0

local function guardedCall(player, undone, fn, ...)
	local ok, result = false, "its library is not loaded"
	if type(fn) == "function" then
		ok, result = pcall(fn, ...)
	end
	local text = undone .. ": " .. tostring(result)
	if not ok and not loggedErrors[text] and loggedCount <= 20 then
		loggedErrors[text] = true
		loggedCount = loggedCount + 1
		if loggedCount > 20 then
			logger.error("[LevelStats] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[LevelStats] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

function login.onLogin(player)
	player:registerEvent("TibiaOTLevelStatsAdvance")
	guardedCall(player, "the base health, mana and capacity were not checked", LevelStats and LevelStats.check, player)
	return true
end

login:register()

local advance = CreatureEvent("TibiaOTLevelStatsAdvance")

function advance.onAdvance(player, skill, oldLevel, newLevel)
	if skill == SKILL_LEVEL then
		LevelStats.check(player)
	end
	return true
end

advance:register()

-- runs before the experience is taken: check again once the level has dropped
local loseExperience = EventCallback("TibiaOTLevelStatsLoseExperience")

function loseExperience.playerOnLoseExperience(player, exp)
	-- only when the player ends up at level 9 or lower
	if player:getExperience() - exp < Game.getExperienceForLevel(LevelStats.MAX_LEVEL + 1) then
		local playerId = player:getId()
		addEvent(function()
			LevelStats.check(Player(playerId))
		end, 0)
	end
end

loseExperience:register()
