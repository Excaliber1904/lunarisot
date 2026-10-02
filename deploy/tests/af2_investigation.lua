-- An Ancient Feud, step 2 (deploy/LION-SANCTUM-DESIGN.md): the blood-stained pagoda exists (created at startup); the
-- three places count only during the investigation, once, each with its message (the bot visits each room within one
-- server tick); the two talking skulls (moved next to the bot in the temple for the talk, then put back) are silent by
-- day, by night only one answers, "undead" counts; Domizian repeats his speech while a place is missing and reports
-- with all four ("mission" and TibiaWiki's "undead"). Bot Tester 1's quest storages are reset before and after.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 af2_investigation).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SKULL_SPOT = Position(33164, 32492, 11)
-- TibiaWiki BR's squares for the three places
local SQUARES = { PoolOfBlood = Position(33153, 32436, 11), Stonepile = Position(33200, 32443, 11), Pagoda = Position(33204, 32432, 10) }
local UNDEAD = "Listen: The undead of Drefia are working together with the werehyaenas. I overheard a secret conversation between the werehyaena leader and a lich right here!"
local LEADER = "A fierce and cunning hyaena named Rhargu. She lives in her own cave down here."
local INVESTIGATE_START = "So, Daniel Steelsoul sent you?"
local REPORT = "So, the werehyaenas are indeed working together with Drefia's undead. That's very dangerous, to say the least. Please, if you can, find a way to stop this."

local realNight = AF.isNight
local restoreSkulls = function() end
local snap

-- the quest's own messages: a visit leaves and re-enters the temple, which adds the stamina zone notices whenever the
-- bot's stamina is not full
local function questMessages(cap)
	local own = {}
	for _, m in ipairs(cap.messages) do
		if m:find("You found", 1, true) or m:find("questlog", 1, true) then
			own[#own + 1] = m
		end
	end
	return own
end

local function seen(cap)
	return #cap.messages == 0 and "" or (" (messages seen: " .. table.concat(cap.messages, " | ") .. ")")
end

local function cleanUp(bot)
	restoreSkulls()
	restoreSkulls = function() end
	AF.isNight = realNight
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

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	-- by day: no greeting, no answer, nothing counts
	{ npc = "a Skull", lines = {
		{ "hi", false },
		{ "undead", function(answers, bot)
			local ok = #answers == 0 and not AF.flag(bot, "Skull")
			AF.isNight = function()
				return true
			end
			return ok, "by day: no answer and nothing counted (" .. table.concat(answers, " | ") .. "); now it is night"
		end },
	} },
	-- by night: one of the two skulls answers
	{ npc = "a Skull", lines = {
		{ "hi", one("Greetings, traveller!") },
		{ "undead", one(UNDEAD, function(bot)
			return AF.flag(bot, "Skull"), "the talking skull counts"
		end) },
		{ "leader", one(LEADER) },
		{ "bye", function(answers, bot)
			cleanUp(nil) -- the skulls back to the lairs, the real clock again
			-- one place missing: Domizian must repeat his speech
			bot:setStorageValue(AF.STORAGE.Pagoda, -1)
			return #answers == 1, "one farewell: " .. table.concat(answers, " | ")
		end },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "mission", function(answers, bot)
			local first = answers[1] or ""
			local ok = #answers == 1 and first:sub(1, #INVESTIGATE_START) == INVESTIGATE_START and AF.stage(bot) == AF.STAGE.INVESTIGATE
			bot:setStorageValue(AF.STORAGE.Pagoda, 1)
			return ok, "the pagoda missing: the investigation speech again, still stage 2 (" .. first:sub(1, 40) .. "...)"
		end },
		{ "undead", one(REPORT, function(bot)
			return AF.stage(bot) == AF.STAGE.REPORTED and AF.questLog(bot):find("Rhargu", 1, true) ~= nil, "stage 3, the Quest Log names Rhargu"
		end) },
		{ "mission", one(REPORT, function(bot)
			return AF.stage(bot) == AF.STAGE.REPORTED, "still stage 3"
		end) },
		{ "bye", function(answers, bot)
			cleanUp(bot)
			return #answers == 1 and answers[1] == "Farewell.", table.concat(answers, " | ") .. " (storages and items reset)"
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
	local home = bot:getPosition()
	-- whatever happens, the skulls and the clock come back (also if a step fails)
	addEvent(function()
		cleanUp(nil)
	end, 80 * 1000)

	local tile = Tile(AF.POS.pagoda)
	t.check(tile ~= nil and tile:getItemById(AF.ITEM.PAGODA) ~= nil, "the blood-stained pagoda (34227) stands at 33204,32431,10")

	-- before the investigation (stage 1): walking in counts nothing
	AF.setStage(bot, AF.STAGE.SENT)
	local cap = AFT.captureMessages(bot)
	for _, place in ipairs(AF.PLACES) do
		AFT.visit(bot, SQUARES[place.key], home, function() end)
	end
	local none = true
	for _, place in ipairs(AF.PLACES) do
		none = none and not AF.flag(bot, place.key)
	end
	t.check(none and #questMessages(cap) == 0, "stage 1: the three places count nothing" .. seen(cap))

	t.after(1500, function(t)
		local b = Player("Bot Tester 1")
		AF.setStage(b, AF.STAGE.INVESTIGATE)
		cap.clear()
		for _, place in ipairs(AF.PLACES) do
			local got = AFT.visit(b, SQUARES[place.key], home, function(v)
				return AF.flag(v, place.key)
			end)
			local text = string.format(AF.MSG.PLACE, place.name)
			local heard = false
			for _, m in ipairs(cap.messages) do
				heard = heard or m == text
			end
			t.check(got and heard, string.format("%s counts at once (in the same tick) with \"%s\"", place.name, text))
		end
		t.after(1500, function(t)
			local c = Player("Bot Tester 1")
			cap.clear()
			for _, place in ipairs(AF.PLACES) do
				AFT.visit(c, SQUARES[place.key], home, function() end)
			end
			cap.stop()
			t.check(#questMessages(cap) == 0, "walking in again: no second message" .. seen(cap))

			-- the two skulls: moved next to the bot for the talk
			local skulls = AFT.npcsNear(SKULL_SPOT, "a Skull", 2)
			local row = AFT.freeRow(home, 2)
			if not t.check(#skulls == 2 and row ~= nil, string.format("both talking skulls are spawned (%d) and a free row next to the bot", #skulls)) then
				cleanUp(c)
				return t.done()
			end
			restoreSkulls = AFT.moveNpcs(skulls, row)
			AF.isNight = function()
				return false
			end
			t.after(1200, dialogue)
		end)
	end)
end
