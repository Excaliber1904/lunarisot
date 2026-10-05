-- P0-E known-bug sweep, part 1: creature names that did not exist (deploy/quest-chats/batches/P0-E.md, tracker
-- "Quests and custom content" finding (2) and Q0 finding (21)). No bot needed; everything happens in the World
-- Devourer's empty room (Heart of Destruction, z14) inside one Lua call, then the sparks' death count a moment later.
--   1. every name the fixed scripts create is a monster type (the old ones are not)
--   2. Heart of Destruction: sparkDevourerSpawn() brings back real Sparks of Destruction carrying SparkDevourerDeath,
--      and a spark's death is counted for the next respawn (the room asked for "Spark of Destruction2": no spark ever
--      appeared)
--   3. Lisa's summon spell calls four Glooth Anemones with Lisa as their master (was "Glooth Anemone2": none)
--   4. the unused summon spells of Thalas, Chizzoron and the Killer Rabbit now name real creatures (8 Slimes, 2 Lizard
--      Dragon Priests, 2 Killer Rabbits)
--   5. the shared-health helper registers "SharedLife", the event that exists ("sharedLife" does not)
-- Removes every creature it made and puts the Heart of Destruction globals back.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 20 p0e1_creatures
local ROOM = Position(32271, 31347, 14) -- the World Devourer's spot
local SPARKS = { Position(32268, 31341, 14), Position(32275, 31342, 14) }

-- loads a monster spell file without registering it and returns its spell table (onCastSpell); Combat and
-- createCombatArea are stood in for (they only work while scripts load)
local function captureSpell(path)
	local saved = { Spell = Spell, Combat = Combat, createCombatArea = createCombatArea }
	local stub = function()
		return setmetatable({}, { __index = function()
			return function()
				return true
			end
		end })
	end
	local spell
	Combat = stub
	createCombatArea = function()
		return {}
	end
	Spell = function()
		spell = stub()
		return spell
	end
	local ok, err = pcall(dofile, path)
	Spell, Combat, createCombatArea = saved.Spell, saved.Combat, saved.createCombatArea
	if not ok then
		error(err, 2)
	end
	return spell
end

local function summonsNamed(master, name)
	local n = 0
	for _, summon in ipairs(master:getSummons()) do
		if summon:getName() == name and summon:getMaster() == master then
			n = n + 1
		end
	end
	return n
end

local function removeWithSummons(master)
	if not master then
		return
	end
	for _, summon in ipairs(master:getSummons()) do
		summon:remove()
	end
	master:remove()
end

