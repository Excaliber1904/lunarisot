local winReward = CreatureEvent("WinReward")

-- LunarisOT (the second quality backlog chat, 2026-10-15; finding (7), lesson L70): a Lua error in any login event
-- refuses the login (CreatureEvents::playerLogin), so the reminder runs under pcall, with TOWNS_LIST looked up when it
-- runs; each distinct failure is logged once a start or reload (at most 20), with what was left undone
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
			logger.error("[WinReward] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[WinReward] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local function remindOfReward(player)
	local abDendriel = TOWNS_LIST and TOWNS_LIST.AB_DENDRIEL
	if abDendriel and configManager.getBoolean(configKeys.TOGGLE_RECEIVE_REWARD) and player:getTown():getId() >= abDendriel then
		-- check user won exercise weapon and send message
		if player:getStorageValue(tonumber(Storage.PlayerWeaponReward)) ~= 1 then
			player:sendTextMessage(MESSAGE_LOGIN, "You can receive an exercise weapon using command !reward")
		end
	end
end

function winReward.onLogin(player)
	guardedCall(player, "the exercise weapon reminder was not sent", remindOfReward, player)
	return true
end

if configManager.getBoolean(configKeys.TOGGLE_RECEIVE_REWARD) then
	winReward:register()
end
