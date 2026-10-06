-- The Almanac of the Dark Orders, step 5 (design 7.5, 8.1-8.5; looks D-AL30, approved by the owner): the five creature
-- types with the design's numbers and the approved looks, no race id (no Bestiary entry), loot only by existing ids
-- and at most one item per NPC-sold kind; the bound werehyaena without experience or loot; the 60 catacomb spawns right
-- after a restart (23 moonbound werehyaenas, 16 moonbound shamans, 12 phase keepers, 9 moonwailers), none in the
-- vestibule, the gate halls, the wings, the inner hall or the binding circle. Needs no bot
-- (run.ps1 -Restart -Seconds 20 al0d_creatures, right after a restart so nobody has hunted yet).
local A = Almanac

local EXPECT = {
	["moonbound werehyaena"] = { look = { 1300, 0, 19, 86, 86 }, health = 3100, exp = 2500, speed = 125, corpse = 33821, spawns = 23 },
	["moonbound shaman"] = { look = { 1300, 19, 114, 89, 89 }, health = 2800, exp = 2450, speed = 115, corpse = 34189, spawns = 16 },
	["phase keeper"] = { look = { 1844, 0, 0, 0, 0 }, health = 4400, exp = 3600, speed = 105, corpse = 6028, spawns = 12 },
	["moonwailer"] = { look = { 1389, 0, 0, 0, 0 }, health = 2400, exp = 2000, speed = 110, corpse = 6019, spawns = 9 },
	["bound werehyaena"] = { look = { 1300, 0, 19, 86, 86 }, health = 3100, exp = 0, speed = 125, corpse = 33821, spawns = 0 },
}

return function(t)
	local types = Game.getMonsterTypes()
	for name, want in pairs(EXPECT) do
		local m = types[name]
		if not t.check(m ~= nil, name .. " exists") then
			goto continue
		end
		local o = m:outfit()
		local look = o.lookType == want.look[1] and o.lookHead == want.look[2] and o.lookBody == want.look[3] and o.lookLegs == want.look[4] and o.lookFeet == want.look[5]
		local loot = m:getLoot()
		local lootOk = true
		for _, l in ipairs(loot) do
			lootOk = lootOk and ItemType(l.itemId):getId() ~= 0
		end
		if want.exp == 0 then
			lootOk = #loot == 0
		end
		t.check(look and m:maxHealth() == want.health and m:experience() == want.exp and m:baseSpeed() == want.speed and m:corpseId() == want.corpse and m:raceId() == 0 and lootOk,
			string.format("%s: look %d %d/%d/%d/%d, health %d, experience %d, speed %d, corpse %d, race id %d, %d loot lines", name, o.lookType, o.lookHead, o.lookBody, o.lookLegs, o.lookFeet, m:maxHealth(), m:experience(), m:baseSpeed(), m:corpseId(), m:raceId(), #loot))
		::continue::
	end

	-- the spawns: everything on z11/z12 inside the crypt
	local counts, wrongPlace = {}, {}
	for _, z in ipairs({ 11, 12 }) do
		for x = A.POS.crypt.from.x, A.POS.crypt.to.x do
			for y = A.POS.crypt.from.y, A.POS.crypt.to.y do
				local tile = Tile(Position(x, y, z))
				if tile then
					for _, c in ipairs(tile:getCreatures() or {}) do
						if c:isMonster() then
							local name = c:getName():lower()
							counts[name] = (counts[name] or 0) + 1
							-- the catacombs are z11 east of the vestibule (x > 33026) and north of the upper gate hall
							if z ~= 11 or x <= 33026 or tile:hasFlag(TILESTATE_PROTECTIONZONE) or (x >= 33091 and y >= 33097) then
								wrongPlace[#wrongPlace + 1] = name .. " at " .. x .. "," .. y .. "," .. z
							end
						end
					end
				end
			end
		end
	end
	local spawnsOk, parts = true, {}
	for name, want in pairs(EXPECT) do
		spawnsOk = spawnsOk and (counts[name] or 0) == want.spawns
		parts[#parts + 1] = string.format("%s %d", name, counts[name] or 0)
	end
	local total = 0
	for _, n in pairs(counts) do
		total = total + n
	end
	t.check(spawnsOk and total == 60, string.format("60 creatures in the crypt (%d): %s", total, table.concat(parts, ", ")))
	t.check(#wrongPlace == 0, "all of them in the catacombs, none in the vestibule, the gate halls, the wings, the inner hall or the circle" .. (#wrongPlace > 0 and (": " .. table.concat(wrongPlace, "; ")) or ""))
	t.done()
end
