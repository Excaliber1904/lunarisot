local familiarOnLogin = CreatureEvent("FamiliarLogin")

-- (the second quality backlog chat, 2026-10-15; finding (7), lesson L70: a Lua error in a login event refuses the
-- login, CreatureEvents::playerLogin; so the familiar's part runs under pcall, with FAMILIAR_ID and FamiliarTimer
-- (data/libs/systems/familiar.lua) looked up when it runs, and each distinct failure is logged once a start or reload
-- (at most 20), with what was left undone)
local loggedErrors, loggedCount = {}, 0

local function guardedCall(player, undone, fn, ...)
	local ok, result = false, "its library is not loaded"
	if type(fn) == "function" then
		ok, result = pcall(fn, ...)
	end
	local text = undone .. ": " .. tostring(result)
	if not ok and not loggedErrors[text] and loggedCount <= 20 then
		loggedErrors[text] = true
		loggedCount = loggedCount + 1
		if loggedCount > 20 then
			logger.error("[FamiliarTimer] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[FamiliarTimer] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local function familiarAtLogin(player)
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
		return
	end
	-- (in a room it may not enter, it is not made: its clock keeps standing until its master leaves, Zone:blockFamiliars)
	if player:createFamiliar(familiarName, familiarTimeLeft) then
		player:kv():remove("familiar-time-left")
	end
end

function familiarOnLogin.onLogin(player)
	if not player then
		return false
	end

	player:registerEvent("FamiliarAdvance")
	guardedCall(player, "the familiar was not set up at the login (its time left stays kept)", familiarAtLogin, player)
	return true
end

familiarOnLogin:register()
