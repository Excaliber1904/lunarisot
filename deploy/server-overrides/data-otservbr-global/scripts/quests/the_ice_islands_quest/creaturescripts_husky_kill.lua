local huskyKill = CreatureEvent("HuskyDeath")

function huskyKill.onDeath(creature)
	onDeathForDamagingPlayers(creature, function(creature, player)
		local value = math.max(0, player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.HuskyKill)) -- (-1 at first: the first kill was stored as 0)
		player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.HuskyKill, value + 1)
	end)
	return true
end

huskyKill:register()
