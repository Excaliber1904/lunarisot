local DP = Storage.Quest.U10_55.Dawnport

local trollKill = CreatureEvent("MorrisTrollDeath")
function trollKill.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	onDeathForParty(creature, mostDamageKiller, function(creature, player)
		-- LunarisOT (P0-A2, 2026-10-05): the task starts with the first kill, as in real Tibia (TibiaWiki: no NPC has
		-- to be asked first; Tibiopedia: it shows in the Quest Log once one is killed); Mr Morris rewards it at 20
		local state = player:getStorageValue(DP.MorriskTroll)
		if state >= 2 then
			return
		end
		local killAmount = math.max(player:getStorageValue(DP.MorrisTrollCount), 0)
		if killAmount < 20 then
			player:setStorageValue(DP.MorrisTrollCount, killAmount + 1)
		end
		if state < 1 then
			player:setStorageValue(DP.MorriskTroll, 1)
		end
	end)
	return true
end

trollKill:register()
