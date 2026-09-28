-- MON-015: the corrected loot ids, and no monster drops an item that cannot be picked up (it never reaches the corpse).
local function hasLoot(name, id)
	for _, loot in ipairs(MonsterType(name):getLoot()) do
		if loot.itemId == id then
			return true
		end
	end
	return false
end

return function(t)
	t.check(hasLoot("Sugar Daddy", 48253) and hasLoot("Sugar Daddy", 48252), "Sugar Daddy drops beijinho and brigadeiro")
	t.check(hasLoot("Izcandar Champion of Summer", 23533) and not hasLoot("Izcandar Champion of Summer", 26189), "Izcandar (summer) drops a ring of red plasma")
	local bad, count = {}, 0
	local function scan(owner, list)
		for _, loot in ipairs(list) do
			count = count + 1
			local iType = ItemType(loot.itemId)
			if loot.itemId > 0 and (not iType or iType:getId() == 0 or not iType:isPickupable()) then
				bad[#bad + 1] = owner .. ": " .. loot.itemId
			end
			if loot.childLoot then
				scan(owner, loot.childLoot)
			end
		end
	end
	for _, mType in pairs(Game.getMonsterTypes()) do
		scan(mType:getName(), mType:getLoot())
	end
	t.check(count > 10000, count .. " loot entries checked")
	t.check(#bad == 0, "all loot can be picked up: " .. table.concat(bad, ", "))
	t.done()
end
