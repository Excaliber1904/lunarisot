local setting = {
	-- Sandomo pays for these (the names used here were undefined globals, so no kill was ever counted)
	["frazzlemaw"] = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Frazzlemaws,
	["silencer"] = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Silencers,
}

local lowerRoshamuul = CreatureEvent("RoshamuulKillsDeath")
function lowerRoshamuul.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	local name = creature:getName():lower()
	-- LunarisOT (P0-G): a Sight of Surrender counts for every player who hurt it (lib/quests/roshamuul.lua)
	if name == "sight of surrender" then
		Roshamuul.sightKilled(creature)
		return true
	end
	local monster = setting[name]
	if not monster then
		return true
	end

	onDeathForParty(creature, mostDamageKiller, function(creature, player)
		player:setStorageValue(monster, math.max(0, player:getStorageValue(monster)) + 1)
	end)
	return true
end

lowerRoshamuul:register()

-- LunarisOT (P0-G): silencers leave an excretion now and then while they fight (lib/quests/roshamuul.lua,
-- RS.silencerThink; registered in monster/magicals/silencer.lua's events)
local silencerExcretion = CreatureEvent("RoshamuulSilencerExcretion")
function silencerExcretion.onThink(creature, interval)
	Roshamuul.silencerThink(creature)
	return true
end

silencerExcretion:register()
