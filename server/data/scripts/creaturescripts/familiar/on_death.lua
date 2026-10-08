local familiarOnDeath = CreatureEvent("FamiliarDeath")

function familiarOnDeath.onDeath(creature, corpse, lasthitkiller, mostdamagekiller, lasthitunjustified, mostdamageunjustified)
	local player = creature:getMaster()
	if not player then
		return false
	end

	local vocation = FAMILIAR_ID[player:getVocation():getBaseId()]

	if table.contains(vocation, creature:getName()) then
		player:kv():set("familiar-summon-time", os.time())
		-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4)): its clock's events (FamiliarTimer) and any time kept
		-- while it stood go with it, so a familiar killed while it waited never comes back; the player storages held the
		-- messages' event ids before (a stale one could stop another script's event)
		player:kv():remove("familiar-time-left")
		FamiliarTimer.stop(player:getId())
		for sendMessage = 1, #FAMILIAR_TIMER do
			player:setStorageValue(FAMILIAR_TIMER[sendMessage].storage, -1)
		end
	end
	return true
end

familiarOnDeath:register()
