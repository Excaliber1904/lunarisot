-- LunarisOT (2026-10-04): the Goblin Merchant Quest's marsh stalker counter (Hungry Birds), credited by the Moon Hunts
-- rule (GoblinMerchant.onKill, deploy/quests/goblin-merchant.md). Registered on the creature type at startup
-- (MonsterType:registerEvent also reaches the marsh stalkers already spawned).
local death = CreatureEvent("GoblinMerchantMarshStalkerDeath")

function death.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	local monster = creature:getMonster()
	if monster then
		GoblinMerchant.onKill(monster)
	end
	return true
end

death:register()

local startup = GlobalEvent("GoblinMerchantKillsStartup")

function startup.onStartup()
	local mType = Game.getMonsterTypes()["marsh stalker"]
	if mType then
		mType:registerEvent("GoblinMerchantMarshStalkerDeath")
	else
		logger.warn("[GoblinMerchant] creature 'marsh stalker' for the kill counter does not exist")
	end
	return true
end

startup:register()
