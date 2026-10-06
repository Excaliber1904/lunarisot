-- LunarisOT (2026-10-05): /almanac (gamemasters), the Hall of Phases in the beta (D-AL32: the catacombs open to every
-- tester; the Gate of Phases, the Door of Phases and the lever only for invited testers; off at the launch by itself).
-- lib/quests/almanac_hall.lua (Almanac.staffCommand).
local almanac = TalkAction("/almanac")

function almanac.onSay(player, words, param)
	logCommand(player, words, param)
	local ok, answer = Almanac.staffCommand(player, param)
	player:sendTextMessage(ok and MESSAGE_ADMINISTRATOR or MESSAGE_FAILURE, answer)
	return true
end

almanac:separator(" ")
almanac:groupType("gamemaster")
almanac:register()
