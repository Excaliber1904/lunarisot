-- (km9b_boats_setup's last step: see its header.) The Salt Caves' sail used by GOD's real client with every mission
-- done: he is on the new bridge south of Issavi. Then GOD as before.
local ISSAVI_BRIDGE = Position(33891, 31567, 7)

return function(t)
	local god = t.player
	local state = KM9B
	if not t.check(state ~= nil and state.godId == god:getId(), "km9b_boats_setup ran first") then
		return t.done()
	end
	t.check(god:getPosition() == ISSAVI_BRIDGE, "the Salt Caves' boat (placed at startup), its sail used by the real client: GOD on the new bridge south of Issavi " .. ISSAVI_BRIDGE:toString() .. " (he is at " .. god:getPosition():toString() .. ")")
	local back = state.putBack(state)
	KM9B = nil
	t.check(back, "GOD is as before (his place and his keys)")
	t.done()
end
