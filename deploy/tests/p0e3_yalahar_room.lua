-- P0-E known-bug sweep, part 3: In Service of Yalahar's reward room and the Magician Quarter's demon caves
-- (deploy/quest-chats/batches/P0-E.md; audit item Q2-027). Bot Tester 1:
--   1. the reward room's 23 squares have the 15.11 layout tibiaot_map_fixes.lua sets at startup (the room two squares
--      longer, the fourth chest at 32776,31210,7 with unique id 30091, the end decoration and the wall moved south);
--      north to south the chests are 3088 armor, 3090 leg piece, 3089 mask, 30091 footwraps
--   2. a path leads from inside the room's door to the square beside the new chest
--   3. the demon caves (scripts/movements/teleport/yalahar_demon.lua): with an elemental soil on the altar the bot walks
--      into each magic forcefield and comes out in the cave, and the soil is gone; without one he is pushed back. One
--      visit every 1.5 seconds (the engine allows about 10 teleports a second per creature) and back home within the
--      same tick, so the demons and hellspawns get no turn
--   4. the new chest through its own handler (in_service_of_yalahar/actions_reward.lua, the real chest item from the
--      map; the engine finds an item's action by the same unique id attribute whether the map or Lua set it,
--      Actions::getAction): at Palimuth's reward step (questline 53) a pair of Yalahari Footwraps, questline 54, mission
--      10 at 5 (the Quest Log's last step); a second use: "The chest is empty."
-- Puts the bot back: place, both storages, the footwraps (also from a fallback timer).
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 30 p0e3_yalahar_room
local ROOM = {
	{ 32775, 31209, { 4515, 1356 } },
	{ 32775, 31210, { 4515, 5009, 2024 } },
	{ 32775, 31211, { 4515, 5009 } },
	{ 32775, 31212, { 4515, 5009 } },
	{ 32776, 31209, { 926 } },
	{ 32776, 31210, { 926, 2472 } },
	{ 32776, 31211, { 926, 8837 } },
	{ 32776, 31212, { 931, 1357 } },
	{ 32777, 31210, { 923 } },
	{ 32777, 31211, { 923 } },
	{ 32777, 31212, { 925, 1357 } },
	{ 32778, 31210, { 923 } },
	{ 32778, 31211, { 923 } },
	{ 32778, 31212, { 925, 1357 } },
	{ 32779, 31210, { 923 } },
	{ 32779, 31211, { 923 } },
	{ 32779, 31212, { 925, 1357 } },
	{ 32780, 31210, { 923, 1356 } },
	{ 32780, 31211, { 923, 1356 } },
	{ 32780, 31212, { 925, 5010, 8400 } },
	{ 32781, 31210, { 923 } },
	{ 32781, 31211, { 923 } },
	{ 32781, 31212, { 935 } },
}
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local CHEST, NEW_CHEST, BESIDE, FOOTWRAPS = 2472, Position(32776, 31210, 7), Position(32777, 31210, 7), 50289
local SOIL = 940 -- natural soil
local CAVES = {
	{ name = "west forcefield (aid 4244)", before = Position(32856, 31055, 9), dir = DIRECTION_SOUTH, altar = Position(32859, 31056, 9), dest = Position(32860, 31061, 9), push = Position(32856, 31054, 9) },
	{ name = "east forcefield (aid 4245)", before = Position(32893, 31047, 9), dir = DIRECTION_NORTH, altar = Position(32894, 31044, 9), dest = Position(32888, 31044, 9), push = Position(32895, 31046, 9) },
}

local function sortedIds(tile)
	local ids = {}
	local ground = tile:getGround()
	if ground then
		ids[#ids + 1] = ground:getId()
	end
	for _, item in ipairs(tile:getItems() or {}) do
		ids[#ids + 1] = item:getId()
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

return function(t)
	-- 1. the room
	local wrong = {}
	for _, square in ipairs(ROOM) do
		local tile = Tile(Position(square[1], square[2], 7))
		local want = { unpack(square[3]) }
		table.sort(want)
		if not tile or sortedIds(tile) ~= table.concat(want, ",") then
			wrong[#wrong + 1] = string.format("%d,%d (%s)", square[1], square[2], tile and sortedIds(tile) or "no tile")
		end
	end
	t.check(#wrong == 0, string.format("the reward room's 23 squares have the 15.11 layout%s", #wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))
	local chests = {}
	for _, y in ipairs({ 31204, 31206, 31208, 31210 }) do
		local chest = Tile(Position(32776, y, 7)):getItemById(CHEST)
		chests[#chests + 1] = chest and chest:getUniqueId() or 0
	end
	t.check(table.concat(chests, ",") == "3088,3090,3089,30091", "north to south: armor (3088), leg piece (3090), mask (3089), footwraps (30091): " .. table.concat(chests, ","))

	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local S = Storage.Quest.U8_4.InServiceOfYalahar
	local saved = { questline = bot:getStorageValue(S.Questline), mission10 = bot:getStorageValue(S.Mission10), footwraps = bot:getItemCount(FOOTWRAPS) }
	local function goHome()
		local b = Player(botId)
		if b and b:getPosition() ~= home then
			b:teleportTo(home)
		end
		return b and b:getPosition() == home
	end
	local function restore()
		local b = Player(botId)
		if not b then
			return
		end
		local now = b:getItemCount(FOOTWRAPS)
		if now > saved.footwraps then
			b:removeItem(FOOTWRAPS, now - saved.footwraps)
		end
		b:setStorageValue(S.Questline, saved.questline)
		b:setStorageValue(S.Mission10, saved.mission10)
		if saved.questline < 1 then
			AFT.forgetTracker(b, "In Service of Yalahar") -- the Quest Log tracker took the quest when it started
		end
		goHome()
	end
	addEvent(restore, 25000) -- fallback

	-- 2. the path
	local door = Position(32779, 31205, 7) -- inside the east door (32780,31205)
	bot:teleportTo(door)
	local path = bot:getPosition() == door and bot:getPathTo(BESIDE, 0, 0, true, true, 20)
	goHome()
	t.check(path and #path > 0, string.format("a path leads from the room's door (32779,31205) to the square beside the new chest (%d steps)", path and #path or 0))

	-- 3. the demon caves: one visit every 1.5 s
	local steps = {}
	for _, cave in ipairs(CAVES) do
		for _, withSoil in ipairs({ true, false }) do
			steps[#steps + 1] = { cave = cave, withSoil = withSoil }
		end
	end
	for i, step in ipairs(steps) do
		t.after(1500 * i, function(t)
			local b = Player(botId)
			if not b then
				return t.check(false, step.cave.name .. ": the bot is online")
			end
			local c = step.cave
			if step.withSoil then
				Game.createItem(SOIL, 1, c.altar)
			end
			b:teleportTo(c.before)
			local stood = b:getPosition() == c.before
			b:move(c.dir)
			local ended = b:getPosition()
			local soilLeft = Tile(c.altar):getItemCountById(SOIL)
			local back = goHome()
			if step.withSoil then
				t.check(stood and ended == c.dest and soilLeft == 0, string.format("%s: with a soil on the altar the bot enters the cave (%s, soil left %d)", c.name, ended:toString(), soilLeft))
			else
				t.check(stood and ended == c.push, string.format("%s: without a soil the bot is pushed back (%s)", c.name, ended:toString()))
			end
			t.check(back, string.format("%s: the bot is home again", c.name))
		end)
	end

	-- 4. the new chest
	t.after(1500 * (#steps + 1), function(t)
		local b = Player(botId)
		if not t.check(b ~= nil, "the bot is online for the chest") then
			return t.done()
		end
		local ok, err = pcall(function()
			local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_reward.lua")
			local chest = Tile(NEW_CHEST):getItemById(CHEST)
			local said = {}
			local real = rawget(Player, "sendTextMessage")
			rawset(Player, "sendTextMessage", function(self, kind, text, ...)
				if self:getId() == botId then
					said[#said + 1] = text
				end
				return real(self, kind, text, ...)
			end)
			b:setStorageValue(S.Questline, 53)
			local first = pcall(handlers[1].onUse, b, chest, chest:getPosition(), nil, chest:getPosition(), false)
			local firstSaid = table.concat(said, " | ")
			said = {}
			local second = pcall(handlers[1].onUse, b, chest, chest:getPosition(), nil, chest:getPosition(), false)
			rawset(Player, "sendTextMessage", real)
			t.check(first and b:getItemCount(FOOTWRAPS) == saved.footwraps + 1 and firstSaid:find("^You have found a pair of yalahari footwraps%.") ~= nil, string.format("the new chest gives a pair of Yalahari Footwraps, the find message first (\"%s\")", firstSaid))
			t.check(b:getStorageValue(S.Questline) == 54 and b:getStorageValue(S.Mission10) == 5, string.format("questline 54, mission 10 at 5 (%d, %d)", b:getStorageValue(S.Questline), b:getStorageValue(S.Mission10)))
			t.check(second and said[#said] == "The chest is empty." and b:getItemCount(FOOTWRAPS) == saved.footwraps + 1, "a second use: \"" .. tostring(said[#said]) .. "\", nothing more")
		end)
		restore()
		t.check(ok, "the chest checks ran" .. (ok and "" or (": " .. tostring(err))))
		t.check(b:getItemCount(FOOTWRAPS) == saved.footwraps and b:getStorageValue(S.Questline) == saved.questline and b:getStorageValue(S.Mission10) == saved.mission10 and b:getPosition() == home, "the bot is as before (place, footwraps, both storages)")
		t.done()
	end)
end
