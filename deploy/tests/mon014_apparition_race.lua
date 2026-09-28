-- MON-014: Monk's Apparition has its own bestiary race (2636); Druid's Apparition keeps 1946.
return function(t)
	t.check(MonsterType("Monk's Apparition"):raceId() == 2636, "Monk's Apparition: race 2636 (" .. MonsterType("Monk's Apparition"):raceId() .. ")")
	t.check(MonsterType("Druid's Apparition"):raceId() == 1946, "Druid's Apparition: race 1946")
	local byRace = {}
	for _, mType in pairs(Game.getMonsterTypes()) do
		local race = mType:raceId()
		if race and race > 0 then
			byRace[race] = byRace[race] or {}
			table.insert(byRace[race], mType:getName())
		end
	end
	local shared = byRace[1946] or {}
	t.check(#shared == 1, "race 1946 has one monster: " .. table.concat(shared, ", "))
	t.done()
end
