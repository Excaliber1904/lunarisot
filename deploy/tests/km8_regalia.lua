-- The Regalia of Suon, the Kilmaresh Quest's end (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_regalia.lua). Bot Tester 1:
--   * Yonan in the spoiler's lines: "the regalia of suon" and "regalia" without the four parts (ours), with them (both
--     lines), a "no", the "yes" (the Regalia into the bags, the four parts taken), a part lost before the "yes" (nothing
--     taken), the Regalia that does not fit: a full main backpack and full bags, the parts in a bag inside it (no bag
--     has a place for it; nothing taken); the Regalia's weight (TibiaWiki: 34.00 oz);
--   * the gryphon tamed through the mounts' own Action with the engine's call (the Regalia used on a gryphon made far
--     from the bot; the dice stubbed for the one call): without the gryphon mask it rejects the gift (the Regalia
--     kept), with the mask and a failed try it flies off (the Regalia kept), with the mask and a good try the Gryphon
--     mount, Gryphon Rider and the spoiler's words, the Regalia used up;
--   * a gryphon rider's greeting from Eshaya, Kallimae, Narsai and Taya (the spoiler), the usual one without the mount;
--   * Sun and Sea: not before the first five missions are done; then through A Shark in Need's real reward.
-- Everything is put back (storages, the mount, items, the head slot, achievements, the creatures made, the stubs,
-- position). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 300 km8_regalia
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys, ids and places: the old code's run must fail in its steps, not when the test
-- loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local S = { Title = K.First.Title, Rituals = K.Rituals.Mission, Boards = K.Boards.Mission, Ogres = K.Ogres.Mission, Shark = K.Shark.Mission, Questline = K.Questline }
-- (the mount itself lives in a reserved storage key Lua may not write: removeMount puts it back, the bot snapshot checks)
local KEYS = { S.Title, S.Rituals, S.Boards, S.Ogres, S.Shark, S.Questline }
local PARTS = { 31572, 31573, 31574, 31575 }
local ITEM = { REGALIA = 31576, MASK = 31369, WATERPROOF = 31634, FIGURINE = 31911 }
local ITEMS = { 31572, 31573, 31574, 31575, ITEM.REGALIA, ITEM.MASK, ITEM.WATERPROOF, ITEM.FIGURINE }
local MOUNT = 144
local NPCS = {
	["Yonan"] = Position(33922, 31513, 7),
	["Eshaya"] = Position(33913, 31497, 6),
	["Kallimae"] = Position(33935, 31484, 5),
	["Narsai"] = Position(33913, 31530, 7),
	["Taya"] = Position(33815, 31464, 7),
}
local ACHIEVEMENTS = { "Gryphon Rider", "Natural Born Cowboy", "Sun and Sea" }
local NO_PARTS = "Only with all four parts of the Regalia of Suon could I combine them into the full insignia." -- (ours)

