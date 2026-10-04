-- Child of Destiny, the cellars (deploy/quests/isle-of-destiny.md, iod6): the four cellar doors with Canary's quest door
-- script (no key: sealed; the own key: open, the bot in the doorway); the 16 cellar chests by unique id (their items,
-- once, "The chest is empty.", no capacity: nothing given); the Weaponmaster (the knight's greeting, "choice", "no"
-- dropped, the axe and the sword, once, the second greeting ends the talk); the hole into the sorcerer dungeon exists
-- and leads down (one server tick there); Yandur's rune heals to full. The bot (a knight) is put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 120 iod6_cellars).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T
local S = COD.STORAGE

local DOORS = {
	{ name = "knight", pos = Position(32085, 31988, 8), closed = 1644, open = 1645, key = S.KnightDoor, front = Position(32085, 31989, 8) },
	{ name = "paladin", pos = Position(32112, 31988, 8), closed = 1644, open = 1645, key = S.PaladinDoor, front = Position(32112, 31989, 8) },
	{ name = "sorcerer", pos = Position(32085, 32003, 8), closed = 1676, open = 1677, key = S.SorcererDoor, front = Position(32085, 32002, 8) },
	{ name = "druid", pos = Position(32111, 32003, 8), closed = 6203, open = 6204, key = S.DruidDoor, front = Position(32111, 32002, 8) },
}
local SEALED = "The door seems to be sealed against unwanted intruders."

local rec, messages, questDoor, cellarUse, placeUse

local function itemAt(pos, id)
	local tile = Tile(pos)
	return tile and tile:getItemById(id)
end

