-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4); TibiaWiki "Familiars"): a familiar's clock stands while
-- its master is in a room the familiar may not enter (FamiliarTimer.watchRoom: Zone:blockFamiliars, Morshabaal's arena)
-- and runs again once its master is out (FamiliarTimer, data/libs/systems/familiar.lua). One pair of callbacks for every
-- such room: Canary runs every zone callback at each zone change of any creature (one pair per room would be about 140
-- more Lua calls each time).
local roomEnter = EventCallback("FamiliarRoomAfterEnter", true)

function roomEnter.zoneAfterCreatureEnter(zone, creature)
	if FamiliarTimer.rooms[zone:getName()] then
		local player = creature:getPlayer()
		if player and FamiliarTimer.keepsOut(zone:getName(), player) then
			FamiliarTimer.pause(player)
		end
	end
	return true
end

roomEnter:register()

local roomLeave = EventCallback("FamiliarRoomAfterLeave", true)

function roomLeave.zoneAfterCreatureLeave(zone, creature)
	if FamiliarTimer.rooms[zone:getName()] then
		local player = creature:getPlayer()
		if player and FamiliarTimer.keepsOut(zone:getName(), player) then
			FamiliarTimer.leaveRoom(player)
		end
	end
	return true
end

roomLeave:register()
