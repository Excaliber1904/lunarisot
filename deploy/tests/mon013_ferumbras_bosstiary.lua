-- MON-013: the Nemesis bosstiary entry is Ferumbras Mortal Shell's (race 1206), not Ascending Ferumbras'.
return function(t)
	local shell = MonsterType("Ferumbras Mortal Shell")
	t.check(shell:raceId() == 1206, "Ferumbras Mortal Shell: race 1206 (" .. shell:raceId() .. ")")
	t.check(shell:bossRaceId() == RARITY_NEMESIS, "Ferumbras Mortal Shell: Nemesis (bossRaceId() returns the rarity: " .. tostring(shell:bossRaceId()) .. ", bossRace() " .. tostring(shell:bossRace()) .. ")")
	local ascending = MonsterType("Ascending Ferumbras")
	t.check(ascending:raceId() ~= 1204 and ascending:raceId() ~= 1206, "Ascending Ferumbras has no bosstiary race (" .. ascending:raceId() .. ")")
	t.done()
end
