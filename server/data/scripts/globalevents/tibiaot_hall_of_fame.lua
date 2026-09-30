-- TibiaOT: the Hall of Fame's clock (data/libs/systems/hall_of_fame.lua): at start-up the boss and bestiary lists and
-- the firsts; every minute a look at whether a GM changed something on the website; every 10 seconds the next slice
-- of the bestiary check (each player online once per bestiarySweepSeconds).
local startup = GlobalEvent("TibiaOTHallOfFameStartup")

function startup.onStartup()
	if HallOfFame then
		HallOfFame.onStartup()
	end
	return true
end

startup:register()

local poll = GlobalEvent("TibiaOTHallOfFamePoll")

function poll.onThink(interval)
	if HallOfFame then
		HallOfFame.poll()
	end
	return true
end

poll:interval(60 * 1000)
poll:register()

local sweep = GlobalEvent("TibiaOTHallOfFameSweep")

function sweep.onThink(interval)
	if HallOfFame then
		HallOfFame.sweep(10)
	end
	return true
end

sweep:interval(10 * 1000)
sweep:register()
