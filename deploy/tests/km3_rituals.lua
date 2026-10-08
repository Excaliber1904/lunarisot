-- Midnight Rituals, Kallimae's mission of the Kilmaresh Quest (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_rituals.lua). Bot Tester 1 walks the mission end to end:
--   * Kallimae offers it only after Fafnar's Wrath, in CipSoft's lines (TibiaWiki BR); her reminders while a step is open;
--   * the tools: the scissors' sarcophagus and the bark peeler's crate for whoever carries none (the crates by their
--     unique ids, not their squares: km3b_carried_setup shows why);
--   * Yonan, Narsai, Shimun and Tefrit: their lists (Yonan's pick too) at "mission", their ingredients at "ritual",
--     nothing taken without all of them, a full bag makes the list wait;
--   * the gathering on items made for the test beside the bot: the plants, a web's five shreds and its rest, the pick's
--     three nuggets and its rest, honey, bark, cactus milk; ink from a slain biting book (data/items/items.xml);
--   * the omens: the owl's and the bleeding tree's squares (their handlers, and the squares they are registered on), the
--     Sun-Marked Goanna at its spawn, the basin's symbol into an empty ring slot only;
--   * the report: what is missing, a full bag, the Blue and Golden Cordon; the Quest Log at every step;
--   * a character OTServBR's code started (no step key) goes on where it was.
-- The bot never goes where monsters are: the NPCs come to it, and the far handlers are called with it. Everything is put
-- back (storages, items, the ring slot, the bank, position). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 300 km3_rituals
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the mission's keys, ids and places: the old code's run, without
-- lib/quests/kilmaresh_rituals.lua, must fail in its steps, not when the test loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local RK = K.Rituals or {}
local S = {
	Mission = RK.Mission or 46940, PickUses = RK.PickUses or 46941, PickRest = RK.PickRest or 46942,
	Owl = K.Nine.Owl, Tree = K.Tem.Bleeds, Basin = K.Eleven.Basin, Alyxo = K.Twelve.Boss, Ritual = K.Set.Ritual,
	Yonan = K.Eighth.Yonan, Narsai = K.Eighth.Narsai, Shimun = K.Eighth.Shimun, Tefrit = K.Eighth.Tefrit,
	Title = K.First.Title, Favor = K.Sixth.Favor, Questline = K.Questline,
}
local KEYS = {}
for _, key in pairs(S) do
	KEYS[#KEYS + 1] = key
end
local ITEM = {
	SCISSORS = 31327, PEELER = 31328, AUGER = 31334, GLASS = 31331, PICK = 31613, HIDE = 31428, SYMBOL = 31431,
	CORDON = 31572, VIAL = 2874, HONEY = 31332, BARK = 31329, MILK = 31335, SHREDS = 31339, NUGGET = 31333,
	FLOWERS = 31325, MAW = 31336, ROSE = 31330, TAIL = 9651, LEATHER = 10279, HEART = 31340, PINCERS = 10272,
	RING = 3004, CORPSE = 28609,
}
local LISTS = { Yonan = 31715, Narsai = 31717, Shimun = 31714, Tefrit = 31716 }
local ITEMS = {}
for _, id in pairs(ITEM) do
	ITEMS[#ITEMS + 1] = id
end
for _, id in pairs(LISTS) do
	ITEMS[#ITEMS + 1] = id
end
local FLUID_INK_TYPE = 18 -- (FLUID_INK)
local UPDATED = "Your questlog has been updated."
local RING_WORN = "Your ring finger has to be free to take the golden symbol." -- (ours)

-- CipSoft's lines as the new code has them (KilmareshLines, generated); a placeholder when they are missing (the old code)
local function L(npc, key, index)
	local lines = KilmareshLines and KilmareshLines[npc] and KilmareshLines[npc][key]
	if not lines then
		return "(no line " .. npc .. "." .. key .. ")"
	end
	if index == "all" then
		return lines
	end
	return lines[index == "last" and #lines or (index or 1)]
end
local function part(line, pattern)
	return line:match(pattern) or line
end

local NPCS = {
	["Kallimae"] = Position(33935, 31484, 5),
	["Yonan"] = Position(33922, 31513, 7),
	["Narsai"] = Position(33913, 31530, 7),
	["Shimun"] = Position(33758, 31494, 7),
	["Tefrit"] = Position(33839, 31693, 5),
}
local SARCOPHAGUS = Position(33872, 31446, 8)
local CRATE = Position(33896, 31477, 7)
-- the crates' three squares and the unique ids startup/tables/item.lua gives their top crates
local CRATES = {
	{ pos = Position(33895, 31477, 7), uid = 57518 },
	{ pos = Position(33896, 31477, 7), uid = 57519 },
	{ pos = Position(33897, 31477, 7), uid = 57520 },
}
local OWL_TREE = Position(33817, 31458, 7)
local BLEEDING_TREE = Position(33862, 31616, 7)
local BASIN = Position(33865, 31442, 9)
local GOANNA_SPAWN = Position(33912, 31679, 7)

local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/059_kilmaresh_quest.lua")

local function says(line)
	return function(answers)
		local text = table.concat(answers, " ")
		return text:find(line, 1, true) ~= nil, text:sub(1, 140)
	end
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
	local made = {} -- items the test put on the map
	local testBag = nil -- an empty backpack in the bot's: room for the lists, tools and ingredients (removed by finish)
	local toolPlace, peelerPlace, peelerBySquare, scissorsUse, peelerUse, glassUse, augerUse, pickUse, owlMove, treeMove, basinUse, fluidUse
	local heard = {}
	local stubbed, realAddItemEx = false, nil

	local function home(b)
		b:teleportTo(spot)
		b:addHealth(b:getMaxHealth())
		return b:getPosition() == spot
	end

	local function log(b)
		return (KM.questLog(b, CATALOG, "Midnight Rituals"))
	end

	local function count(b, itemId, subType)
		return b:getItemCount(itemId, subType or -1)
	end

	-- the engine refuses the bot's items (as full bags do; only items of `onlyId` when given) until refuseNoMore; other
	-- players are not touched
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

	-- a handler's function, or false when the script or the handler is missing (the old code)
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

	-- an item made for the test on a free square beside the quiet square (removed again by finish)
	local function makeBeside(id, subType)
		local pos = KM.freeNear(Position(spot.x + 2, spot.y, spot.z), 3)
		local item = pos and Game.createItem(id, subType or 1, pos)
		if item then
			made[#made + 1] = item
		end
		return item, pos
	end
	-- (Canary's Item has no isRemoved: a removal that finds nothing is caught)
	local function removeQuietly(item)
		if item then
			pcall(function()
				item:remove()
			end)
		end
	end
	local function unmake(item)
		for i, m in ipairs(made) do
			if m == item then
				table.remove(made, i)
				break
			end
		end
		removeQuietly(item)
	end

	-- the first item on a tile (the map's object a position-registered script answers for)
	local function topItem(pos)
		local tile = Tile(pos)
		local items = tile and tile:getItems() or {}
		return items[1] or (tile and tile:getGround())
	end

	-- the squares a captured MoveEvent was registered on
	local function registered(o)
		local squares = {}
		for _, c in ipairs(o and o.calls or {}) do
			local p = c[2]
			if c[1] == "position" and (type(p) == "userdata" or type(p) == "table") and p.x then
				squares[#squares + 1] = Position(p.x, p.y, p.z)
			end
		end
		return squares
	end
	local function coversNear(o, center)
		local squares = registered(o)
		local covered, walkable = 0, 0
		for _, p in ipairs(squares) do
			if p.z == center.z and math.max(math.abs(p.x - center.x), math.abs(p.y - center.y)) <= 2 then
				covered = covered + 1
				local tile = Tile(p)
				if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) then
					walkable = walkable + 1
				end
			end
		end
		return covered, walkable
	end

	-- what the test itself hands out goes into its own backpack (the engine fills only the bot's main backpack when it
	-- adds to the bot, and the NPCs' lists, tools and rewards need room there); never onto the map
	local function giveTest(id, count)
		local item = Game.createItem(id, count or 1)
		if item and testBag and testBag:addItemEx(item) == RETURNVALUE_NOERROR then
			return item
		end
		removeQuietly(item)
		return nil
	end
	-- the members' ingredients (`skip`: a need left out, by item id)
	local function giveIngredients(b, name, skip)
		local needs = {
			Yonan = { { ITEM.TAIL, 3 }, { ITEM.FLOWERS, 12 }, { ITEM.NUGGET, 10 } },
			Narsai = { { ITEM.MILK, 10 }, { ITEM.LEATHER, 2 }, { ITEM.HONEY, 5 } },
			Shimun = { { ITEM.HEART, 1 }, { ITEM.MAW, 12 } },
			Tefrit = { { ITEM.PINCERS, 5 }, { ITEM.BARK, 20 }, { ITEM.SHREDS, 25 }, { ITEM.ROSE, 15 } },
		}
		for _, need in ipairs(needs[name]) do
			if need[1] ~= skip then
				giveTest(need[1], need[2])
			end
		end
	end
	-- vials of a fluid (Shimun's ink, and empty ones that must not count as ink)
	local function giveVials(b, fluid, n)
		for _ = 1, n do
			giveTest(ITEM.VIAL, fluid)
		end
	end
	-- the products a gathering step made, taken away again (the main backpack keeps its room)
	local function takeBack(b, itemId, n)
		if n > 0 then
			b:removeItem(itemId, n)
		end
	end

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, b)
			-- (the basin's steps use the ring slot: a ring the bot wears stops the test before anything changes)
			if b:getSlotItem(CONST_SLOT_RING) then
				error("Bot Tester 1 wears a ring: take it off first")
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
			toolPlace = KM.captured(captureOr(base .. "actions_scissors.lua"), "Action", "position", nil)
			local peelerScript = captureOr(base .. "actions_peeler.lua")
			peelerPlace = KM.captured(peelerScript, "Action", "uid", CRATES[1].uid)
			peelerBySquare = KM.captured(peelerScript, "Action", "position", nil)
			scissorsUse = KM.captured(captureOr(base .. "actions_scissorsfun.lua"), "Action", "id", ITEM.SCISSORS)
			peelerUse = KM.captured(captureOr(base .. "actions_peelerfun.lua"), "Action", "id", ITEM.PEELER)
			glassUse = KM.captured(captureOr(base .. "actions_glasshoneyfun.lua"), "Action", "id", ITEM.GLASS)
			augerUse = KM.captured(captureOr(base .. "actions_augerfun.lua"), "Action", "id", ITEM.AUGER)
			pickUse = KM.captured(captureOr(base .. "actions_pickenchanted.lua"), "Action", "id", ITEM.PICK)
			owlMove = KM.captured(captureOr(base .. "actions_coruja.lua"), "MoveEvent", "position", nil)
			treeMove = KM.captured(captureOr(base .. "actions_sangra.lua"), "MoveEvent", "position", nil)
			basinUse = KM.captured(captureOr(base .. "actions_basin.lua"), "Action", "position", nil)
			-- (fluids.lua registers one Action on many ids at once: the script's only Action)
			fluidUse = KM.captured(captureOr("data-otservbr-global/scripts/actions/other/fluids.lua"), "Action", "id", nil)
			t.check(owlMove ~= nil and treeMove ~= nil and basinUse ~= nil and toolPlace ~= nil and peelerPlace ~= nil, "the omens' and the tools' scripts are there (the owl and the tree walked up to)")
			heard = KM.listen(b)
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ Kallimae: after Fafnar's Wrath only
			{ npc = "Kallimae", say = "hi", expect = L("kallimae", "greet") },
			{ npc = "Kallimae", say = "mission", expect = false },
			{
				label = "Fafnar's Wrath done",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) < 1, "no mission before Fafnar's Wrath")
					b:setStorageValue(S.Title, 2)
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = saysAll(L("kallimae", "offer", "all")) },
			{ npc = "Kallimae", say = "no", expect = false },
			{ npc = "Kallimae", say = "mission", expect = saysAll(L("kallimae", "offer", "all")) },
			{ npc = "Kallimae", say = "yes", expect = L("kallimae", "accepted") },
			{
				label = "the mission taken",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 1 and b:getStorageValue(S.Questline) == 1, "Midnight Rituals is taken (step 1, the Quest Log's Kilmaresh)")
					t.check(b:getStorageValue(S.Yonan) == 1 and b:getStorageValue(S.Narsai) == 1 and b:getStorageValue(S.Shimun) == 1 and b:getStorageValue(S.Tefrit) == 1, "the four members told (OTServBR's value 1)")
					local text = log(b)
					t.check(text ~= nil and text:find("Members helped: 0/4", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "helpedAsk") },
			{ npc = "Kallimae", say = "yes", expect = part(L("kallimae", "accepted"), "(Please seek them out.*)$") },
			-- ------------------------------------------------ the tools
			{
				label = "the scissors' sarcophagus and the peeler's crate",
				act = function(t, b)
					local before = #heard
					local sarcophagus = topItem(SARCOPHAGUS)
					local used = sarcophagus and call(toolPlace, "onUse", b, sarcophagus, SARCOPHAGUS, nil, SARCOPHAGUS, false)
					t.check(used and count(b, ITEM.SCISSORS) == savedItems[ITEM.SCISSORS] + 1 and heard[before + 1] == "You have found a ritual scissors.", "the sarcophagus: the ritual scissors (" .. tostring(heard[before + 1]) .. ")")
					call(toolPlace, "onUse", b, sarcophagus, SARCOPHAGUS, nil, SARCOPHAGUS, false)
					t.check(count(b, ITEM.SCISSORS) == savedItems[ITEM.SCISSORS] + 1 and heard[#heard] == "It is empty.", "a second time: nothing more (" .. tostring(heard[#heard]) .. ")")
					-- (by the crates' unique ids, never by their squares: Canary finds no Action for the items a player carries
					-- on a square that has one, and players can stand on these)
					local marked = 0
					for _, c in ipairs(CRATES) do
						local top = topItem(c.pos)
						if top and top:getUniqueId() == c.uid then
							marked = marked + 1
						end
					end
					t.check(peelerPlace ~= nil and peelerBySquare == nil and marked == #CRATES, "the peeler's Action goes by the top crates' unique ids, not by their squares (" .. marked .. " of " .. #CRATES .. " crates carry theirs)")
					local crate = topItem(CRATE)
					local opened = crate and call(peelerPlace, "onUse", b, crate, CRATE, nil, CRATE, false)
					t.check(opened and count(b, ITEM.PEELER) == savedItems[ITEM.PEELER] + 1, "the crate: the bark peeler")
				end,
			},
			-- ------------------------------------------------ Yonan
			{ npc = "Yonan", say = "hi", expect = L("yonan", "greet") },
			{ npc = "Yonan", say = "ritual", expect = false },
			{
				label = "room for the list but not the pick",
				act = function(t, b)
					refuseItems(ITEM.PICK)
				end,
			},
			{ npc = "Yonan", say = "mission", expect = false },
			{
				label = "the list and the pick, both or neither",
				act = function(t, b)
					refuseNoMore()
					t.check(count(b, LISTS.Yonan) == savedItems[LISTS.Yonan] and count(b, ITEM.PICK) == savedItems[ITEM.PICK] and b:getStorageValue(S.Yonan) == 1, "no room for the pick: the list taken back, the step waits (Yonan 1)")
				end,
			},
			{ npc = "Yonan", say = "mission", expect = L("yonan", "mission") },
			{
				label = "Yonan's list and pick",
				act = function(t, b)
					t.check(count(b, LISTS.Yonan) == savedItems[LISTS.Yonan] + 1 and count(b, ITEM.PICK) == savedItems[ITEM.PICK] + 1 and b:getStorageValue(S.Yonan) == 2, "Yonan's list and the enchanted pick (Yonan 2)")
					giveIngredients(b, "Yonan", ITEM.NUGGET)
				end,
			},
			{ npc = "Yonan", say = "ritual", expect = L("yonan", "ritual") },
			{ npc = "Yonan", say = "yes", expect = part(L("yonan", "ritual"), "^(I need.-%.)") },
			{
				label = "nothing taken without every ingredient",
				act = function(t, b)
					t.check(b:getStorageValue(S.Yonan) == 2 and count(b, ITEM.TAIL) == savedItems[ITEM.TAIL] + 3 and count(b, ITEM.FLOWERS) == savedItems[ITEM.FLOWERS] + 12, "two of three needs: nothing taken, the step kept (Yonan 2)")
					giveTest(ITEM.NUGGET, 10)
				end,
			},
			{ npc = "Yonan", say = "ritual", expect = L("yonan", "ritual") },
			{ npc = "Yonan", say = "yes", expect = L("yonan", "thanks") },
			{
				label = "Yonan helped",
				act = function(t, b)
					t.check(b:getStorageValue(S.Yonan) == 3 and count(b, ITEM.TAIL) == savedItems[ITEM.TAIL] and count(b, ITEM.FLOWERS) == savedItems[ITEM.FLOWERS] and count(b, ITEM.NUGGET) == savedItems[ITEM.NUGGET], "his ingredients taken (Yonan 3)")
					local text = log(b)
					t.check(text ~= nil and text:find("Members helped: 1/4", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Yonan", say = "mission", expect = false },
			-- ------------------------------------------------ the gathering, beside the bot
			{
				label = "the scissors on the plants",
				act = function(t, b)
					local scissors = b:getItemById(ITEM.SCISSORS, true)
					for plant, product in pairs({ [30426] = ITEM.FLOWERS, [30422] = ITEM.MAW, [30427] = ITEM.ROSE }) do
						local target, pos = makeBeside(plant)
						local before = count(b, product)
						local cut = target and scissors and call(scissorsUse, "onUse", b, scissors, b:getPosition(), target, pos, false)
						t.check(cut and count(b, product) == before + 1, "the ritual scissors on " .. ItemType(plant):getName() .. ": " .. ItemType(product):getName())
						takeBack(b, product, count(b, product) - before)
						unmake(target)
					end
				end,
			},
			{
				label = "a web's five shreds, then its rest",
				act = function(t, b)
					local scissors = b:getItemById(ITEM.SCISSORS, true)
					local web, pos = makeBeside(12747)
					local before = count(b, ITEM.SHREDS)
					for _ = 1, 6 do
						if web and scissors then
							call(scissorsUse, "onUse", b, scissors, b:getPosition(), web, pos, false)
						end
					end
					t.check(count(b, ITEM.SHREDS) == before + 5, "five shreds from one web, no sixth (" .. (count(b, ITEM.SHREDS) - before) .. ")")
					-- 20 minutes after the last cut: the same web gives again
					local rested = Kilmaresh and Kilmaresh.Rituals and Kilmaresh.Rituals.webs
					local key = pos and string.format("%d:%d:%d", pos.x, pos.y, pos.z)
					if rested and key and rested[key] then
						rested[key].last = os.time() - 20 * 60
					end
					if web and scissors then
						call(scissorsUse, "onUse", b, scissors, b:getPosition(), web, pos, false)
					end
					t.check(count(b, ITEM.SHREDS) == before + 6, "after its rest the web gives again")
					if rested and key then
						rested[key] = nil
					end
					takeBack(b, ITEM.SHREDS, count(b, ITEM.SHREDS) - before)
					unmake(web)
				end,
			},
			{
				label = "the pick's three nuggets, then its rest",
				act = function(t, b)
					local pick = b:getItemById(ITEM.PICK, true)
					local stone, pos = makeBeside(30438)
					local before = count(b, ITEM.NUGGET)
					for _ = 1, 4 do
						if pick and stone then
							call(pickUse, "onUse", b, pick, b:getPosition(), stone, pos, false)
						end
					end
					t.check(count(b, ITEM.NUGGET) == before + 3, "three tagralt nuggets, no fourth (" .. (count(b, ITEM.NUGGET) - before) .. ")")
					local rest = b:getStorageValue(S.PickRest) - os.time()
					t.check(rest > 290 and rest <= 300, "the pick rests five minutes (" .. rest .. " s)")
					b:setStorageValue(S.PickRest, os.time() - 1)
					if pick and stone then
						call(pickUse, "onUse", b, pick, b:getPosition(), stone, pos, false)
					end
					t.check(count(b, ITEM.NUGGET) == before + 4, "after its rest the pick works again")
					takeBack(b, ITEM.NUGGET, count(b, ITEM.NUGGET) - before)
					unmake(stone)
				end,
			},
			{
				label = "honey, bark and cactus milk",
				act = function(t, b)
					local palm, palmPos = makeBeside(31375)
					local peeler = b:getItemById(ITEM.PEELER, true)
					local bark = count(b, ITEM.BARK)
					local peeled = palm and peeler and call(peelerUse, "onUse", b, peeler, b:getPosition(), palm, palmPos, false)
					t.check(peeled and count(b, ITEM.BARK) == bark + 1, "the bark peeler on a honey palm: honey palm bark")
					local glass = giveTest(ITEM.GLASS, 1)
					local honey = count(b, ITEM.HONEY)
					local filled = palm and glass and call(glassUse, "onUse", b, glass, b:getPosition(), palm, palmPos, false)
					t.check(filled and count(b, ITEM.HONEY) == honey + 1 and count(b, ITEM.GLASS) == savedItems[ITEM.GLASS], "an empty honey glass on the palm: a jar of honey, the glass used")
					unmake(palm)
					local cactus, cactusPos = makeBeside(31377)
					local auger = giveTest(ITEM.AUGER, 1)
					local milk = count(b, ITEM.MILK)
					local drilled = cactus and auger and call(augerUse, "onUse", b, auger, b:getPosition(), cactus, cactusPos, false)
					t.check(drilled and count(b, ITEM.MILK) == milk + 1, "the hand auger on a flowering cactus: cactus milk")
					unmake(cactus)
					takeBack(b, ITEM.BARK, count(b, ITEM.BARK) - bark)
					takeBack(b, ITEM.HONEY, count(b, ITEM.HONEY) - honey)
					takeBack(b, ITEM.MILK, count(b, ITEM.MILK) - milk)
					removeQuietly(auger)
				end,
			},
			{
				label = "ink from a slain biting book",
				act = function(t, b)
					local corpse, pos = makeBeside(ITEM.CORPSE)
					local vial = giveTest(ITEM.VIAL, 0)
					local inkBefore = count(b, ITEM.VIAL, FLUID_INK_TYPE)
					local filled = corpse and vial and call(fluidUse, "onUse", b, vial, b:getPosition(), corpse, pos, false)
					t.check(filled and count(b, ITEM.VIAL, FLUID_INK_TYPE) == inkBefore + 1, "an empty vial on a slain biting book: a vial of ink")
					if count(b, ITEM.VIAL, FLUID_INK_TYPE) > inkBefore then
						b:removeItem(ITEM.VIAL, 1, FLUID_INK_TYPE)
					end
					unmake(corpse)
				end,
			},
			-- ------------------------------------------------ Narsai (a full bag first), Shimun, Tefrit
			{ npc = "Narsai", say = "hi", expect = L("narsai", "greet") },
			{
				label = "Narsai's list waits for room",
				act = function(t, b)
					refuseItems()
				end,
			},
			{ npc = "Narsai", say = "mission", expect = false },
			{
				label = "no list into full bags",
				act = function(t, b)
					refuseNoMore()
					t.check(count(b, LISTS.Narsai) == savedItems[LISTS.Narsai] and b:getStorageValue(S.Narsai) == 1, "full bags: no list, the step waits (Narsai 1)")
				end,
			},
			{ npc = "Narsai", say = "mission", expect = L("narsai", "mission") },
			{
				label = "Narsai's ingredients",
				act = function(t, b)
					t.check(count(b, LISTS.Narsai) == savedItems[LISTS.Narsai] + 1 and b:getStorageValue(S.Narsai) == 2, "Narsai's list (Narsai 2)")
					giveIngredients(b, "Narsai")
				end,
			},
			{ npc = "Narsai", say = "ritual", expect = L("narsai", "ritual") },
			{ npc = "Narsai", say = "yes", expect = L("narsai", "thanks") },
			{ npc = "Shimun", say = "hi", expect = L("shimun", "greet") },
			{ npc = "Shimun", say = "mission", expect = L("shimun", "mission") },
			{
				label = "Shimun's ingredients, the vials still empty",
				act = function(t, b)
					t.check(count(b, LISTS.Shimun) == savedItems[LISTS.Shimun] + 1 and b:getStorageValue(S.Shimun) == 2, "Shimun's list (Shimun 2)")
					giveIngredients(b, "Shimun")
					giveVials(b, 0, 5)
				end,
			},
			{ npc = "Shimun", say = "ritual", expect = L("shimun", "ritual") },
			{ npc = "Shimun", say = "yes", expect = part(L("shimun", "ritual"), "^(I need.-%.)") },
			{
				label = "empty vials are no ink",
				act = function(t, b)
					t.check(b:getStorageValue(S.Shimun) == 2 and count(b, ITEM.VIAL, 0) == 5 and count(b, ITEM.HEART) == savedItems[ITEM.HEART] + 1, "five empty vials: nothing taken (Shimun 2)")
					giveVials(b, FLUID_INK_TYPE, 5)
				end,
			},
			{ npc = "Shimun", say = "ritual", expect = L("shimun", "ritual") },
			{ npc = "Shimun", say = "yes", expect = L("shimun", "thanks") },
			{
				label = "Shimun helped",
				act = function(t, b)
					t.check(b:getStorageValue(S.Shimun) == 3 and count(b, ITEM.VIAL, FLUID_INK_TYPE) == 0 and count(b, ITEM.VIAL, 0) == 5, "his ingredients taken, the five vials of ink, not the empty ones (Shimun 3)")
					b:removeItem(ITEM.VIAL, 5, 0)
				end,
			},
			{ npc = "Kallimae", say = "hi", expect = L("kallimae", "greet") },
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "helpedAsk") },
			{ npc = "Kallimae", say = "yes", expect = part(L("kallimae", "accepted"), "(Please seek them out.*)$") },
			{ npc = "Tefrit", say = "hi", expect = L("tefrit", "greet") },
			{ npc = "Tefrit", say = "mission", expect = saysAll(L("tefrit", "mission", "all")) },
			{
				label = "Tefrit's ingredients",
				act = function(t, b)
					t.check(count(b, LISTS.Tefrit) == savedItems[LISTS.Tefrit] + 1 and b:getStorageValue(S.Tefrit) == 2, "Tefrit's list (Tefrit 2)")
					giveIngredients(b, "Tefrit")
				end,
			},
			{ npc = "Tefrit", say = "ritual", expect = L("tefrit", "ritual") },
			{ npc = "Tefrit", say = "yes", expect = L("tefrit", "thanks") },
			{
				label = "the four helped",
				act = function(t, b)
					t.check(b:getStorageValue(S.Narsai) == 3 and b:getStorageValue(S.Tefrit) == 3, "Narsai and Tefrit helped")
					local text = log(b)
					t.check(text ~= nil and text:find("Members helped: 4/4", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
					-- (before the pilgrimage an omen shows nothing)
					local before = #heard
					call(owlMove, "onStepIn", b, nil, OWL_TREE, OWL_TREE)
					t.check(#heard == before and b:getStorageValue(S.Owl) < 2, "the owl before the pilgrimage: nothing")
				end,
			},
			-- ------------------------------------------------ the Midnight Pilgrimage
			{ npc = "Kallimae", say = "hi", expect = L("kallimae", "greet") },
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "helpedAsk") },
			{ npc = "Kallimae", say = "yes", expect = saysAll(L("kallimae", "pilgrimage", "all")) },
			{
				label = "the pilgrimage told",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 2 and b:getStorageValue(S.Owl) == 1, "the pilgrimage (step 2, OTServBR's owl 1)")
					local text = log(b)
					t.check(text ~= nil and text:find("Omens seen: 0/2", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "omensAsk") },
			{ npc = "Kallimae", say = "yes", expect = part(L("kallimae", "pilgrimage", 4), "(Find the owl and the tree.-%.)") },
			{
				label = "the owl",
				act = function(t, b)
					local covered, walkable = coversNear(owlMove, OWL_TREE)
					t.check(covered == 24 and walkable >= 1, "the owl's squares: every square within two of the tree (" .. covered .. ", " .. walkable .. " to stand on)")
					local before = #heard
					call(owlMove, "onStepIn", b, nil, OWL_TREE, OWL_TREE)
					t.check(heard[before + 1] == L("messages", "owl") and b:getStorageValue(S.Owl) == 2, "near the owl: " .. tostring(heard[before + 1]))
					t.check(heard[before + 2] == UPDATED, "the Quest Log says it changed (" .. tostring(heard[before + 2]) .. ")")
					call(owlMove, "onStepIn", b, nil, OWL_TREE, OWL_TREE)
					t.check(#heard == before + 2, "the owl once")
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "omensAsk") },
			{ npc = "Kallimae", say = "yes", expect = part(L("kallimae", "pilgrimage", 4), "(Find the owl and the tree.-%.)") },
			{
				label = "the bleeding tree, the goanna, the basin",
				act = function(t, b)
					local covered, walkable = coversNear(treeMove, BLEEDING_TREE)
					t.check(covered == 24 and walkable >= 1, "the bleeding tree's squares (" .. covered .. ", " .. walkable .. " to stand on)")
					local before = #heard
					call(treeMove, "onStepIn", b, nil, BLEEDING_TREE, BLEEDING_TREE)
					t.check(heard[before + 1] == L("messages", "tree") and b:getStorageValue(S.Tree) == 1, "near the bleeding tree: " .. tostring(heard[before + 1]))
					local goanna = false
					for _, c in ipairs(Game.getSpectators(GOANNA_SPAWN, false, false, 6, 6, 6, 6)) do
						goanna = goanna or (c:isMonster() and c:getName() == "Sun-Marked Goanna")
					end
					t.check(goanna, "the Sun-Marked Goanna at its spawn (" .. GOANNA_SPAWN:toString() .. ")")
					-- the basin: a ring worn refuses it, an empty slot takes the symbol, once
					local basin = topItem(BASIN)
					b:addItem(ITEM.RING, 1, false, 1, CONST_SLOT_RING)
					before = #heard
					call(basinUse, "onUse", b, basin, BASIN, nil, BASIN, false)
					local worn = b:getSlotItem(CONST_SLOT_RING)
					t.check(worn ~= nil and worn:getId() == ITEM.RING and b:getStorageValue(S.Basin) < 1 and heard[before + 1] == RING_WORN, "a ring worn: no symbol, and why (" .. tostring(heard[before + 1]) .. ")")
					if worn then
						worn:remove()
					end
					before = #heard
					call(basinUse, "onUse", b, basin, BASIN, nil, BASIN, false)
					worn = b:getSlotItem(CONST_SLOT_RING)
					t.check(worn ~= nil and worn:getId() == ITEM.SYMBOL and b:getStorageValue(S.Basin) == 1 and heard[before + 1] == L("messages", "basin"), "an empty ring slot: the Symbol of Sun and Sea (" .. tostring(heard[before + 1]) .. ")")
					if worn then
						worn:remove()
					end
					call(basinUse, "onUse", b, basin, BASIN, nil, BASIN, false)
					t.check(b:getSlotItem(CONST_SLOT_RING) == nil, "the basin once")
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "omensAsk") },
			{ npc = "Kallimae", say = "yes", expect = part(L("kallimae", "pilgrimage", 5), "^(Bring me.-%.)") },
			{
				label = "the goanna's hide, the bags full",
				act = function(t, b)
					giveTest(ITEM.HIDE, 1)
					refuseItems()
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "omensAsk") },
			{ npc = "Kallimae", say = "yes", expect = false },
			{
				label = "the cordon waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(b:getStorageValue(S.Mission) == 2 and count(b, ITEM.HIDE) == savedItems[ITEM.HIDE] + 1 and count(b, ITEM.CORDON) == savedItems[ITEM.CORDON], "full bags: no cordon, the hide kept (step 2)")
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "omensAsk") },
			{ npc = "Kallimae", say = "yes", expect = saysAll(L("kallimae", "reward", "all")) },
			{
				label = "the Blue and Golden Cordon",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 3 and count(b, ITEM.CORDON) == savedItems[ITEM.CORDON] + 1 and count(b, ITEM.HIDE) == savedItems[ITEM.HIDE], "the cordon, the hide taken (step 3)")
					-- (Alyxo's mission stands on its own since P0-F K4: the report no longer opens it)
					t.check(b:getStorageValue(S.Basin) == 2 and b:getStorageValue(S.Alyxo) < 1, "the basin closed (Basin 2); Alyxo's old key untouched (Twelve.Boss)")
					local text, done = KM.questLog(b, CATALOG, "Midnight Rituals")
					t.check(done and text ~= nil and text:find("Blue and Golden Cordon", 1, true) ~= nil, "the Quest Log: completed: " .. tostring(text))
					local basin = topItem(BASIN)
					call(basinUse, "onUse", b, basin, BASIN, nil, BASIN, false)
					t.check(b:getSlotItem(CONST_SLOT_RING) == nil, "after the report the basin gives nothing")
					local scissors = b:getItemById(ITEM.SCISSORS, true)
					local plant, pos = makeBeside(30426)
					local flowers = count(b, ITEM.FLOWERS)
					if plant and scissors then
						call(scissorsUse, "onUse", b, scissors, b:getPosition(), plant, pos, false)
					end
					t.check(scissors ~= nil and plant ~= nil and count(b, ITEM.FLOWERS) == flowers, "after the report the scissors cut nothing")
					unmake(plant)
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = false },
			-- ------------------------------------------------ characters OTServBR's code started
			{
				label = "a character OTServBR's code started on the pilgrimage",
				act = function(t, b)
					b:setStorageValue(S.Mission, -1)
					b:setStorageValue(S.Basin, -1)
					b:setStorageValue(S.Owl, 2)
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "omensAsk") },
			{
				label = "one OTServBR's code finished",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 2, "the pilgrimage found from its keys (step 2 written)")
					b:setStorageValue(S.Mission, -1)
					b:setStorageValue(S.Basin, 2)
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = false },
			{
				label = "one OTServBR's Kallimae had only told",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 3, "the mission done from its keys (Basin 2: step 3 written)")
					b:setStorageValue(S.Mission, -1)
					b:setStorageValue(S.Basin, -1)
					b:setStorageValue(S.Owl, -1)
					for _, key in ipairs({ S.Yonan, S.Narsai, S.Shimun, S.Tefrit }) do
						b:setStorageValue(key, 1)
					end
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = L("kallimae", "helpedAsk") },
			{
				label = "its step",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 1, "the members told: step 1 written")
				end,
			},
		},
		finish = function(t, b)
			KM.stopListening()
			refuseNoMore()
			for i = #made, 1, -1 do
				removeQuietly(made[i])
			end
			local worn = b:getSlotItem(CONST_SLOT_RING)
			if worn and (worn:getId() == ITEM.SYMBOL or worn:getId() == ITEM.RING) then
				worn:remove()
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
