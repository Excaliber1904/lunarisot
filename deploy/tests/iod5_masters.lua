-- Child of Destiny, the four masters (deploy/quests/isle-of-destiny.md, iod5): before the festival is done each ends the
-- talk with "You did not learn all there is to know at the festival"; after it each way to the vocation ends in the
-- master's speech word for word, the vocation, the cellar door's key and step 3 (Estrella: "sorcerer" -> sure ->
-- announce, and the quiz's last question; Yandur: the short version; Hykrion: knighthood, the quiz's last question, the
-- short version with yes and no; Narai: the short version and "turn"). The bot is a player without a vocation for each
-- way and a knight again at the end; its base stats never change (it is level 48: the level 8/9 guard does nothing).
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 260 iod5_masters).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T

local rec

local function any()
	return function(answers)
		return #answers >= 1, table.concat(answers, " | ")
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

local function filled(lines, bot)
	local out = {}
	for i, l in ipairs(lines) do
		out[i] = l:gsub("|PLAYERNAME|", bot:getName())
	end
	return table.concat(out, " ")
end

-- the speech (several messages, the name filled in), then: the vocation, the door key, step 3; back to no vocation
local function becomes(keys, vocationId, door)
	return function(answers, bot)
		local want = {}
		for i, k in ipairs(keys) do
			want[i] = T[k]
		end
		local ok = #answers == 1 and answers[1] == filled(want, bot) and bot:getVocation():getId() == vocationId and bot:getStorageValue(door) == 1 and COD.step(bot) == COD.STEP.VOCATION and IODT.statsKept(bot, rec)
		local detail = table.concat(answers, " | ")
		bot:setVocation(Vocation(VOCATION.ID.NONE))
		bot:setStorageValue(door, -1)
		COD.setStep(bot, COD.STEP.FESTIVAL)
		return ok, detail .. string.format(" (vocation %d, key, step 3, stats kept; now no vocation again)", vocationId)
	end
end

local refusal = T["Estrella:6"]
-- a line with |PLAYERNAME|, as the NPC says it to the bot
local function oneNamed(key)
	return function(answers, bot)
		local want = T[key]:gsub("|PLAYERNAME|", bot:getName())
		return #answers == 1 and answers[1] == want, table.concat(answers, " | ")
	end
end
local function refused(extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == refusal
		if ok and extra then
			extra(bot)
		end
		return ok, table.concat(answers, " | ")
	end
end
local function silent()
	return function(answers)
		return #answers == 0, "the talk ended: no answer (" .. table.concat(answers, " | ") .. ")"
	end
end
local function festivalDone(bot)
	COD.setStep(bot, COD.STEP.FESTIVAL)
end

local S = COD.STORAGE
local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Sorcerer Estrella", lines = {
		{ "hi", refused(festivalDone) },
		{ "yes", silent() },
		{ "hi", any(), channel = "say" },
		{ "yes", any() },
		{ "sorcerer", one(T["Estrella:109"]) },
		{ "yes", oneNamed("Estrella:111") },
		{ "yes", becomes({ "Estrella:113", "Estrella:114", "Estrella:115", "Estrella:116" }, VOCATION.ID.SORCERER, S.SorcererDoor) },
		-- the quiz's last question
		{ "bye", any() },
		{ "hi", any() },
		{ "yes", any() },
		{ "detailed", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "mana", any() },
		{ "fire", any() },
		{ "damage", any() },
		{ "runes", any() },
		{ "yes", one(T["Estrella:109"]) },
		{ "yes", oneNamed("Estrella:111") },
		{ "yes", becomes({ "Estrella:113", "Estrella:114", "Estrella:115", "Estrella:116" }, VOCATION.ID.SORCERER, S.SorcererDoor) },
		{ "bye", function(answers, bot)
			COD.setStep(bot, COD.STEP.ISLE)
			return #answers >= 1, table.concat(answers, " | ") .. " (now step 1)"
		end },
	} },
	{ npc = "Druid Yandur", lines = {
		{ "hi", refused(festivalDone) },
		{ "hi", any(), channel = "say" },
		{ "information", any() },
		{ "short", one(T["Yandur:105"]) },
		{ "yes", oneNamed("Yandur:165") },
		{ "yes", one(T["Yandur:169"]) },
		{ "yes", becomes({ "Yandur:173", "Yandur:174", "Yandur:175", "Yandur:176" }, VOCATION.ID.DRUID, S.DruidDoor) },
		{ "bye", function(answers, bot)
			COD.setStep(bot, COD.STEP.ISLE)
			return #answers >= 1, table.concat(answers, " | ") .. " (now step 1)"
		end },
	} },
	{ npc = "Knight Hykrion", lines = {
		{ "hi", refused(festivalDone) },
		{ "hi", any(), channel = "say" },
		{ "yes", one(T["Hykrion:107"]) },
		{ "knighthood", one(T["Hykrion:101"]) },
		{ "yes", becomes({ "Ours:Hykrion:1", "Ours:Hykrion:2", "Ours:Hykrion:3", "Ours:Hykrion:4" }, VOCATION.ID.KNIGHT, S.KnightDoor) },
		{ "bye", any() },
		-- the short version: "no", then "yes"
		{ "hi", any() },
		{ "yes", one(T["Hykrion:107"]) },
		{ "information", any() },
		{ "short", one(T["Hykrion:111"]) },
		{ "no", one(T["Hykrion:165"]) },
		{ "bye", any() },
		{ "hi", any() },
		{ "yes", one(T["Hykrion:107"]) },
		{ "information", any() },
		{ "short", one(T["Hykrion:111"]) },
		{ "yes", one(T["Hykrion:107"]) },
		{ "knighthood", one(T["Hykrion:101"]) },
		{ "yes", becomes({ "Ours:Hykrion:1", "Ours:Hykrion:2", "Ours:Hykrion:3", "Ours:Hykrion:4" }, VOCATION.ID.KNIGHT, S.KnightDoor) },
		{ "bye", any() },
		-- the quiz's last question
		{ "hi", any() },
		{ "yes", any() },
		{ "information", any() },
		{ "detailed", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "yes", any() },
		{ "weapons", any() },
		{ "close", any() },
		{ "bow", any() },
		{ "armor", any() },
		{ "yes", one(T["Hykrion:101"]) },
		{ "yes", becomes({ "Ours:Hykrion:1", "Ours:Hykrion:2", "Ours:Hykrion:3", "Ours:Hykrion:4" }, VOCATION.ID.KNIGHT, S.KnightDoor) },
		{ "bye", function(answers, bot)
			COD.setStep(bot, COD.STEP.ISLE)
			return #answers >= 1, table.concat(answers, " | ") .. " (now step 1)"
		end },
	} },
	{ npc = "Paladin Narai", lines = {
		{ "hi", refused(festivalDone) },
		{ "hi", any(), channel = "say" },
		{ "information", any() },
		{ "short", any() },
		{ "yes", one(T["Narai:175"]) },
		{ "yes", becomes({ "Ours:Narai:1", "Ours:Narai:2", "Ours:Narai:3", "Ours:Narai:4" }, VOCATION.ID.PALADIN, S.PaladinDoor) },
		{ "bye", function(answers, bot)
			local fixed = IODT.restore(bot, rec)
			return bot:getVocation():getId() == rec.vocation and IODT.statsKept(bot, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")"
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
	COD.setStep(bot, COD.STEP.ISLE)
	bot:setVocation(Vocation(VOCATION.ID.NONE))
	return dialogue(t)
end
