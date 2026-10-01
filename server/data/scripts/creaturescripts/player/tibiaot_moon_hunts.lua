-- TibiaOT: Moon Hunts (data/libs/systems/moon_hunts.lua): a character's hunts, Marks and rank are loaded at login and
-- the kills written at logout.
local login = CreatureEvent("TibiaOTMoonHuntsLogin")

function login.onLogin(player)
	MoonHunts.load(player)
	return true
end

login:register()

local logout = CreatureEvent("TibiaOTMoonHuntsLogout")

function logout.onLogout(player)
	MoonHunts.unload(player)
	return true
end

logout:register()
