-- The Travelling Trader Quest (P0-C2): the Outlaw Camp's sealed door, part 3 of 4 (after GOD's "@use" with Snake Eye's
-- permission): GOD stands on the open door. Then he steps into the room (the door shuts behind him, as every quest door
-- does) and takes the package (mission 2 at 4), so the next "@use" is from inside. See tt_door_setup for the whole run.
return function(t)
	local god = t.player
	local T = Storage.Quest.U8_1.TheTravellingTrader
	local saved = TTDOOR
	if not t.check(saved ~= nil and saved.godId == god:getId(), "tt_door_setup ran first") then
		return t.done()
	end
	local door = Position(32660, 32192, 8)
	local room = Position(32661, 32192, 8)
	local tile = Tile(door)
	t.check(god:getPosition() == door and tile:getItemById(1643) ~= nil, string.format("with Snake Eye's permission the door opens and GOD stands in it (at %s)", god:getPosition():toString()))
	god:teleportTo(room)
	god:setDirection(DIRECTION_WEST)
	god:setStorageValue(T.Mission02, 4)
	local closed = tile:getItemById(1642)
	t.check(god:getPosition() == room and closed ~= nil and tile:getThingIndex(closed) == 1, "GOD in the room with the package taken, the door shut behind him")
	t.done()
end
