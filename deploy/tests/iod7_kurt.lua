-- Child of Destiny, Captain Kurt (deploy/quests/isle-of-destiny.md, iod7): with a vocation and no stone yet he sends the
-- bot to his chest (the talk ends); the chest (a bag with the adventurer's stone and the Adventurers' Guild's letter,
-- once); his vocation greeting and its answers ("passage", any other word once, "no" -> "no" -> the cities); every
-- city's "So it's ..." line; "no" back to the city question; the passage: the festival items vanish with TibiaWiki's
-- message, town, harbour square, step 4, the Mainland mark; without a vocation "passage" is refused; then sail() to each
-- of the ten places (town, square), spaced out. The bot (a knight) is put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 150 iod7_kurt).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T
local S = COD.STORAGE

local rec, messages, placeUse, undoVocation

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

local function at(bot, pos)
	local p = bot:getPosition()
	return p.x == pos.x and p.y == pos.y and p.z == pos.z
end

local function port(key)
	for _, p in ipairs(COD.PORTS) do
		if p.key == key then
			return p
		end
	end
end

-- sail() to one place and back beside Kurt (2 teleports)
local function sailTo(key)
	return function(answers, bot)
		local p = port(key)
		local back = bot:getPosition()
		COD.sail(bot, p)
		local ok = at(bot, p.pos) and bot:getTown():getId() == p.town and COD.step(bot) == COD.STEP.SAILED
		bot:teleportTo(back)
		bot:setTown(Town(COD.TOWN))
		COD.setStep(bot, COD.STEP.VOCATION)
		return ok, string.format("sail to %s: %s, town %d", p.name, p.pos:toString(), p.town)
	end
end

