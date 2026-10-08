-- Aspiring Oracle, Taya's mission of the Kilmaresh Quest (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_oracle.lua). Bot Tester 1 walks the mission end to end:
--   * Taya (new: her spawn, her look) and Narsai in CipSoft's lines: "oracle", a "no", the "yes"; Narsai's three answers;
--   * the frame from the floating cask in the Salt Caves (its unique id) and the gem from the sarcophagus put in the
--     Krailos Ruins at startup (its action id on both halves), once each while a part or the Eye is carried;
--   * the gem used on the frame (the client's "use with"): the Eye of Suon and its message; the wine and the parchment
--     (full bags: neither, the wine taken back);
--   * the sacrifices, the wine used as the client can (a plain use, lesson L66; the bot's position answered for the
--     call): where none of the seven stands, three squares off, beside a statue without the Eye worn, beside each of the
--     seven with it (Kematef's from two squares off), one twice, the wine lost and given again, gone after the seventh;
--   * Taya without the Eye, then with it; Enusat the Onyx Wing (his type, his death event; a real death by no one counts
--     for nobody; the kill goes by his damage map: no one, a monster, the bot's summon for the bot);
--   * the reward: the three parts of the Sun Mosaic, all or none; the Quest Log at every step; the farewells.
-- The bot never goes where monsters are: the NPCs come to it, the far handlers are called with it, and the creatures
-- made stay far from it. Everything is put back (storages, items, the necklace slot, the creatures and the corpse
-- made, position). km6b_wine_setup uses the wine through GOD's real client. Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 260 km6_oracle
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the mission's keys, ids and places: the old code's run, without
-- lib/quests/kilmaresh_oracle.lua, must fail in its steps, not when the test loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local OK = K.Oracle or {}
local S = { Mission = OK.Mission or 46949, Statues = OK.Statues or 46950, Questline = K.Questline }
local KEYS = { S.Mission, S.Statues, S.Questline }
local ITEM = { GEM = 36706, FRAME = 36707, EYE = 36708, WINE = 36601, PARCHMENT = 36586, LEFT = 36915, MIDDLE = 36916, RIGHT = 36917 }
local ITEMS = {}
for _, id in pairs(ITEM) do
	ITEMS[#ITEMS + 1] = id
end
local NPCS = { ["Taya"] = Position(33815, 31464, 7), ["Narsai"] = Position(33913, 31530, 7) }
local CASK, CASK_UID = Position(34019, 31673, 8), 57521
local SARCOPHAGUS_AID = 57522
local HALVES = { { id = 1994, pos = Position(33544, 31554, 9) }, { id = 1995, pos = Position(33545, 31554, 9) } }
-- each statue and a square beside it a player can stand on (tools/mapaudit NEAR, 2026-10-08)
local STATUES = {
	{ name = "Nasramet", pos = Position(33848, 31579, 7), stand = Position(33848, 31580, 7) },
	{ name = "Zabaya", pos = Position(33854, 31480, 7), stand = Position(33854, 31481, 7) },
	{ name = "Anunit", pos = Position(33741, 31505, 8), stand = Position(33740, 31505, 8) },
	{ name = "Nesertis", pos = Position(33947, 31526, 7), stand = Position(33947, 31527, 7) },
	{ name = "Kematef", pos = Position(33933, 31477, 3), stand = Position(33931, 31476, 3) }, -- two off: the spoiler's place
	{ name = "Yaeta", pos = Position(33896, 31438, 9), stand = Position(33897, 31438, 9) },
	{ name = "Rimush", pos = Position(33836, 31714, 10), stand = Position(33835, 31715, 10) },
}
local THREE_OFF = Position(33930, 31477, 3) -- three squares west of Kematef's statue
local ENUSAT = "Enusat the Onyx Wing"
local DEATH_EVENT = "EnusatTheOnyxWingDeath"
local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/059_kilmaresh_quest.lua")
local MISSION_NAME = "Aspiring Oracle"
local FOUND_FRAME = "You have found an eye-shaped frame." -- (ours)
local FOUND_GEM = "You have found a red gem." -- (TibiaWiki BR's screenshot)
local EMPTY = "The sarcophagus is empty." -- (ours: the masks' sarcophagi's words)

-- CipSoft's lines as the new code has them (KilmareshLines, generated); a placeholder when they are missing (the old code)
local function line(npc, key, index)
	local lines = KilmareshLines and KilmareshLines[npc] and KilmareshLines[npc][key]
	if not lines then
		return "(no line " .. npc .. "." .. key .. ")"
	end
	if index == "all" then
		return lines
	end
	return lines[index == "last" and #lines or (index or 1)]
end
local function LT(key, index)
	return line("taya", key, index)
end
local function LN(key, index)
	return line("narsai", key, index)
end
local function poured(name)
	return line("oracle", "poured" .. name)
end
local function saysAll(lines)
	if type(lines) ~= "table" then
		lines = { lines }
	end
	return function(answers)
		local text = table.concat(answers, " ")
		for _, l in ipairs(lines) do
			if not text:find(l, 1, true) then
				return false, "missing: " .. l:sub(1, 60) .. " | got: " .. text:sub(1, 140)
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
	local savedNeck = nil -- the item id the bot wears at its neck (nil: none)
	local aside = nil -- the bot's own amulet, in the test's bag while the Eye is worn
	local caskUse, sarcophagusUse, gemUse, wineUse, enusatDeath
	local heard = {}
	local stubbed, realAddItemEx = false, nil
	local monsters = {}
	local enusatId, deathPlace = nil, nil -- the Enusat the test kills, and his square (his corpse is taken away)
	local CORPSES = { 31390, 31389, 31388 } -- his corpse as it decays (each a container: the loot inside)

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
	local function step(b)
		return b:getStorageValue(S.Mission)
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
	local function itemAt(pos, id)
		local tile = Tile(pos)
		return tile and tile:getItemById(id)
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
	local function useCask(b)
		local cask = QW.itemByUid(CASK, CASK_UID) or itemAt(CASK, 11516)
		return KM.onUse(t, caskUse, b, cask)
	end
	local function useSarcophagus(b, half)
		local h = HALVES[half or 1]
		return KM.onUse(t, sarcophagusUse, b, itemAt(h.pos, h.id))
	end
	-- the sarcophagus for anyone not seeking the gem: it stays shut (its head is a container), its words, no gem
	local function sarcophagusShut(b, half)
		local gems, said = count(b, ITEM.GEM), heardOf(EMPTY)
		return useSarcophagus(b, half) == true and count(b, ITEM.GEM) == gems and heardOf(EMPTY) == said + 1
	end
	-- the statue on a statue's square (items.xml's "sphinx statue" 30454-30469, the lamassu among them)
	local function statueItem(pos)
		local tile = Tile(pos)
		for _, it in ipairs(tile and tile:getItems() or {}) do
			if it:getId() >= 30454 and it:getId() <= 30469 then
				return it
			end
		end
		return nil
	end
	-- the bot's position answered as `place` for one call (for the bot only; the bot stays where it is, never among
	-- monsters), put back on every path
	local function asIfAt(place, fn)
		local saved = rawget(Player, "getPosition")
		local method = Player.getPosition
		rawset(Player, "getPosition", function(self, ...)
			local ok, isBot = pcall(function()
				return self:getId() == botId
			end)
			if ok and isBot then
				return Position(place.x, place.y, place.z)
			end
			return method(self, ...)
		end)
		local ok, result = pcall(fn)
		rawset(Player, "getPosition", saved)
		if not ok then
			t.log("as if at " .. place:toString() .. ": " .. tostring(result))
			return false
		end
		return result
	end
	-- the wine used as the client can use it (a plain use) by the bot standing at `place`
	local function pourAt(b, place)
		local wine = b:getItemById(ITEM.WINE, true)
		return asIfAt(place, function()
			return KM.onUse(t, wineUse, b, wine)
		end)
	end
	local function pour(b, statue)
		return pourAt(b, statue.stand)
	end
	-- the Eye at the neck for the sacrifices: the bot's own amulet goes into the test's bag (the same item, moved) and
	-- comes back to the free neck slot by unwearEye, within the same step
	local function wearEye(b)
		local worn = b:getSlotItem(CONST_SLOT_NECKLACE)
		if worn and worn:getId() ~= ITEM.EYE then
			if not worn:moveTo(testBag) then
				return false
			end
			aside = worn
		end
		takeBack(b, ITEM.EYE, 1)
		b:addItem(ITEM.EYE, 1, false, 1, CONST_SLOT_NECKLACE)
		local now = b:getSlotItem(CONST_SLOT_NECKLACE)
		return now ~= nil and now:getId() == ITEM.EYE
	end
	-- the Eye off the neck (into the bags when kept), the bot's own amulet back on; true when the neck is as before
	local function unwearEye(b, keepEye)
		local worn = b:getSlotItem(CONST_SLOT_NECKLACE)
		if worn and worn:getId() == ITEM.EYE then
			worn:remove()
			if keepEye then
				giveTest(ITEM.EYE)
			end
		end
		if aside then
			aside:moveTo(b)
			aside = nil
		end
		local back = b:getSlotItem(CONST_SLOT_NECKLACE)
		return (back and back:getId() or nil) == savedNeck
	end

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, b)
			-- (the sacrifices use the neck slot: the bot's own amulet is moved aside and back within those steps)
			local neck = b:getSlotItem(CONST_SLOT_NECKLACE)
			savedNeck = neck and neck:getId() or nil
			local main = b:getSlotItem(CONST_SLOT_BACKPACK)
			if not main or main:getEmptySlots(false) < 4 then
				error("Bot Tester 1's backpack needs 4 free places")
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
			-- Taya: spawned at her square, in her look (before the walk brings her)
			local taya = Npc("Taya")
			local outfit = taya and taya:getOutfit()
			t.check(taya ~= nil and taya:getPosition():getDistance(NPCS["Taya"]) <= 2, "Taya stands near the Nykri Delta's small temple: " .. tostring(taya and taya:getPosition():toString()))
			t.check(outfit ~= nil and outfit.lookType == 1199 and outfit.lookHead == 114 and outfit.lookBody == 0 and outfit.lookLegs == 68 and outfit.lookFeet == 79, "Taya's look (TibiaWiki's sprite, matched): " .. (outfit and string.format("%d %d/%d/%d/%d", outfit.lookType, outfit.lookHead, outfit.lookBody, outfit.lookLegs, outfit.lookFeet) or "none"))
			local base = "data-otservbr-global/scripts/quests/kilmaresh_quest/"
			local objects = captureOr(base .. "actions_oracle.lua")
			local bySquare = false
			for _, o in ipairs(objects) do
				for _, c in ipairs(o.calls) do
					if c[1] == "uid" and c[2] == CASK_UID then
						caskUse = o
					elseif c[1] == "aid" and c[2] == SARCOPHAGUS_AID then
						sarcophagusUse = o
					elseif c[1] == "id" and c[2] == ITEM.GEM then
						gemUse = o
					elseif c[1] == "id" and c[2] == ITEM.WINE then
						wineUse = o
					elseif c[1] == "position" then
						bySquare = true
					end
				end
				if o.kind == "CreatureEvent" and type(o.onDeath) == "function" then
					enusatDeath = o
				end
			end
			t.check(caskUse ~= nil and sarcophagusUse ~= nil and gemUse ~= nil and wineUse ~= nil and enusatDeath ~= nil, "the cask's, the sarcophagus's, the gem's, the wine's and Enusat's death scripts are there")
			t.check(not bySquare, "none of them goes by a square (lesson L63)")
			-- the client's flags as the handlers take them: the gem is used with the frame, the wine only used (lesson L66)
			local gemType, wineType = ItemType(ITEM.GEM), ItemType(ITEM.WINE)
			t.check(gemType:isMultiUse() and not wineType:isMultiUse(), "the client uses the gem with something, the wine only by itself (multiuse flags)")
			-- the cask by its unique id (startup table), the sarcophagus put in the Krailos Ruins at startup with its action id
			local cask = QW.itemByUid(CASK, CASK_UID)
			t.check(cask ~= nil and cask:getId() == 11516, "the floating cask in the Salt Caves carries its unique id")
			local placed = 0
			for _, h in ipairs(HALVES) do
				local half = itemAt(h.pos, h.id)
				if half and half:getActionId() == SARCOPHAGUS_AID then
					placed = placed + 1
				end
			end
			t.check(placed == 2, "the sarcophagus stands in the Krailos Ruins, both halves with its action id: " .. placed .. " of 2")
			local statues = 0
			for _, s in ipairs(STATUES) do
				if statueItem(s.pos) then
					statues = statues + 1
				end
			end
			t.check(statues == #STATUES, "the seven statues stand on their squares: " .. statues .. " of " .. #STATUES)
			heard = KM.listen(b)
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ Taya: the offer, a "no", the "yes"
			{ npc = "Taya", say = "hi", expect = LT("greet") },
			{ npc = "Taya", say = "oracle", expect = saysAll(LT("offer", "all")) },
			{ npc = "Taya", say = "no", expect = false },
			{
				label = "nothing taken without a yes",
				act = function(t, b)
					t.check(step(b) < 1 and log(b) == nil, "a 'no' takes nothing; no mission in the Quest Log")
					t.check(useCask(b) == false and sarcophagusShut(b) and count(b, ITEM.FRAME) == savedItems[ITEM.FRAME] and count(b, ITEM.GEM) == savedItems[ITEM.GEM], "the cask and the sarcophagus give nothing before the mission (the sarcophagus shut: " .. EMPTY .. ")")
				end,
			},
			{ npc = "Taya", say = "oracle", expect = saysAll(LT("offer", "all")) },
			{ npc = "Taya", say = "yes", expect = LT("accepted") },
			{
				label = "the mission taken",
				act = function(t, b)
					t.check(step(b) == 1 and b:getStorageValue(S.Questline) == 1, "step 1 and the Kilmaresh entry in the Quest Log")
					local text = log(b)
					t.check(text ~= nil and text:find("Narsai", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
					t.check(useCask(b) == false and sarcophagusShut(b), "the parts wait for Narsai's word")
				end,
			},
			{ npc = "Taya", say = "oracle", expect = LT("accepted") },
			-- ------------------------------------------------ Narsai: the Eye of Suon
			{ npc = "Narsai", say = "hi", expect = LN("greet") },
			{ npc = "Narsai", say = "oracle", expect = saysAll(LN("oracleEye", "all")) },
			{
				label = "Narsai told of the Eye",
				act = function(t, b)
					t.check(step(b) == 2, "step 2")
					local text = log(b)
					t.check(text ~= nil and text:find("Salt Caves", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Narsai", say = "oracle", expect = LN("oracleEye", "last") },
			{
				label = "the frame and the gem",
				act = function(t, b)
					local frames, gems = count(b, ITEM.FRAME), count(b, ITEM.GEM)
					t.check(useCask(b) == true and count(b, ITEM.FRAME) == frames + 1 and heardOf(FOUND_FRAME) == 1, "the floating cask gives the eye-shaped frame")
					t.check(useCask(b) == false and count(b, ITEM.FRAME) == frames + 1, "no second frame while one is carried")
					t.check(useSarcophagus(b, 2) == true and count(b, ITEM.GEM) == gems + 1 and heardOf(FOUND_GEM) == 1, "the sarcophagus (its foot) gives the red gem")
					t.check(sarcophagusShut(b, 1) and count(b, ITEM.GEM) == gems + 1, "no second gem while one is carried")
				end,
			},
			{
				label = "the Eye of Suon",
				act = function(t, b)
					local gem, frame = b:getItemById(ITEM.GEM, true), b:getItemById(ITEM.FRAME, true)
					t.check(KM.onUse(t, gemUse, b, gem, testBag) == false and count(b, ITEM.GEM) == savedItems[ITEM.GEM] + 1, "the gem on something else does nothing")
					local joined = line("oracle", "gemJoined")
					t.check(KM.onUse(t, gemUse, b, gem, frame) == true and heardOf(joined) == 1, "the gem on the frame: " .. joined)
					t.check(count(b, ITEM.EYE) == savedItems[ITEM.EYE] + 1 and count(b, ITEM.FRAME) == savedItems[ITEM.FRAME] and count(b, ITEM.GEM) == savedItems[ITEM.GEM], "the Eye of Suon; the frame and the gem gone")
					t.check(useCask(b) == false and sarcophagusShut(b), "no parts while the Eye is carried")
					-- (the parchment refused: the wine, given first, must be taken back)
					refuseItems(ITEM.PARCHMENT)
				end,
			},
			{ npc = "Narsai", say = "oracle", expect = false },
			{
				label = "the wine waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(step(b) == 2 and count(b, ITEM.WINE) == savedItems[ITEM.WINE] and count(b, ITEM.PARCHMENT) == savedItems[ITEM.PARCHMENT], "no room for the parchment: neither it nor the wine, which was taken back (step 2)")
				end,
			},
			{ npc = "Narsai", say = "oracle", expect = saysAll(LN("oracleWine", "all")) },
			{
				label = "the wine and the parchment",
				act = function(t, b)
					t.check(step(b) == 3 and count(b, ITEM.WINE) == savedItems[ITEM.WINE] + 1 and count(b, ITEM.PARCHMENT) == savedItems[ITEM.PARCHMENT] + 1 and b:getStorageValue(S.Statues) == 0, "step 3: the sacramental wine and the old parchment")
					local text = log(b)
					t.check(text ~= nil and text:find("Sacrifices: 0/7", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Narsai", say = "oracle", expect = LN("oracleWine", "last") },
			-- ------------------------------------------------ the sacrifices
			{
				label = "the sacrifices",
				act = function(t, b)
					local wrong = line("oracle", "wineWrong")
					-- where none of the seven stands (the bot's own square), and three squares from Kematef's statue
					t.check(pourAt(b, b:getPosition()) == true and heardOf(wrong) == 1 and b:getStorageValue(S.Statues) == 0, "the wine used where none of the seven stands: " .. wrong)
					t.check(pourAt(b, THREE_OFF) == true and heardOf(wrong) == 2 and b:getStorageValue(S.Statues) == 0, "three squares from a statue: the same words, nothing counted")
					local said = #heard
					t.check(pour(b, STATUES[1]) == true and #heard == said and b:getStorageValue(S.Statues) == 0, "beside a statue without the Eye worn: no sacrifice")
					-- the Eye worn
					t.check(wearEye(b), "the Eye of Suon worn")
					for i = 1, 6 do
						local s = STATUES[i]
						pour(b, s)
						t.check(heardOf(poured(s.name)) == 1 and b:getStorageValue(S.Statues) == 2 ^ i - 1, "the wine poured out at " .. s.name .. "'s statue: " .. poured(s.name) .. (s.name == "Kematef" and " (from two squares off)" or ""))
					end
					-- (one of them as the spoiler writes it, letter for letter)
					t.check(heardOf("You pour out the sacramental wine in front of Nesertis' statue.") == 1, "Nesertis' words as TibiaWiki's spoiler gives them")
					pour(b, STATUES[1])
					t.check(heardOf(poured(STATUES[1].name)) == 2 and b:getStorageValue(S.Statues) == 63 and step(b) == 3, "a statue twice: the words again, nothing more")
					local text = log(b)
					t.check(text ~= nil and text:find("Sacrifices: 6/7", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
					t.check(unwearEye(b, true) and count(b, ITEM.EYE) == savedItems[ITEM.EYE] + 1, "the Eye back in the bags, the bot's neck as before")
					-- the wine lost: Narsai gives it again
					takeBack(b, ITEM.WINE, 1)
				end,
			},
			{ npc = "Narsai", say = "oracle", expect = LN("oracleWine", "last") },
			{
				label = "the last sacrifice",
				act = function(t, b)
					t.check(count(b, ITEM.WINE) == savedItems[ITEM.WINE] + 1 and b:getStorageValue(S.Statues) == 63, "new wine from Narsai; the six sacrifices kept")
					local s = STATUES[7]
					t.check(wearEye(b), "the Eye of Suon worn again")
					pour(b, s)
					t.check(heardOf(poured(s.name)) == 1 and step(b) == 4 and b:getStorageValue(S.Statues) == 127 and count(b, ITEM.WINE) == savedItems[ITEM.WINE], "the seventh (" .. s.name .. "): step 4, the wine gone")
					t.check(unwearEye(b, true) and count(b, ITEM.EYE) == savedItems[ITEM.EYE] + 1, "the Eye back in the bags, the bot's neck as before")
					local text = log(b)
					t.check(text ~= nil and text:find("bring her the Eye", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Narsai", say = "oracle", expect = LN("oracleDone") },
			{
				label = "the Eye taken off and put away",
				act = function(t, b)
					takeBack(b, ITEM.EYE, 1)
					t.check(count(b, ITEM.EYE) == savedItems[ITEM.EYE], "no Eye carried")
				end,
			},
			-- (the talk with Narsai ended Taya's: greeted again, as a player who comes back)
			{ npc = "Taya", say = "hi", expect = LT("greet") },
			{ npc = "Taya", say = "oracle", expect = false },
			{
				label = "the Eye back in the bags",
				act = function(t, b)
					t.check(step(b) == 4, "without the Eye Taya takes nothing (step 4)")
					t.check(giveTest(ITEM.EYE) ~= nil, "the Eye of Suon in the bags")
				end,
			},
			{ npc = "Taya", say = "oracle", expect = saysAll(LT("blessed", "all")) },
			{
				label = "the Eye given to Taya",
				act = function(t, b)
					t.check(step(b) == 5 and count(b, ITEM.EYE) == savedItems[ITEM.EYE], "step 5: the Eye taken")
					local text = log(b)
					t.check(text ~= nil and text:find("Enusat", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Taya", say = "oracle", expect = LT("blessed", "last") },
			-- ------------------------------------------------ Enusat the Onyx Wing
			{
				label = "Enusat the Onyx Wing",
				act = function(t, b)
					local mType = MonsterType(ENUSAT)
					t.check(mType ~= nil and mType:maxHealth() == 25000 and mType:experience() == 21500, "his type: 25,000 health, 21,500 experience")
					local enusat, place = make(ENUSAT)
					local outfit = enusat and enusat:getOutfit()
					t.check(outfit ~= nil and outfit.lookType == 1189 and outfit.lookHead == 95 and outfit.lookBody == 114 and outfit.lookLegs == 94 and outfit.lookFeet == 76, "his look (TibiaWiki's sprite, matched)")
					local registered = false
					for _, e in ipairs(enusat and enusat:getEvents(CREATURE_EVENT_DEATH) or {}) do
						registered = registered or e == DEATH_EVENT
					end
					t.check(registered, "his death event is registered")
					-- a real death by no one (no player in his damage map): the event runs, nothing counts (the engine carries
					-- a death out at its next turn: the next step looks, and takes the corpse away)
					if enusat then
						enusatId, deathPlace = enusat:getId(), place
						doTargetCombatHealth(0, enusat, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_NONE)
					end
				end,
			},
			{
				label = "Enusat's death carried out; the kill by his damage map",
				act = function(t, b)
					local corpse = deathPlace and itemAt(deathPlace, CORPSES[1])
					removeQuietly(corpse) -- (his loot with it)
					t.check(enusatId ~= nil and Creature(enusatId) == nil and corpse ~= nil and step(b) == 5, "a real death by no one: gone, his corpse there (taken away), nobody's kill (step 5)")
					-- whose kill it is goes by his damage map (the engine's mostDamageKiller names a party's leader): his death
					-- event with a stand-in Enusat whose damage map the test gives (real creature ids)
					local function deathWith(map)
						call(enusatDeath, "onDeath", { getDamageMap = function()
							return map
						end }, nil, nil, nil)
					end
					local now = systemTime()
					local long = now - configManager.getNumber(configKeys.PZ_LOCKED) - 1000 -- longer ago than the in-fight time
					deathWith({})
					t.check(step(b) == 5, "no damage at all: nobody's kill")
					deathWith({ [botId] = { total = 25000, ticks = long } })
					t.check(step(b) == 5, "the bot's damage, but its last hit longer ago than the in-fight time: nobody's kill")
					local rat = make("Rat")
					local ratId = rat and rat:getId() or 0
					deathWith({ [ratId] = { total = 25000, ticks = now } })
					t.check(rat ~= nil and step(b) == 5, "only a monster's damage: nobody's kill")
					deathWith({ [botId] = { total = 100, ticks = now }, [ratId] = { total = 24900, ticks = now } })
					t.check(step(b) == 6, "the bot's damage beside a monster's larger one: the bot's kill (only players count; step 6)")
					b:setStorageValue(S.Mission, 5)
					-- the bot's summon (the rat, far from the bot, its summon for this one call and removed at once)
					local summoned = rat ~= nil and rat:setMaster(b)
					deathWith({ [ratId] = { total = 300, ticks = now } })
					local counted = step(b) == 6
					if rat then
						rat:remove()
					end
					t.check(summoned and counted, "the bot's summon did the damage: the bot's kill (step 6)")
					local text = log(b)
					t.check(text ~= nil and text:find("You killed Enusat", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
					refuseItems(ITEM.MIDDLE)
				end,
			},
			-- ------------------------------------------------ the reward
			{ npc = "Taya", say = "oracle", expect = false },
			{
				label = "the mosaic waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(step(b) == 6 and count(b, ITEM.LEFT) == savedItems[ITEM.LEFT] and count(b, ITEM.MIDDLE) == savedItems[ITEM.MIDDLE] and count(b, ITEM.RIGHT) == savedItems[ITEM.RIGHT], "full bags: no part of the mosaic (step 6)")
				end,
			},
			{ npc = "Taya", say = "oracle", expect = LT("reward") },
			{
				label = "the Sun Mosaic",
				act = function(t, b)
					t.check(step(b) == 7 and count(b, ITEM.LEFT) == savedItems[ITEM.LEFT] + 1 and count(b, ITEM.MIDDLE) == savedItems[ITEM.MIDDLE] + 1 and count(b, ITEM.RIGHT) == savedItems[ITEM.RIGHT] + 1, "step 7: the Sun Mosaic's three parts")
					local text, done = log(b)
					t.check(done and text ~= nil and text:find("Sun Mosaic", 1, true) ~= nil, "the Quest Log: completed: " .. tostring(text))
					t.check(useCask(b) == false and sarcophagusShut(b), "after the mission the cask and the sarcophagus give nothing")
					takeBack(b, ITEM.LEFT, 1)
					takeBack(b, ITEM.MIDDLE, 1)
					takeBack(b, ITEM.RIGHT, 1)
				end,
			},
			{ npc = "Taya", say = "oracle", expect = false },
			{ npc = "Taya", say = "bye", expect = LT("farewell") },
			{ npc = "Narsai", say = "hi", expect = LN("greet") },
			{ npc = "Narsai", say = "oracle", expect = false },
			{ npc = "Narsai", say = "bye", expect = LN("farewell") },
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
			if deathPlace then
				for _, id in ipairs(CORPSES) do
					removeQuietly(itemAt(deathPlace, id))
				end
			end
			for itemId, n in pairs(savedItems) do
				local extra = b:getItemCount(itemId) - n
				if extra > 0 then
					b:removeItem(itemId, extra)
				end
			end
			-- (the bot's own amulet back at its neck before the test's bag goes)
			t.check(unwearEye(b, false), "the bot's neck slot as before: " .. tostring(savedNeck))
			removeQuietly(testBag)
			if saved then
				KM.restoreStorages(b, saved)
			end
			home(b)
		end,
	})
end
