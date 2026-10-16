-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4); TibiaWiki "Familiars"): a familiar's clock stands while
-- its master is offline: the seconds left are kept at the logout (FamiliarTimer, data/libs/systems/familiar.lua) and the
-- login starts from them (on_login.lua); its events go with the player
-- (the second quality backlog chat, 2026-10-15; finding (7), lesson L70: a Lua error in a logout event refuses the
-- logout, CreatureEvents::playerLogout; so the library is looked up when the event runs and called under pcall, and
-- each distinct failure is logged once a start or reload (at most 20), with what was left undone)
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

local familiarOnLogout = CreatureEvent("FamiliarLogout")

function familiarOnLogout.onLogout(player)
	guardedCall(player, "the familiar's time left was not kept at the logout", FamiliarTimer and FamiliarTimer.pause, player)
	guardedCall(player, "the familiar's timers were not stopped at the logout", FamiliarTimer and FamiliarTimer.stop, player:getId())
	return true
end

familiarOnLogout:register()
