-- Child of Destiny, Neill and Tylius (deploy/quests/isle-of-destiny.md, iod2): Neill's welcome, "skip" in his tour
-- question ("no" drops it), the tour to its last line with the training sword (festival 1), "sword" within five
-- minutes refused and after them given, his greeting at festival 1, "skip" + "yes" (the festival skipped, step 2), his
-- greeting after it and to a knight; Tylius' lesson, "mana", "ready" and the staff (festival 2), "staff" within five
-- minutes refused and after them given, his greeting after it, "skip tutorial" with "no" and "yes"; the shield box (only
-- while carrying none) and the food chest (once). The bot has no vocation for the festival and gets everything back.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 120 iod2_neill_tylius).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T

local rec, undoVocation, byId

local function joined(...)
	return table.concat({ ... }, " ")
end

local function starts(prefix, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1]:sub(1, #prefix) == prefix
		local detail = table.concat(answers, " | ")
		if ok and extra and bot then
			local good, more = extra(bot)
			ok, detail = good, detail .. " (" .. more .. ")"
		end
		return ok, detail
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
		local ok, detail = #answers == 0, "no answer (" .. table.concat(answers, " | ") .. ")"
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " " .. more
		end
		return ok, detail
	end
end

local function useAt(bot, pos, itemId)
	local tile = Tile(pos)
	local item = tile and tile:getItemById(itemId)
	local handler = byId and byId[COD.AID]
	if not item or not handler then
		return false
	end
	handler.onUse(bot, item, pos, nil, pos, false)
	return true
end

local swords

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Neill", lines = {
		{ "hi", starts("Hello, young initiate! Welcome to your festival!") },
		{ "yes", starts("Indeed! As you will have to choose your vocation soon") },
		{ "ok", starts("Good! Each of the combat and vocation trainers") },
		{ "skip", one(T["Neill:46"]) },
		{ "no", nothing(function(bot)
			return COD.festival(bot) == 0, "the question dropped, festival 0"
		end) },
		{ "bye", "May your sword always be sharp." },
		{ "hi", starts("Hello, young initiate! Welcome to your festival!") },
		{ "yes", starts("Indeed!") },
		{ "ok", starts("Good! Each of the combat and vocation trainers") },
		{ "sure", starts("Alright, here we go!") },
		{ "ok", function(answers, bot)
			local ok = #answers == 1 and answers[1]:find("Some last hints", 1, true) ~= nil and bot:getItemCount(COD.ITEM.SWORD) == swords + 1 and COD.festival(bot) == COD.FEST.NEILL and bot:getStorageValue(COD.STORAGE.SwordTime) > 0
			return ok, table.concat(answers, " | ") .. " (the training sword with the last tour line, festival 1)"
		end },
		{ "sword", one(T["Neill:44"], function(bot)
			local ok = bot:getItemCount(COD.ITEM.SWORD) == swords + 1
			bot:setStorageValue(COD.STORAGE.SwordTime, os.time() - COD.COOLDOWN.sword - 1)
			return ok, "no second sword within five minutes; now five minutes later"
		end) },
		{ "sword", one(T["Neill:42"], function(bot)
			return bot:getItemCount(COD.ITEM.SWORD) == swords + 2, "another sword"
		end) },
		{ "bye", "May your sword always be sharp." },
		{ "hi", one(joined(T["Neill:10"], T["Neill:11"])) },
		{ "skip", one(T["Neill:46"]) },
		{ "yes", one(T["Neill:48"], function(bot)
			return COD.festival(bot) == COD.FEST.SKIPPED and COD.step(bot) == COD.STEP.FESTIVAL, "the festival skipped, step 2"
		end) },
		{ "bye", "May your sword always be sharp." },
		{ "hi", one(T["Neill:13"], function(bot)
			-- a knight next
			undoVocation()
			undoVocation = nil
			return true, "now a knight"
		end) },
		{ "bye", "May your sword always be sharp." },
		{ "hi", one(T["Neill:13"], function(bot)
			undoVocation = IODT.noVocation(bot)
			bot:setStorageValue(COD.STORAGE.Festival, COD.FEST.NEILL)
			bot:setStorageValue(COD.STORAGE.Questline, COD.STEP.ISLE)
			return true, "the knight's greeting; now no vocation again, festival 1, step 1"
		end) },
		{ "bye", "May your sword always be sharp." },
	} },
	{ npc = "Tylius", lines = {
		{ "hi", starts("Hello there! Interested in magic?") },
		{ "yes", starts("<chuckles> Good. We magic wielders prefer to fight from a distance") },
		{ "mana", starts("Mana is your magic energy.") },
		{ "ready", one(joined(T["Tylius:25"], T["Tylius:26"]), function(bot)
			return bot:getItemCount(COD.ITEM.STAFF) >= 1 and COD.festival(bot) == COD.FEST.TYLIUS, "the staff, festival 2"
		end) },
		{ "staff", one(T["Tylius:46"], function(bot)
			local ok = bot:getItemCount(COD.ITEM.STAFF) == 1
			bot:setStorageValue(COD.STORAGE.StaffTime, os.time() - COD.COOLDOWN.staff - 1)
			return ok, "no second staff within five minutes; now five minutes later"
		end) },
		{ "staff", one(joined(T["Tylius:43"], T["Tylius:44"]), function(bot)
			return bot:getItemCount(COD.ITEM.STAFF) == 2, "another staff"
		end) },
		{ "bye", "<bows> Goodbye. May we meet again!" },
		{ "hi", one(T["Tylius:7"]) },
		{ "skip tutorial", one(T["Tylius:48"]) },
		{ "no", one(T["Tylius:50"], function(bot)
			return COD.festival(bot) == COD.FEST.TYLIUS, "nothing skipped"
		end) },
		{ "skip tutorial", one(T["Tylius:48"]) },
		{ "yes", one(T["Tylius:52"], function(bot)
			local ok = COD.festival(bot) == COD.FEST.SKIPPED and COD.step(bot) == COD.STEP.FESTIVAL
			-- the festival's chests (our places script, the real map items with the action id set at startup)
			local shields = bot:getItemCount(COD.ITEM.SHIELD)
			local meat = bot:getItemCount(COD.ITEM.MEAT)
			local used = useAt(bot, COD.POS.shieldBox, COD.ITEM.CHEST)
			ok = ok and used and bot:getItemCount(COD.ITEM.SHIELD) == shields + (shields == 0 and 1 or 0)
			local again = shields == 0 and useAt(bot, COD.POS.shieldBox, COD.ITEM.CHEST)
			ok = ok and (shields > 0 or (again and bot:getItemCount(COD.ITEM.SHIELD) == 1))
			useAt(bot, COD.POS.foodChest, COD.ITEM.CHEST)
			useAt(bot, COD.POS.foodChest, COD.ITEM.CHEST)
			ok = ok and bot:getItemCount(COD.ITEM.MEAT) == meat + 3
			return ok, "skipped, step 2; the shield box gives one shield while the bot carries none, the food chest 3 meats once"
		end) },
		{ "bye", function(answers, bot)
			if undoVocation then
				undoVocation()
				undoVocation = nil
			end
			local fixed = IODT.restore(bot, rec)
			return #answers == 1 and IODT.statsKept(bot, rec), table.concat(answers, " | ") .. " (restored: " .. (fixed == "" and "nothing to fix" or fixed) .. ")"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = IODT.record(bot)
	IODT.reset(bot)
	bot:setStorageValue(COD.STORAGE.Questline, COD.STEP.ISLE)
	swords = bot:getItemCount(COD.ITEM.SWORD)
	undoVocation = IODT.noVocation(bot)
	local _
	byId, _ = IODT.handlers(t, "data-otservbr-global/scripts/quests/child_of_destiny/child_of_destiny_places.lua")
	return dialogue(t)
end
