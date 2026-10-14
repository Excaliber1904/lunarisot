-- (km9b_boats_setup's second step: see its header.) The Nykri Delta's boat used by GOD's real client: he is on the Ruins
-- of Nuur's bridge. Then GOD to the Salt Caves' new bridge, with Wanted short of done for the next use.
local NUUR_BRIDGE = Position(33783, 31683, 7)
local SALT_BRIDGE = Position(33917, 31655, 7)

return function(t)
	local god = t.player
	local state = KM9B
	if not t.check(state ~= nil and state.godId == god:getId(), "km9b_boats_setup ran first") then
		return t.done()
	end
	t.check(god:getPosition() == NUUR_BRIDGE, "the Nykri Delta's boat, used by the real client: GOD on the Ruins of Nuur's bridge " .. NUUR_BRIDGE:toString() .. " (he is at " .. god:getPosition():toString() .. ")")
	god:setStorageValue(state.wanted, 4)
	god:teleportTo(SALT_BRIDGE)
	t.check(god:getPosition() == SALT_BRIDGE, "GOD on the Salt Caves' new bridge, beside the boat's sail, Wanted short of done")
	t.done()
end
