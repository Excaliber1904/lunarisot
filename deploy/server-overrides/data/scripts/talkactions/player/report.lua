-- TibiaOT: !report <name>, <reason> - report a bot or rule breaker to the team (Phase 3 #9, owner decision D22). The
-- client's own Report window never reaches the server (Canary v3.6.1 has that packet switched off), so this is the
-- way to report in game. Only the team sees reports (Admin > Anti-Bot); the reported character is never told, and
-- the command is not shown in the chat. data/libs/systems/anti_bot.lua (AntiBot.report)
local report = TalkAction("!report")

function report.onSay(player, words, param)
	local ok, answer = AntiBot.report(player, param)
	if ok then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, answer)
	else
		player:sendTextMessage(MESSAGE_FAILURE, answer)
	end
	return true
end

report:separator(" ")
report:groupType("normal")
report:register()
