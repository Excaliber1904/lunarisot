-- TibiaOT: /botcheck <name> (gamemasters) - a presence check (Phase 3 #9, owner decision D22): the character is asked
-- in red on screen to say !here within 5 minutes (a reminder halfway). The GM gets the answer time, or "did not
-- answer and kept hunting" (then the character is flagged for review on Admin > Anti-Bot), "did not answer (not
-- hunting)" or "logged out". Every check is kept in lunaris_bot_checks. data/libs/systems/anti_bot.lua
local botcheck = TalkAction("/botcheck")

function botcheck.onSay(player, words, param)
	logCommand(player, words, param)
	local ok, answer = AntiBot.startCheck(player, param)
	player:sendTextMessage(ok and MESSAGE_ADMINISTRATOR or MESSAGE_FAILURE, answer)
	return true
end

botcheck:separator(" ")
botcheck:groupType("gamemaster")
botcheck:register()
