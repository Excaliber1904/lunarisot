-- The Travelling Trader Quest (P0-C2, quest lane 2, 2026-10-07; truth sheet deploy/quests/truth/the-travelling-trader.md):
-- the Outlaw Camp's sealed door (32660,32192,8) through GOD's real client, part 1 of 4. Behind the door is one square
-- with the box that holds Rashid's heavy package (unique id 3020). GOD stands west of the door with mission 2 at
-- Willard's step (2): Snake Eye has not let him in yet. Then: "@use" (tt_door_denied: still outside), Snake Eye's
-- permission and "@use" (tt_door_inside: on the door, then into the room with the package taken), "@use" from inside
-- (tt_door_check: out again, GOD put back).
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 30 tt_door_setup "@use 32660,32192,8,1642,1" tt_door_denied "@use 32660,32192,8,1642,1" tt_door_inside "@use 32660,32192,8,1642,1" tt_door_check (lane 2: -Server 2)
return function(t)
	local god = t.player
	local T = Storage.Quest.U8_1.TheTravellingTrader
	local door = Position(32660, 32192, 8)
	local outside = Position(32659, 32192, 8)
	TTDOOR = {
		godId = god:getId(),
		home = god:getPosition(),
		mission02 = god:getStorageValue(T.Mission02),
		doorKey = T.OutlawCampDoor and god:getStorageValue(T.OutlawCampDoor) or nil,
	}
	god:setStorageValue(T.Mission02, 2)
	if T.OutlawCampDoor then
		god:setStorageValue(T.OutlawCampDoor, -1)
	end
	god:teleportTo(outside)
	god:setDirection(DIRECTION_EAST)
	local tile = Tile(door)
	local closed = tile and tile:getItemById(1642)
	t.check(closed ~= nil and tile:getThingIndex(closed) == 1, "the door is closed (1642, the client's stack position 1)")
	t.check(god:getPosition() == outside, "GOD stands west of the door with mission 2 at Willard's step")
	t.done()
end
