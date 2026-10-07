-- The Travelling Trader Quest (P0-C2): the Outlaw Camp's sealed door, part 2 of 4 (after GOD's "@use" without Snake
-- Eye's permission): the door stays shut and GOD outside. Then Snake Eye's permission, as his "package for Rashid" gives
-- it (mission 2 at 3, and the door's own key where the door has one). See tt_door_setup for the whole run.
return function(t)
	local god = t.player
	local T = Storage.Quest.U8_1.TheTravellingTrader
	local saved = TTDOOR
	if not t.check(saved ~= nil and saved.godId == god:getId(), "tt_door_setup ran first") then
		return t.done()
	end
	local tile = Tile(Position(32660, 32192, 8))
	t.check(god:getPosition() == Position(32659, 32192, 8) and tile:getItemById(1642) ~= nil, "without Snake Eye's permission the door stays shut and GOD outside")
	god:setStorageValue(T.Mission02, 3)
	if T.OutlawCampDoor then
		god:setStorageValue(T.OutlawCampDoor, 1)
	end
	t.done()
end
