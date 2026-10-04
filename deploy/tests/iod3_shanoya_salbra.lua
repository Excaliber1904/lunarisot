-- Child of Destiny, Shanoya and Salbra (deploy/quests/isle-of-destiny.md, iod3): Shanoya before Tylius (the talk ends),
-- her lesson (festival 3), her greeting after it and "again"; the spear box (3 spears, empty within 60 s, again after
-- them); Salbra before Shanoya (the talk ends), all three chapters on the "ok" path (spells, runes with their five
-- minutes, healing: 85 damage, never below 1 health) and on the "no" path, the festival finished (6) and step 2; the
-- mana potion box (once). No vocation for the festival; everything put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 150 iod3_shanoya_salbra).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T

local rec, undoVocation, byId

local function joined(...)
	return table.concat({ ... }, " ")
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

local function festival(stage)
	return function(bot)
		bot:setStorageValue(COD.STORAGE.Festival, stage)
		return true, "festival now " .. stage
	end
end

local spears, runes, potions

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Shanoya", lines = {
		{ "hi", one(T["Shanoya:6"], festival(COD.FEST.TYLIUS)) },
		{ "yes", function(answers, bot)
			return #answers == 0, "the talk ended: no answer (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "hi", starts("Hi there, stranger. Come on in and grab a spear!"), channel = "say" },
		{ "yes", starts("You see, we paladins are the true distance fighter vocation.", function(bot)
			return COD.festival(bot) == COD.FEST.SHANOYA, "festival 3"
		end) },
		{ "bye", "Good hunting!" },
		{ "hi", one(T["Shanoya:8"]) },
		{ "again", starts("You see, we paladins are the true distance fighter vocation.", function(bot)
			-- the spear box
			useAt(bot, COD.POS.spearBox, COD.ITEM.BOX)
			local first = bot:getItemCount(COD.ITEM.SPEARS) - spears
			useAt(bot, COD.POS.spearBox, COD.ITEM.BOX)
			local second = bot:getItemCount(COD.ITEM.SPEARS) - spears
			bot:setStorageValue(COD.STORAGE.SpearTime, os.time() - COD.COOLDOWN.spears - 1)
			useAt(bot, COD.POS.spearBox, COD.ITEM.BOX)
			local third = bot:getItemCount(COD.ITEM.SPEARS) - spears
			return first == 3 and second == 3 and third == 6 and COD.festival(bot) == COD.FEST.SHANOYA, string.format("the lesson again; spears %d, within 60 s %d, after them %d", first, second, third)
		end) },
		{ "bye", "Good hunting!" },
	} },
	{ npc = "Salbra", lines = {
		{ "hi", function(answers, bot)
			bot:setStorageValue(COD.STORAGE.Festival, COD.FEST.TYLIUS)
			return #answers > 0, "(greeted: " .. table.concat(answers, " | ") .. "); now festival 2"
		end },
		{ "bye", "Goodbye." },
		{ "hi", one(T["Salbra:6"]), channel = "say" },
		{ "ok", function(answers, bot)
			bot:setStorageValue(COD.STORAGE.Festival, COD.FEST.SHANOYA)
			return #answers == 0, "the talk ended (" .. table.concat(answers, " | ") .. "); now festival 3"
		end },
		-- the "ok" path
		{ "hi", one(joined(T["Salbra:16"], T["Salbra:17"])), channel = "say" },
		{ "ready", one(joined(T["Salbra:19ready"], T["Salbra:20"], T["Salbra:21"])) },
		{ "ok", one(T["Salbra:33"]) },
		{ "ok", one(T["Salbra:35"]) },
		{ "ok", one(T["Salbra:37"]) },
		{ "ok", one(T["Salbra:39"], function(bot)
			return COD.festival(bot) == COD.FEST.SPELLS, "chapter 1 done: festival 4"
		end) },
		{ "proceed", one(T["Salbra:41"]) },
		{ "no", one(T["Salbra:43"]) },
		{ "ready", one(joined(T["Salbra:45"], T["Salbra:46"]), function(bot)
			return bot:getItemCount(COD.ITEM.RUNES) == runes + 10 and COD.festival(bot) == COD.FEST.RUNES, "10 runes, festival 5"
		end) },
		{ "again", one(T["Salbra:48"], function(bot)
			return bot:getItemCount(COD.ITEM.RUNES) == runes + 10, "no new runes within five minutes"
		end) },
		{ "proceed", one(T["Salbra:50"]) },
		{ "ready", one(T["Salbra:67"]) },
		{ "ok", one(T["Salbra:69"]) },
		{ "ok", one(T["Salbra:71"]) },
		{ "ok", one(joined(T["Salbra:73"], T["Salbra:74"], T["Salbra:75"]), function(bot)
			local lost = bot:getMaxHealth() - bot:getHealth()
			return lost >= COD.HEALING_DAMAGE - 20 and lost <= COD.HEALING_DAMAGE, "she hurt the bot by " .. lost .. " (85, a little regeneration since)"
		end) },
		{ "yes", one(joined(T["Salbra:77"], T["Salbra:78"], T["Salbra:79"]), function(bot)
			local ok = COD.festival(bot) == COD.FEST.HEALING and COD.step(bot) == COD.STEP.FESTIVAL
			-- never below 1 health: her lesson's hit with 50 health left
			bot:addHealth(50 - bot:getHealth())
			IsleOfDestiny.route["Salbra"].states.c3d.answers[1].action(nil, bot)
			local low = bot:getHealth()
			bot:addHealth(bot:getMaxHealth())
			return ok and low == 1, "the festival finished: 6, step 2; with 50 health her hit leaves " .. low
		end) },
		{ "bye", function(answers, bot)
			-- the "no" path next
			bot:setStorageValue(COD.STORAGE.Festival, COD.FEST.SHANOYA)
			bot:setStorageValue(COD.STORAGE.Questline, COD.STEP.ISLE)
			bot:setStorageValue(COD.STORAGE.RuneTime, -1)
			return #answers == 1, table.concat(answers, " | ") .. " (now festival 3, step 1, the runes' time reset)"
		end },
		{ "hi", one(joined(T["Salbra:16"], T["Salbra:17"])) },
		{ "no", one(joined(T["Salbra:19no"], T["Salbra:20"], T["Salbra:21"])) },
		{ "no", one(T["Salbra:23"]) },
		{ "no", one(T["Salbra:25"]) },
		{ "no", one(T["Salbra:27"]) },
		{ "no", one(T["Salbra:29"], function(bot)
			return COD.festival(bot) == COD.FEST.SPELLS, "festival 4"
		end) },
		{ "bye", "Goodbye." },
		{ "hi", one(T["Salbra:12"]) },
		{ "again", one(T["Salbra:31"]) },
		{ "bye", "Goodbye." },
		{ "hi", one(T["Salbra:12"]) },
		{ "proceed", one(T["Salbra:41"]) },
		{ "ready", one(joined(T["Salbra:45"], T["Salbra:46"]), function(bot)
			return COD.festival(bot) == COD.FEST.RUNES, "festival 5"
		end) },
		{ "bye", "Goodbye." },
		{ "hi", one(T["Salbra:14"]) },
		{ "proceed", one(T["Salbra:50"]) },
		{ "no", one(T["Salbra:52"]) },
		{ "no", one(T["Salbra:54"]) },
		{ "no", one(T["Salbra:56"]) },
		{ "no", one(joined(T["Salbra:58"], T["Salbra:59"], T["Salbra:60"])) },
		{ "no", one(joined(T["Salbra:62"], T["Salbra:63"], T["Salbra:64"], T["Salbra:65"]), function(bot)
			local ok = COD.festival(bot) == COD.FEST.HEALING and COD.step(bot) == COD.STEP.FESTIVAL
			-- the mana potion box: once
			useAt(bot, COD.POS.manaBox, COD.ITEM.BOX)
			useAt(bot, COD.POS.manaBox, COD.ITEM.BOX)
			return ok and bot:getItemCount(COD.ITEM.MANA_POTION) == potions + 1, "the festival finished on the no path; the mana potion box gives one potion once"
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
	bot:setStorageValue(COD.STORAGE.Festival, COD.FEST.NEILL)
	spears = bot:getItemCount(COD.ITEM.SPEARS)
	runes = bot:getItemCount(COD.ITEM.RUNES)
	potions = bot:getItemCount(COD.ITEM.MANA_POTION)
	undoVocation = IODT.noVocation(bot)
	local _
	byId, _ = IODT.handlers(t, "data-otservbr-global/scripts/quests/child_of_destiny/child_of_destiny_places.lua")
	return dialogue(t)
end
