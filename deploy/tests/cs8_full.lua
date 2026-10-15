-- The Curse Spreads from start to finish in one run (the walkthrough, BATCH-RULES "How to work on one quest"; the truth
-- sheet deploy/quests/truth/grimvale-quest.md; playtest chat A, A4), Bot Tester 1 from "never started" to the reward:
-- Maeryn's question and "yes"; Daniel's question and "yes"; Milos' notes found in the bookcases and the box; "notes"
-- with all four (TibiaWiki's word: cs2 says "curse"); the ingredients mined, ground and plucked (the Earth Elemental
-- cave's plant) and brewed on the device; Daniel's "potion"; Yoem; the Moonshadow riddle and the Last Sanctum's flame;
-- the tainted basin; Yoem, Milos and the symbol beside the three totems (a plain use, where the bot stands), the tablet
-- at one of them; the clean basin; Yoem; Daniel's five alpha leaders (the reward chest's hook) and his reward (the
-- foxtail amulet, Over the Moon, the mission completed in the Quest Log); both death portals open. At every step: the
-- stage, the Quest Log's text, and "Your questlog has been updated." exactly once, after the line that moved the quest
-- (an NPC's answer, an object's message); none where the Quest Log stays the same. Real map objects, the real item
-- handlers, one-tick visits only (the bot never stays among monsters). Everything put back. Needs 1 bot (run.ps1 -Bots
-- 1 -Seconds 200 cs8_full).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local L = CS.LINES
local I = CS.ITEM
local S = CS.STORAGE
local T = CS.T

local rec, messages, said, byId, byPos, boxHandler, gridBefore, home

local function text(value)
	return type(value) == "table" and table.concat(value, " ") or value
end

local function questlogs()
	local n = 0
	for _, m in ipairs(messages.messages) do
		if m == CST.QUESTLOG then
			n = n + 1
		end
	end
	return n
end

