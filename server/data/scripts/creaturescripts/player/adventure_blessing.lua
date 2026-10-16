dofile(CORE_DIRECTORY .. "/libs/systems/blessing.lua")

local adventurerBlessingLogin = CreatureEvent("AdventurerBlessingLogin")

-- LunarisOT (the second quality backlog chat, 2026-10-15; finding (7), lesson L70): a Lua error in any login event
-- refuses the login (CreatureEvents::playerLogin), so the library is looked up when the event runs and called under
-- pcall; each distinct failure is logged once a start or reload (at most 20), with what was left undone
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
			logger.error("[Blessings] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[Blessings] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

function adventurerBlessingLogin.onLogin(player)
	guardedCall(player, "the Adventurer's Blessing was not given", Blessings and Blessings.doAdventurerBlessing, player)
	return true
end

adventurerBlessingLogin:register()
