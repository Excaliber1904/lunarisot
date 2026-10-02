-- An Ancient Feud: the stump used by a real client, part 3 of 3 (see af13_stump_setup): GOD's client used the stump;
-- it must hold five more lion's manes and the stump's storage. Then everything is put back.
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

return function(t)
	local god = t.player
	local s = AncientFeudStumpTest
	if not t.check(s ~= nil, "part 1 ran") then
		return t.done()
	end
	local got = god:getItemCount(AF.ITEM.LIONS_MANE) - s.manes
	t.check(got == 5 and god:getStorageValue(AF.STORAGE.Stump) == 1, string.format("GOD's client used the stump: %d lion's manes, the stump's storage set", got))
	if got > 0 then
		god:removeItem(AF.ITEM.LIONS_MANE, got)
	end
	god:setStorageValue(AF.STORAGE.RhargusDemand, s.demand)
	god:setStorageValue(AF.STORAGE.Stump, s.stump)
	god:teleportTo(s.home)
	t.log("quest tracker entries of the Grimvale Quest removed: " .. AFT.forgetTracker(god))
	t.check(god:getItemCount(AF.ITEM.LIONS_MANE) == s.manes and god:getPosition() == s.home, "GOD is back home, storages and items as before")
	AncientFeudStumpTest = nil
	t.done()
end
