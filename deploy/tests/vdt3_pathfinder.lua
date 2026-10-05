-- Venore Daily Tasks, Scott the Scout and Frank the Plank (deploy/quests/norman-the-foreman.md, vdt3), in place: the
-- short N3 greetings without the job ("yes" then gets no answer); with the pathfinder job running their CipSoft
-- greetings with the question; Scott: "no", "yes" without the stone, "yes" with it (two messages, the stone taken, his
-- bit); Frank: any other word, "no", "yes" without the kit, "yes" with it (the kit taken, his bit, the job done), "job"
-- afterwards; the short greetings again once delivered. Everything put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 150 vdt3_pathfinder).
local VDT = VenoreDailyTasks
local VDTT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/vdt_lib.lua")
local S = VDT.STORAGE
local I = VDT.ITEM
local SC, FR = VDT.DELIVERY.scott, VDT.DELIVERY.frank

local rec

local function text(value)
	return type(value) == "table" and table.concat(value, " ") or value
end

local function one(expected, extra)
	return function(answers, bot)
		local want = bot and VDTT.named(text(expected), bot) or text(expected)
		local ok = #answers == 1 and answers[1] == want
		local detail = table.concat(answers, " | ")
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

-- the short N3 greetings: the start of the CipSoft greetings that ask for the delivery
local SHORT = { scott = VDT.T["Scott:2"]:match("^(Hello, |PLAYERNAME|%.)"), frank = VDT.T["Frank:2"]:match("^(Hello, friend!)") }

local function short(who)
	return function(answers, bot)
		local want = bot and VDTT.named(SHORT[who] or "?", bot) or SHORT[who]
		return #answers == 1 and answers[1] == want, "the short greeting (" .. table.concat(answers, " | ") .. ")"
	end
end

local function any(answers)
	return #answers >= 1, table.concat(answers, " | ")
end

local function setItem(bot, id, n)
	local have = bot:getItemCount(id)
	if have > n then
		bot:removeItem(id, have - n)
	elseif have < n then
		bot:addItem(id, n - have)
	end
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Scott The Scout", lines = {
		{ "hi", short("scott") },
		{ "yes", false },
		{ "bye", function(answers, bot)
			bot:setStorageValue(S.Pathfinder, 1)
			bot:setStorageValue(S.PathfinderDelivered, 0)
			setItem(bot, I.STONE, 1)
			setItem(bot, I.KIT, 1)
			return #answers == 1, table.concat(answers, " | ") .. " (now the job runs)"
		end },
		{ "hi", one(SC.greet), channel = "say" },
		{ "no", one(SC.no) },
		{ "bye", function(answers, bot)
			setItem(bot, I.STONE, 0)
			return #answers == 1, table.concat(answers, " | ") .. " (now the stone lost)"
		end },
		{ "hi", one(SC.greet), channel = "say" },
		{ "yes", one(SC.without) },
		{ "bye", function(answers, bot)
			setItem(bot, I.STONE, 1)
			return #answers == 1, table.concat(answers, " | ") .. " (the stone back)"
		end },
		{ "hi", one(SC.greet), channel = "say" },
		{ "yes", one(SC.yes, function(bot)
			return bot:getItemCount(I.STONE) == 0 and VDT.hasBit(bot:getStorageValue(S.PathfinderDelivered), 1) and bot:getStorageValue(S.Pathfinder) == 1, "the stone taken, bit 1, the job still running"
		end) },
		{ "bye", any },
		{ "hi", short("scott"), channel = "say" },
		{ "bye", any },
	} },
	{ npc = "Frank The Plank", lines = {
		{ "hi", one(FR.greet) },
		{ "weather", one(FR.any) },
		{ "no", one(FR.no) },
		{ "bye", function(answers, bot)
			setItem(bot, I.KIT, 0)
			return #answers == 1, table.concat(answers, " | ") .. " (now the kit lost)"
		end },
		{ "hi", one(FR.greet), channel = "say" },
		{ "yes", one(FR.without) },
		{ "bye", function(answers, bot)
			setItem(bot, I.KIT, 1)
			return #answers == 1, table.concat(answers, " | ") .. " (the kit back)"
		end },
		{ "hi", one(FR.greet), channel = "say" },
		{ "yes", one(FR.yes, function(bot)
			return bot:getItemCount(I.KIT) == 0 and bot:getStorageValue(S.PathfinderDelivered) == 3 and bot:getStorageValue(S.Pathfinder) == 2, "the kit taken, both delivered, the job done"
		end) },
		{ "job", one(FR.doneJob) },
		{ "bye", any },
		{ "hi", short("frank"), channel = "say" },
		{ "bye", any },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = VDTT.record(bot)
	VDTT.reset(bot)
	local finish = t.done
	t.done = function()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = VDTT.restore(b, rec)
			t.check(VDTT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
