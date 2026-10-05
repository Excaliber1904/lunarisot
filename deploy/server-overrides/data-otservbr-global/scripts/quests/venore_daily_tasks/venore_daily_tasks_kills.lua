-- LunarisOT (2026-10-04): the Venore Daily Tasks' corym counter (Sabotage), credited by the Moon Hunts rule
-- (VenoreDailyTasks.onKill, deploy/quests/norman-the-foreman.md). Registered on the creature type at startup
-- (MonsterType:registerEvent also reaches the five already spawned).
local death = CreatureEvent("VenoreDailyTasksCorymDeath")

function death.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	local monster = creature:getMonster()
	if monster then
		VenoreDailyTasks.onKill(monster)
	end
	return true
end

death:register()

local startup = GlobalEvent("VenoreDailyTasksKillsStartup")

function startup.onStartup()
	local mType = Game.getMonsterTypes()[VenoreDailyTasks.CORYM]
	if mType then
		mType:registerEvent("VenoreDailyTasksCorymDeath")
	else
		logger.warn("[VenoreDailyTasks] creature '{}' for the kill counter does not exist", VenoreDailyTasks.CORYM)
	end
	return true
end

startup:register()
