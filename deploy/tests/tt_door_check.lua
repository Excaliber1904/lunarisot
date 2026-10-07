-- The Travelling Trader Quest (P0-C2): the Outlaw Camp's sealed door, part 4 of 4 (after GOD's "@use" from inside the
-- one-square room with the package taken, mission 2 at 4): the door lets him out (before the fix it said "sealed" and
-- he was shut in for good). Then GOD is put back: his place, mission 2, the door's key, the Quest Log tracker; the door
-- is shut again. See tt_door_setup for the whole run.
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

return function(t)
	local god = t.player
	local T = Storage.Quest.U8_1.TheTravellingTrader
	local saved = TTDOOR
	if not t.check(saved ~= nil and saved.godId == god:getId(), "tt_door_setup ran first") then
		return t.done()
	end
	local door = Position(32660, 32192, 8)
	t.check(god:getPosition() == door, string.format("with the package taken the door lets GOD out of the room again (he stands at %s)", god:getPosition():toString()))
	god:teleportTo(saved.home)
	god:setStorageValue(T.Mission02, saved.mission02)
	if T.OutlawCampDoor then
		god:setStorageValue(T.OutlawCampDoor, saved.doorKey or -1)
	end
	if saved.mission02 < 1 then
		AFT.forgetTracker(god, "The Travelling Trader Quest")
	end
	local tile = Tile(door)
	t.check(tile:getItemById(1642) ~= nil and tile:getCreatureCount() == 0, "the door is shut again and nobody stands in it")
	t.check(god:getPosition() == saved.home and god:getStorageValue(T.Mission02) == saved.mission02, "GOD is as before")
	TTDOOR = nil
	t.done()
end
