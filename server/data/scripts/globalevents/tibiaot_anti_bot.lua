-- TibiaOT: the anti-bot hunting tracker's clock (data/libs/systems/anti_bot.lua): one pass over the players online
-- every minute, the tracked minutes written every saveMinutes, and written once more when the server shuts down (the
-- daily server save restarts it). Old activity rows are deleted at start-up.
local tick = GlobalEvent("TibiaOTAntiBotTick")
local minutes = 0

function tick.onThink(interval)
	AntiBot.tick(os.time())
	minutes = minutes + 1
	if minutes % AntiBot.settings.saveMinutes == 0 then
		AntiBot.flush(false)
	end
	return true
end

tick:interval(60 * 1000)
tick:register()

local startup = GlobalEvent("TibiaOTAntiBotStartup")

function startup.onStartup()
	AntiBot.onStartup()
	return true
end

startup:register()

local shutdown = GlobalEvent("TibiaOTAntiBotShutdown")

function shutdown.onShutdown()
	AntiBot.flush(true)
	return true
end

shutdown:register()
