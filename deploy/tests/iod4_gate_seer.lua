-- Child of Destiny, the Destiny Seer and the Gate of Initiates (deploy/quests/isle-of-destiny.md, iod4). The Seer's
-- question tree, its topics and farewell. The gate is walked for real (one step, creature:move, which fires its step-in
-- event; a teleport onto it would refuse the gate's own teleport back as a recursive one): before the festival is done
-- the bot may go north and back south; after it, north shows the
-- congratulation once and the way back south is closed; with a vocation south is closed too. The gate cases run in the
-- checks of the last four lines, 1.2 s apart (at most 7 teleports each; the engine allows 10 a second and 30 in 10 s).
-- Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 80 iod4_gate_seer).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T

local GATE = COD.POS.gate[1] -- 32107,32012,7
local SOUTH = Position(GATE.x, GATE.y + 1, GATE.z)
local NORTH = Position(GATE.x, GATE.y - 1, GATE.z)

local rec, undoVocation, messages

local function one(text)
	return function(answers)
		return #answers == 1 and answers[1] == text, table.concat(answers, " | ")
	end
end

--- From `from` one step onto the gate square (its step-in event decides) and back beside the Seer, in one server tick;
--- returns where the step left the bot.
local function cross(bot, from)
	local direction = from.y > GATE.y and DIRECTION_NORTH or DIRECTION_SOUTH
	return IODT.visit(bot, from, bot:getPosition(), function(b)
		b:move(direction)
		return b:getPosition()
	end)
end

local function said(text)
	local n = 0
	for _, m in ipairs(messages.messages) do
		if m == text then
			n = n + 1
		end
	end
	return n
end

local function gate(fn)
	return function(answers, bot)
		return fn(bot)
	end
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "The Destiny Seer", lines = {
		{ "hi", one(T["Seer:8"]) },
		{ "question", one(T["Seer:26"]) },
		{ "distance", one(T["Seer:28"]) },
		{ "bow", one(T["Seer:30"]) },
		{ "question", one(T["Seer:26"]) },
		{ "distance", one(T["Seer:28"]) },
		{ "magic", one(T["Seer:32"]) },
		{ "heal", one(T["Seer:34"]) },
		{ "question", one(T["Seer:26"]) },
		{ "distance", one(T["Seer:28"]) },
		{ "magic", one(T["Seer:32"]) },
		{ "death", one(T["Seer:36"]) },
		{ "question", one(T["Seer:26"]) },
		{ "close", one(T["TW:seerClose"]) },
		{ "name", one(T["Seer:10"]) },
		{ "job", one(T["Seer:12"]) },
		{ "trainer", one(T["Seer:16"]) },
		{ "bye", one(T["TW:seerBye"]) },
		-- the gate (each visit takes the bot out of the Seer's range: these greetings' answers are not checked)
		{ "hi", gate(function(bot)
			local north = cross(bot, SOUTH)
			local south = cross(bot, NORTH)
			return north == GATE and south == GATE and said(T["TW:congratulations"]) == 0 and bot:getStorageValue(COD.STORAGE.Gate) ~= 1, "the gate, festival not done: north and south both free, no message"
		end), channel = "say" },
		{ "hi", gate(function(bot)
			COD.setStep(bot, COD.STEP.FESTIVAL)
			messages.clear()
			local north = cross(bot, SOUTH)
			local again = cross(bot, SOUTH)
			return north == GATE and again == GATE and said(T["TW:congratulations"]) == 1 and bot:getStorageValue(COD.STORAGE.Gate) == 1, "the gate, festival done: north shows the congratulation once"
		end), channel = "say" },
		{ "hi", gate(function(bot)
			local south = cross(bot, NORTH)
			return south == NORTH and said(T["Ours:gate:1"]) == 1, "the gate after it: south refused with our line"
		end), channel = "say" },
		{ "hi", gate(function(bot)
			bot:setStorageValue(COD.STORAGE.Gate, -1)
			COD.setStep(bot, COD.STEP.ISLE)
			undoVocation()
			undoVocation = nil
			local south = cross(bot, NORTH)
			return south == NORTH, "the gate with a vocation: south refused"
		end), channel = "say" },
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
	undoVocation = IODT.noVocation(bot)
	messages = IODT.captureMessages(bot)
	-- n3_lib ends the test with t.done(): put the bot back first
	local finish = t.done
	t.done = function()
		messages.stop()
		if undoVocation then
			undoVocation()
			undoVocation = nil
		end
		local b = Player("Bot Tester 1")
		if b then
			local fixed = IODT.restore(b, rec)
			t.check(IODT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