local cityLines = {}
for _, key in ipairs({ "abdendriel", "ankrahmun", "carlin", "darashia", "edron", "libertybay", "porthope", "thais", "venore" }) do
	local p = port(key)
	cityLines[#cityLines + 1] = { p.words[1], one(T[p.line]) }
	cityLines[#cityLines + 1] = { "no", one(T["Kurt:107"]) }
end

local lines = {
	{ "hi", function(answers, bot)
		local ok = #answers == 1 and answers[1] == T["Kurt:4"]
		-- his chest
		local chest = Tile(COD.POS.kurtChest) and Tile(COD.POS.kurtChest):getItemById(COD.ITEM.CHEST)
		local bags = bot:getItemCount(COD.ITEM.BAG)
		messages.clear()
		if chest then
			placeUse.onUse(bot, chest, COD.POS.kurtChest, nil, COD.POS.kurtChest, false)
		end
		local letterOk = false
		for _, bag in ipairs(bot:getSlotItem(CONST_SLOT_BACKPACK):getItems(true)) do
			if bag:getId() == COD.ITEM.BAG and bag:isContainer() then
				local stone, letter = false, false
				for _, inner in ipairs(Container(bag.uid):getItems()) do
					stone = stone or inner:getId() == COD.ITEM.STONE
					letter = letter or (inner:getId() == COD.ITEM.PARCHMENT and (inner:getAttribute(ITEM_ATTRIBUTE_TEXT) or ""):find("Adventurers Guild", 1, true) ~= nil)
				end
				letterOk = letterOk or (stone and letter)
			end
		end
		local got = chest ~= nil and bot:getItemCount(COD.ITEM.BAG) == bags + 1 and letterOk and bot:getStorageValue(S.StoneChest) == 1 and messages.messages[#messages.messages] == "You have found a bag."
		if chest then
			placeUse.onUse(bot, chest, COD.POS.kurtChest, nil, COD.POS.kurtChest, false)
		end
		local again = messages.messages[#messages.messages] == "The chest is empty." and bot:getItemCount(COD.ITEM.BAG) == bags + 1
		return ok and got and again, table.concat(answers, " | ") .. " (the talk ends; the chest: a bag with the stone and the letter, then empty)"
	end },
	{ "hi", one((T["Kurt:8"]:gsub("|VOCATION|", "knight"):gsub("|PLAYERNAME|", "Bot Tester 1"))), channel = "say" },
	{ "maybe", one(T["Kurt:101"]) },
	{ "passage", one(T["Kurt:103"]) },
}
for _, l in ipairs(cityLines) do
	lines[#lines + 1] = l
end
local more = {
	{ "thais peninsula", one(T["Kurt:105"]) },
	{ "yes", one(T["Kurt:109"], function(bot)
		local p = port("peninsula")
		local ok = at(bot, p.pos) and bot:getTown():getId() == TOWNS_LIST.THAIS and COD.step(bot) == COD.STEP.SAILED and bot:getStorageValue(Storage.Dawnport.Mainland) == 1
		local vanished = bot:getItemCount(COD.ITEM.SWORD) == 0 and bot:getItemCount(COD.ITEM.RUNES) == 0
		local said = false
		for _, m in ipairs(messages.messages) do
			said = said or m == T["TW:festivalItems"]
		end
		COD.setStep(bot, COD.STEP.VOCATION)
		bot:setTown(Town(COD.TOWN))
		return ok and vanished and said, "the Thais Peninsula pier, town Thais, step 4, the Mainland mark; the festival items gone with TibiaWiki's message"
	end) },
}
for _, l in ipairs(more) do
	lines[#lines + 1] = l
end
-- back to Kurt (a new case places the bot beside him again): "no" -> "no" -> the city question; then no vocation
local cases = {
	{ npc = "Captain Kurt", lines = lines },
	{ npc = "Captain Kurt", lines = {
		{ "hi", one((T["Kurt:8"]:gsub("|VOCATION|", "knight"):gsub("|PLAYERNAME|", "Bot Tester 1"))) },
		{ "no", one(T["Kurt:96"]) },
		{ "no", one(joined(T["Kurt:98"], T["Kurt:99"])) },
		{ "venore", one(T["Kurt:80"]) },
		{ "no", one(T["Kurt:107"], function(bot)
			undoVocation = IODT.noVocation(bot)
			return true, "now without a vocation"
		end) },
		{ "bye", function(answers)
			return #answers >= 1, table.concat(answers, " | ")
		end },
		{ "hi", one((T["Kurt:6"]:gsub("|PLAYERNAME|", "Bot Tester 1"))) },
		{ "passage", one(T["Kurt:12"], function(bot)
			undoVocation()
			undoVocation = nil
			return COD.step(bot) == COD.STEP.VOCATION, "no passage; a knight again"
		end) },
		{ "bye", function(answers)
			return #answers >= 1, table.concat(answers, " | ")
		end },
		-- sail() to the other places, one per line (2 teleports each)
		{ "hi", sailTo("abdendriel"), channel = "say" },
		{ "hi", sailTo("ankrahmun"), channel = "say" },
		{ "hi", sailTo("carlin"), channel = "say" },
		{ "hi", sailTo("darashia"), channel = "say" },
		{ "hi", sailTo("edron"), channel = "say" },
		{ "hi", sailTo("libertybay"), channel = "say" },
		{ "hi", sailTo("porthope"), channel = "say" },
		{ "hi", sailTo("thais"), channel = "say" },
		{ "hi", sailTo("venore"), channel = "say" },
	} },
}
local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")(cases)

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	if not t.check(bot:getName() == "Bot Tester 1" and bot:getVocation():getBaseId() == VOCATION.BASE_ID.KNIGHT, "Bot Tester 1 is a knight") then
		return t.done()
	end
	rec = IODT.record(bot)
	IODT.reset(bot)
	COD.setStep(bot, COD.STEP.VOCATION)
	bot:setTown(Town(COD.TOWN))
	-- festival items to vanish at the passage
	bot:addItem(COD.ITEM.SWORD, 1)
	bot:addItem(COD.ITEM.RUNES, 10)
	messages = IODT.captureMessages(bot)
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/child_of_destiny/child_of_destiny_places.lua")) do
		for _, call in ipairs(object.calls) do
			if call[1] == "aid" then
				placeUse = object
			end
		end
	end
	local finish = t.done
	t.done = function()
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			if undoVocation then
				undoVocation()
			end
			local fixed = IODT.restore(b, rec)
			t.check(IODT.statsKept(b, rec) and b:getTown():getId() == rec.town, "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
