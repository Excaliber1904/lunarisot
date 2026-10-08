local function ServerSave()
	if configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_CLEAN_MAP) then
		cleanMap()
	end

	if configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_CLOSE) then
		Game.setGameState(GAME_STATE_CLOSED)
	end
	if configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_SHUTDOWN) then
		-- TibiaOT: the boosted creature and boss of the day that starts now, which Canary loads at the restart (data/libs/systems/daily_boosts.lua)
		local ok, err = pcall(DailyBoosts.prepareNext)
		if not ok then
			logger.error("[DailyBoosts] the next pick failed, the start-up step picks at the restart: {}", tostring(err)) -- DailyBoosts.prepareStart (D97)
		end
		Game.setGameState(GAME_STATE_SHUTDOWN)
	end

	-- Update daily reward next server save timestamp
	UpdateDailyRewardGlobalStorage(DailyReward.storages.lastServerSave, os.time())

	-- Reset raid daily counters
	for name, raid in pairs(Raid.registry) do
		raid.kv:set("checks-today", 0)
		raid.kv:set("last-check-date", os.date("%Y%m%d"))
	end
end

local function ServerSaveWarning(time)
	-- Calculate remaining time, minus one minute
	local remainingTime = tonumber(time) - 60000
	if configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_NOTIFY_MESSAGE) then
		local message = "Server is saving the game in " .. (remainingTime / 60000) .. " minute(s). Please logout."
		Webhook.sendMessage("Server save", message, WEBHOOK_COLOR_WARNING)
		Game.broadcastMessage(message, MESSAGE_GAME_HIGHLIGHT)
	end

	if remainingTime > 60000 then
		addEvent(ServerSaveWarning, 60000, remainingTime)
	else
		addEvent(ServerSave, 60000)
	end
end

local globalServerSave = GlobalEvent("GlobalServerSave")

-- Starts the server save: a warning now and every minute, then the save (clean map, close, shut down as configured).
-- Returns the minutes until the save. TibiaOT (A5): also used by /closeserver save, which used to shut down at once.
function GlobalServerSaveStart()
	local remainingTime = configManager.getNumber(configKeys.GLOBAL_SERVER_SAVE_NOTIFY_DURATION) * 60000
	if configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_NOTIFY_MESSAGE) then
		local message = "Server is saving the game in " .. (remainingTime / 60000) .. " minute(s). Please logout."
		Webhook.sendMessage("Server save", message, WEBHOOK_COLOR_WARNING)
		Game.broadcastMessage(message, MESSAGE_GAME_HIGHLIGHT)
	end

	-- Schedule the next warning event in 1 minute (60000 milliseconds)
	addEvent(ServerSaveWarning, 60000, remainingTime)
	return remainingTime / 60000
end

-- Function that is called by the global events when it reaches the time configured
-- Interval is the time between the event start and the effective save, it will send a notify message every minute
function globalServerSave.onTime(interval)
	GlobalServerSaveStart()
	return not configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_SHUTDOWN)
end

globalServerSave:time(configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME))
globalServerSave:register()
