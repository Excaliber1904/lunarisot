-- TibiaOT: !here - the answer to a team presence check (/botcheck, data/libs/systems/anti_bot.lua). Not listed in
-- !commands: the check itself tells the player to say it.
local here = TalkAction("!here")

function here.onSay(player, words, param)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AntiBot.answerCheck(player))
	return true
end

here:groupType("normal")
here:register()
