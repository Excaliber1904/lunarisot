-- MON-017: the Werelords' loot uses TibiaWiki's drop rates (nothing above 100%; rare items rare).
return function(t)
	for _, name in ipairs({ "Black Vixen", "Bloodback", "Darkfang", "Shadowpelt", "Sharpclaw" }) do
		local over, always = 0, 0
		for _, loot in ipairs(MonsterType(name):getLoot()) do
			if loot.chance > 100000 then
				over = over + 1
			elseif loot.chance == 100000 then
				always = always + 1
			end
		end
		t.check(over == 0 and always <= 6, name .. ": " .. over .. " entries above 100%, " .. always .. " always")
	end
	for _, loot in ipairs(MonsterType("Black Vixen"):getLoot()) do
		if loot.itemId == 3049 then
			t.check(loot.chance == 9922, "Black Vixen stealth ring 9.92% (" .. loot.chance .. ")")
		end
	end
	t.done()
end
