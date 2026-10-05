-- The Curse Spreads, Cormaya (deploy/quests/the-curse-spreads.md, cs4). Yoem's Y1 on stage 4 -> 5. The Moonshadow
-- riddle through the levers' handler on the real grid: a pull moves its column's white tile one row south and from
-- the bottom back to the top; the V built by pulls; any lever then "*click*", the tiles back on the top row, the ritual
-- for the puller (the grid put back as it was). The flame, walked onto for real: refused without the ritual (pushed
-- back, our line), with it into the Last Sanctum with TibiaWiki's line; the way back always open. The basin room on
-- stage 5 -> 6 (TibiaWiki's line), Yoem's Y2 -> 7, Milos' M3 -> 8 and the symbol of Suon; the symbol on the three real
-- totems (the line, the bits, a second use and the wrong stage nothing); the basin with all three -> 9; Yoem's Y3 ->
-- 10. Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 150 cs4_cormaya).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local L = CS.LINES
local T = CS.T
local S = CS.STORAGE

local BACK_FLAME = Position(33405, 32020, 9)
local BACK_TO = Position(33399, 32023, 9)

local rec, messages, said, levers, symbol, gridBefore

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

local function totems(bot)
	local ok, notes = true, {}
	CS.setStage(bot, CS.STAGE.ASK_MILOS)
	local first = CST.itemAt(CS.POS.totems[1], { CS.ITEM.TOTEM, CS.ITEM.TOTEM_2 })
	local wrong = first and symbol.onUse(bot, bot:getItemById(CS.ITEM.SYMBOL, true), bot:getPosition(), first, CS.POS.totems[1], false) == false
	CS.setStage(bot, CS.STAGE.TOTEMS)
	for i, pos in ipairs(CS.POS.totems) do
		local totem = CST.itemAt(pos, { CS.ITEM.TOTEM, CS.ITEM.TOTEM_2 })
		messages.clear()
		local used = totem and symbol.onUse(bot, bot:getItemById(CS.ITEM.SYMBOL, true), bot:getPosition(), totem, pos, false) == true
		local good = used and heard(T["TW:totem"]) and CS.hasBit(bot:getStorageValue(S.Totems), 2 ^ (i - 1))
		local again = totem and symbol.onUse(bot, bot:getItemById(CS.ITEM.SYMBOL, true), bot:getPosition(), totem, pos, false) == false
		ok = ok and good and again
		notes[#notes + 1] = CS.TOTEM_NAMES[i] .. ((good and again) and "" or " !")
	end
	return ok and wrong and bot:getItemCount(CS.ITEM.SYMBOL) >= 1, "the wrong stage nothing; the totems: " .. table.concat(notes, ", ") .. "; the symbol stays"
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
			local good, what = totems(bot)
			return stage and good, "stage 8 and the symbol; " .. what
		end) },
		{ "curse", one(L.M3[3]) },
		{ "bye", function(answers, bot)
			return basin(bot), "the basin visited with the three totems"
		end },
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
