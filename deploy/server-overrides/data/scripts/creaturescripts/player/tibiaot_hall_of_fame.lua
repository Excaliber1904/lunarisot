-- TibiaOT: the Hall of Fame (data/libs/systems/hall_of_fame.lua): level and skill marks when they are reached, the
-- account check at login (staff and test accounts never count), and a last bestiary check at logout.
local login = CreatureEvent("TibiaOTHallOfFameLogin")

function login.onLogin(player)
	if HallOfFame then
		player:registerEvent("TibiaOTHallOfFameAdvance")
		HallOfFame.onLogin(player)
	end
	return true
end

login:register()

local logout = CreatureEvent("TibiaOTHallOfFameLogout")

function logout.onLogout(player)
	if HallOfFame then
		HallOfFame.onLogout(player)
	end
	return true
end

logout:register()

local advance = CreatureEvent("TibiaOTHallOfFameAdvance")

function advance.onAdvance(player, skill, oldLevel, newLevel)
	HallOfFame.onAdvance(player, skill, oldLevel, newLevel)
	return true
end

advance:register()
