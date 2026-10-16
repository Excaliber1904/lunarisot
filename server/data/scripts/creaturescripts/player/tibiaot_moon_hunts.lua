-- TibiaOT: Moon Hunts (data/libs/systems/moon_hunts.lua): a character's hunts, Marks and rank are loaded at login and
-- the kills written at logout.
-- (the second quality backlog chat, 2026-10-15; finding (7), lesson L70: a Lua error in a login or logout event refuses
-- that login or logout, CreatureEvents::playerLogin and playerLogout; so the library is looked up when the event runs
-- and called under pcall, and each distinct failure is logged once a start or reload (at most 20), with what was
-- left undone)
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
			logger.error("[MoonHunts] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[MoonHunts] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local login = CreatureEvent("TibiaOTMoonHuntsLogin")

function login.onLogin(player)
	guardedCall(player, "the Moon Hunts' login did not finish (when they did not load, no kill counts for them until the next login)", MoonHunts and MoonHunts.load, player)
	return true
end

login:register()

local logout = CreatureEvent("TibiaOTMoonHuntsLogout")

function logout.onLogout(player)
	guardedCall(player, "the Moon Hunts' kills were not written at the logout (the next minute's write tries again)", MoonHunts and MoonHunts.unload, player)
	return true
end

logout:register()
