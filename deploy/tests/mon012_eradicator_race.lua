-- MON-012: both Eradicator forms credit Eradicator's bosstiary race (1226); Rupture keeps 1225.
return function(t)
	t.check(MonsterType("Eradicator"):raceId() == 1226, "Eradicator: race 1226")
	t.check(MonsterType("Eradicator2"):raceId() == 1226, "Eradicator (second form): race 1226 (" .. MonsterType("Eradicator2"):raceId() .. ")")
	t.check(MonsterType("Rupture"):raceId() == 1225, "Rupture: race 1225")
	t.done()
end
