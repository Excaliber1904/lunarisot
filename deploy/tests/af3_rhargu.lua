-- An Ancient Feud, step 3 (deploy/LION-SANCTUM-DESIGN.md): Rhargu (moved next to the bot in the temple for the talk,
-- then back to her cave) asks for food once Domizian knows (TibiaWiki's lines) and gives the empty cask; "lost cask";
-- "Do you have my food?" -> "yes" without it (our line); the food made with the real item scripts: the net on cave
-- rats (created outside the Thais temple, never next to the bot; a catch forced and an escape forced), salt, the
-- cask's five steps, the hydra egg on the Hyaena Lairs' campfire and on an oven; then "yes" gives the torch and the
-- goblin zombie cask (stage 4); "lost torch". Bot Tester 1's quest storages and items are reset before and after.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 af3_rhargu).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local RHARGU_SPOT = Position(33171, 32536, 12)
local RAT_SPOT = Position(32312, 32122, 7) -- outside the Thais temple (no protection zone)
local CAMPFIRE = Position(33160, 32394, 11)
local DEMAND = "None of your business, the undead! On the other hand .. they haven't done so much for us. Gave us some talismans for our shamans. But no food! I asked for it. They never brought it. ... If you bring me the food I wish for, I could end this. Or tell you how to end it. But you have to bring me a boar haunch, those are so tasty! And a hard-boiled hydra egg. Always wanted to try one. ... Also, take this cask and fill it with salted cave rats. My favourite snack! At last, bring me five lion manes. Want to decorate my cave with them, grhrr. And make sure you can take this cask."
local CASK_AGAIN = "Also, take this cask and fill it with salted cave rats. My favourite snack! At last, bring me five lion manes. Want to decorate my cave with them, grhrr. And make sure you can take this cask."
local THANKS = "Give me! And take this. A special torch, made of sandalwood. Burn down the bone shrine at the dragon skeleton with this torch. That will destroy the connection with the undead. ... And I have a little reward for you. Take this cask. It's funny but smelly. You can have it."

local realChance = AF.NET_CHANCE
local restoreRhargu = function() end
local snap
local handlers

local function cleanUp(bot)
	restoreRhargu()
	restoreRhargu = function() end
	AF.NET_CHANCE = realChance
	if bot then
		AFT.reset(bot)
		if snap then
			AFT.restoreItems(bot, snap)
		end
	end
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

local function nothing(extra)
	return function(answers, bot)
		local ok = #answers == 0
		local detail = "no answer (" .. table.concat(answers, " | ") .. ")"
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " " .. more
		end
		return ok, detail
	end
end

-- the food, made the way players make it; returns ok, detail
local function makeFood(bot)
	local notes, ok = {}, true
	local function note(cond, text)
		ok = ok and cond
		notes[#notes + 1] = (cond and "" or "FAILED: ") .. text
	end
	local say = AFT.captureSay(bot)
	local msgs = AFT.captureMessages(bot)
	local status, err = pcall(function()
		-- the net: an escape (chance 0), then five catches (chance 100); rats created away from the bot
		bot:addItem(AF.ITEM.NET, 1)
		local netItem = bot:getItemById(AF.ITEM.NET, true)
		AF.NET_CHANCE = 0
		local rat = Game.createMonster("Cave Rat", RAT_SPOT, true, true)
		handlers[AF.ITEM.NET].onUse(bot, netItem, netItem:getPosition(), rat, rat:getPosition(), false)
		note(say.said[1] == AF.MSG.ESCAPED and not rat:isRemoved() and bot:getItemCount(AF.ITEM.CAVE_RAT) == 0, "the rat escapes: \"" .. tostring(say.said[1]) .. "\", it stays")
		rat:remove()
		say.clear()
		AF.NET_CHANCE = 100
		for _ = 1, 5 do
			local r = Game.createMonster("Cave Rat", RAT_SPOT, true, true)
			handlers[AF.ITEM.NET].onUse(bot, netItem, netItem:getPosition(), r, r:getPosition(), false)
		end
		AF.NET_CHANCE = realChance
		note(#say.said == 5 and say.said[5] == AF.MSG.CAUGHT and bot:getItemCount(AF.ITEM.CAVE_RAT) == 5, string.format("five caught: %d x \"%s\", %d cave rats", #say.said, tostring(say.said[1]), bot:getItemCount(AF.ITEM.CAVE_RAT)))
		-- the net only catches cave rats
		local rabbit = Game.createMonster("Rabbit", RAT_SPOT, true, true)
		note(handlers[AF.ITEM.NET].onUse(bot, netItem, netItem:getPosition(), rabbit, rabbit:getPosition(), false) == false, "a rabbit: the net does nothing")
		rabbit:remove()

		-- salt on each rat
		bot:addItem(AF.ITEM.SALT, 5)
		for _ = 1, 5 do
			local saltItem = bot:getItemById(AF.ITEM.SALT, true)
			local ratItem = bot:getItemById(AF.ITEM.CAVE_RAT, true)
			handlers[AF.ITEM.SALT].onUse(bot, saltItem, saltItem:getPosition(), ratItem, ratItem:getPosition(), false)
		end
		note(bot:getItemCount(AF.ITEM.SALTED_RAT) == 5 and bot:getItemCount(AF.ITEM.SALT) == 0 and bot:getItemCount(AF.ITEM.CAVE_RAT) == 0, "five salted cave rats, the salt used up")

		-- the salted rats into the cask, step by step
		local cask = bot:getItemById(AF.ITEM.EMPTY_CASK, true)
		local steps = { cask and cask:getId() or 0 }
		for _ = 1, 5 do
			local salted = bot:getItemById(AF.ITEM.SALTED_RAT, true)
			handlers[AF.ITEM.SALTED_RAT].onUse(bot, salted, salted:getPosition(), cask, cask:getPosition(), false)
			steps[#steps + 1] = cask:getId()
		end
		local salted = bot:getItemById(AF.ITEM.SALTED_RAT, true)
		note(table.concat(steps, ",") == "33917,33931,33939,33940,33941,33942" and salted == nil, "the cask: " .. table.concat(steps, " -> "))
		-- a full cask takes no more
		bot:addItem(AF.ITEM.SALTED_RAT, 1)
		local extra = bot:getItemById(AF.ITEM.SALTED_RAT, true)
		note(handlers[AF.ITEM.SALTED_RAT].onUse(bot, extra, extra:getPosition(), cask, cask:getPosition(), false) == false and cask:getId() == AF.ITEM.FULL_CASK, "the full cask takes no sixth rat")
		bot:removeItem(AF.ITEM.SALTED_RAT, 1)

		-- the hydra egg: the Lairs' campfire with a pot, then an oven (Domizian's house has one below him, TibiaWiki BR)
		bot:addItem(AF.ITEM.HYDRA_EGG, 2)
		local fire = Tile(CAMPFIRE) and Tile(CAMPFIRE):getItemById(AF.ITEM.POT_CAMPFIRE)
		local eggItem = bot:getItemById(AF.ITEM.HYDRA_EGG, true)
		note(fire ~= nil, "the campfire with a pot at 33160,32394,11")
		handlers[AF.ITEM.HYDRA_EGG].onUse(bot, eggItem, eggItem:getPosition(), fire, CAMPFIRE, false)
		local oven, ovenPos
		for dx = -4, 4 do
			for dy = -4, 4 do
				local p = Position(33259 + dx, 32469 + dy, 7)
				local tile = Tile(p)
				if tile and not oven then
					for _, it in ipairs(tile:getItems() or {}) do
						if ItemType(it:getId()):getName() == "oven" then
							oven, ovenPos = it, p
						end
					end
				end
			end
		end
		note(oven ~= nil, "an oven in Domizian's house" .. (ovenPos and string.format(" at %d,%d,%d", ovenPos.x, ovenPos.y, ovenPos.z) or ""))
		if oven then
			eggItem = bot:getItemById(AF.ITEM.HYDRA_EGG, true)
			handlers[AF.ITEM.HYDRA_EGG].onUse(bot, eggItem, eggItem:getPosition(), oven, ovenPos, false)
		end
		local boiled = 0
		for _, m in ipairs(msgs.messages) do
			boiled = boiled + (m == AF.MSG.BOIL and 1 or 0)
		end
		note(bot:getItemCount(AF.ITEM.BOILED_EGG) == 2 and bot:getItemCount(AF.ITEM.HYDRA_EGG) == 0 and boiled == 2, string.format("two hard-boiled eggs (%d messages \"%s\")", boiled, AF.MSG.BOIL))
		bot:removeItem(AF.ITEM.BOILED_EGG, 1)
		-- the rest of the food
		bot:addItem(AF.ITEM.HAUNCH, 1)
		bot:addItem(AF.ITEM.LIONS_MANE, 5)
		note(AF.hasFood(bot), "all of Rhargu's food")
	end)
	say.stop()
	msgs.stop()
	AF.NET_CHANCE = realChance
	if not status then
		return false, "Lua error: " .. tostring(err)
	end
	return ok, table.concat(notes, "; ")
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Rhargu", lines = {
		{ "hi", "Grr. Intruder!" },
		{ "lost cask", nothing() },
		{ "curse", one(DEMAND, function(bot)
			return bot:getItemCount(AF.ITEM.EMPTY_CASK) == 1 and bot:getStorageValue(AF.STORAGE.RhargusDemand) == 1 and AF.stage(bot) == AF.STAGE.REPORTED, "the empty cask, Rhargu's Demand started, still stage 3"
		end) },
		{ "lost cask", nothing(function(bot)
			local ok = bot:getItemCount(AF.ITEM.EMPTY_CASK) == 1
			bot:removeItem(AF.ITEM.EMPTY_CASK, 1)
			return ok, "(the cask is still there: none given; now it is lost)"
		end) },
		{ "lost cask", one(CASK_AGAIN, function(bot)
			return bot:getItemCount(AF.ITEM.EMPTY_CASK) == 1, "a new empty cask"
		end) },
		{ "undead", one("Do you have my food?") },
		{ "yes", one("Grr. That's not all my food!", function(bot)
			return bot:getStorageValue(AF.STORAGE.RhargusDemand) == 1 and bot:getItemCount(AF.ITEM.TORCH) == 0, "no torch without the food"
		end) },
		-- the food, made with the real item scripts (checked inside)
		{ "curse", function(answers, bot)
			local asked = #answers == 1 and answers[1] == "Do you have my food?"
			local ok, detail = makeFood(bot)
			return asked and ok, (asked and "asked again; " or "NOT asked; ") .. detail
		end },
		{ "no", nothing(function(bot)
			return AF.hasFood(bot), "the food stays with the bot"
		end) },
		{ "yes", nothing() }, -- no question pending after "no"
		{ "curse", one("Do you have my food?") },
		{ "yes", one(THANKS, function(bot)
			local gone = bot:getItemCount(AF.ITEM.HAUNCH) == 0 and bot:getItemCount(AF.ITEM.BOILED_EGG) == 0 and bot:getItemCount(AF.ITEM.LIONS_MANE) == 0 and bot:getItemCount(AF.ITEM.FULL_CASK) == 0
			local got = bot:getItemCount(AF.ITEM.TORCH) == 1 and bot:getItemCount(AF.ITEM.GOBLIN_CASK) == 1
			local log = AF.demandLog(bot)
			return gone and got and bot:getStorageValue(AF.STORAGE.RhargusDemand) == 2 and AF.stage(bot) == AF.STAGE.TORCH and log == "You brought Rhargu her food.", string.format("food taken %s, torch and goblin zombie cask %s, Rhargu's Demand done, stage %d", tostring(gone), tostring(got), AF.stage(bot))
		end) },
		{ "curse", nothing() },
		{ "lost torch", nothing(function(bot)
			local ok = bot:getItemCount(AF.ITEM.TORCH) == 1
			bot:removeItem(AF.ITEM.TORCH, 1)
			return ok, "(the torch is still there: none given; now it is lost)"
		end) },
		{ "lost torch", one("Grr. Here, another torch.", function(bot)
			return bot:getItemCount(AF.ITEM.TORCH) == 1, "a new torch"
		end) },
		{ "lost cask", nothing() },
		{ "bye", function(answers, bot)
			cleanUp(bot)
			local back = #AFT.npcsNear(RHARGU_SPOT, "Rhargu", 3) == 1
			return #answers == 1 and back, table.concat(answers, " | ") .. " (Rhargu back in her cave: " .. tostring(back) .. "; storages and items reset)"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	AFT.reset(bot)
	snap = AFT.snapshot(bot)
	handlers = AFT.handlers(t, AFT.ITEMS_SCRIPT)
	AF.setStage(bot, AF.STAGE.REPORTED)
	addEvent(function()
		cleanUp(nil)
	end, 85 * 1000)

	local rhargu = AFT.npcsNear(RHARGU_SPOT, "Rhargu", 3)
	local row = AFT.freeRow(bot:getPosition(), 1)
	if not t.check(#rhargu == 1 and row ~= nil, "Rhargu stands in her cave near 33171,32536,12, a free square next to the bot") then
		cleanUp(bot)
		return t.done()
	end
	restoreRhargu = AFT.moveNpcs(rhargu, row)
	t.after(1200, dialogue)
end
