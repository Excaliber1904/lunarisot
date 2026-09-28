-- MAP-013: the third seal's lever hint effects are on floor 15, on tiles that exist (floor 14 has none there).
return function(t)
	local count, missing = 0, 0
	for _, list in pairs(thirdSealTable.effectPosition) do
		for _, pos in pairs(list) do
			if type(pos) == "table" and pos.z then
				count = count + 1
				if pos.z ~= 15 or not Tile(Position(pos.x, pos.y, pos.z)) then
					missing = missing + 1
				end
			end
		end
	end
	t.check(count > 20 and missing == 0, count .. " effect positions, not on an existing floor-15 tile: " .. missing)
	t.done()
end
