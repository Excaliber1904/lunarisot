-- P0-E known-bug sweep, part 3b (setup): In Service of Yalahar's fourth reward chest through a real client. Sets GOD's
-- questline to 53 (Palimuth's reward step) and stands him beside the chest (32776,31210,7, unique id 30091, put on the
-- map by tibiaot_map_fixes.lua); GOD's client then uses it ("@use") and p0e3_yalahar_use_check checks the footwraps
-- and puts GOD back.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 15 p0e3_yalahar_use "@use 32776,31210,7,2472,1" p0e3_yalahar_use_check
return function(t)
	local god = t.player
	local S = Storage.Quest.U8_4.InServiceOfYalahar
	local beside = Position(32777, 31210, 7)
	P0E3USE = {
		godId = god:getId(),
		home = god:getPosition(),
		questline = god:getStorageValue(S.Questline),
		mission10 = god:getStorageValue(S.Mission10),
		footwraps = god:getItemCount(50289),
	}
	god:setStorageValue(S.Questline, 53)
	god:teleportTo(beside)
	local tile = Tile(Position(32776, 31210, 7))
	local chest = tile:getItemById(2472)
	t.check(god:getPosition() == beside and god:getStorageValue(S.Questline) == 53, "GOD stands beside the new chest with the questline at 53")
	t.check(chest ~= nil and chest:getUniqueId() == 30091 and tile:getThingIndex(chest) == 1, "the chest (unique id 30091) is the square's first item after the ground (the client's stack position 1)")
	t.done()
end