local function line(group, key, index)
	local lines = KilmareshLines and KilmareshLines[group] and KilmareshLines[group][key]
	if not lines then
		return "(no line " .. group .. "." .. key .. ")"
	end
	if index == "all" then
		return lines
	end
	return lines[index or 1]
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
	local savedHead, aside = nil, nil -- the bot's own helmet, put aside while the mask is worn
	local hadMount, hadAchievement = false, {}
	local mountsUse
	local said = {} -- the bot's orange words (player:say), while the gryphon is tamed
	local realSay, hearing = nil, false
	local fillers = {} -- the labels that fill the main backpack for one step
	local FILLER = 3507 -- a label (0.10 oz, does not stack)
	local monsters = {}

	local function home(b)
		b:teleportTo(spot)
		b:addHealth(b:getMaxHealth())
		return b:getPosition() == spot
	end
	local function count(b, itemId)
		return b:getItemCount(itemId)
	end
	local function captureOr(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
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
	local function giveParts(except)
		for _, id in ipairs(PARTS) do
			if id ~= except then
				giveTest(id)
			end
		end
	end
	local function partsAsBefore(b)
		for _, id in ipairs(PARTS) do
			if count(b, id) ~= savedItems[id] then
				return false
			end
		end
		return true
	end
	local function partsGiven(b)
		for _, id in ipairs(PARTS) do
			if count(b, id) ~= savedItems[id] + 1 then
				return false
			end
		end
		return true
	end
	local function removeExtra(b, itemId)
		local extra = b:getItemCount(itemId) - savedItems[itemId]
		if extra > 0 then
			b:removeItem(itemId, extra)
		end
	end
	-- the mask on the head: the bot's own helmet goes into the test's bag (the same item, moved) and back by unwearMask
	local function wearMask(b)
		local worn = b:getSlotItem(CONST_SLOT_HEAD)
		if worn and worn:getId() ~= ITEM.MASK then
			if not worn:moveTo(testBag) then
				return false
			end
			aside = worn
		end
		b:addItem(ITEM.MASK, 1, false, 1, CONST_SLOT_HEAD)
		local now = b:getSlotItem(CONST_SLOT_HEAD)
		return now ~= nil and now:getId() == ITEM.MASK
	end
	local function unwearMask(b)
		local worn = b:getSlotItem(CONST_SLOT_HEAD)
		if worn and worn:getId() == ITEM.MASK then
			worn:remove()
		end
		if aside then
			aside:moveTo(b)
			aside = nil
		end
		local back = b:getSlotItem(CONST_SLOT_HEAD)
		return (back and back:getId() or nil) == savedHead
	end
	-- a gryphon made far from the bot (the bot never stands among monsters); taken away again, with its reward list
	local function make()
		local place = KM.freeNear(Position(33745, 31520, 7), 6)
		local m = place and Game.createMonster("Gryphon", place, false, true)
		if m then
			monsters[#monsters + 1] = m:getId()
		end
		return m
	end
	local function unmake(id)
		local m = Monster(id)
		if m then
			pcall(function()
				m:setReward(false)
			end)
			m:remove()
		end
		_G.GlobalBosses[id] = nil
	end
	-- the bot's orange words heard (player:say), for the bot only; put back by hearNoMore on every path
	local function hear()
		if hearing then
			return
		end
		hearing = true
		realSay = rawget(Player, "say")
		local method = Player.say
		rawset(Player, "say", function(self, text, ...)
			local ok, isBot = pcall(function()
				return self:getId() == botId
			end)
			if ok and isBot then
				said[#said + 1] = tostring(text)
			end
			return method(self, text, ...)
		end)
	end
	local function hearNoMore()
		if hearing then
			rawset(Player, "say", realSay)
			realSay, hearing = nil, false
		end
	end
	-- the Regalia used on the gryphon through the mounts' own Action, the dice (math.random) answering `roll` for the one
	-- call
	local function tame(b, gryphon, roll)
		local regalia = b:getItemById(ITEM.REGALIA, true)
		local realRandom = math.random
		math.random = function(...)
			if select("#", ...) == 1 and select(1, ...) == 100 then
				return roll
			end
			return realRandom(...)
		end
		local ok, result = pcall(KM.onUse, t, mountsUse, b, regalia, gryphon)
		math.random = realRandom
		if not ok then
			t.log("tame: " .. tostring(result))
			return false
		end
		return result
	end
	local function heard(text)
		for _, s in ipairs(said) do
			if s == text then
				return true
			end
		end
		return false
	end
	-- the main backpack and every bag in it filled to the last place with labels (the parts stay in the test's bag inside
	-- it): no bag has a place for a new item; emptyMain takes exactly those labels away again. (Engine chat M,
	-- 2026-10-15: since engine m04 a new item goes into a full main backpack's bags, as in real Tibia, finding (120);
	-- this case filled only the main backpack, which the old engine took for no place at all)
	local function fillMain(b)
		local main = b:getSlotItem(CONST_SLOT_BACKPACK)
		local containers, full = { main }, true
		for _, item in ipairs(main and main:getItems(true) or {}) do
			if item:isContainer() then
				containers[#containers + 1] = item
			end
		end
		for _, container in ipairs(containers) do
			for _ = 1, container:getEmptySlots(false) do
				local label = Game.createItem(FILLER, 1)
				if label and container:addItemEx(label) == RETURNVALUE_NOERROR then
					fillers[#fillers + 1] = label
				else
					removeQuietly(label)
				end
			end
			full = full and container:getEmptySlots(false) == 0
		end
		return main ~= nil and full
	end
	local function emptyMain()
		for _, label in ipairs(fillers) do
			removeQuietly(label)
		end
		fillers = {}
	end

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, b)
			local head = b:getSlotItem(CONST_SLOT_HEAD)
			savedHead = head and head:getId() or nil
			local main = b:getSlotItem(CONST_SLOT_BACKPACK)
			if not main or main:getEmptySlots(false) < 4 then
				error("Bot Tester 1's backpack needs 4 free places")
			end
			saved = KM.saveStorages(b, KEYS)
			for _, itemId in ipairs(ITEMS) do
				savedItems[itemId] = b:getItemCount(itemId)
			end
			hadMount = b:hasMount(MOUNT)
			for _, a in ipairs(ACHIEVEMENTS) do
				hadAchievement[a] = b:hasAchievement(a)
			end
			-- (the test takes the mount and a worn mask away again: it must not start with the bot's own)
			if hadMount or hadAchievement["Sun and Sea"] or savedHead == ITEM.MASK then
				error("Bot Tester 1 owns the Gryphon or Sun and Sea, or wears a gryphon mask: the test cannot put that back")
			end
			t.check(not ItemType(FILLER):isStackable(), "the filler label does not stack (it takes a place of its own)")
			testBag = Game.createItem(2854, 1)
			t.check(testBag ~= nil and b:addItemEx(testBag, false) == RETURNVALUE_NOERROR, "an empty backpack for the test in the bot's")
			for _, key in ipairs({ S.Title, S.Rituals, S.Boards, S.Ogres, S.Shark }) do
				b:setStorageValue(key, -1)
			end
			mountsUse = KM.captured(captureOr("data-otservbr-global/scripts/actions/mounts/mounts.lua"), "Action", "id", nil)
			t.check(mountsUse ~= nil and Kilmaresh.Regalia ~= nil, "the mounts' Action and the Regalia's library are there")
			t.check(ItemType(ITEM.REGALIA):getWeight() == 3400, "the Regalia of Suon weighs 34.00 oz (TibiaWiki): " .. ItemType(ITEM.REGALIA):getWeight())
			t.check(ItemType(ITEM.REGALIA):isMultiUse(), "the Regalia has the client's \"use with\" (multiuse): it can be used on a gryphon")
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ Yonan joins the parts
			{ npc = "Yonan", say = "hi", expect = line("yonan", "greet") },
			{ npc = "Yonan", say = "the regalia of suon", expect = NO_PARTS },
			{ npc = "Yonan", say = "regalia", expect = NO_PARTS },
			{
				label = "the four parts",
				act = function(t, b)
					giveParts()
					t.check(partsGiven(b), "the four parts in the bags")
				end,
			},
			{ npc = "Yonan", say = "the regalia of suon", expect = saysAll(line("yonan", "regaliaOffer", "all")) },
			{ npc = "Yonan", say = "no", expect = false },
			{
				label = "a no takes nothing",
				act = function(t, b)
					t.check(partsGiven(b) and count(b, ITEM.REGALIA) == savedItems[ITEM.REGALIA], "after a 'no' the parts are kept, no Regalia")
				end,
			},
			{ npc = "Yonan", say = "the regalia of suon", expect = saysAll(line("yonan", "regaliaOffer", "all")) },
			{
				label = "a part lost before the yes",
				act = function(t, b)
					b:removeItem(31573, 1)
				end,
			},
			{ npc = "Yonan", say = "yes", expect = NO_PARTS },
			{
				label = "nothing joined without the four",
				act = function(t, b)
					t.check(count(b, ITEM.REGALIA) == savedItems[ITEM.REGALIA] and count(b, 31572) == savedItems[31572] + 1, "three parts kept, no Regalia")
					giveTest(31573)
					t.check(fillMain(b), "the main backpack and its bags full (the parts in the test's bag inside it)")
				end,
			},
			{ npc = "Yonan", say = "the regalia of suon", expect = saysAll(line("yonan", "regaliaOffer", "all")) },
			{ npc = "Yonan", say = "yes", expect = false },
			{
				label = "the Regalia that does not fit",
				act = function(t, b)
					t.check(partsGiven(b) and count(b, ITEM.REGALIA) == savedItems[ITEM.REGALIA], "the Regalia did not fit (full bags): nothing taken, no Regalia")
					emptyMain()
				end,
			},
			{ npc = "Yonan", say = "the regalia of suon", expect = saysAll(line("yonan", "regaliaOffer", "all")) },
			{ npc = "Yonan", say = "yes", expect = line("yonan", "regaliaJoined") },
			{
				label = "the Regalia of Suon",
				act = function(t, b)
					t.check(count(b, ITEM.REGALIA) == savedItems[ITEM.REGALIA] + 1 and partsAsBefore(b), "the Regalia into the bags, the four parts taken")
				end,
			},
			-- ------------------------------------------------ the gryphon
			{
				label = "the gryphon tamed",
				act = function(t, b)
					hear()
					local g1 = make()
					t.check(g1 ~= nil, "a gryphon far from the bot")
					t.check(tame(b, g1, 1) == true and heard(line("gryphon", "rejects")) and not b:hasMount(MOUNT) and count(b, ITEM.REGALIA) == savedItems[ITEM.REGALIA] + 1, "without the gryphon mask: " .. line("gryphon", "rejects") .. " (the Regalia kept)")
					t.check(wearMask(b), "the gryphon mask worn")
					said = {}
					local id1 = g1 and g1:getId()
					t.check(tame(b, g1, 100) == true and heard(line("gryphon", "flewOff")) and not b:hasMount(MOUNT) and count(b, ITEM.REGALIA) == savedItems[ITEM.REGALIA] + 1 and Monster(id1) == nil, "a failed try with the mask: " .. line("gryphon", "flewOff") .. " (it leaves, the Regalia kept)")
					said = {}
					local g2 = make()
					local id2 = g2 and g2:getId()
					t.check(tame(b, g2, 1) == true and heard(line("gryphon", "tamed")) and b:hasMount(MOUNT) and b:hasAchievement("Gryphon Rider") and count(b, ITEM.REGALIA) == savedItems[ITEM.REGALIA] and Monster(id2) == nil, "a good try with the mask: " .. line("gryphon", "tamed") .. " (the Gryphon mount, Gryphon Rider, the Regalia used)")
					t.check(unwearMask(b), "the mask off, the bot's head as before")
					hearNoMore()
				end,
			},
			-- ------------------------------------------------ a gryphon rider's greetings
			{ npc = "Eshaya", say = "hi", expect = line("eshaya", "greetRider") },
			{ npc = "Kallimae", say = "hi", expect = line("kallimae", "greetRider") },
			{ npc = "Narsai", say = "hi", expect = line("narsai", "greetRider") },
			{ npc = "Taya", say = "hi", expect = line("taya", "greetRider") },
			{
				label = "the mount taken back",
				act = function(t, b)
					b:removeMount(MOUNT)
					t.check(not b:hasMount(MOUNT), "the Gryphon mount taken back for the next greeting")
				end,
			},
			{ npc = "Taya", say = "hi", expect = line("taya", "greet") },
			-- ------------------------------------------------ Sun and Sea
			{
				label = "Sun and Sea",
				act = function(t, b)
					b:setStorageValue(S.Title, 2)
					b:setStorageValue(S.Rituals, 3)
					b:setStorageValue(S.Boards, 3)
					t.check(Kilmaresh.Regalia.sunAndSea(b) == false and not b:hasAchievement("Sun and Sea"), "three of the first five missions done: no Sun and Sea")
					b:setStorageValue(S.Ogres, 3)
					b:setStorageValue(S.Shark, 1)
					giveTest(ITEM.WATERPROOF)
					t.check(Kilmaresh.Shark.reward(b) == true and b:getStorageValue(S.Shark) == 2 and b:hasAchievement("Sun and Sea"), "A Shark in Need's reward, the fifth mission: the achievement Sun and Sea")
					t.check(Kilmaresh.Regalia.sunAndSea(b) == false, "only once")
				end,
			},
		},
		finish = function(t, b)
			emptyMain()
			hearNoMore()
			for _, id in ipairs(monsters) do
				unmake(id)
			end
			for _, itemId in ipairs(ITEMS) do
				removeExtra(b, itemId)
			end
			t.check(unwearMask(b), "the bot's head slot as before: " .. tostring(savedHead))
			removeQuietly(testBag)
			if not hadMount and b:hasMount(MOUNT) then
				b:removeMount(MOUNT)
			end
			for _, a in ipairs(ACHIEVEMENTS) do
				if not hadAchievement[a] and b:hasAchievement(a) then
					b:removeAchievement(a)
				end
			end
			if saved then
				KM.restoreStorages(b, saved)
			end
			home(b)
		end,
	})
end
