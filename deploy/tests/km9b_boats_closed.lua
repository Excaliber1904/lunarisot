-- (km9b_boats_setup's third step: see its header.) The Salt Caves' sail used by GOD's real client with Wanted short of
-- done: he is still on the bridge. Then Wanted done again for the last use.
local SALT_BRIDGE = Position(33917, 31655, 7)

return function(t)
	local god = t.player
	local state = KM9B
	if not t.check(state ~= nil and state.godId == god:getId(), "km9b_boats_setup ran first") then
		return t.done()
	end
	t.check(god:getPosition() == SALT_BRIDGE, "with a mission short of done the Salt Caves' boat does nothing: GOD still on its bridge (he is at " .. god:getPosition():toString() .. ")")
	god:setStorageValue(state.wanted, 5)
	t.done()
end
