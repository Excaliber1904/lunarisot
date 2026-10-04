-- Child of Destiny from start to end (deploy/quests/isle-of-destiny.md, iod9), with the real NPCs and handlers: the
-- Oracle (level 8 faked for her greeting only) sends the bot to the Isle; Neill's "skip" ends the festival; the Gate of
-- Initiates northwards (the congratulation); Narai makes it a paladin (the short version); the paladin cellar's door and
-- its bow chest; Kurt's chest; Kurt sails it to Thais. The bot (a knight living in Thais) is put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 110 iod9_full).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T
local S = COD.STORAGE

local GATE = COD.POS.gate[1]
local SOUTH = Position(GATE.x, GATE.y + 1, GATE.z)
local DOOR = { pos = Position(32112, 31988, 8), closed = 1644, open = 1645, front = Position(32112, 31989, 8) }

local rec, messages, undoLevel, questDoor, cellarUse, placeUse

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

local function any(extra)
	return function(answers, bot)
		local ok, detail = #answers >= 1, table.concat(answers, " | ")
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function named(text, bot)
	return (text:gsub("|PLAYERNAME|", bot:getName()))
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "The Oracle", lines = {
		{ "hi", function(answers, bot)
			return #answers == 1 and answers[1] == named(T["Oracle:6"], bot), table.concat(answers, " | ")
		end },
		{ "yes", one(T["Oracle:8"]) },
		{ "yes", one(T["Oracle:12"], function(bot)
			undoLevel()
			undoLevel = nil
			return COD.step(bot) == COD.STEP.ISLE and bot:getTown():getId() == COD.TOWN, "on the Isle, town 4, step 1"
		end) },
	} },
	{ npc = "Neill", lines = {
		{ "hi", any() },
		{ "skip", one(T["Neill:46"]) },
		{ "yes", one(T["Neill:48"], function(bot)
			return COD.step(bot) == COD.STEP.FESTIVAL, "step 2"
		end) },
		{ "bye", any(function(bot)
			-- the gate northwards (one tick)
			messages.clear()
			IODT.visit(bot, SOUTH, bot:getPosition(), function(b)
				b:teleportTo(GATE)
			end)
			local said = false
			for _, m in ipairs(messages.messages) do
				said = said or m == T["TW:congratulations"]
			end
			return said and bot:getStorageValue(S.Gate) == 1, "through the gate: the congratulation"
		end) },
	} },
	{ npc = "Paladin Narai", lines = {
		{ "hi", any() },
		{ "information", any() },
		{ "short", any() },
		{ "yes", one(T["Narai:175"]) },
		{ "yes", any(function(bot)
			return bot:getVocation():getBaseId() == VOCATION.BASE_ID.PALADIN and bot:getStorageValue(S.PaladinDoor) == 1 and COD.step(bot) == COD.STEP.VOCATION and IODT.statsKept(bot, rec), "a paladin, the cellar key, step 3, stats kept"
		end) },
		{ "bye", any(function(bot)
			-- the cellar door and the bow chest
			local door = Tile(DOOR.pos) and Tile(DOOR.pos):getItemById(DOOR.closed)
			local stood = door and IODT.visit(bot, DOOR.front, bot:getPosition(), function(b)
				questDoor.onUse(b, door, b:getPosition(), nil, DOOR.pos, false)
				return b:getPosition()
			end)
			local opened = Tile(DOOR.pos) and Tile(DOOR.pos):getItemById(DOOR.open)
			if opened then
				opened:transform(DOOR.closed)
			end
			local bows = bot:getItemCount(3350)
			cellarUse.onUse(bot, IODT.chest(61909), nil, nil, nil, false)
			return stood == DOOR.pos and bot:getItemCount(3350) == bows + 1, "the paladin cellar's door opens, the bow chest gives the bow"
		end) },
	} },
	{ npc = "Captain Kurt", lines = {
		{ "hi", one(T["Kurt:4"], function(bot)
			local chest = Tile(COD.POS.kurtChest) and Tile(COD.POS.kurtChest):getItemById(COD.ITEM.CHEST)
			if chest then
				placeUse.onUse(bot, chest, COD.POS.kurtChest, nil, COD.POS.kurtChest, false)
			end
			return bot:getStorageValue(S.StoneChest) == 1, "his chest opened"
		end) },
		{ "hi", function(answers, bot)
			local want = T["Kurt:8"]:gsub("|VOCATION|", "paladin"):gsub("|PLAYERNAME|", bot:getName())
			return #answers == 1 and answers[1] == want, table.concat(answers, " | ")
		end, channel = "say" },
		{ "yes", one(T["Kurt:103"]) },
		{ "thais", one(T["Kurt:76"]) },
		{ "yes", one(T["Kurt:109"], function(bot)
			local p = bot:getPosition()
			return p.x == 32310 and p.y == 32210 and p.z == 6 and bot:getTown():getId() == TOWNS_LIST.THAIS and COD.step(bot) == COD.STEP.SAILED and COD.vocationLog(bot):find("Thais", 1, true) ~= nil, "Thais harbour, town Thais, step 4, the Quest Log says so"
		end) },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = IODT.record(bot)
	IODT.reset(bot)
	bot:setVocation(Vocation(VOCATION.ID.NONE))
	undoLevel = IODT.fake(bot, "getLevel", 8)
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
		if undoLevel then
			undoLevel()
		end
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = IODT.restore(b, rec)
			t.check(b:getVocation():getId() == rec.vocation and b:getTown():getId() == rec.town and IODT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
