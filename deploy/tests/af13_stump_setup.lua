-- An Ancient Feud: the stump used by a real client, part 1 of 3:
--   run.ps1 -Seconds 30 af13_stump_setup "@use 33136,32353,5,7958,1" af13_stump_check
-- GOD (whom monsters ignore) stands next to the stump on top of the Lion's Rock with Rhargu's demand open; then GOD's
-- client uses the stump (a client action on the map square) and part 3 checks the five lion's manes and puts everything
-- back. The stack position 1 is the stump's (af13_stump logs it).
local AF = AncientFeud

return function(t)
	local god = t.player
	local tile = Tile(AF.POS.stump)
	local stump = tile and tile:getItemById(AF.ITEM.STUMP)
	AncientFeudStumpTest = {
		home = god:getPosition(),
		demand = god:getStorageValue(AF.STORAGE.RhargusDemand),
		stump = god:getStorageValue(AF.STORAGE.Stump),
		manes = god:getItemCount(AF.ITEM.LIONS_MANE),
	}
	god:setStorageValue(AF.STORAGE.RhargusDemand, 1)
	god:setStorageValue(AF.STORAGE.Stump, -1)
	god:teleportTo(Position(33137, 32353, 5))
	t.check(stump ~= nil and tile:getThingIndex(stump) == 1, "the stump is at stack position " .. tostring(stump and tile:getThingIndex(stump)))
	t.check(god:getPosition() == Position(33137, 32353, 5) and god:getStorageValue(AF.STORAGE.RhargusDemand) == 1, "GOD stands next to the stump with Rhargu's demand open")
	t.done()
end
