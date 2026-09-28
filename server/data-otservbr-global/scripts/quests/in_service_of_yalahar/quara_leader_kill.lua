local quaraLeaders = {
	["inky"] = Storage.Quest.U8_4.InServiceOfYalahar.QuaraInky,
	["sharptooth"] = Storage.Quest.U8_4.InServiceOfYalahar.QuaraSharptooth,
	["splasher"] = Storage.Quest.U8_4.InServiceOfYalahar.QuaraSplasher,
}

local quaraLeadersKill = CreatureEvent("QuaraLeadersDeath")
function quaraLeadersKill.onDeath(creature)
	local bossStorage = quaraLeaders[creature:getName():lower()]
	if not bossStorage then
		return true
	end

	onDeathForDamagingPlayers(creature, function(creature, player)
		-- only during mission 7 (Yalahari sets 40 when giving it, the first leader kill 41): the leaders respawn, and a kill
		-- set 41 for anyone, skipping missions for new players and throwing advanced players back for good
		local questline = player:getStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Questline)
		if questline ~= 40 and questline ~= 41 then
			return
		end
		if player:getStorageValue(bossStorage) < 1 then
			player:setStorageValue(bossStorage, 1)
			player:say("You slayed " .. creature:getName() .. ".", TALKTYPE_MONSTER_SAY)
			player:setStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.QuaraState, 2)
			player:setStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Questline, 41)
			-- StorageValue for Questlog 'Mission 07: A Fishy Mission'
			player:setStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Mission07, 4)
		end
	end)
	return true
end

quaraLeadersKill:register()
