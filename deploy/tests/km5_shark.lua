-- A Shark in Need, Ninev's mission of the Kilmaresh Quest (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_shark.lua). Bot Tester 1 walks the mission end to end:
--   * Ninev's greeting, farewell and plain topics as CipSoft wrote them (TibiaWiki BR), her temple services kept;
--   * "shark", a "no", the "yes"; "help"/"mission" and their "no"/"yes" with and without the cure;
--   * the book's recipe and the ashes' box with balm while the mission runs, once each while one is carried;
--   * the Ritual Scissors on a real sheep made far from the bot (the catch and the sheep running off, chances forced);
--   * the wool worked into the balm; the report with full bags and with room; nothing after the mission;
--   * the Quest Log at every step.
-- The bot never goes where monsters are: Ninev comes to it, and the far handlers are called with it. Everything is put
-- back (storages, items, the creatures made, position). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 200 km5_shark
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the mission's key, ids and places: the old code's run, without
-- lib/quests/kilmaresh_shark.lua, must fail in its steps, not when the test loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local SK = K.Shark or {}
local RK = K.Rituals or {}
-- (Midnight Rituals' step too: the sarcophagus serves that mission first)
local S = { Mission = SK.Mission or 46948, Questline = K.Questline, Rituals = RK.Mission or 46940 }
local KEYS = { S.Mission, S.Questline, S.Rituals }
local ITEM = { RECIPE = 31720, WOOL = 31725, BALM = 31726, WATERPROOF = 31634, FIGURINE = 31911, SCISSORS = 31327 }
local ITEMS = {}
for _, id in pairs(ITEM) do
	ITEMS[#ITEMS + 1] = id
end
local NPCS = { ["Ninev"] = Position(33871, 31528, 7) }
local BOOK = Position(33853, 31432, 9)
local BOOK_UID = 57549
local ASHES = Position(33878, 31439, 7)
local SARCOPHAGUS = Position(33872, 31446, 8)
local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/059_kilmaresh_quest.lua")
local MISSION_NAME = "A Shark in Need"
local FOUND_RECIPE, FOUND_BALM = "You have found a recipe.", "You have found a box with balm." -- (ours)

-- CipSoft's lines as the new code has them (KilmareshLines, generated); a placeholder when they are missing (the old code)
local function L(key, index)
	local lines = KilmareshLines and KilmareshLines.ninev and KilmareshLines.ninev[key]
	if not lines then
		return "(no line ninev." .. key .. ")"
	end
	if index == "all" then
		return lines
	end
	return lines[index == "last" and #lines or (index or 1)]
end
local function topic(word)
	local topics = KilmareshLines and KilmareshLines.ninev and KilmareshLines.ninev.topics or {}
	for _, tp in ipairs(topics) do
		for _, w in ipairs(tp.words) do
			if w == word then
				return tp.lines[1]
			end
		end
	end
	return "(no topic " .. word .. ")"
end
local function request()
	local line = L("accepted")
	return line:match("(What I need is.-%.)") or line
end
local function saysAll(lines)
	if type(lines) ~= "table" then
		lines = { lines }
	end
	return function(answers)
		local text = table.concat(answers, " ")
		for _, line in ipairs(lines) do
			if not text:find(line, 1, true) then
				return false, "missing: " .. line:sub(1, 60) .. " | got: " .. text:sub(1, 140)
			end
		end
		return true, text:sub(1, 140)
	end
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local spot = KM.quietSpot(Position(32369, 32241, 7))
	if not t.check(spot ~= nil, "a quiet square for the talks") then
		return t.done()
	end

	local saved, savedItems = nil, {}
	local testBag = nil
	local bookUse, ashesUse, woolUse, scissorsUse, sarcophagusUse
	local heard = {}
	local stubbed, realAddItemEx = false, nil
	local monsters = {}

	local function home(b)
		b:teleportTo(spot)
		b:addHealth(b:getMaxHealth())
		return b:getPosition() == spot
	end
	local function log(b)
		return KM.questLog(b, CATALOG, MISSION_NAME)
	end
	local function count(b, itemId)
		return b:getItemCount(itemId)
	end
	local function heardOf(text)
		local n = 0
		for _, h in ipairs(heard) do
			if h == text then
				n = n + 1
			end
		end
		return n
	end
	local function refuseItems(onlyId)
		if stubbed then
			return
		end
		local method = Player.addItemEx
		realAddItemEx, stubbed = rawget(Player, "addItemEx"), true
		rawset(Player, "addItemEx", function(self, item, ...)
			local ok, refuse = pcall(function()
				return self:getId() == botId and (onlyId == nil or item:getId() == onlyId)
			end)
			if ok and refuse then
				return RETURNVALUE_NOTENOUGHCAPACITY
			end
			return method(self, item, ...)
		end)
	end
	local function refuseNoMore()
		if stubbed then
			rawset(Player, "addItemEx", realAddItemEx)
			stubbed = false
		end
	end
	local function withRandom(value, fn)
		local real = math.random
		math.random = function()
			return value
		end
		local ok, err = pcall(fn)
		math.random = real
		if not ok then
			t.log("withRandom: " .. tostring(err))
		end
	end
	local function captureOr(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
	end
	local function call(handler, method, ...)
		if not handler or type(handler[method]) ~= "function" then
			return false
		end
		local ok, result = pcall(handler[method], ...)
		if not ok then
			t.log(method .. ": " .. tostring(result))
			return false
		end
		return result
	end
	local function removeQuietly(item)
		if item then
			pcall(function()
				item:remove()
			end)
		end
	end
	local function giveTest(id, n)
		local item = Game.createItem(id, n or 1)
		if item and testBag and testBag:addItemEx(item) == RETURNVALUE_NOERROR then
			return item
		end
		removeQuietly(item)
		return nil
	end
	local function takeBack(b, itemId, n)
		if n and n > 0 then
			b:removeItem(itemId, n)
		end
	end
	local function topItem(pos)
		local tile = Tile(pos)
		local items = tile and tile:getItems() or {}
		return items[1] or (tile and tile:getGround())
	end
	-- a creature made for the test far from the bot (removed by finish)
	local function make(name)
		local place = KM.freeNear(Position(33745, 31520, 7), 6)
		local m = place and Game.createMonster(name, place, false, true)
		if m then
			monsters[#monsters + 1] = m:getId()
		end
		return m, place
	end
	-- the parts of the salve with a step's own handlers
	local function useBook(b)
		return call(bookUse, "onUse", b, QW.itemByUid(BOOK, BOOK_UID) or topItem(BOOK), BOOK, nil, BOOK, false)
	end
	local function useAshes(b)
		return call(ashesUse, "onUse", b, topItem(ASHES), ASHES, nil, ASHES, false)
	end
	local function useSarcophagus(b)
		return call(sarcophagusUse, "onUse", b, topItem(SARCOPHAGUS), SARCOPHAGUS, nil, SARCOPHAGUS, false)
	end

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, b)
			local main = b:getSlotItem(CONST_SLOT_BACKPACK)
			if not main or main:getEmptySlots(false) < 3 then
				error("Bot Tester 1's backpack needs 3 free places")
			end
			saved = KM.saveStorages(b, KEYS)
			for _, itemId in ipairs(ITEMS) do
				savedItems[itemId] = b:getItemCount(itemId)
			end
			testBag = Game.createItem(2854, 1)
			t.check(testBag ~= nil and b:addItemEx(testBag, false) == RETURNVALUE_NOERROR, "an empty backpack for the test in the bot's")
			for _, key in ipairs(KEYS) do
				b:setStorageValue(key, -1)
			end
			local base = "data-otservbr-global/scripts/quests/kilmaresh_quest/"
			local shark = captureOr(base .. "actions_shark.lua")
			local bookBySquare = false
			for _, o in ipairs(shark) do
				for _, c in ipairs(o.calls) do
					if c[1] == "uid" and c[2] == BOOK_UID then
						bookUse = o
					elseif c[1] == "position" and c[2] == BOOK then
						bookBySquare = true
					elseif c[1] == "position" and c[2] == ASHES then
						ashesUse = o
					elseif c[1] == "id" and c[2] == ITEM.WOOL then
						woolUse = o
					end
				end
			end
			scissorsUse = KM.captured(captureOr(base .. "actions_scissorsfun.lua"), "Action", "id", ITEM.SCISSORS)
			sarcophagusUse = KM.captured(captureOr(base .. "actions_scissors.lua"), "Action", "position", nil)
			t.check(bookUse ~= nil and ashesUse ~= nil and woolUse ~= nil and scissorsUse ~= nil and sarcophagusUse ~= nil, "the book's, the ashes', the wool's and the scissors' scripts are there")
			-- (on a square that has a position Action, Canary finds no Action for the items a player standing there
			-- carries: their potions, runes and food would do nothing)
			local book = QW.itemByUid(BOOK, BOOK_UID)
			t.check(not bookBySquare and book ~= nil and book:getId() == 2824, "the book's Action goes by the book's unique id (startup), not by its square: " .. tostring(book and book:getId()))
			-- (what the map's ashes hold, for the record: they are a container)
			pcall(function()
				local tile = Tile(ASHES)
				local ashes = tile and tile:getItemById(21818)
				local inside = {}
				local container = ashes and Container(ashes.uid)
				for _, it in ipairs(container and container:getItems() or {}) do
					inside[#inside + 1] = it:getId()
				end
				t.log("the ashes at " .. ASHES.x .. "," .. ASHES.y .. "," .. ASHES.z .. ": " .. tostring(ashes ~= nil) .. ", holding " .. (#inside > 0 and table.concat(inside, ",") or "nothing"))
			end)
			heard = KM.listen(b)
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ before the mission: CipSoft's greeting and topics, the services
			{ npc = "Ninev", say = "hi", expect = L("greet") },
			{ npc = "Ninev", say = "help", expect = false },
			{ npc = "Ninev", say = "job", expect = topic("job") },
			{ npc = "Ninev", say = "empress", expect = topic("the empress") },
			{ npc = "Ninev", say = "sphinx", expect = topic("sphinxes") },
			{ npc = "Ninev", say = "heal", expect = "You aren't looking that bad" },
			{
				label = "the book and the ashes before the mission",
				act = function(t, b)
					t.check(useBook(b) == false and useAshes(b) == false and count(b, ITEM.RECIPE) == savedItems[ITEM.RECIPE] and count(b, ITEM.BALM) == savedItems[ITEM.BALM], "nothing from the book or the ashes before the mission (they stay what they were)")
					t.check(useSarcophagus(b) == false and count(b, ITEM.SCISSORS) == savedItems[ITEM.SCISSORS], "no scissors from the sarcophagus before the mission (Midnight Rituals not running either)")
					t.check(log(b) == nil, "the Quest Log: no mission yet")
				end,
			},
			{ npc = "Ninev", say = "shark", expect = saysAll(L("shark", "all")) },
			{ npc = "Ninev", say = "no", expect = false },
			{ npc = "Ninev", say = "yes", expect = false },
			{
				label = "nothing taken without a yes",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) < 1, "a 'no' takes nothing")
				end,
			},
			{ npc = "Ninev", say = "shark", expect = L("shark") },
			{ npc = "Ninev", say = "yes", expect = L("accepted") },
			{
				label = "the mission taken",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 1 and b:getStorageValue(S.Questline) == 1, "step 1 and the Kilmaresh entry in the Quest Log")
					local text = log(b)
					t.check(text ~= nil and text:find("healing salve", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Ninev", say = "help", expect = L("cureAsk") },
			{ npc = "Ninev", say = "no", expect = L("hurry") },
			{ npc = "Ninev", say = "mission", expect = L("cureAsk") },
			{ npc = "Ninev", say = "yes", expect = request() },
			{ npc = "Ninev", say = "shark", expect = request() },
			-- ------------------------------------------------ the parts of the salve
			{
				label = "the recipe and the box with balm",
				act = function(t, b)
					local recipes, boxes = count(b, ITEM.RECIPE), count(b, ITEM.BALM)
					t.check(useBook(b) == true and count(b, ITEM.RECIPE) == recipes + 1 and heardOf(FOUND_RECIPE) == 1, "the book gives the recipe")
					t.check(useBook(b) == false and count(b, ITEM.RECIPE) == recipes + 1, "no second recipe while one is carried")
					t.check(useAshes(b) == true and count(b, ITEM.BALM) == boxes + 1 and heardOf(FOUND_BALM) == 1, "the ashes give a box with balm")
					t.check(useAshes(b) == false and count(b, ITEM.BALM) == boxes + 1, "no second box while one is carried")
					takeBack(b, ITEM.RECIPE, 1)
					local scissors = count(b, ITEM.SCISSORS)
					t.check(useSarcophagus(b) == true and count(b, ITEM.SCISSORS) == scissors + 1 and heardOf("You have found a ritual scissors.") == 1, "the sarcophagus gives the Ritual Scissors during this mission too")
					t.check(useSarcophagus(b) == true and count(b, ITEM.SCISSORS) == scissors + 1 and heardOf("It is empty.") == 1, "no second pair while one is carried")
					takeBack(b, ITEM.SCISSORS, 1)
				end,
			},
			{
				label = "the greasy wool",
				act = function(t, b)
					local scissors = giveTest(ITEM.SCISSORS)
					local sheep, place = make("Sheep")
					local sheepId = sheep and sheep:getId()
					t.check(scissors ~= nil and sheep ~= nil, "the Ritual Scissors, and a sheep far from the bot")
					local wool = count(b, ITEM.WOOL)
					withRandom(1, function()
						call(scissorsUse, "onUse", b, scissors, b:getPosition(), sheep, place, false)
					end)
					t.check(count(b, ITEM.WOOL) == wool + 1 and sheepId ~= nil and Creature(sheepId) ~= nil, "a lock of greasy wool, the sheep still there")
					withRandom(100, function()
						call(scissorsUse, "onUse", b, scissors, b:getPosition(), sheep, place, false)
					end)
					t.check(count(b, ITEM.WOOL) == wool + 1 and sheepId ~= nil and Creature(sheepId) == nil, "it fails: no wool, and the sheep runs off")
					local rat = make("Rat")
					local result
					withRandom(1, function()
						result = call(scissorsUse, "onUse", b, scissors, b:getPosition(), rat, place, false)
					end)
					t.check(rat ~= nil and result == false and count(b, ITEM.WOOL) == wool + 1, "a rat gives no wool")
				end,
			},
			{
				label = "the wool worked into the balm",
				act = function(t, b)
					local wool = b:getItemById(ITEM.WOOL, true)
					local recipe = giveTest(ITEM.RECIPE)
					t.check(call(woolUse, "onUse", b, wool, b:getPosition(), recipe, b:getPosition(), false) == false, "the wool on something else does nothing")
					local box = b:getItemById(ITEM.BALM, true)
					local wools, boxes, done = count(b, ITEM.WOOL), count(b, ITEM.BALM), count(b, ITEM.WATERPROOF)
					t.check(call(woolUse, "onUse", b, wool, b:getPosition(), box, b:getPosition(), false) == true, "the wool on the box with balm")
					t.check(count(b, ITEM.WOOL) == wools - 1 and count(b, ITEM.BALM) == boxes - 1 and count(b, ITEM.WATERPROOF) == done + 1, "a box with waterproof balm; one wool used")
					t.check(useAshes(b) == false, "no box from the ashes while the waterproof one is carried")
					takeBack(b, ITEM.RECIPE, 1)
					refuseItems(ITEM.FIGURINE)
				end,
			},
			-- ------------------------------------------------ the report
			{ npc = "Ninev", say = "mission", expect = L("cureAsk") },
			{ npc = "Ninev", say = "yes", expect = false },
			{
				label = "the figurine waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(b:getStorageValue(S.Mission) == 1 and count(b, ITEM.WATERPROOF) == savedItems[ITEM.WATERPROOF] + 1 and count(b, ITEM.FIGURINE) == savedItems[ITEM.FIGURINE], "full bags: no figurine, the balm kept (step 1)")
				end,
			},
			{ npc = "Ninev", say = "help", expect = L("cureAsk") },
			{ npc = "Ninev", say = "yes", expect = L("reward") },
			{
				label = "the Golden Sea Horse Figurine",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 2 and count(b, ITEM.FIGURINE) == savedItems[ITEM.FIGURINE] + 1 and count(b, ITEM.WATERPROOF) == savedItems[ITEM.WATERPROOF], "the figurine, the balm taken (step 2)")
					local text, done = log(b)
					t.check(done and text ~= nil and text:find("Golden Sea Horse Figurine", 1, true) ~= nil, "the Quest Log: completed: " .. tostring(text))
					t.check(useBook(b) == false and useAshes(b) == false, "after the mission the book and the ashes give nothing")
					t.check(useSarcophagus(b) == false, "after the mission the sarcophagus gives no scissors")
					local scissors = b:getItemById(ITEM.SCISSORS, true)
					local sheep, place = make("Sheep")
					local wool, result = count(b, ITEM.WOOL), nil
					withRandom(1, function()
						result = call(scissorsUse, "onUse", b, scissors, b:getPosition(), sheep, place, false)
					end)
					t.check(result == false and count(b, ITEM.WOOL) == wool, "after the mission a sheep gives no wool")
					takeBack(b, ITEM.FIGURINE, 1)
				end,
			},
			{ npc = "Ninev", say = "shark", expect = false },
			{ npc = "Ninev", say = "mission", expect = false },
			{ npc = "Ninev", say = "yes", expect = false },
			-- ------------------------------------------------ the temple's services, her farewell
			{ npc = "Ninev", say = "twist of fate", expect = "This is a special blessing" },
			{ npc = "Ninev", say = "no", expect = "Fine. You are free to decline my offer." },
			{ npc = "Ninev", say = "bye", expect = L("farewell") },
		},
		finish = function(t, b)
			KM.stopListening()
			refuseNoMore()
			for _, id in ipairs(monsters) do
				local m = Creature(id)
				if m then
					m:remove()
				end
			end
			for itemId, n in pairs(savedItems) do
				local extra = b:getItemCount(itemId) - n
				if extra > 0 then
					b:removeItem(itemId, extra)
				end
			end
			removeQuietly(testBag)
			KM.restoreStorages(b, saved)
			home(b)
		end,
	})
end
