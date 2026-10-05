-- The Pale Count (raid under Drefia): "Once the Pale Count reaches yellow health he will say 'Dare to follow me to my
-- Sanctuary below and you shall DIE!' and teleport himself downstairs at full health", "spawns in front of the mirror,
-- 128.204|126.162|15" = 32972,32418,15 (TibiaWiki "The Pale Count", revision 1084173 of 2024-11-26). Yellow health =
-- below 60% (the client's health bar turns yellow there). TibiaOT (P0-E2, 2026-10-05; LAUNCH-PLAN finding (26c)):
-- OTServBR's event was on no monster, went at 75% and asked for "the pale count2", a creature that does not exist. Now
-- the same creature goes down once, healed in full (its damage map stays: who fought him upstairs shares his loot).
-- Registered on the creature type at startup (MonsterType:registerEvent also reaches one already spawned).
local MIRROR = Position(32972, 32418, 15)
local YELLOW = 60 -- percent
local descended = {}

local paleCount = CreatureEvent("ThePaleCountKill")

function paleCount.onThink(creature)
	local id = creature:getId()
	if descended[id] or creature:getMaxHealth() <= 0 then
		return true
	end
	if creature:getHealth() * 100 < creature:getMaxHealth() * YELLOW then
		descended[id] = true
		creature:say("Dare to follow me to my Sanctuary below and you shall DIE!", TALKTYPE_MONSTER_SAY)
		creature:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		creature:teleportTo(MIRROR)
		creature:addHealth(creature:getMaxHealth())
		MIRROR:sendMagicEffect(CONST_ME_TELEPORT)
	end
	return true
end

paleCount:register()

local startup = GlobalEvent("ThePaleCountKillStartup")

function startup.onStartup()
	local mType = Game.getMonsterTypes()["the pale count"]
	if mType then
		mType:registerEvent("ThePaleCountKill")
	else
		logger.warn("[ThePaleCountKill] creature 'The Pale Count' does not exist")
	end
	return true
end

startup:register()
