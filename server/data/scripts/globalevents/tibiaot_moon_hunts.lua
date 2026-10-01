-- TibiaOT: Moon Hunts' clock (data/libs/systems/moon_hunts.lua): at start-up the creature check, the death event on
-- every hunt creature and the website's catalog; every minute the kills to the database; at shutdown the last kills.
local startup = GlobalEvent("TibiaOTMoonHuntsStartup")

function startup.onStartup()
	MoonHunts.onStartup()
	return true
end

startup:register()

local tick = GlobalEvent("TibiaOTMoonHuntsTick")

function tick.onThink(interval)
	MoonHunts.tick()
	return true
end

tick:interval(60 * 1000)
tick:register()

local shutdown = GlobalEvent("TibiaOTMoonHuntsShutdown")

function shutdown.onShutdown()
	MoonHunts.flush(nil, true)
	return true
end

shutdown:register()
