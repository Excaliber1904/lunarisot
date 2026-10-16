-- TibiaOT: the Hall of Fame (data/libs/systems/hall_of_fame.lua): level and skill marks when they are reached, the
-- account check at login (staff and test accounts never count), and a last bestiary check at logout.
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
			logger.error("[HallOfFame] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[HallOfFame] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local login = CreatureEvent("TibiaOTHallOfFameLogin")

function login.onLogin(player)
	if HallOfFame then
		player:registerEvent("TibiaOTHallOfFameAdvance")
	end
	-- (a character whose check did not run is not counted: HallOfFame.eligible)
	guardedCall(player, "the account check did not run (no marks count for this character until the next login)", HallOfFame and HallOfFame.onLogin, player)
	return true
end

login:register()

local logout = CreatureEvent("TibiaOTHallOfFameLogout")

function logout.onLogout(player)
	guardedCall(player, "the last bestiary check did not finish at the logout (the character's entries stay until its next login)", HallOfFame and HallOfFame.onLogout, player)
	return true
end

logout:register()

local advance = CreatureEvent("TibiaOTHallOfFameAdvance")

function advance.onAdvance(player, skill, oldLevel, newLevel)
	HallOfFame.onAdvance(player, skill, oldLevel, newLevel)
	return true
end

advance:register()
