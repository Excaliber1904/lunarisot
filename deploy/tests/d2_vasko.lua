-- Part D (2026-10-01): Vasko in Ingol (npc/vasko.lua), The Cradle of Monsters mission 1 "Access to the Laboratory" as
-- in TibiaWiki's transcript: "mission" asks for the meat of ten bugs and a mushroom pie; without them he asks again;
-- with them he takes them and the Laboratory door south of him (33792,32576,8, startup/tables/door_quest.lua) opens
-- for that player; the deeper floors' door stays closed (owner 2026-10-01: only his floor). The bot's Cradle storages
-- and these items are reset before and after. Needs 1 bot (run.ps1 -Bots 1 -Seconds 80 d2_vasko).
local BUG_MEAT, MUSHROOM_PIE = 24382, 16103
local CRADLE = Storage.Quest.U13_10.CradleOfMonsters
local ASK = "Doctor told me not to open the door for anyone. But doesn't give me enough food. Wants me to work for him but lets me starve. Not funny. You know what? Bring me some food and I will open the door for you. ... Bugs ... so tasty but I ate all of them down here. And mushrooms. They are most delicious when spiced and cooked. Mushroom pie! That's it. I want the meat of ten bugs and a mushroom pie."

local function reset(bot)
	for _, id in ipairs({ BUG_MEAT, MUSHROOM_PIE }) do
		local n = bot:getItemCount(id)
		if n > 0 then
			bot:removeItem(id, n)
		end
	end
	for _, key in ipairs({ CRADLE.QuestLine, CRADLE.Access.Laboratory }) do
		bot:setStorageValue(key, -1)
	end
end

local function said(text, extra)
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

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Vasko", lines = {
		{ "hi", "Hello, small one." },
		{ "mission", said(ASK, function(bot)
			return bot:getStorageValue(CRADLE.QuestLine) == 1 and bot:getStorageValue(CRADLE.Access.Laboratory) == -1, "quest log started, door still closed"
		end) },
		{ "mission", said(ASK, function(bot)
			-- no food yet: he asks again; now give the bot nine bug meat and a pie (one short)
			bot:addItem(BUG_MEAT, 9)
			bot:addItem(MUSHROOM_PIE, 1)
			return bot:getStorageValue(CRADLE.Access.Laboratory) == -1, "without the food: nothing opens"
		end) },
		{ "mission", said(ASK, function(bot)
			bot:addItem(BUG_MEAT, 1)
			return bot:getItemCount(BUG_MEAT) == 10 and bot:getItemCount(MUSHROOM_PIE) == 1, "one bug meat short: he asks again, nothing taken"
		end) },
		{ "mission", said("Mmmm, smells delicious! Thank you! You can pass now - and I can eat now.", function(bot)
			local gone = bot:getItemCount(BUG_MEAT) == 0 and bot:getItemCount(MUSHROOM_PIE) == 0
			local open = bot:getStorageValue(CRADLE.Access.Laboratory) == 1 and bot:getStorageValue(CRADLE.QuestLine) == 2
			return gone and open, "food taken: " .. tostring(gone) .. ", Laboratory key and quest log done: " .. tostring(open)
		end) },
		{ "mission", false },
		{ "bye", function(answers, bot)
			-- the doors as the server set them up: the Laboratory door uses the new key, the deeper floors' door the old one
			local lab = Tile(Position(33792, 32576, 8)):getItemById(6260)
			local deeper = Tile(Position(33796, 32561, 8)):getItemById(6258)
			local labOk = lab ~= nil and lab:getActionId() == CRADLE.Access.Laboratory
			local deeperOk = deeper ~= nil and deeper:getActionId() == CRADLE.Access.LowerIngol and bot ~= nil and bot:getStorageValue(CRADLE.Access.LowerIngol) == -1
			if bot then
				reset(bot)
			end
			return #answers == 1 and labOk and deeperOk, table.concat(answers, " | ") .. string.format(" (Laboratory door key %s, deeper door key %s and closed for the bot: %s)", lab and lab:getActionId() or "?", deeper and deeper:getActionId() or "?", tostring(deeperOk))
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if bot then
		reset(bot)
	end
	return dialogue(t)
end
