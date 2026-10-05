-- run.ps1 -Seconds 20 p0e2_shargon
-- P0-E2 (2026-10-05), Part B finding (26a): Death Priest Shargon (scripts/creaturescripts/monster/
-- shargon_growth_check.lua), in his room (33477-33497, 32101-32121, 9), no bot needed:
-- 1. He carries ShargonGrowthCheck, summons only Lesser Death Minions, his minions carry ShargonMinionEvolve, the
--    Death Reaper exists (3900 health, 0 experience).
-- 2. A Magic Wall on the floor of his room: at his think he vanishes and 20-30 Death Reapers fill the room.
-- 3. A Sudden Death rune cast in his room (the rune calls onForbiddenRune: checked in its file) does the same; one cast
--    outside does nothing.
-- 4. A Lesser Death Minion left 30 seconds becomes a Greater one (his summon still), then a Superior one, whose energy
--    goes into him: +60,000 health and "Shargon absorbs necromantic energy to regenerate!".
-- Puts back: removes every creature and wall it made in the room.
local S = DeathPriestShargon
local SPAWN = Position(33487, 32108, 9)
local WALL = Position(33490, 32112, 9)

local function inRoom(name)
	local found = {}
	for _, c in ipairs(Game.getSpectators(Position(33487, 32111, 9), false, false, 10, 10, 10, 10)) do
		if c:isMonster() and c:getName() == name and S.inRoom(c:getPosition()) then
			found[#found + 1] = c
		end
	end
	return found
end

local NAMES = { "Death Priest Shargon", "Death Reaper", "Lesser Death Minion", "Greater Death Minion", "Superior Death Minion" }

return function(t)
	if not t.check(S ~= nil, "DeathPriestShargon is loaded") then
		return t.done()
	end
	for _, name in ipairs(NAMES) do
		if #inRoom(name) > 0 then
			t.check(false, "his room is empty (a fight is going on: " .. name .. ")")
			return t.done()
		end
	end
	local handlers = t.capture("data-otservbr-global/scripts/creaturescripts/monster/shargon_growth_check.lua")
	local growthCheck, minionEvolve = handlers[1], handlers[2]
	local finished = false
	local said = {}
	local realSay = rawget(Creature, "say")

	local function clearRoom()
		for _, name in ipairs(NAMES) do
			for _, c in ipairs(inRoom(name)) do
				c:remove()
			end
		end
		local tile = Tile(WALL)
		for _ = 1, 5 do
			local wall = tile and tile:getItemById(2128)
			if not wall then
				break
			end
			wall:remove()
		end
	end

	local function finish()
		if finished then
			return
		end
		finished = true
		rawset(Creature, "say", realSay)
		clearRoom()
		local left = 0
		for _, name in ipairs(NAMES) do
			left = left + #inRoom(name)
		end
		t.check(left == 0 and not Tile(WALL):getItemById(2128), "the room is empty again")
		t.done()
	end

	local function step(ms, fn)
		t.after(ms, function(t)
			if finished then
				return
			end
			local ok, err = pcall(fn)
			if not ok then
				t.check(false, "no Lua error: " .. tostring(err))
				finish()
			end
		end)
	end

	local shargon
	local ok, err = pcall(function()
		local reaper = MonsterType("Death Reaper")
		t.check(reaper ~= nil and reaper:maxHealth() == 3900 and reaper:experience() == 0, "the Death Reaper exists: 3900 health, 0 experience")
		local summons = {}
		for _, s in ipairs(MonsterType("Death Priest Shargon"):getSummonList()) do
			summons[#summons + 1] = s.name
		end
		t.check(#summons == 1 and summons[1]:lower() == "lesser death minion", "he summons Lesser Death Minions only (" .. table.concat(summons, ", ") .. ")")
		shargon = Game.createMonster("Death Priest Shargon", SPAWN, true, true)
		if not t.check(shargon ~= nil and table.contains(shargon:getEvents(CREATURE_EVENT_THINK), "ShargonGrowthCheck"), "Shargon in his room, with ShargonGrowthCheck") then
			error("no Shargon")
		end
		t.check(not S.trapped(), "no trap on the floor")
		growthCheck.onThink(shargon)
		Game.createItem(2128, 1, WALL)
		t.check(S.trapped(), "a Magic Wall on the floor of his room is a trap")
		rawset(Creature, "say", function(self, text, ...)
			if self:isMonster() and self:getName() == "Death Priest Shargon" then
				said[#said + 1] = text
			end
			return realSay(self, text, ...)
		end)
		growthCheck.onThink(shargon)
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
		return finish()
	end
	step(500, function()
		local reapers = #inRoom("Death Reaper")
		t.check(#inRoom("Death Priest Shargon") == 0 and reapers >= 20 and reapers <= 30 and said[1] == S.LINE, string.format("he vanished (\"%s\") and %d Death Reapers came", tostring(said[1]), reapers))
		clearRoom()
		said = {}
		-- 3. the Sudden Death rune
		local file = io.open("data/scripts/runes/sudden_death.lua", "r")
		local text = file and file:read("*a") or ""
		if file then
			file:close()
		end
		t.check(text:find("DeathPriestShargon.onForbiddenRune(creature)", 1, true) ~= nil, "the Sudden Death rune calls onForbiddenRune")
		shargon = Game.createMonster("Death Priest Shargon", SPAWN, true, true)
		local outside = { getPosition = function()
			return Position(33487, 32130, 9)
		end }
		local inside = { getPosition = function()
			return Position(33487, 32114, 9)
		end }
		t.check(not S.onForbiddenRune(outside), "a Sudden Death rune cast outside his room does nothing")
		t.check(S.onForbiddenRune(inside), "one cast in his room: he vanishes")
	end)
	step(1000, function()
		local reapers = #inRoom("Death Reaper")
		t.check(#inRoom("Death Priest Shargon") == 0 and reapers >= 20 and reapers <= 30, string.format("after the rune: no Shargon, %d Death Reapers", reapers))
		clearRoom()
		said = {}
		-- 4. the minions
		shargon = Game.createMonster("Death Priest Shargon", SPAWN, true, true)
		local minion = Game.createMonster("Lesser Death Minion", Position(SPAWN.x + 2, SPAWN.y, SPAWN.z), true, true)
		if not t.check(minion ~= nil and table.contains(minion:getEvents(CREATURE_EVENT_THINK), "ShargonMinionEvolve"), "a Lesser Death Minion carries ShargonMinionEvolve") then
			error("no minion")
		end
		minion:setMaster(shargon)
		minionEvolve.onThink(minion)
		minionEvolve.onThink(minion)
		t.check(#inRoom("Lesser Death Minion") == 1, "a young minion stays as it is")
		S.born[minion:getId()] = os.time() - S.STAGE_SECONDS
		minionEvolve.onThink(minion)
	end)
	step(1500, function()
		local greater = inRoom("Greater Death Minion")
		t.check(#inRoom("Lesser Death Minion") == 0 and #greater == 1 and greater[1]:getMaster() and greater[1]:getMaster():getId() == shargon:getId(), "30 seconds old: it is a Greater Death Minion, still his summon")
		if greater[1] then
			minionEvolve.onThink(greater[1])
			S.born[greater[1]:getId()] = os.time() - S.STAGE_SECONDS
			minionEvolve.onThink(greater[1])
		end
	end)
	step(2000, function()
		local superior = inRoom("Superior Death Minion")
		t.check(#inRoom("Greater Death Minion") == 0 and #superior == 1, "then a Superior Death Minion")
		shargon:addHealth(4000 - shargon:getHealth())
		if superior[1] then
			minionEvolve.onThink(superior[1])
			S.born[superior[1]:getId()] = os.time() - S.STAGE_SECONDS
			minionEvolve.onThink(superior[1])
		end
	end)
	step(2500, function()
		t.check(#inRoom("Superior Death Minion") == 0 and shargon:getHealth() == 4000 + S.HEAL and said[#said] == S.ABSORB_LINE, string.format("its energy goes into him: %d health (4000 + %d), \"%s\"", shargon:getHealth(), S.HEAL, tostring(said[#said])))
		finish()
	end)
end
