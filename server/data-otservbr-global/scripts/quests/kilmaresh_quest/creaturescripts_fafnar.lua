local monster = {
	["burning gladiator"] = Storage.Quest.U12_20.KilmareshQuest.Thirteen.Fafnar,
	["priestess of the wild sun"] = Storage.Quest.U12_20.KilmareshQuest.Thirteen.Fafnar,
}

local fafnar = CreatureEvent("FafnarMissionsDeath")

function fafnar.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	local storage = monster[creature:getName():lower()]
	if not storage then
		return false
	end

	onDeathForParty(creature, mostDamageKiller, function(creature, player)
		-- only while Alyxo's task runs (1 = started, 300 = done, 301 = reported): it used to count for everyone, forever,
		-- and Alyxo only accepts exactly 300
		local kills = player:getStorageValue(storage)
		if kills >= 1 and kills < 300 then
			kills = kills + 1
			player:say("You have slayed " .. creature:getName() .. " " .. kills .. " times!", TALKTYPE_MONSTER_SAY)
			player:setStorageValue(storage, kills)
		end
	end)

	return true
end

fafnar:register()
