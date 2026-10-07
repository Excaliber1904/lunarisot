-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): Rashid's places and his day are lib/quests/the_travelling_trader.lua's.
-- His day changes at the server save, as in Tibia (it used to change at midnight, here and in the missions).
local function rashidwebhook(message) -- New local function that runs on delay to send webhook message.
	Webhook.sendMessage(":man_wearing_turban: " .. message, announcementChannels["serverAnnouncements"])
end

local rashid = GlobalEvent("rashid")
function rashid.onStartup()
	local place = TravellingTrader.today()
	local npc = Game.createNpc("Rashid", place.position)
	if npc then
		npc:setMasterPos(place.position)
		npc:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		logger.info("Rashid arrived at {}", place.city)
		addEvent(rashidwebhook, 60000, string.format("Rashid arrived at %s today.", place.city)) -- Event with 1 minute delay to send webhook message after server starts.
	else
		logger.warn("[rashid.onStartup] - Cannot create Rashid in {} ({})", place.city, place.position:toString())
	end

	return true
end

rashid:register()

-- With globalServerSaveShutdown = false the server keeps running through the save: Rashid then travels on at the save
-- itself (at the end of its warnings), a moment after his new day began.
local function rashidTravels()
	local npc = TravellingTrader.travel()
	if npc then
		local place = TravellingTrader.today()
		logger.info("Rashid is travelling to {}.", place.city)
		addEvent(rashidwebhook, 60000, string.format("Rashid is travelling to %s.", place.city))
	end
end

local rashidSpawnOnTime = GlobalEvent("rashidSpawnOnTime")
function rashidSpawnOnTime.onTime(interval)
	if configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_SHUTDOWN) then
		return true -- the server stops at the save: the start-up places him
	end
	local warnings = configManager.getNumber(configKeys.GLOBAL_SERVER_SAVE_NOTIFY_DURATION) or 0
	addEvent(rashidTravels, warnings * 60000 + 2000)
	return true
end

rashidSpawnOnTime:time(configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME))
rashidSpawnOnTime:register()
