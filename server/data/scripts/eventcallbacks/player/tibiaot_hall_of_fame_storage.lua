-- TibiaOT: Hall of Fame quest firsts and Grizzly Adams' Elite Hunter rank (data/libs/systems/hall_of_fame.lua): the
-- quest's last step is a storage value; one table lookup per storage update.
local callback = EventCallback("TibiaOTHallOfFameStorage")

function callback.playerOnStorageUpdate(player, key, value, oldValue, currentFrameTime)
	if HallOfFame then
		HallOfFame.onStorageUpdate(player, key, value, oldValue)
	end
end

callback:register()
