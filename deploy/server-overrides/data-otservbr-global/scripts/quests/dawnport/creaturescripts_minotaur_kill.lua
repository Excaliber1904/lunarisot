local DP = Storage.Quest.U10_55.Dawnport

local minotaurKill = CreatureEvent("MorrisMinotaurDeath")
function minotaurKill.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	onDeathForParty(creature, mostDamageKiller, function(creature, player)
		-- LunarisOT (P0-A2, 2026-10-05): the task starts with the first kill (creaturescripts_troll_kill.lua says why)
		local state = player:getStorageValue(DP.MorrisMinos)
		if state >= 2 then
			return
		end
		local killAmount = math.max(player:getStorageValue(DP.MorrisMinosCount), 0)
		if killAmount < 20 then
			player:setStorageValue(DP.MorrisMinosCount, killAmount + 1)
		end
		if state < 1 then
			player:setStorageValue(DP.MorrisMinos, 1)
		end
	end)
	return true
end

minotaurKill:register()
