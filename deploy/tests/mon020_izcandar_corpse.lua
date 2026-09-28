-- MON-020: the Izcandar champion forms leave a corpse, not a wall piece.
return function(t)
	for _, name in ipairs({ "Izcandar Champion of Summer", "Izcandar Champion of Winter" }) do
		local corpse = MonsterType(name):corpseId()
		local iType = ItemType(corpse)
		t.check(corpse == 6068 and iType:isContainer(), name .. ": corpse " .. corpse .. " (container " .. tostring(iType:isContainer()) .. ", blocks " .. tostring(iType:isBlocking()) .. ")")
		t.check(not iType:isBlocking(), name .. ": the corpse does not block")
	end
	t.done()
end
