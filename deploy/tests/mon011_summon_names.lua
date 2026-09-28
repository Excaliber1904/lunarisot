-- MON-011: every monster summon names an existing monster type.
return function(t)
	local known = {}
	for name, mType in pairs(Game.getMonsterTypes()) do
		known[name:lower()] = true
		known[mType:getName():lower()] = true
	end
	local missing, count = {}, 0
	for _, mType in pairs(Game.getMonsterTypes()) do
		for _, summon in ipairs(mType:getSummonList()) do
			count = count + 1
			if not known[summon.name:lower()] then
				missing[#missing + 1] = mType:getName() .. ": " .. summon.name
			end
		end
	end
	t.check(count > 100, count .. " summons checked")
	t.check(#missing == 0, "all summons exist: " .. table.concat(missing, ", "))
	t.done()
end
