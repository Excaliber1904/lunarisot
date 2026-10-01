local closeServer = TalkAction("/closeserver")

-- TibiaOT (A5): only the words below do something. Before, "save" shut the server down at once with our config (no
-- warning to players) and any other word, even "open", closed the server; "maintenance" only worked misspelled.
local USAGE = "/closeserver: only staff can log in (/openserver opens it again). /closeserver save: the daily server save now, with a warning every minute. /closeserver shutdown: save and stop at once. /closeserver maintenance: maintenance mode."

function closeServer.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)

	param = param:lower():trim()
	if param == "shutdown" then
		Game.setGameState(GAME_STATE_SHUTDOWN)
		Webhook.sendMessage(":red_circle: Server was shutdown by: **" .. player:getName() .. "**", announcementChannels["serverAnnouncements"])
	elseif param == "save" then
		local minutes = GlobalServerSaveStart()
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("Server save in %d minute(s): everyone is warned every minute, then the save runs like the daily one%s.", minutes, configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_SHUTDOWN) and " (the server shuts down and restarts)" or ""))
	elseif param == "maintenance" or param == "maintainance" then
		Game.setGameState(GAME_STATE_MAINTAIN)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Server is set to maintenance mode.")
	elseif param == "" then
		Game.setGameState(GAME_STATE_CLOSED)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Server is now closed.")
		Webhook.sendMessage(":yellow_square: Server was closed by: **" .. player:getName() .. "**", announcementChannels["serverAnnouncements"])
	else
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Unknown word, nothing done. " .. USAGE)
	end
	return true
end

closeServer:separator(" ")
closeServer:groupType("god")
closeServer:register()
