local setting = {
	-- Sandomo pays for these (the names used here were undefined globals, so no kill was ever counted)
	["frazzlemaw"] = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Frazzlemaws,
	["silencer"] = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Silencers,
}

local lowerRoshamuul = CreatureEvent("RoshamuulKillsDeath")
function lowerRoshamuul.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	local monster = setting[creature:getName():lower()]
	if not monster then
		return true
	end

	onDeathForParty(creature, mostDamageKiller, function(creature, player)
		player:setStorageValue(monster, math.max(0, player:getStorageValue(monster)) + 1)
	end)
	return true
end

lowerRoshamuul:register()