local function last()
	return messages.messages[#messages.messages] or "(none)"
end

local function one(text, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text
		local detail = table.concat(answers, " | ")
		if ok and extra and bot then
			local good, more = extra(bot)
			ok, detail = good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function joined(...)
	return table.concat({ ... }, " ")
end

-- the doors and chests run in the checks of the Weaponmaster's lines (each a few teleports at most)
local function doorCase(door)
	return function(bot)
		local item = itemAt(door.pos, door.closed)
		if not item then
			return false, door.name .. " door: not on the map"
		end
		messages.clear()
		IODT.visit(bot, door.front, bot:getPosition(), function(b)
			questDoor.onUse(b, item, b:getPosition(), nil, door.pos, false)
		end)
		local sealed = last() == SEALED and itemAt(door.pos, door.closed) ~= nil
		bot:setStorageValue(door.key, 1)
		local stood = IODT.visit(bot, door.front, bot:getPosition(), function(b)
			questDoor.onUse(b, item, b:getPosition(), nil, door.pos, false)
			return b:getPosition()
		end)
		local opened = itemAt(door.pos, door.open)
		if opened then
			opened:transform(door.closed)
		end
		bot:setStorageValue(door.key, -1)
		return sealed and stood == door.pos, door.name .. " door: sealed without the key, open with it"
	end
end

local function chestsCase(uids)
	return function(bot)
		local report = {}
		local ok = true
		for _, uid in ipairs(uids) do
			local items = COD.CHESTS[uid]
			local before = {}
			for _, e in ipairs(items) do
				before[e[1]] = bot:getItemCount(e[1])
			end
			messages.clear()
			local chest = IODT.chest(uid)
			-- the fake is undone whatever the handler does (left in place it would refuse every later chest and gift)
			local noCap = IODT.fake(bot, "getFreeCapacity", 0)
			local used = pcall(cellarUse.onUse, bot, chest, nil, nil, nil, false)
			noCap()
			local refused = used and last():find("too heavy", 1, true) ~= nil
			cellarUse.onUse(bot, chest, nil, nil, nil, false)
			local got = true
			for _, e in ipairs(items) do
				got = got and bot:getItemCount(e[1]) - before[e[1]] == e[2]
			end
			messages.clear()
			cellarUse.onUse(bot, chest, nil, nil, nil, false)
			local empty = last() == "The chest is empty."
			for _, e in ipairs(items) do
				local extra = bot:getItemCount(e[1]) - before[e[1]]
				if extra > 0 then
					bot:removeItem(e[1], extra)
				end
			end
			ok = ok and refused and got and empty
			report[#report + 1] = string.format("%d%s", uid, (refused and got and empty) and "" or "!")
		end
		return ok, "chests " .. table.concat(report, " ") .. ": too heavy without capacity, their items, then empty"
	end
end

local cases = {
	doorCase(DOORS[1]), doorCase(DOORS[2]), doorCase(DOORS[3]), doorCase(DOORS[4]),
	chestsCase({ 61900, 61901, 61902, 61903 }), chestsCase({ 61907, 61908, 61909, 61910 }),
	chestsCase({ 61911, 61912, 61913, 61914 }), chestsCase({ 61915, 61916, 61917, 61918 }),
	function(bot)
		-- the sorcerer dungeon's hole (created at startup) leads down; one tick there (skeletons below)
		local hole = itemAt(COD.POS.hole, COD.ITEM.HOLE)
		local south = Position(COD.POS.hole.x, COD.POS.hole.y + 1, COD.POS.hole.z)
		-- a step onto it (a teleport does not change the floor)
		local below = hole and IODT.visit(bot, south, bot:getPosition(), function(b)
			b:move(DIRECTION_NORTH)
			return b:getPosition()
		end)
		return hole ~= nil and below ~= nil and below.z == COD.POS.hole.z + 1, "the hole at " .. COD.POS.hole:toString() .. " leads down" .. (below and (" to " .. below:toString()) or "")
	end,
	function(bot)
		-- Yandur's rune heals to full
		bot:addHealth(-100)
		local rune = itemAt(COD.POS.yandurRune, COD.ITEM.YANDUR_RUNE)
		if rune then
			placeUse.onUse(bot, rune, COD.POS.yandurRune, nil, COD.POS.yandurRune, false)
		end
		return rune ~= nil and bot:getHealth() == bot:getMaxHealth(), "Yandur's rune heals to full"
	end,
}

local function withCase(i, check)
	return function(answers, bot)
		local good, what = cases[i](bot)
		local ok, detail = check(answers, bot)
		return ok and good, detail .. "; " .. what
	end
end

local any = function(answers)
	return #answers >= 1, table.concat(answers, " | ")
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Weaponmaster", lines = {
		{ "hi", function(answers, bot)
			return #answers == 1 and answers[1] == T["Weaponmaster:2"]:gsub("|PLAYERNAME|", bot:getName()), table.concat(answers, " | ")
		end },
		{ "choice", one(T["Weaponmaster:4"]) },
		{ "mace", one(joined(T["Weaponmaster:6"], T["Weaponmaster:7"], T["Weaponmaster:8"])) },
		{ "no", function(answers, bot)
			return #answers == 0 and bot:getStorageValue(S.Weapon) ~= 1, "no answer, no weapon (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "axe", one(T["Weaponmaster:10"]) },
		{ "yes", one(T["Weaponmaster:15"], function(bot)
			return bot:getStorageValue(S.Weapon) == 1 and bot:getItemCount(7773) == rec.axes + 1, "the steel axe, Weapon 1"
		end) },
		{ "bye", "Farewell then, adventurer!" },
		{ "hi", function(answers, bot)
			local ok = #answers == 1 and answers[1] == T["Weaponmaster:19"]:gsub("|PLAYERNAME|", bot:getName())
			bot:setStorageValue(S.Weapon, -1)
			return ok, table.concat(answers, " | ") .. " (the talk ends; now Weapon reset)"
		end },
		{ "hi", any, channel = "say" },
		{ "sword", one(joined(T["Weaponmaster:12"], T["Weaponmaster:13"])) },
		{ "yes", one(T["Weaponmaster:15"], function(bot)
			return bot:getItemCount(7774) == rec.swords + 1, "the jagged sword"
		end) },
		{ "bye", "Farewell then, adventurer!" },
		-- the doors, chests, hole and rune (the visits take the bot away from the Weaponmaster: greetings, answers
		-- not checked)
		{ "hi", withCase(1, any), channel = "say" },
		{ "hi", withCase(2, any), channel = "say" },
		{ "hi", withCase(3, any), channel = "say" },
		{ "hi", withCase(4, any), channel = "say" },
		{ "hi", withCase(5, any), channel = "say" },
		{ "hi", withCase(6, any), channel = "say" },
		{ "hi", withCase(7, any), channel = "say" },
		{ "hi", withCase(8, any), channel = "say" },
		{ "hi", withCase(9, any), channel = "say" },
		{ "hi", withCase(10, any), channel = "say" },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	if not t.check(bot:getVocation():getBaseId() == VOCATION.BASE_ID.KNIGHT, "Bot Tester 1 is a knight (the Weaponmaster)") then
		return t.done()
	end
	rec = IODT.record(bot)
	rec.axes, rec.swords = bot:getItemCount(7773), bot:getItemCount(7774)
	IODT.reset(bot)
	messages = IODT.captureMessages(bot)
	questDoor = t.capture("data/scripts/actions/doors/quest_door.lua")[1]
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/child_of_destiny/child_of_destiny_places.lua")) do
		for _, call in ipairs(object.calls) do
			if call[1] == "uid" then
				cellarUse = object
			elseif call[1] == "aid" then
				placeUse = object
			end
		end
	end
	local finish = t.done
	t.done = function()
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = IODT.restore(b, rec)
			t.check(IODT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
