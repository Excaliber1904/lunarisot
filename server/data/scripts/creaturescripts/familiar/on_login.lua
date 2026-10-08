local familiarOnLogin = CreatureEvent("FamiliarLogin")

function familiarOnLogin.onLogin(player)
	if not player then
		return false
	end

	player:registerEvent("FamiliarAdvance")
	local vocation = FAMILIAR_ID[player:getVocation():getBaseId()]

	local familiarName
	local familiarSummonTime = player:kv():get("familiar-summon-time") or 0
	-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4)): the seconds its clock had left when its master logged
	-- out (FamiliarTimer, data/libs/systems/familiar.lua); the time offline no longer counts
	local familiarTimeLeft = player:kv():get("familiar-time-left") or math.max(0, familiarSummonTime - os.time())

	if vocation then
		if (not player:isPremium() and player:hasFamiliar(vocation.id)) or player:getLevel() < 200 then
			player:removeFamiliar(vocation.id)
		elseif player:isPremium() and player:getLevel() >= 200 then
			if familiarTimeLeft > 0 then
				familiarName = vocation.name
			end
			if player:getFamiliarLooktype() == 0 then
				player:setFamiliarLooktype(vocation.id)
			end
			if not player:hasFamiliar(vocation.id) then
				player:addFamiliar(vocation.id)
			end
		end
	end

	if not familiarName then
		-- (LunarisOT: no familiar now, so no seconds kept for one: a character no longer premium or level 200 loses them,
		-- as upstream lost the familiar)
		player:kv():remove("familiar-time-left")
		return true
	end
	-- (in a room it may not enter, it is not made: its clock keeps standing until its master leaves, Zone:blockFamiliars)
	if player:createFamiliar(familiarName, familiarTimeLeft) then
		player:kv():remove("familiar-time-left")
	end
	return true
end

familiarOnLogin:register()
