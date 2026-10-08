-- (km3b_carried_setup's second step: see its header.) The ham on the plain square: eaten by GOD's real client. Then GOD
-- onto a crate's square (the box, 33897,31477,7) with another ham, for the second "@use".
local HAM = 3582
local CRATE = Position(33897, 31477, 7)

return function(t)
	local god = t.player
	local state = KM3B
	if not t.check(state ~= nil and state.godId == god:getId(), "km3b_carried_setup ran first") then
		return t.done()
	end
	local regen = god:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	t.check(god:getItemCount(HAM) == state.hams and regen ~= nil, string.format("on a plain square the client's use ate the ham (hams %d -> %d, fed: %s)", state.hams + 1, god:getItemCount(HAM), tostring(regen ~= nil)))
	god:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	god:teleportTo(CRATE)
	local tile = Tile(CRATE)
	local box = tile and tile:getItemById(2469)
	t.check(god:getPosition() == CRATE and box ~= nil, "GOD stands on the crates' square with the box")
	local ham = god:addItem(HAM, 1, false)
	t.check(ham ~= nil and god:getItemCount(HAM) == state.hams + 1, "another ham in GOD's bags")
	t.done()
end
