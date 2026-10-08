-- The Boards that Mean the World, Alyxo's mission of the Kilmaresh Quest (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_boards.lua). Bot Tester 1 walks the mission end to end:
--   * Alyxo's greeting and plain topics as CipSoft wrote them; before Fafnar's Wrath she sends players to Eshaya;
--   * the offer after Fafnar's Wrath (TibiaWiki BR's lines), the three demons: their kill scripts (for every player who
--     hurt the demon and was sent for it), her reminder, the report;
--   * the three favours, each at its word: the cultists (the kill script: the most damage by the damage map, a summon's
--     for its master, recent damage only, not a sharing party's leader as such, the two monsters only, up to 300), the
--     lyre (Moe tells where it is and keys the sealed door, the bag behind the door, Black Bert's lyre), the small
--     tortoise; a second tortoise petrified; the other four animals and the achievement;
--   * the last report: what is missing, a full bag, the Sunray Emblem once (OTServBR gave one at every "yes");
--   * the Net (Fishing): the water's catches, a real scorpion and bat in the net, the tool shops;
--   * the Quest Log at every step; characters OTServBR's code started go on where they were.
-- The bot never goes where monsters are: the NPCs come to it, and the far handlers are called with it. Everything is put
-- back (storages, items, the achievement, the NPCs, position). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 300 km4_boards
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the mission's keys, ids and places: the old code's run, without
-- lib/quests/kilmaresh_boards.lua, must fail in its steps, not when the test loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local BK = K.Boards or {}
local S = {
	Mission = BK.Mission or 46943, Cultists = BK.Cultists or 46944, Tasks = BK.Tasks or 46945, LyreDoor = BK.LyreDoor or 46946,
	Gifts = BK.Gifts or 46947,
	Xogixath = K.Twelve.Xogixath, Bragrumol = K.Twelve.Bragrumol, Mozradek = K.Twelve.Mozradek,
	OldBoss = K.Twelve.Boss, OldCultists = K.Thirteen.Fafnar, OldLyre = K.Thirteen.Lyre, OldPresent = K.Thirteen.Presente,
	Title = K.First.Title, Favor = K.Sixth.Favor, Questline = K.Questline,
}
local KEYS = {}
for _, key in pairs(S) do
	KEYS[#KEYS + 1] = key
end
local ITEM = {
	LYRE = 31447, TORTOISE = 31445, PETRIFIED = 31446, EMBLEM = 31574, CALAMARY = 31486, FROG = 31488, SCORPION = 31485,
	BAT = 31487, NET = 31489, CAVE_RAT = 33946,
}
local ITEMS = {}
for _, id in pairs(ITEM) do
	ITEMS[#ITEMS + 1] = id
end
local ACHIEVEMENT = "Sculptor Apprentice"
local UPDATED = "Your questlog has been updated."
local SEALED = "The door seems to be sealed against unwanted intruders." -- (data/scripts/actions/doors/quest_door.lua)
local PETRIFIED_LINE = "Here is your small petrified tortoise." -- (ours)

local NPCS = {
	["Alyxo"] = Position(33941, 31465, 7),
	["Moe"] = Position(33909, 31495, 5),
}
local LYRE_DOOR = Position(33793, 31474, 9)
local LYRE_BAG = Position(33792, 31472, 9)
local LYRE_BAG_UID = 57529
local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/059_kilmaresh_quest.lua")
local MISSION_NAME = "The Boards that Mean the World"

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
-- one of Alyxo's plain topics by one of its words (its first line)
local function topic(word)
	local topics = KilmareshLines and KilmareshLines.alyxo and KilmareshLines.alyxo.topics or {}
	for _, tp in ipairs(topics) do
		for _, w in ipairs(tp.words) do
			if w == word then
				return tp.lines[1]
			end
		end
	end
	return "(no topic " .. word .. ")"
end
local function part(line, pattern)
	return line:match(pattern) or line
end
-- her own sentences for an open favour (the report of the demons names the three)
local function favourLine(which)
	local asked = L("alyxo", "demonsDone", "all")
	if type(asked) ~= "table" then
		return asked
	end
	if which == "cultists" then
		return part(asked[2], "^(On the one hand.-%.)")
	elseif which == "lyre" then
		return part(asked[2], "(On the other hand.-bring it back%.)")
	end
	return asked[3]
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

	local saved, savedItems, hadAchievement = nil, {}, false
	local testBag = nil -- an empty backpack in the bot's: room for what the test hands out (removed by finish)
	local demon, cultistDeath, lyreUse, doorUse, netUse = {}, nil, nil, nil, nil
	local heard = {}
	local stubbed, realAddItemEx = false, nil
	local monsters = {} -- creatures the test made (removed by finish)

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
	local function clearHeard()
		for i = #heard, 1, -1 do
			heard[i] = nil
		end
	end

	-- the engine refuses the bot's items of `onlyId` (as full bags do) until refuseNoMore; other players are not touched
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
	-- the engine refuses to take the bot's items of `onlyId` until removalNoMore (a removal that fails)
	local removeStubbed, realRemoveItem = false, nil
	local function refuseRemoval(onlyId)
		if removeStubbed then
			return
		end
		local method = Player.removeItem
		realRemoveItem, removeStubbed = rawget(Player, "removeItem"), true
		rawset(Player, "removeItem", function(self, itemId, ...)
			local ok, refuse = pcall(function()
				return self:getId() == botId and itemId == onlyId
			end)
			if ok and refuse then
				return false
			end
			return method(self, itemId, ...)
		end)
	end
	local function removalNoMore()
		if removeStubbed then
			rawset(Player, "removeItem", realRemoveItem)
			removeStubbed = false
		end
	end

	-- what the bot says (Creature:say) while `fn` runs
	local function sayings(b, fn)
		local said, real = {}, rawget(Player, "say")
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
		local ok, err = pcall(fn)
		rawset(Player, "say", real)
		if not ok then
			t.log("sayings: " .. tostring(err))
		end
		return said
	end

	-- math.random answers `value` while `fn` runs (the net's chances)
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

	local function removeQuietly(item)
		if item then
			pcall(function()
				item:remove()
			end)
		end
	end

	-- what the test itself hands out goes into its own backpack; never onto the map
	local function giveTest(id, n)
		local item = Game.createItem(id, n or 1)
		if item and testBag and testBag:addItemEx(item) == RETURNVALUE_NOERROR then
			return item
		end
		removeQuietly(item)
		return nil
	end
	-- what an NPC or a handler gave, taken back again once counted (the main backpack keeps its room)
	local function takeBack(b, itemId, n)
		if n and n > 0 then
			b:removeItem(itemId, n)
		end
	end

	-- a demon's death as its script sees it: the players who hurt it (the bot and a player who is not online)
	local function demonDies(name, b)
		local creature = {
			getDamageMap = function()
				return { [b:getId()] = { total = 1000, ticks = 0 }, [268435455] = { total = 10, ticks = 0 } }
			end,
			getName = function()
				return name
			end,
		}
		return call(demon[name], "onDeath", creature)
	end
	-- a cultist's death: the creature's name and its damage map ({ [creature id] = { total, ticks } }, real ids); whose
	-- kill it is goes by the damage (the engine's mostDamageKiller names a party's leader, L61)
	local function cultistDies(name, map, partyLeader)
		map = map or {}
		local creature = {
			getName = function()
				return name
			end,
			getDamageMap = function()
				return map
			end,
		}
		-- the killers the engine would hand over for that map, as the old code read them (Creature::onDeath: the creature
		-- with the most recent damage, a summon's master; or, by its party rule, a sharing party's leader when given)
		local killer, most = nil, 0
		local now, inFight = systemTime(), configManager.getNumber(configKeys.PZ_LOCKED)
		for id, e in pairs(map) do
			local c = Creature(id)
			if c and e.total > most and now - e.ticks <= inFight then
				killer, most = c, e.total
			end
		end
		if killer and killer:getMaster() then
			killer = killer:getMaster()
		end
		-- (with its party rule: a sharing party's leader, named whatever the damage)
		killer = partyLeader or killer
		return call(cultistDeath, "onDeath", creature, nil, killer, killer)
	end
	-- the bot's own damage, just now
	local function byBot()
		return { [botId] = { total = 100, ticks = systemTime() } }
	end
	-- a creature made far from the bot (removed by finish)
	local function makeFar(name)
		local place = KM.freeNear(Position(33745, 31520, 7), 6)
		local m = place and Game.createMonster(name, place, false, true)
		if m then
			monsters[#monsters + 1] = m:getId()
		end
		return m
	end
	-- the quest door's handler on the lyre's door: the map door's action id, a stand-in for the item (no real door turns
	-- and the bot is not moved: the handler's teleport goes to where the bot stands)
	local function tryDoor(b)
		local tile = Tile(LYRE_DOOR)
		local door = tile and tile:getItemById(9558)
		local opened = nil
		local item = {
			itemid = 9558,
			actionid = door and door:getActionId() or 0,
			transform = function(self, id)
				opened = id
				return true
			end,
			getPosition = function()
				return LYRE_DOOR
			end,
		}
		call(doorUse, "onUse", b, item, LYRE_DOOR, nil, b:getPosition(), false)
		return opened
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
			hadAchievement = b:hasAchievement(ACHIEVEMENT)
			testBag = Game.createItem(2854, 1)
			t.check(testBag ~= nil and b:addItemEx(testBag, false) == RETURNVALUE_NOERROR, "an empty backpack for the test in the bot's")
			for _, key in ipairs(KEYS) do
				b:setStorageValue(key, -1)
			end
			local base = "data-otservbr-global/scripts/quests/kilmaresh_quest/"
			for _, name in ipairs({ "Xogixath", "Bragrumol", "Mozradek" }) do
				demon[name] = KM.captured(captureOr(base .. "creaturescripts_" .. name:lower() .. ".lua"), "CreatureEvent", "register", nil)
			end
			cultistDeath = KM.captured(captureOr(base .. "creaturescripts_fafnar.lua"), "CreatureEvent", "register", nil)
			lyreUse = KM.captured(captureOr(base .. "actions_lyre.lua"), "Action", "uid", LYRE_BAG_UID)
			-- (the net's one Action is An Ancient Feud's, for cave rats; it hands the rest to the Kilmaresh Quest)
			netUse = KM.captured(captureOr("data-otservbr-global/scripts/quests/grimvale/ancient_feud_items.lua"), "Action", "id", ITEM.NET)
			doorUse = KM.captured(captureOr("data/scripts/actions/doors/quest_door.lua"), "Action", "id", 9558)
			t.check(demon.Xogixath ~= nil and demon.Bragrumol ~= nil and demon.Mozradek ~= nil and cultistDeath ~= nil and lyreUse ~= nil and doorUse ~= nil, "the demons', the cultists', the bag's and the quest door's scripts are there")
			heard = KM.listen(b)
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ Alyxo before Fafnar's Wrath: CipSoft's greeting and topics
			{ npc = "Alyxo", say = "hi", expect = L("alyxo", "greet") },
			{ npc = "Alyxo", say = "mission", expect = saysAll(L("alyxo", "notYet", "all")) },
			{ npc = "Alyxo", say = "lyre", expect = false },
			{ npc = "Alyxo", say = "fafnar", expect = topic("fafnar") },
			{ npc = "Alyxo", say = "job", expect = topic("job") },
			{ npc = "Alyxo", say = "dwarfs", expect = topic("dwarves") },
			{ npc = "Alyxo", say = "time", expect = "It is exactly |TIME|." },
			{ npc = "Alyxo", say = "mozradek", expect = topic("xogixath") },
			{
				label = "a demon slain before the mission",
				act = function(t, b)
					demonDies("Xogixath", b)
					t.check(b:getStorageValue(S.Xogixath) < 1, "no credit before Alyxo asked for it")
					t.check(log(b) == nil, "the Quest Log: no mission yet")
				end,
			},
			{
				label = "Fafnar's Wrath done",
				act = function(t, b)
					b:setStorageValue(S.Title, 2)
				end,
			},
			-- ------------------------------------------------ the offer and the three demons
			{ npc = "Alyxo", say = "hi", expect = L("alyxo", "greet") },
			{ npc = "Alyxo", say = "mission", expect = saysAll(L("alyxo", "offer", "all")) },
			{ npc = "Alyxo", say = "no", expect = false },
			{ npc = "Alyxo", say = "yes", expect = false },
			{
				label = "nothing taken without a yes",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) < 1, "a 'no' takes nothing (no step)")
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "offer") },
			{ npc = "Alyxo", say = "yes", expect = saysAll(L("alyxo", "accepted", "all")) },
			{
				label = "the mission taken",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 1, "step 1: the three demons")
					t.check(b:getStorageValue(S.Xogixath) == 1 and b:getStorageValue(S.Bragrumol) == 1 and b:getStorageValue(S.Mozradek) == 1, "the three demons to kill (their keys 1)")
					t.check(b:getStorageValue(S.Questline) == 1, "the Kilmaresh entry in the Quest Log")
					local text = log(b)
					t.check(text ~= nil and text:find("Demons killed: 0/3", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "demonsAsk") },
			{ npc = "Alyxo", say = "yes", expect = part(L("alyxo", "accepted", "last"), "(One of the demons is called.*)$") },
			{
				label = "the demons die",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 1, "no report without the demons (step 1)")
					clearHeard()
					demonDies("Xogixath", b)
					demonDies("Bragrumol", b)
					t.check(b:getStorageValue(S.Xogixath) == 2 and b:getStorageValue(S.Bragrumol) == 2 and b:getStorageValue(S.Mozradek) == 1, "two demons slain: their keys 2, the third still 1")
					t.check(heardOf(UPDATED) == 2, "the Quest Log's message for each (" .. heardOf(UPDATED) .. ")")
					demonDies("Xogixath", b)
					t.check(heardOf(UPDATED) == 2, "a demon slain twice counts once")
					local text = log(b)
					t.check(text ~= nil and text:find("Demons killed: 2/3", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "demonsAsk") },
			{ npc = "Alyxo", say = "yes", expect = part(L("alyxo", "accepted", "last"), "(One of the demons is called.*)$") },
			{
				label = "the third demon",
				act = function(t, b)
					demonDies("Mozradek", b)
					t.check(b:getStorageValue(S.Mozradek) == 2, "Mozradek slain")
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "demonsAsk") },
			{ npc = "Alyxo", say = "yes", expect = saysAll(L("alyxo", "demonsDone", "all")) },
			{
				label = "the three favours",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 2 and b:getStorageValue(S.Cultists) == 0, "step 2: the favours, no cultist counted yet")
					local asked = L("alyxo", "demonsDone", "all")
					local second = type(asked) == "table" and asked[2] or ""
					local third = type(asked) == "table" and asked[3] or ""
					t.check(second:find("{Fafnar cultists}", 1, true) ~= nil and second:find("a precious and important object", 1, true) ~= nil and not second:find("{a precious", 1, true) and third:find("special present", 1, true) ~= nil and not third:find("{special present}", 1, true), "her request highlights the cultists only (the object and the present have no recorded answer)")
					local text = log(b)
					t.check(text ~= nil and text:find("0/300", 1, true) ~= nil and text:find("ivory lyre", 1, true) ~= nil and text:find("small tortoise", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			-- ------------------------------------------------ the Fafnar cultists
			{
				label = "cultists slain",
				act = function(t, b)
					local now = systemTime()
					local long = now - configManager.getNumber(configKeys.PZ_LOCKED) - 1000 -- longer ago than the in-fight time
					-- (each check counts what its own deaths added: one failing does not carry into the next)
					local function counted(fn)
						local before = math.max(0, b:getStorageValue(S.Cultists))
						fn()
						return math.max(0, b:getStorageValue(S.Cultists)) - before
					end
					local rat = makeFar("Rat")
					local ratId = rat and rat:getId() or 0
					t.check(counted(function()
						cultistDies("Burning Gladiator", { [botId] = { total = 100, ticks = now }, [ratId] = { total = 900, ticks = now } })
					end) == 1, "a gladiator: the bot's damage beside a monster's larger one counts for the bot (only players count)")
					-- the bot's summon (the rat, far from the bot, its summon for this one call and removed at once)
					local summoned = rat ~= nil and rat:setMaster(b)
					local bySummon = counted(function()
						cultistDies("Priestess of the Wild Sun", { [ratId] = { total = 300, ticks = now } })
					end)
					if rat then
						rat:remove()
					end
					t.check(summoned and bySummon == 1, "a priestess by the bot's summon counts for the bot")
					-- the engine's party rule (creature.cpp 557-560): while a party shares experience it names the party's leader
					-- for any member's damage, however old or small; here the bot as such a leader, its own hit older than the
					-- in-fight time (the old code counted it)
					t.check(counted(function()
						cultistDies("Burning Gladiator", { [botId] = { total = 100, ticks = long } }, b)
					end) == 0, "the bot named as a sharing party's leader, its own damage too old: nothing counted")
					local wild = makeFar("Rat")
					t.check(wild ~= nil and counted(function()
						cultistDies("Black Sphinx Acolyte", { [botId] = { total = 100, ticks = now } })
						cultistDies("Burning Gladiator", {})
						cultistDies("Burning Gladiator", { [botId] = { total = 100, ticks = long } })
						cultistDies("Burning Gladiator", wild and { [wild:getId()] = { total = 900, ticks = now } } or {})
					end) == 0, "another creature, no damage, the bot's damage longer ago than the in-fight time, a wild monster's kill: nothing counted")
					if wild then
						wild:remove()
					end
					t.check(b:getStorageValue(S.Cultists) == 2, "two cultists counted in all")
				end,
			},
			{ npc = "Alyxo", say = "fafnar cultists", expect = favourLine("cultists") },
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "tasksAsk") },
			{ npc = "Alyxo", say = "yes", expect = favourLine("cultists") },
			{
				label = "the 300th cultist",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 2, "no emblem with the favours open")
					b:setStorageValue(S.Cultists, 298)
					clearHeard()
					cultistDies("Burning Gladiator", byBot())
					t.check(b:getStorageValue(S.Cultists) == 299 and heardOf(UPDATED) == 0, "299: no message yet")
					cultistDies("Burning Gladiator", byBot())
					t.check(b:getStorageValue(S.Cultists) == 300 and heardOf(UPDATED) == 1, "300: the Quest Log's message")
					cultistDies("Burning Gladiator", byBot())
					t.check(b:getStorageValue(S.Cultists) == 300, "it stays at 300")
				end,
			},
			{ npc = "Alyxo", say = "fafnar cultists", expect = L("alyxo", "cultists") },
			{
				label = "the cultists reported",
				act = function(t, b)
					t.check(b:getStorageValue(S.Tasks) == 1, "the cultists' favour done (bit 1)")
					local text = log(b)
					t.check(text ~= nil and text:find("reported", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
					local before = b:getStorageValue(S.Cultists)
					cultistDies("Burning Gladiator", byBot())
					t.check(b:getStorageValue(S.Cultists) == before, "after the report no more counting")
				end,
			},
			{ npc = "Alyxo", say = "fafnar cultists", expect = topic("fafnar") },
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "tasksAsk") },
			{ npc = "Alyxo", say = "yes", expect = favourLine("lyre") },
			-- ------------------------------------------------ the lyre: Moe, the sealed door, the bag
			{ npc = "Alyxo", say = "lyre", expect = favourLine("lyre") },
			{
				label = "the sealed door before Moe",
				act = function(t, b)
					local tile = Tile(LYRE_DOOR)
					local door = tile and tile:getItemById(9558)
					t.check(door ~= nil and door:getActionId() == S.LyreDoor, "the lyre's door is keyed to Moe's word (action id " .. tostring(door and door:getActionId()) .. ")")
					clearHeard()
					t.check(tryDoor(b) == nil and heardOf(SEALED) == 1, "before Moe told: sealed")
				end,
			},
			{ npc = "Moe", say = "hi", expect = L("moe", "greet") },
			{ npc = "Moe", say = "lyre", expect = saysAll(L("moe", "lyre", "all")) },
			{
				label = "the door and the bag",
				act = function(t, b)
					t.check(b:getStorageValue(S.LyreDoor) == 1, "Moe told: the door's key set")
					clearHeard()
					t.check(tryDoor(b) == 9559 and heardOf(SEALED) == 0, "the door opens for the bot now")
					local bag = QW.itemByUid(LYRE_BAG, LYRE_BAG_UID)
					t.check(bag ~= nil, "the bag behind the door")
					local lyres = count(b, ITEM.LYRE)
					clearHeard()
					call(lyreUse, "onUse", b, bag, LYRE_BAG, nil, LYRE_BAG, false)
					t.check(count(b, ITEM.LYRE) == lyres + 1 and heardOf("You have found an ivory lyre.") == 1, "the ivory lyre from the bag")
					call(lyreUse, "onUse", b, bag, LYRE_BAG, nil, LYRE_BAG, false)
					t.check(count(b, ITEM.LYRE) == lyres + 1 and heardOf("It is empty.") == 1, "one lyre at a time")
					t.check(b:getStorageValue(S.LyreDoor) == 2, "the lyre taken: its key 2 (the door still opens)")
					-- the lyre put away (a depot, a friend): the bag gives no second one (Black Bert sells it for 50,000)
					takeBack(b, ITEM.LYRE, 1)
					call(lyreUse, "onUse", b, bag, LYRE_BAG, nil, LYRE_BAG, false)
					t.check(count(b, ITEM.LYRE) == lyres and heardOf("It is empty.") == 2, "one lyre per character: the bag is empty after it")
					t.check(tryDoor(b) == 9559, "the door still opens after the lyre is taken")
					giveTest(ITEM.LYRE) -- (as bought from Black Bert)
				end,
			},
			{ npc = "Alyxo", say = "hi", expect = L("alyxo", "greet") },
			{ npc = "Alyxo", say = "lyre", expect = L("alyxo", "lyre") },
			{
				label = "the lyre given",
				act = function(t, b)
					t.check(b:getStorageValue(S.Tasks) == 3 and count(b, ITEM.LYRE) == savedItems[ITEM.LYRE], "the lyre's favour done (bits 1+2), the lyre taken")
					local bag = QW.itemByUid(LYRE_BAG, LYRE_BAG_UID)
					call(lyreUse, "onUse", b, bag, LYRE_BAG, nil, LYRE_BAG, false)
					t.check(count(b, ITEM.LYRE) == savedItems[ITEM.LYRE], "after it the bag gives none")
				end,
			},
			{ npc = "Alyxo", say = "lyre", expect = false },
			{ npc = "Moe", say = "hi", expect = L("moe", "greet") },
			{ npc = "Moe", say = "lyre", expect = false },
			-- ------------------------------------------------ the small tortoise, the animals
			{ npc = "Alyxo", say = "hi", expect = L("alyxo", "greet") },
			{ npc = "Alyxo", say = "small tortoise", expect = favourLine("present") },
			{
				label = "a tortoise and a calamary",
				act = function(t, b)
					giveTest(ITEM.TORTOISE)
					giveTest(ITEM.CALAMARY)
				end,
			},
			{ npc = "Alyxo", say = "calamary", expect = part(L("alyxo", "tortoise"), "^(.-figurine%.)") },
			{ npc = "Alyxo", say = "small tortoise", expect = L("alyxo", "tortoise") },
			{
				label = "the present given",
				act = function(t, b)
					t.check(b:getStorageValue(S.Tasks) == 7, "the three favours done (bits 1+2+4)")
					t.check(count(b, ITEM.TORTOISE) == savedItems[ITEM.TORTOISE] and count(b, ITEM.CALAMARY) == savedItems[ITEM.CALAMARY], "the tortoise and the calamary taken")
					t.check(b:getStorageValue(S.Gifts) == 3, "two animals given (bits 1+2)")
					giveTest(ITEM.TORTOISE)
					giveTest(ITEM.CALAMARY)
				end,
			},
			{ npc = "Alyxo", say = "calamary", expect = false },
			{ npc = "Alyxo", say = "small tortoise", expect = PETRIFIED_LINE },
			{
				label = "the second tortoise petrified",
				act = function(t, b)
					t.check(count(b, ITEM.PETRIFIED) == savedItems[ITEM.PETRIFIED] + 1 and count(b, ITEM.TORTOISE) == savedItems[ITEM.TORTOISE], "a small petrified tortoise for the bot, the tortoise taken")
					t.check(count(b, ITEM.CALAMARY) == savedItems[ITEM.CALAMARY] + 1, "a second calamary is not taken")
					takeBack(b, ITEM.PETRIFIED, 1)
					takeBack(b, ITEM.CALAMARY, 1)
					giveTest(ITEM.TORTOISE)
					refuseItems(ITEM.PETRIFIED)
				end,
			},
			{ npc = "Alyxo", say = "small tortoise", expect = false },
			{
				label = "no figurine without room",
				act = function(t, b)
					refuseNoMore()
					t.check(count(b, ITEM.TORTOISE) == savedItems[ITEM.TORTOISE] + 1 and count(b, ITEM.PETRIFIED) == savedItems[ITEM.PETRIFIED], "full bags: the tortoise kept, no figurine")
					refuseRemoval(ITEM.TORTOISE)
				end,
			},
			{ npc = "Alyxo", say = "small tortoise", expect = false },
			{
				label = "no figurine when the tortoise cannot go",
				act = function(t, b)
					removalNoMore()
					t.check(count(b, ITEM.TORTOISE) == savedItems[ITEM.TORTOISE] + 1 and count(b, ITEM.PETRIFIED) == savedItems[ITEM.PETRIFIED], "the tortoise's removal refused: the figurine taken back")
					takeBack(b, ITEM.TORTOISE, 1)
					giveTest(ITEM.FROG)
					giveTest(ITEM.SCORPION)
				end,
			},
			{ npc = "Alyxo", say = "scared frog", expect = part(L("alyxo", "tortoise"), "^(.-figurine%.)") },
			{ npc = "Alyxo", say = "bat", expect = false },
			{ npc = "Alyxo", say = "scorpion", expect = part(L("alyxo", "tortoise"), "^(.-figurine%.)") },
			{
				label = "four animals",
				act = function(t, b)
					t.check(b:getStorageValue(S.Gifts) == 15 and not (b:hasAchievement(ACHIEVEMENT) and not hadAchievement), "four animals (bits 1+2+4+8), no achievement yet")
					giveTest(ITEM.BAT)
				end,
			},
			{ npc = "Alyxo", say = "bat", expect = part(L("alyxo", "tortoise"), "^(.-figurine%.)") },
			{
				label = "Sculptor Apprentice",
				act = function(t, b)
					t.check(b:getStorageValue(S.Gifts) == 31 and b:hasAchievement(ACHIEVEMENT), "the five animals: the achievement Sculptor Apprentice")
					t.check(count(b, ITEM.FROG) == savedItems[ITEM.FROG] and count(b, ITEM.SCORPION) == savedItems[ITEM.SCORPION] and count(b, ITEM.BAT) == savedItems[ITEM.BAT], "the frog, the scorpion and the bat taken")
					refuseItems(ITEM.EMBLEM)
				end,
			},
			-- ------------------------------------------------ the last report
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "tasksAsk") },
			{ npc = "Alyxo", say = "yes", expect = false },
			{
				label = "the emblem waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(b:getStorageValue(S.Mission) == 2 and count(b, ITEM.EMBLEM) == savedItems[ITEM.EMBLEM], "full bags: no emblem (step 2)")
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "tasksAsk") },
			{ npc = "Alyxo", say = "yes", expect = saysAll(L("alyxo", "reward", "all")) },
			{
				label = "the Sunray Emblem",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 3 and count(b, ITEM.EMBLEM) == savedItems[ITEM.EMBLEM] + 1, "the Sunray Emblem (step 3)")
					local text, done = log(b)
					t.check(done and text ~= nil and text:find("Sunray Emblem", 1, true) ~= nil, "the Quest Log: completed: " .. tostring(text))
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = false },
			{ npc = "Alyxo", say = "yes", expect = false },
			{
				label = "one emblem",
				act = function(t, b)
					t.check(count(b, ITEM.EMBLEM) == savedItems[ITEM.EMBLEM] + 1, "no second emblem (OTServBR gave one at every 'yes')")
					takeBack(b, ITEM.EMBLEM, 1)
					giveTest(ITEM.TORTOISE)
				end,
			},
			{ npc = "Alyxo", say = "small tortoise", expect = PETRIFIED_LINE },
			{
				label = "after the mission",
				act = function(t, b)
					t.check(count(b, ITEM.PETRIFIED) == savedItems[ITEM.PETRIFIED] + 1, "she still petrifies a tortoise")
					takeBack(b, ITEM.PETRIFIED, 1)
				end,
			},
			-- ------------------------------------------------ the Net (Fishing)
			{
				label = "the net on the water",
				act = function(t, b)
					local water = nil
					for x = 33730, 33748 do
						for y = 31525, 31540 do
							local tile = Tile(Position(x, y, 7))
							local ground = tile and tile:getGround()
							if not water and ground and ground:getId() >= 629 and ground:getId() <= 634 then
								water = Position(x, y, 7)
							end
						end
					end
					t.check(water ~= nil, "Kilmaresh's sea (shallow water) south of Shimun")
					local net = giveTest(ITEM.NET)
					local ground = water and Tile(water):getGround()
					local before = { count(b, ITEM.TORTOISE), count(b, ITEM.CALAMARY) }
					clearHeard()
					withRandom(1, function()
						call(netUse, "onUse", b, net, b:getPosition(), ground, water, false)
					end)
					t.check(count(b, ITEM.TORTOISE) == before[1] + 1 and heardOf(L("net", "tortoise")) == 1, "a small tortoise: " .. L("net", "tortoise"))
					takeBack(b, ITEM.TORTOISE, count(b, ITEM.TORTOISE) - before[1])
					withRandom(12, function()
						call(netUse, "onUse", b, net, b:getPosition(), ground, water, false)
					end)
					t.check(count(b, ITEM.CALAMARY) == before[2] + 1 and heardOf(L("net", "calamary")) == 1, "a calamary: " .. L("net", "calamary"))
					takeBack(b, ITEM.CALAMARY, count(b, ITEM.CALAMARY) - before[2])
					withRandom(13, function()
						call(netUse, "onUse", b, net, b:getPosition(), ground, water, false)
					end)
					t.check(count(b, ITEM.TORTOISE) == before[1] and count(b, ITEM.CALAMARY) == before[2] and heardOf(L("net", "nothing")) == 1, "nothing: " .. L("net", "nothing"))
				end,
			},
			{
				label = "the net on a scorpion and a bat",
				act = function(t, b)
					local net = b:getItemById(ITEM.NET, true)
					local place = KM.freeNear(Position(33745, 31520, 7), 6)
					local function make(name)
						local m = place and Game.createMonster(name, place, false, true)
						if m then
							monsters[#monsters + 1] = m:getId()
						end
						return m
					end
					local scorpion = make("Scorpion")
					-- (its id kept now: a creature the net takes is removed, and its userdata answers no id afterwards)
					local scorpionId = scorpion and scorpion:getId()
					t.check(net ~= nil and scorpion ~= nil, "a net, and a scorpion far from the bot")
					local before = count(b, ITEM.SCORPION)
					local said = {}
					withRandom(100, function()
						said = sayings(b, function()
							call(netUse, "onUse", b, net, b:getPosition(), scorpion, place, false)
						end)
					end)
					t.check(count(b, ITEM.SCORPION) == before and Creature(scorpion:getId()) ~= nil and said[1] == L("net", "scorpionEscapes"), "it escapes: " .. tostring(said[1]))
					withRandom(1, function()
						said = sayings(b, function()
							call(netUse, "onUse", b, net, b:getPosition(), scorpion, place, false)
						end)
					end)
					t.check(count(b, ITEM.SCORPION) == before + 1 and scorpionId ~= nil and Creature(scorpionId) == nil and said[1] == L("net", "scorpion"), "caught, and gone from the world: " .. tostring(said[1]))
					takeBack(b, ITEM.SCORPION, count(b, ITEM.SCORPION) - before)
					local bat = make("Bat")
					local bats = count(b, ITEM.BAT)
					withRandom(100, function()
						said = sayings(b, function()
							call(netUse, "onUse", b, net, b:getPosition(), bat, place, false)
						end)
					end)
					t.check(bat ~= nil and said[1] == L("net", "batEscapes") and count(b, ITEM.BAT) == bats, "the bat flutters away: " .. tostring(said[1]))
					withRandom(1, function()
						said = sayings(b, function()
							call(netUse, "onUse", b, net, b:getPosition(), bat, place, false)
						end)
					end)
					t.check(count(b, ITEM.BAT) == bats + 1 and said[1] == L("net", "bat"), "the bat caught: " .. tostring(said[1]))
					takeBack(b, ITEM.BAT, count(b, ITEM.BAT) - bats)
					local rat = make("Rat")
					local result = nil
					withRandom(1, function()
						result = call(netUse, "onUse", b, net, b:getPosition(), rat, place, false)
					end)
					t.check(rat ~= nil and result == false and Creature(rat:getId()) ~= nil, "a rat is no catch for this net")
					-- An Ancient Feud's cave rat still goes its own way
					local caveRat = make("Cave Rat")
					local caveRatId = caveRat and caveRat:getId()
					local rats = count(b, ITEM.CAVE_RAT)
					withRandom(1, function()
						call(netUse, "onUse", b, net, b:getPosition(), caveRat, place, false)
					end)
					t.check(caveRatId ~= nil and count(b, ITEM.CAVE_RAT) == rats + 1 and Creature(caveRatId) == nil, "a cave rat: An Ancient Feud's catch as before")
					takeBack(b, ITEM.CAVE_RAT, count(b, ITEM.CAVE_RAT) - rats)
				end,
			},
			{
				label = "who sells a net and a lyre",
				act = function(t, b)
					local function sells(path, clientId, price)
						local ok, config = pcall(t.npcConfig, path)
						-- (the shop loader takes clientId or clientid: Black Bert's list has the second)
						for _, offer in ipairs(ok and config and config.shop or {}) do
							if (offer.clientId or offer.clientid) == clientId and offer.buy == price then
								return true
							end
						end
						return false
					end
					t.check(sells("data-otservbr-global/npc/tefrit.lua", ITEM.NET, 50), "Tefrit sells a net for 50 gold (TibiaWiki)")
					t.check(sells("data-otservbr-global/npc/black_bert.lua", ITEM.LYRE, 50000), "Black Bert sells an ivory lyre for 50,000 gold (TibiaWiki)")
				end,
			},
			-- ------------------------------------------------ characters OTServBR's code started
			-- (the old code kept no "done" key: it gave the emblem with the achievement, so the achievement means done)
			{
				label = "a character the old code rewarded",
				act = function(t, b)
					for _, key in ipairs({ S.Mission, S.Cultists, S.Tasks, S.LyreDoor }) do
						b:setStorageValue(key, -1)
					end
					b:setStorageValue(S.OldBoss, 4)
					b:setStorageValue(S.OldCultists, 301)
					b:setStorageValue(S.OldLyre, 4)
					b:setStorageValue(S.OldPresent, 3)
					t.check(b:hasAchievement(ACHIEVEMENT), "it holds Sculptor Apprentice (the old code's mark of the emblem)")
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = false },
			{ npc = "Alyxo", say = "yes", expect = false },
			{
				label = "no second emblem for it",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 3 and count(b, ITEM.EMBLEM) == savedItems[ITEM.EMBLEM], "done from its achievement (step 3 written), no emblem")
					for _, key in ipairs({ S.Mission, S.Cultists, S.Tasks, S.LyreDoor }) do
						b:setStorageValue(key, -1)
					end
					b:removeAchievement(ACHIEVEMENT)
					b:setStorageValue(S.OldCultists, 151)
					b:setStorageValue(S.OldPresent, 1)
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "tasksAsk") },
			{
				label = "one the old code had sent to the favours",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 2 and b:getStorageValue(S.Cultists) == 150 and b:getStorageValue(S.Tasks) == 2 and b:getStorageValue(S.LyreDoor) == 2, "step 2, 150 cultists (its count began at 1), the lyre given, the door open (key 2)")
					for _, key in ipairs({ S.Mission, S.Cultists, S.Tasks, S.LyreDoor }) do
						b:setStorageValue(key, -1)
					end
					b:setStorageValue(S.OldCultists, 300)
					b:setStorageValue(S.OldLyre, 3)
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "tasksAsk") },
			{
				label = "its 300 and its lyre found",
				act = function(t, b)
					t.check(b:getStorageValue(S.Cultists) == 300 and b:getStorageValue(S.Tasks) < 1 and b:getStorageValue(S.LyreDoor) == 2, "its 300 kept (its 'done'), the lyre found but not given: the bag gives no second")
					for _, key in ipairs({ S.Mission, S.Cultists, S.Tasks, S.LyreDoor }) do
						b:setStorageValue(key, -1)
					end
					b:setStorageValue(S.OldBoss, 3)
					b:setStorageValue(S.OldCultists, 301)
					b:setStorageValue(S.OldLyre, -1)
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "tasksAsk") },
			{
				label = "one that had only reported the demons",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 2 and b:getStorageValue(S.Tasks) < 1 and b:getStorageValue(S.Cultists) < 1, "step 2 with nothing done: the old counter's 301 (it counted for everyone) is not taken")
					for _, key in ipairs({ S.Mission, S.Cultists, S.Tasks, S.LyreDoor }) do
						b:setStorageValue(key, -1)
					end
					b:setStorageValue(S.OldBoss, 2)
				end,
			},
			{ npc = "Alyxo", say = "mission", expect = L("alyxo", "demonsAsk") },
			{
				label = "one sent for the demons",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == 1, "the demons asked: step 1 written")
				end,
			},
		},
		finish = function(t, b)
			KM.stopListening()
			refuseNoMore()
			removalNoMore()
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
			if not hadAchievement and b:hasAchievement(ACHIEVEMENT) then
				b:removeAchievement(ACHIEVEMENT)
			elseif hadAchievement and not b:hasAchievement(ACHIEVEMENT) then
				b:addAchievement(ACHIEVEMENT)
			end
			KM.restoreStorages(b, saved)
			home(b)
		end,
	})
end
