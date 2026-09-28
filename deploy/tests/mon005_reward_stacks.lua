-- MON-005: reward bag loot above a stack size (165 crystal coins, 211 ultimate mana potions) arrives in full.
return function(t)
	local bag = t.player:addItem(2854, 1, false, 1, CONST_SLOT_WHEREEVER)
	bag:addRewardBossItems({ [3043] = { count = 165 }, [23373] = { count = 211 }, [3035] = { count = 7 } })
	t.check(bag:getItemCountById(3043) == 165, "165 crystal coins (got " .. bag:getItemCountById(3043) .. ")")
	t.check(bag:getItemCountById(23373) == 211, "211 ultimate mana potions (got " .. bag:getItemCountById(23373) .. ")")
	t.check(bag:getItemCountById(3035) == 7, "7 platinum coins")
	bag:remove()
	t.done()
end
