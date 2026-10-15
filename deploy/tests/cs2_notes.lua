-- The Curse Spreads, Milos' notes (deploy/quests/the-curse-spreads.md, cs2; the truth sheet
-- deploy/quests/truth/grimvale-quest.md): on stage 1 Milos' M1 moves to stage 2; the bookcases' handler (captured) on
-- real bookcases: nothing on stage 1; on stage 2 a floor +4 bookcase gives the gold parchment, a floor +3 one the silver
-- then the shadow bite one, each with "You have found a piece of parchment." and then "Your questlog has been updated."
-- (the Quest Log lists the notes), a second use nothing; the box near Puffels gives the hastily scribbled note once,
-- with the questlog message; reading it shows the book text; "notes" with three: M1's last part; "curse" with all four
-- (the owner's playtest of 2026-10-14: it kept repeating "find my notes") M2, the crimson blossoms and the stone tablet,
-- stage 3, the notes kept (D-CS8); on stage 3 "curse" his brewing line (TibiaWiki BR), "ingredients" his line (TibiaWiki
-- BR). Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 cs2_notes).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local L = CS.LINES
local I = CS.ITEM

local rec, messages, bookcases, box, note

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

local function useBookcase(bot, pos)
	local item = CST.itemAt(pos, CST.BOOKCASES)
	messages.clear()
	return item and bookcases.onUse(bot, item, bot:getPosition(), nil, pos, false)
end

-- a note found: its line, then the questlog message
local function found(line)
	return (CST.messagesAre(messages, { line, CST.QUESTLOG }))
end

local GOLD, SILVER = CS.POS.bookcasesGold[1], CS.POS.bookcasesSilver[#CS.POS.bookcasesSilver]

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Milos", lines = {
		{ "hi", function(answers, bot)
			local refused = useBookcase(bot, GOLD) == false and bot:getItemCount(I.NOTE_GOLD) == rec.items[I.NOTE_GOLD]
			return #answers == 1 and refused, "greeting; on stage 1 the bookcases give nothing"
		end },
		{ "curse", one(L.M1, function(bot)
			local stage2 = CS.stage(bot) == CS.STAGE.NOTES
			local gold = useBookcase(bot, GOLD) == true and found(CS.T["S:parchment"]) and bot:getItemCount(I.NOTE_GOLD) == 1
			local goldAgain = useBookcase(bot, GOLD) == false and #messages.messages == 0
			local silver = useBookcase(bot, SILVER) == true and found(CS.T["S:parchment"]) and bot:getItemCount(I.NOTE_SILVER) == 1
			local shadow = useBookcase(bot, SILVER) == true and found(CS.T["S:parchment"]) and bot:getItemCount(I.NOTE_SHADOW) == 1
			local silverAgain = useBookcase(bot, SILVER) == false
			local elsewhere = CS.onBookcase(bot, Position(GOLD.x, GOLD.y, 7)) == false
			local log = CS.questLog(bot):find("Parchment (shadow bite): yes", 1, true) ~= nil
			return stage2 and gold and goldAgain and silver and shadow and silverAgain and elsewhere and log, string.format("stage 2; gold %s, again %s; silver %s, shadow bite %s, again %s; elsewhere %s; the Quest Log %s (each with its questlog message)", tostring(gold), tostring(goldAgain), tostring(silver), tostring(shadow), tostring(silverAgain), tostring(elsewhere), tostring(log))
		end) },
		{ "notes", one(L.M1[4], function(bot)
			local boxItem = CST.itemAt(CS.POS.box, I.BOX)
			messages.clear()
			local got = boxItem ~= nil and box.onUse(bot, boxItem, bot:getPosition(), nil, CS.POS.box, false) == true and found(CS.OURS.hasty) and bot:getItemCount(I.NOTE_HASTY) == 1
			box.onUse(bot, boxItem, bot:getPosition(), nil, CS.POS.box, false)
			local again = bot:getItemCount(I.NOTE_HASTY) == 1 -- a second use: no second note (the box never opens)
			local shown
			local realShow = rawget(Player, "showTextDialog")
			local fallback = Player.showTextDialog
			rawset(Player, "showTextDialog", function(self, id, body, ...)
				shown = body
				return fallback(self, id, body, ...)
			end)
			pcall(note.onUse, bot, bot:getItemById(I.NOTE_HASTY, true), bot:getPosition(), nil, bot:getPosition(), false)
			rawset(Player, "showTextDialog", realShow)
			local read = shown == CS.NOTE_TEXT and shown:find("Shadow Bite", 1, true) ~= nil
			return got and again and read, string.format("three notes; the box at %s: the note and the questlog message %s, again nothing %s; reading it shows the book %s", CS.POS.box:toString(), tostring(got), tostring(again), tostring(read))
		end) },
		{ "curse", one(L.M2, function(bot)
			local kept = CS.hasAllNotes(bot)
			return CS.stage(bot) == CS.STAGE.BREW and bot:getItemCount(I.CRIMSON) == 1 and bot:getItemCount(I.TABLET) == 1 and kept, "the four notes: stage 3, the crimson blossoms and the tablet, the notes kept"
		end) },
		{ "curse", one(L.MBrew) },
		{ "ingredients", one(L.MNotes) },
		{ "bye", function(answers)
			return #answers == 1, table.concat(answers, " | ")
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = CST.record(bot)
	CST.reset(bot)
	CST.clearItems(bot) -- the handlers refuse while a note is held (restore gives them back)
	CS.setStage(bot, CS.STAGE.MILOS)
	messages = CST.captureMessages(bot)
	local byId, byPos = CST.handlers(t, CST.ITEMS_SCRIPT)
	bookcases = byPos[string.format("%d,%d,%d", GOLD.x, GOLD.y, GOLD.z)]
	note = byId[I.NOTE_HASTY]
	for _, object in ipairs(t.capture(CST.ITEMS_SCRIPT)) do
		for _, call in ipairs(object.calls) do
			if call[1] == "uid" and call[2] == I.BOX_UID then
				box = object
			end
		end
	end
	if not t.check(bookcases and box and note, "the bookcases', the box's and the note's handlers") then
		messages.stop()
		CST.restore(bot, rec)
		return t.done()
	end
	local finish = t.done
	t.done = function()
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = CST.restore(b, rec)
			t.check(CST.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
