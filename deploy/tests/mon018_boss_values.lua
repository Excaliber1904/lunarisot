-- MON-018: experience, health and loot of The Source of Corruption, Brain Head, The Sandking and Sir Nictros.
return function(t)
	local soc = MonsterType("The Source of Corruption")
	t.check(soc:experience() == 50000, "The Source of Corruption: 50000 experience")
	t.check(#soc:getLoot() == 51, "The Source of Corruption: 51 loot entries (" .. #soc:getLoot() .. ")") -- 46 + 5 TibiaWiki lists (loot audit 2026-10-01)
	local brain = MonsterType("Brain Head")
	t.check(brain:experience() == 50000 and brain:maxHealth() == 230000, "Brain Head: 50000 experience, 230000 health")
	t.check(MonsterType("The Sandking"):experience() == 200000, "The Sandking: 200000 experience")
	local nictros = MonsterType("Sir Nictros")
	t.check(nictros:isRewardBoss() and #nictros:getLoot() == 1, "Sir Nictros: reward boss with a death oyoroi")
	t.done()
end
