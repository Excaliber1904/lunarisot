-- The Curse Spreads, Cormaya (deploy/quests/the-curse-spreads.md, cs4). Yoem's Y1 on stage 4 -> 5. The Moonshadow
-- riddle through the levers' handler on the real grid: a pull moves its column's white tile one row south and from
-- the bottom back to the top; the V built by pulls; any lever then "*click*", the tiles back on the top row, the ritual
-- for the puller (the grid put back as it was). The flame, walked onto for real: refused without the ritual (pushed
-- back, our line), with it into the Last Sanctum with TibiaWiki's line; the way back always open. The basin room on
-- stage 5 -> 6 (TibiaWiki's line), Yoem's Y2 -> 7, Milos' M3 -> 8 and the symbol of Suon. The symbol used as the real
-- client uses it (a plain use, no target: playtest chat A, A4), where the bot stands: at home nothing; at each of the
-- three real totems one square too far nothing, beside it the wrong stage nothing, then TibiaWiki's line, the questlog
-- message and the bit, a second use nothing; the stone tablet's line within four squares of each, at home nothing. The
-- basin with all three -> 9; Yoem's Y3 -> 10. Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 150
-- cs4_cormaya).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local L = CS.LINES
local T = CS.T
local S = CS.STORAGE

local BACK_FLAME = Position(33405, 32020, 9)
local BACK_TO = Position(33399, 32023, 9)

local rec, messages, said, levers, symbol, tablet, gridBefore

local function text(value)
	return type(value) == "table" and table.concat(value, " ") or value
end

