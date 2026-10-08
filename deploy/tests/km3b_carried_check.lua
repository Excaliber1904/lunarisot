-- (km3b_carried_setup's last step: see its header.) The ham on the crate's square: eaten too, now that no Action goes by
-- that square (the old code: "You cannot use this object." and the ham stays). Then GOD as before: his place, his hams,
-- his food time.
local HAM = 3582

return function(t)
	local god = t.player
	local state = KM3B
	if not t.check(state ~= nil and state.godId == god:getId(), "km3b_carried_setup ran first") then
		return t.done()
	end
	local regen = god:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	t.check(god:getItemCount(HAM) == state.hams and regen ~= nil, string.format("on the crate's square the client's use ate the ham too (hams %d -> %d, fed: %s)", state.hams + 1, god:getItemCount(HAM), tostring(regen ~= nil)))
	local back = state.putBack(state)
	KM3B = nil
	t.check(back, "GOD is as before (his place and his hams)")
	t.done()
end