return function(t)
	-- 1. names
	for _, name in ipairs({ "Spark of Destruction", "Glooth Anemone", "Slime", "Lizard Dragon Priest", "Killer Rabbit" }) do
		t.check(MonsterType(name) ~= nil, name .. " is a monster type")
	end
	for _, name in ipairs({ "Spark of Destruction2", "Glooth Anemone2", "Slime Summon", "Lizard Dragon Priest2", "Killer Rabbit Summon" }) do
		local used = false
		for _, path in ipairs({
			"data-otservbr-global/scripts/quests/heart_of_destruction/actions_final_lever.lua",
			"data-otservbr-global/scripts/spells/monster/lisa_summon.lua",
			"data-otservbr-global/scripts/spells/monster/thalas_summon.lua",
			"data-otservbr-global/scripts/spells/monster/chizzoron_the_distorter_summon.lua",
			"data-otservbr-global/scripts/spells/monster/killer_rabbit_summon.lua",
		}) do
			local f = io.open(path, "r")
			if f then
				local text = f:read("*a")
				f:close()
				if text:find('createMonster("' .. name .. '"', 1, true) then
					used = path
				end
			end
		end
		t.check(not used, string.format('no script creates "%s" any more%s', name, used and (" (" .. used .. ")") or ""))
	end

	local tile = Tile(ROOM)
	if not t.check(tile and tile:getGround() and not tile:hasFlag(TILESTATE_PROTECTIONZONE), "the World Devourer's room exists and is no protection zone") then
		return t.done()
	end
	local present = {} -- creatures already in the room (the map's own), left alone
	for _, creature in ipairs(Game.getSpectators(ROOM, false, false, 12, 12, 12, 12)) do
		if creature:isPlayer() then
			t.log("a player is in the World Devourer's room: test stopped")
			return t.done()
		end
		present[creature:getId()] = creature:getName()
	end

	-- 2. Heart of Destruction
	local oldCount, oldEvent = rawget(_G, "sparkSpawnCount"), rawget(_G, "areaDevourer6")
	local made = {}
	if t.check(type(sparkDevourerSpawn) == "function", "sparkDevourerSpawn is loaded") then
		local before = {}
		for _, creature in ipairs(Game.getSpectators(ROOM, false, false, 12, 12, 12, 12)) do
			before[creature:getId()] = true
		end
		sparkSpawnCount = 2
		local ok, err = pcall(sparkDevourerSpawn)
		stopEvent(areaDevourer6)
		t.check(ok, "sparkDevourerSpawn() runs" .. (ok and "" or (": " .. tostring(err))))
		for _, creature in ipairs(Game.getSpectators(ROOM, false, false, 12, 12, 12, 12)) do
			if not before[creature:getId()] and creature:isMonster() then
				made[#made + 1] = creature
			end
		end
		t.check(#made == 2, string.format("two creatures came back (%d)", #made))
		local named, withEvent = 0, 0
		for _, spark in ipairs(made) do
			if spark:getName() == "Spark of Destruction" then
				named = named + 1
			end
			for _, event in ipairs(spark:getEvents(CREATURE_EVENT_DEATH)) do
				if event == "SparkDevourerDeath" then
					withEvent = withEvent + 1
				end
			end
		end
		t.check(named == 2, string.format("both are Sparks of Destruction (%d)", named))
		t.check(withEvent == 2, string.format("both count their death (SparkDevourerDeath on %d)", withEvent))
		t.check(sparkSpawnCount == 0, "the respawn count is back to 0")
		if made[1] then
			doTargetCombatHealth(0, made[1], COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_NONE)
		end
	end

	-- 3. Lisa
	local lisa = Game.createMonster("Lisa", ROOM, false, true)
	if t.check(lisa ~= nil, "a Lisa for the test") then
		local spell = captureSpell("data-otservbr-global/scripts/spells/monster/lisa_summon.lua")
		local ok, err = pcall(spell.onCastSpell, lisa, nil)
		t.check(ok, "Lisa's summon spell runs" .. (ok and "" or (": " .. tostring(err))))
		local n = summonsNamed(lisa, "Glooth Anemone")
		t.check(n == 4, string.format("Lisa summons four Glooth Anemones (%d), as TibiaWiki says", n))
		removeWithSummons(lisa)
	end

	-- 4. the unused spells
	for _, case in ipairs({
		{ master = "Thalas", file = "thalas_summon.lua", name = "Slime", count = 8 },
		{ master = "Chizzoron the Distorter", file = "chizzoron_the_distorter_summon.lua", name = "Lizard Dragon Priest", count = 2 },
		{ master = "Killer Rabbit", file = "killer_rabbit_summon.lua", name = "Killer Rabbit", count = 2 },
	}) do
		local master = Game.createMonster(case.master, ROOM, false, true)
		if t.check(master ~= nil, "a " .. case.master .. " for the test") then
			local spell = captureSpell("data-otservbr-global/scripts/spells/monster/" .. case.file)
			local ok, err = pcall(spell.onCastSpell, master, nil)
			local n = summonsNamed(master, case.name)
			t.check(ok and n == case.count, string.format("%s's spell summons %d %s (%d)%s", case.master, case.count, case.name, n, ok and "" or (": " .. tostring(err))))
			removeWithSummons(master)
		end
	end

	-- 5. shared health
	local rat = Game.createMonster("Rat", ROOM, false, true)
	if t.check(rat ~= nil, "a rat for the event check") then
		t.check(rat:registerEvent("SharedLife") == true, 'the event "SharedLife" exists')
		t.check(rat:registerEvent("sharedLife") ~= true, 'the event "sharedLife" does not (the old name)')
		local f = io.open("data/libs/functions/functions.lua", "r")
		local text = f and f:read("*a") or ""
		if f then
			f:close()
		end
		t.check(text:find('registerEvent("SharedLife")', 1, true) ~= nil and not text:find('registerEvent("sharedLife")', 1, true), "placeSpawnRandom registers SharedLife")
		rat:remove()
	end

	t.after(1000, function(t)
		t.check(sparkSpawnCount == 1, string.format("the killed spark is counted for the next respawn (%s)", tostring(sparkSpawnCount)))
		for _, spark in ipairs(made) do
			local m = Monster(spark:getId())
			if m then
				m:remove()
			end
		end
		rawset(_G, "sparkSpawnCount", oldCount)
		rawset(_G, "areaDevourer6", oldEvent)
		local left, names = 0, {}
		for _, creature in ipairs(Game.getSpectators(ROOM, false, false, 12, 12, 12, 12)) do
			if creature:isMonster() and not present[creature:getId()] then
				left = left + 1
				names[#names + 1] = creature:getName()
			end
		end
		t.check(left == 0, string.format("nothing the test made is left in the room (%d%s)", left, left > 0 and (": " .. table.concat(names, ", ")) or ""))
		t.done()
	end)
end
