-- Q1-016: the Blazing and Freezing forms drop The Time Guardian's loot (killing the active form ends the fight).
return function(t)
	local function ids(name)
		local list = {}
		for _, loot in ipairs(MonsterType(name):getLoot()) do
			list[#list + 1] = loot.itemId .. ":" .. loot.chance
		end
		return table.concat(list, ",")
	end
	local main = ids("The Time Guardian")
	t.check(#main > 0, "The Time Guardian has loot")
	t.check(ids("The Blazing Time Guardian") == main, "the blazing form has the same loot")
	t.check(ids("The Freezing Time Guardian") == main, "the freezing form has the same loot")
	t.done()
end