local function one(expected, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text(expected)
		local detail = table.concat(answers, " | ")
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function any(answers)
	return #answers >= 1, table.concat(answers, " | ")
end

local function heard(line)
	for _, m in ipairs(messages.messages) do
		if m == line then
			return true
		end
	end
	return false
end

local function pull(bot, i)
	local pos = CS.POS.levers[i]
	local item = CST.itemAt(pos, { CS.ITEM.LEVER, CS.ITEM.LEVER_PULLED })
	return item and levers.onUse(bot, item, bot:getPosition(), nil, pos, false)
end

local function rowsAre(want)
	for i, lever in ipairs(CS.POS.levers) do
		if CS.whiteRow(lever.x) ~= want[i] then
			return false
		end
	end
	return true
end

-- the riddle and the flame (in the check of Yoem's first answer)
local function riddleAndFlame(bot)
	local home = bot:getPosition()
	local notes = {}
	local ok = true
	local function check(good, what)
		notes[#notes + 1] = (good and "" or "NOT ") .. what
		ok = ok and good
	end
	gridBefore = CST.gridState()
	CS.resetGrid()
	check(rowsAre({ 1, 1, 1, 1, 1 }), "the grid on the top row")
	pull(bot, 1)
	check(CS.whiteRow(CS.POS.levers[1].x) == 2, "a pull moves the tile one row south")
	pull(bot, 1)
	pull(bot, 1)
	pull(bot, 1)
	check(CS.whiteRow(CS.POS.levers[1].x) == 5, "down to the bottom row")
	pull(bot, 1)
	check(CS.whiteRow(CS.POS.levers[1].x) == 1 and bot:getStorageValue(S.Ritual) ~= 1, "from the bottom back to the top")
	pull(bot, 2)
	pull(bot, 3)
	pull(bot, 3)
	pull(bot, 4)
	check(rowsAre(CS.V) and CS.isV(), "the V by pulls")
	said.clear()
	pull(bot, 5)
	local clicked = false
	for _, s in ipairs(said.said) do
		clicked = clicked or s == T["TW:click"]
	end
	check(clicked and rowsAre({ 1, 1, 1, 1, 1 }) and bot:getStorageValue(S.Ritual) == 1, "a lever while the V stands: *click*, the tiles back on top, the ritual")
	CST.setGrid(gridBefore)
	-- the flame
	bot:setStorageValue(S.Ritual, -1)
	messages.clear()
	local landed, from = CST.stepOnto(bot, CS.POS.flame, home)
	check(landed ~= nil and landed == from and heard(CS.OURS.flameRefused), "the flame without the ritual: pushed back, our line")
	bot:setStorageValue(S.Ritual, 1)
	messages.clear()
	landed = CST.stepOnto(bot, CS.POS.flame, home)
	check(landed == CS.POS.sanctum and heard(T["TW:lastSanctum"]), "with it: into the Last Sanctum, TibiaWiki's line")
	return ok, table.concat(notes, "; ")
end

local function where(pos)
	return pos and string.format("%d,%d,%d", pos.x, pos.y, pos.z) or "nil"
end

local function backFlame(bot)
	local landed, from = CST.stepOnto(bot, BACK_FLAME, bot:getPosition())
	local good = landed == BACK_TO
	return good, "the way back from the Last Sanctum" .. (good and "" or string.format(" (from %s landed %s, want %s)", where(from), where(landed), where(BACK_TO)))
end

local function basin(bot)
	local pos = CST.squareIn(CS.POS.basinFrom, CS.POS.basinTo)
	if not pos then
		return false
	end
	messages.clear()
	CST.visit(bot, pos, bot:getPosition(), function() end)
	return true
end

-- the symbol used as a real client uses it: a plain use, no target (the item has no "use with"), where the bot stands
local function useSymbol(bot)
	local item = bot:getItemById(CS.ITEM.SYMBOL, true)
	return item ~= nil and symbol.onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
end

local function useTablet(bot)
	local item = bot:getItemById(CS.ITEM.TABLET, true)
	messages.clear()
	return item ~= nil and tablet.onUse(bot, item, item:getPosition(), nil, item:getPosition(), false) == true and CST.messagesAre(messages, { T["S:tablet"] })
end

-- away from every totem (at home, in Edron): the symbol and the tablet do nothing
local function awayFromTotems(bot)
	bot:addItem(CS.ITEM.TABLET, 1)
	return useSymbol(bot) == false and useTablet(bot) == false, "at home the symbol and the tablet do nothing"
end

-- totem i (a line of its own: two one-tick visits, as the engine allows 10 teleports a second; Banuta and Vengoth are
-- hunting grounds): one square too far for the symbol, the tablet's line there; beside it the wrong stage nothing, on
-- stage 8 TibiaWiki's line, then the questlog message, the bit; a second use nothing
local function totemAt(i)
	return function(answers, bot)
		local home, pos, bit = bot:getPosition(), CS.POS.totems[i], 2 ^ (i - 1)
		local far, near = CST.squareAt(pos, CS.SYMBOL_RANGE + 1), CST.squareAt(pos, CS.SYMBOL_RANGE)
		if not far or not near then
			return false, CS.TOTEM_NAMES[i] .. ": no free square " .. (CS.SYMBOL_RANGE + 1) .. " or " .. CS.SYMBOL_RANGE .. " squares from it"
		end
		-- (CST.visit hands back three results: af_lib's AFT.visit)
		local tooFar, read = CST.visit(bot, far, home, function(b)
			return b:getPosition() == far and useSymbol(b) == false, useTablet(b)
		end)
		tooFar = tooFar and not CS.hasBit(bot:getStorageValue(S.Totems), bit)
		local wrong, good, got = CST.visit(bot, near, home, function(b)
			if b:getPosition() ~= near then
				return false, false, "the teleport beside it did not land"
			end
			CS.setStage(b, CS.STAGE.ASK_MILOS)
			local refused = useSymbol(b) == false
			CS.setStage(b, CS.STAGE.TOTEMS)
			messages.clear()
			local used = useSymbol(b) == true
			local lines, said = CST.messagesAre(messages, { T["TW:totem"], CST.QUESTLOG })
			local again = useSymbol(b) == false
			return refused, used and lines and again and CS.hasBit(b:getStorageValue(S.Totems), bit), said
		end)
		local ok = tooFar and read and wrong and good and bot:getItemCount(CS.ITEM.SYMBOL) >= 1
		return ok, string.format("%s: from %s too far %s, the tablet %s; from %s the wrong stage %s, the symbol once with its messages and a second use refused %s %s; the symbol stays", CS.TOTEM_NAMES[i], far:toString(), tostring(tooFar), tostring(read), near:toString(), tostring(wrong), tostring(good), tostring(got))
	end
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Yoem", lines = {
		{ "hi", any },
		{ "curse", one(L.Y1, function(bot)
			local good, what = riddleAndFlame(bot)
			return CS.stage(bot) == CS.STAGE.SANCTUM and good, "stage 5; " .. what
		end) },
		-- (the way back in a line of its own: the engine allows 10 teleports a second); the flame visits took the bot out
		-- of Yoem's range, so his talk ended (walkaway): greet again first
		{ "hi", any, channel = "say" },
		{ "curse", one(L.Y1[3], backFlame) },
		{ "bye", function(answers, bot)
			return basin(bot), "the basin visited on stage 5"
		end },
		{ "hi", function(answers, bot)
			return CS.stage(bot) == CS.STAGE.TAINTED and heard(T["TW:basinTainted"]), "the basin: stage 6 and TibiaWiki's line"
		end, channel = "say" },
		{ "curse", one(L.Y2, function(bot)
			return CS.stage(bot) == CS.STAGE.ASK_MILOS, "stage 7"
		end) },
		{ "bye", any },
	} },
	{ npc = "Milos", lines = {
		{ "hi", any },
		{ "curse", one(L.M3, function(bot)
			local stage = CS.stage(bot) == CS.STAGE.TOTEMS and bot:getItemCount(CS.ITEM.SYMBOL) == rec.items[CS.ITEM.SYMBOL] + 1
			local good, what = awayFromTotems(bot)
			return stage and good, "stage 8 and the symbol; " .. what
		end) },
		{ "curse", one(L.M3[3]) },
		-- (each totem's visits took the bot out of Milos' range and ended his talk: each "hi" may get his greeting or,
		-- the talk still on, nothing; the checks are the totems')
		{ "bye", totemAt(1) },
		{ "hi", totemAt(2), channel = "say" },
		{ "hi", totemAt(3), channel = "say" },
		{ "hi", function(answers, bot)
			return basin(bot), "the basin visited with the three totems"
		end, channel = "say" },
	} },
	{ npc = "Yoem", lines = {
		{ "hi", function(answers, bot)
			return CS.stage(bot) == CS.STAGE.CLEANSED and heard(T["TW:basinClean"]), "the basin: stage 9 and TibiaWiki's line"
		end },
		{ "curse", one(L.Y3, function(bot)
			return CS.stage(bot) == CS.STAGE.REPORT, "stage 10"
		end) },
		{ "bye", any },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = CST.record(bot)
	CST.reset(bot)
	CS.setStage(bot, CS.STAGE.YOEM)
	messages = CST.captureMessages(bot)
	said = CST.captureSay(bot)
	local byId, byPos = CST.handlers(t, CST.ITEMS_SCRIPT)
	local first = CS.POS.levers[1]
	levers = byPos[string.format("%d,%d,%d", first.x, first.y, first.z)]
	symbol = byId[CS.ITEM.SYMBOL]
	tablet = byId[CS.ITEM.TABLET]
	local finish = t.done
	t.done = function()
		messages.stop()
		said.stop()
		if gridBefore then
			CST.setGrid(gridBefore)
		end
		local b = Player("Bot Tester 1")
		if b then
			local fixed = CST.restore(b, rec)
			t.check(CST.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	if not t.check(levers and symbol, "the levers' and the symbol's handlers") then
		return t.done()
	end
	return dialogue(t)
end
