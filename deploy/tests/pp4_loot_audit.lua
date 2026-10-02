-- Loot audit 2026-10-01 (tools/loot-audit): spot checks that the new tables load and roll as written. Every creature's
-- loot item exists and is a real item; a few known values (TibiaWiki): Dragon's gold 1-104, dragon ham 1-2, the
-- Dragon Trophy is not the wall one, Ancient Spawn of Morgathla drops scarab loot (no minotaur leather), Goshnar's Malice
-- drops giant amethysts, Renegade Knight has no grapes, the Time Guardian's forms share its table.
return function(t)
	local function entry(name, itemId)
		for _, l in ipairs(MonsterType(name):getLoot()) do
			if l.itemId == itemId then
				return l
			end
		end
	end
	local bad, total = 0, 0
	for _, mType in pairs(Game.getMonsterTypes()) do
		for _, l in ipairs(mType:getLoot() or {}) do
			total = total + 1
			local it = ItemType(l.itemId)
			if not it or it:getId() == 0 or it:getName() == "" then
				bad = bad + 1
				if bad <= 5 then
					t.check(false, mType:name() .. ": unknown item " .. tostring(l.itemId))
				end
			end
		end
	end
	t.check(bad == 0, string.format("%d loot entries, %d unknown items", total, bad))
	local gold = entry("Dragon", 3031)
	t.check(gold and gold.maxCount == 104, "Dragon: gold coin max " .. tostring(gold and gold.maxCount))
	local ham = entry("Dragon", 3583)
	t.check(ham and ham.maxCount == 2, "Dragon: dragon ham max " .. tostring(ham and ham.maxCount))
	t.check(entry("Dragon", 2681) == nil, "Dragon: no wall trophy (2681)")
	t.check(entry("Ancient Spawn of Morgathla", 5878) == nil, "Ancient Spawn of Morgathla: no minotaur leather")
	t.check(entry("Goshnar's Malice", 32622) ~= nil, "Goshnar's Malice: giant amethyst")
	t.check(entry("Renegade Knight", 3592) == nil, "Renegade Knight: no grapes")
	local function ids(name)
		local list = {}
		for _, l in ipairs(MonsterType(name):getLoot()) do
			list[#list + 1] = l.itemId .. ":" .. l.chance .. ":" .. (l.maxCount or 1)
		end
		return table.concat(list, ",")
	end
	t.check(ids("The Blazing Time Guardian") == ids("The Time Guardian"), "the Time Guardian's forms share its loot")
	-- Part D (2026-10-01): the 40 items items.xml lacked, and the owner's choice on Bakragore's Final Taint drops
	local trophy = entry("Dragon", 44158)
	t.check(trophy ~= nil and ItemType(44158):getWeight() == 500 and ItemType(44158):isPickupable(), "Dragon: the dragon trophy you can pick up (44158, 5.00 oz)")
	local scrolls = 0
	for id = 43946, 43950 do
		scrolls = scrolls + (entry("Bakragore", id) and 1 or 0)
	end
	t.check(scrolls == 0 and entry("Bakragore", 43968) ~= nil, "Bakragore: no promotion scrolls (they need the Final Taint), his amalgamation yes")
	t.check(#(MonsterType("Monk of the Order"):getLoot() or {}) == 12 and #(MonsterType("Fleshslicer"):getLoot() or {}) == 15, "Monk of the Order (12) and Fleshslicer (15) have loot now")
	t.check(ItemType(50166):getName() == "light jo staff" and entry("Dawnfly", 51119) ~= nil and entry("Dawnfly", 50166) == nil, "Dawnfly drops the simple jo staff (51119), 50166 is the light jo staff")
	t.done()
end