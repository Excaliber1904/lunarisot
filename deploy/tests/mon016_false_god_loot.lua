-- MON-016 / MON-017: boss loot chances are at most 100% (100000); above that an item always drops.
return function(t)
	local over = {}
	for _, mType in pairs(Game.getMonsterTypes()) do
		for _, loot in ipairs(mType:getLoot()) do
			if loot.chance > 100000 then
				over[#over + 1] = mType:getName() .. ": " .. loot.itemId .. " (" .. loot.chance .. ")"
			end
		end
	end
	for _, name in ipairs({ "The False God" }) do
		local found = false
		for _, entry in ipairs(over) do
			found = found or entry:find(name, 1, true) == 1
		end
		t.check(not found, name .. ": no loot above 100%")
	end
	t.log(#over .. " loot entries above 100000 in all monsters: " .. table.concat(over, ", "))
	t.done()
end
