-- LunarisOT (2026-10): Child of Destiny's level-10 rule on the Isle of Destiny (lib/quests/child_of_destiny.lua,
-- TibiaWiki "Island of Destiny"; D-IoD14): players whose home is the Isle carry an advance event (from login, and from
-- the Oracle's "SO BE IT!"); reaching level 10 there starts the three messages.
local advance = CreatureEvent("ChildOfDestinyAdvance")

function advance.onAdvance(player, skill, oldLevel, newLevel)
	if skill == SKILL_LEVEL and oldLevel < 10 and newLevel >= 10 then
		ChildOfDestiny.onLevelTen(player)
	end
	return true
end

advance:register()

local login = CreatureEvent("ChildOfDestinyLogin")

function login.onLogin(player)
	if player:getTown():getId() == ChildOfDestiny.TOWN then
		player:registerEvent("ChildOfDestinyAdvance")
	end
	return true
end

login:register()