-- the questlog messages counted at the line before the one that moves the quest; checked at the line after it (by
-- then the NPC's answer has ended or been cut short, so its message came: part A3)
local mark = 0
local function marked(fn)
	return function(answers, bot)
		local ok, detail = true, ""
		if fn then
			ok, detail = fn(answers, bot)
		end
		mark = questlogs()
		return ok, detail
	end
end

local function once(fn)
	return function(answers, bot)
		local n = questlogs() - mark
		local ok, detail = true, table.concat(answers, " | ")
		if fn then
			ok, detail = fn(answers, bot)
		end
		return ok and n == 1, tostring(detail) .. " (questlog messages for the step before: " .. n .. ", want 1)"
	end
end

local function any(answers)
	return #answers >= 1, table.concat(answers, " | ")
end

-- after a visit the NPC's talk has ended (walkaway): a "hi" gets the greeting, or nothing if it lasted
local function either()
	return true, "(the greeting, or nothing)"
end

--- The NPC's answer is `expected`; the stage is `stage`; the Quest Log's text holds `logText`; `extra(bot)` more.
local function step(expected, stage, logText, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text(expected) and CS.stage(bot) == stage
		local log = CS.questLog(bot)
		ok = ok and (logText == nil or log:find(logText, 1, true) ~= nil)
		local detail = string.format("stage %d (want %d)%s", CS.stage(bot), stage, logText and (", the Quest Log: " .. logText) or "")
		if extra then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. "; " .. more
		end
		return ok, (ok and "" or (table.concat(answers, " | ") .. " / ")) .. detail
	end
end

-- an object's use: exactly these messages since it, the questlog message last when the Quest Log changed
local function used(fn, lines)
	messages.clear()
	local result = fn()
	local ok, got = CST.messagesAre(messages, lines)
	return result == true and ok, got
end

-- the notes: the bookcases (floor +4 the gold one, floor +3 the silver one and then the shadow bite one) and the box
local function notes(_, bot)
	local bookcases = byPos[string.format("%d,%d,%d", CS.POS.bookcasesGold[1].x, CS.POS.bookcasesGold[1].y, CS.POS.bookcasesGold[1].z)]
	local function bookcase(pos)
		local item = CST.itemAt(pos, CST.BOOKCASES)
		return function()
			return item and bookcases.onUse(bot, item, bot:getPosition(), nil, pos, false)
		end
	end
	local gold, silver = CS.POS.bookcasesGold[1], CS.POS.bookcasesSilver[1]
	local found = { T["S:parchment"], CST.QUESTLOG }
	local g = used(bookcase(gold), found)
	local s = used(bookcase(silver), found)
	local sb = used(bookcase(silver), found)
	local box = boxHandler
	local boxItem = CST.itemAt(CS.POS.box, I.BOX)
	local h = used(function()
		return box.onUse(bot, boxItem, bot:getPosition(), nil, CS.POS.box, false)
	end, { CS.OURS.hasty, CST.QUESTLOG })
	local all = CS.hasAllNotes(bot) and CS.questLog(bot):find("Bring them to Milos.", 1, true) ~= nil
	return g and s and sb and h and all, string.format("the gold parchment %s, the silver %s, the shadow bite %s, the hastily scribbled note %s, each with the questlog message; the Quest Log: bring them to Milos %s", tostring(g), tostring(s), tostring(sb), tostring(h), tostring(all))
end

-- the ingredients and the brew (stage 3: the Quest Log lists the ingredients)
local function workshop(_, bot)
	local pick = function(pos, id)
		return function()
			return onUsePick(bot, nil, bot:getPosition(), CST.itemAt(pos, id), Position(pos), false)
		end
	end
	local results = {}
	local function want(what, ok, got)
		results[#results + 1] = (ok and "" or "NOT ") .. what .. (ok and "" or (" " .. got))
		return ok
	end
	local ok = true
	ok = want("gold nuggets", used(pick(CS.POS.goldVeins[1], I.GOLD_NUGGET), { CS.OURS.mineGold, CST.QUESTLOG })) and ok
	ok = want("silver nuggets", used(pick(CS.POS.silverVeins[1], I.SILVER_NUGGET), { T["S:quarrySilver"], CST.QUESTLOG })) and ok
	local grind = byId[I.GOLD_NUGGETS]
	local grinder = CST.itemAt(CS.POS.grinder, I.GRINDER)
	for _, metal in ipairs({ { I.GOLD_NUGGETS, CS.OURS.grindGold }, { I.SILVER_NUGGETS, T["S:grindSilver"] } }) do
		ok = want("ground " .. metal[1], used(function()
			return grind.onUse(bot, bot:getItemById(metal[1], true), bot:getPosition(), grinder, CS.POS.grinder, false)
		end, { metal[2] })) and ok
	end
	local plantItem = CST.itemAt(CS.POS.plant, I.PLANT)
	ok = want("the Earth Elemental cave's plant", used(function()
		return plantItem ~= nil and byId[I.PLANT].onUse(bot, plantItem, bot:getPosition(), nil, CS.POS.plant, false)
	end, { T["S:shadowBite"], CST.QUESTLOG })) and ok
	local log = CS.questLog(bot)
	ok = want("the Quest Log's ingredients", log:find("Crimson nightshade blossoms: yes\nSilver nuggets or dust: yes\nGold nuggets or dust: yes\nShadow bite berries: yes", 1, true) ~= nil, log) and ok
	local device = CST.itemAt(CS.POS.device, I.DEVICE)
	for _, s in ipairs({ { I.CRIMSON, "S:alchemy1" }, { I.SILVER_DUST, "S:alchemy2" }, { I.GOLD_DUST, "S:alchemy3" }, { I.BERRIES, "S:alchemy4" } }) do
		ok = want(s[2], used(function()
			return byId[I.CRIMSON].onUse(bot, bot:getItemById(s[1], true), bot:getPosition(), device, CS.POS.device, false)
		end, { T[s[2]], CST.QUESTLOG })) and ok
	end
	ok = want("the distillate", bot:getItemCount(I.DISTILLATE) == 1 and CS.questLog(bot):find("You have the nightshade distillate.", 1, true) ~= nil, "") and ok
	return ok, table.concat(results, "; ")
end

-- the Moonshadow riddle by its levers (the real grid, put back after) and the Last Sanctum's flame
local function riddleAndFlame(_, bot)
	local levers = byPos[string.format("%d,%d,%d", CS.POS.levers[1].x, CS.POS.levers[1].y, CS.POS.levers[1].z)]
	local function pull(i)
		local pos = CS.POS.levers[i]
		local item = CST.itemAt(pos, { I.LEVER, I.LEVER_PULLED })
		return item and levers.onUse(bot, item, bot:getPosition(), nil, pos, false)
	end
	gridBefore = CST.gridState()
	CS.resetGrid()
	pull(2)
	pull(3)
	pull(3)
	pull(4)
	local v = CS.isV()
	said.clear()
	messages.clear()
	pull(5)
	local clicked = false
	for _, line in ipairs(said.said) do
		clicked = clicked or line == T["TW:click"]
	end
	local ritual = bot:getStorageValue(S.Ritual) == 1
	local logged = CST.messagesAre(messages, { CST.QUESTLOG }) and CS.questLog(bot):find("Moonshadow Temple: solved", 1, true) ~= nil
	CST.setGrid(gridBefore)
	gridBefore = nil
	messages.clear()
	local landed = CST.stepOnto(bot, CS.POS.flame, bot:getPosition())
	local through = landed == CS.POS.sanctum and CST.messagesAre(messages, { T["TW:lastSanctum"] })
	return v and clicked and ritual and logged and through, string.format("the V %s; *click* %s; the ritual %s with the questlog message %s; through the flame %s", tostring(v), tostring(clicked), tostring(ritual), tostring(logged), tostring(through))
end

-- the basin room (a one-tick visit): its line, then the questlog message, and the stage
local function basin(lineKey, stage)
	return function(_, bot)
		local pos = CST.squareIn(CS.POS.basinFrom, CS.POS.basinTo)
		messages.clear()
		CST.visit(bot, pos, bot:getPosition(), function() end)
		local ok, got = CST.messagesAre(messages, { T[lineKey], CST.QUESTLOG })
		return ok and CS.stage(bot) == stage, string.format("the basin: stage %d (want %d), %s", CS.stage(bot), stage, got)
	end
end

-- the symbol beside totem i (a plain use, no target: the item has no "use with"); at the first one the tablet too
local function totem(i)
	return function(_, bot)
		local near = CST.squareAt(CS.POS.totems[i], CS.SYMBOL_RANGE)
		if not near then
			return false, "no free square beside " .. CS.TOTEM_NAMES[i]
		end
		local good, got, read = CST.visit(bot, near, bot:getPosition(), function(b)
			if b:getPosition() ~= near then
				return false, "(the teleport beside it did not land)", false
			end
			local symbol = b:getItemById(I.SYMBOL, true)
			local ok, lines = used(function()
				return byId[I.SYMBOL].onUse(b, symbol, symbol:getPosition(), nil, symbol:getPosition(), false)
			end, { T["TW:totem"], CST.QUESTLOG })
			local tablet = true
			if i == 1 then
				local item = b:getItemById(I.TABLET, true)
				tablet = used(function()
					return byId[I.TABLET].onUse(b, item, item:getPosition(), nil, item:getPosition(), false)
				end, { T["S:tablet"] })
			end
			return ok, lines, tablet
		end)
		local bit = CS.hasBit(bot:getStorageValue(S.Totems), 2 ^ (i - 1))
		local log = CS.questLog(bot):find(CS.TOTEM_NAMES[i] .. ": done", 1, true) ~= nil
		return good and bit and log and read, string.format("%s: TibiaWiki's line and the questlog message %s %s, the bit %s, the Quest Log %s%s", CS.TOTEM_NAMES[i], tostring(good), got, tostring(bit), tostring(log), i == 1 and (", the tablet's line " .. tostring(read)) or "")
	end
end

-- Daniel's five alpha leaders, as the reward chest calls the hook for a participant: one questlog message each
local function alphas(_, bot)
	messages.clear()
	for _, alpha in ipairs(CS.ALPHAS) do
		CS.onAlphaKill(MonsterType(alpha.name), bot)
	end
	local five = questlogs() == #CS.ALPHAS and bot:getStorageValue(S.Alphas) == CS.ALL_ALPHAS
	messages.clear()
	CS.onAlphaKill(MonsterType(CS.ALPHAS[1].name), bot)
	local again = questlogs() == 0
	local log = CS.questLog(bot):find("Tell Daniel Steelsoul.", 1, true) ~= nil
	return five and again and log, string.format("five leaders, a questlog message each %s; one again: none %s; the Quest Log: tell Daniel %s", tostring(five), tostring(again), tostring(log))
end

local function reward(bot)
	local questId = Game.getQuestIdByName("Grimvale Quest")
	local completed = questId ~= nil and bot:missionIsCompleted(questId, 3)
	local amulet = bot:getItemCount(I.AMULET) == rec.items[I.AMULET] + 1
	return amulet and bot:hasAchievement(CST.ACHIEVEMENT_ID) and completed, string.format("the foxtail amulet %s, Over the Moon %s, the mission completed in the Quest Log %s", tostring(amulet), tostring(bot:hasAchievement(CST.ACHIEVEMENT_ID)), tostring(completed))
end

local function portals(_, bot)
	local toCormaya = CST.stepOnto(bot, CS.POS.edronPortal, bot:getPosition())
	return toCormaya == CS.POS.edronPortalTo, "the Edron death portal leads to the Last Sanctum"
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Maeryn", lines = {
		{ "hi", any },
		{ "spread", marked(step(L.MaerynAsk, 0)) },
		{ "yes", step(L.MaerynYes, 0) },
		{ "bye", function(answers)
			local n = questlogs() - mark
			return n == 0, "her yes starts nothing: no questlog message (" .. n .. ")"
		end },
	} },
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", any },
		{ "curse", marked(step(L.DQ, 0)) },
		{ "yes", step(L.DY, CS.STAGE.MILOS, "Magic Academy") },
		{ "bye", once() },
	} },
	{ npc = "Milos", lines = {
		{ "hi", marked(any) },
		{ "curse", step(L.M1, CS.STAGE.NOTES, "Parchment (gold): no") },
		{ "bye", once(notes) },
	} },
	{ npc = "Milos", lines = {
		{ "hi", marked(any) },
		{ "notes", step(L.M2, CS.STAGE.BREW, "Crimson nightshade blossoms: yes", function(bot)
			return bot:getItemCount(I.CRIMSON) == 1 and bot:getItemCount(I.TABLET) == 1 and CS.hasAllNotes(bot), "the crimson blossoms, the tablet, the notes kept"
		end) },
		{ "bye", once(workshop) },
	} },
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", marked(any) },
		{ "potion", step(L.DP, CS.STAGE.YOEM, "Talk to Yoem", function(bot)
			return bot:getItemCount(I.DISTILLATE) == 0, "the distillate taken"
		end) },
		{ "bye", once() },
	} },
	{ npc = "Yoem", lines = {
		{ "hi", marked(any) },
		{ "curse", step(L.Y1, CS.STAGE.SANCTUM, "Moonshadow Temple: not yet") },
		{ "bye", once(riddleAndFlame) },
		-- (lines of their own: the engine allows 10 teleports a second)
		{ "hi", basin("TW:basinTainted", CS.STAGE.TAINTED), channel = "say" },
		{ "hi", marked(either), channel = "say" },
		{ "curse", step(L.Y2, CS.STAGE.ASK_MILOS, "Ask Milos") },
		{ "bye", once() },
	} },
	{ npc = "Milos", lines = {
		{ "hi", marked(any) },
		{ "curse", step(L.M3, CS.STAGE.TOTEMS, "Use the golden symbol of Suon", function(bot)
			return bot:getItemCount(I.SYMBOL) == 1, "the symbol of Suon"
		end) },
		{ "bye", once(totem(1)) },
		{ "hi", totem(2), channel = "say" },
		{ "hi", totem(3), channel = "say" },
		{ "hi", basin("TW:basinClean", CS.STAGE.CLEANSED), channel = "say" },
	} },
	{ npc = "Yoem", lines = {
		{ "hi", marked(any) },
		{ "curse", step(L.Y3, CS.STAGE.REPORT, "Tell Daniel Steelsoul in Edron.") },
		{ "bye", once() },
	} },
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", marked(any) },
		{ "curse", step(L.DA, CS.STAGE.ALPHAS, "Bloodback (wereboars): no") },
		{ "curse", marked(once(function(answers, bot)
			local ok, detail = step(L.DA[2], CS.STAGE.ALPHAS)(answers, bot)
			local good, more = alphas(answers, bot)
			return ok and good, detail .. "; " .. more
		end)) },
		{ "curse", function(answers, bot)
			local want = text(L.DR)
			local ok = #answers == 1 and answers[1] == want and CS.stage(bot) == CS.STAGE.DONE
			local good, more = reward(bot)
			return ok and good, "stage 12; " .. more
		end },
		{ "bye", once(function(answers, bot)
			local done = CS.questLog(bot):find("Daniel Steelsoul gave you a foxtail amulet.", 1, true) ~= nil
			local open, how = portals(answers, bot)
			return done and open, "the Quest Log's last text " .. tostring(done) .. "; " .. how
		end) },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	home = bot:getPosition()
	rec = CST.record(bot)
	CST.reset(bot)
	CST.clearItems(bot) -- the handlers refuse while a quest item is held (restore gives them back)
	messages = CST.captureMessages(bot)
	said = CST.captureSay(bot)
	byId, byPos = CST.handlers(t, CST.ITEMS_SCRIPT)
	for _, object in ipairs(t.capture(CST.ITEMS_SCRIPT)) do
		for _, call in ipairs(object.calls) do
			if call[1] == "uid" and call[2] == I.BOX_UID then
				boxHandler = object
			end
		end
	end
	local finish = t.done
	t.done = function()
		messages.stop()
		said.stop()
		if gridBefore then
			CST.setGrid(gridBefore)
		end
		local b = Player("Bot Tester 1")
		if b then
			b:teleportTo(home)
			local fixed = CST.restore(b, rec)
			t.check(CST.statsKept(b, rec) and not (b:hasAchievement(CST.ACHIEVEMENT_ID) and not rec.hadAchievement), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	if not t.check(byId[I.SYMBOL] and byId[I.TABLET] and byId[I.PLANT] and byId[I.CRIMSON] and byId[I.GOLD_NUGGETS] and boxHandler, "the quest's item handlers") then
		return t.done()
	end
	return dialogue(t)
end
