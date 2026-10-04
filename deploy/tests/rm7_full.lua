-- Ravenous Madness from start to end (deploy/quests/ravenous-madness.md, rm7), with the real NPCs and handlers: Hector's
-- offer and "yes"; nineteen kills set, the twentieth a real rabid wolf killed by the bot; Hector's report and the door
-- key; the quest door (Canary's script) lets the bot into Trollwut's room; Trollwut (a stand-in, as rm2) dies with the
-- bot in his room; the den gate opens; the remains give the mushroom; the blue gate, the pile of bones (a protection
-- amulet), the gate out; Hector sends the bot to Benjamin; Benjamin sends the mushroom; Hector's last line; the Quest Log
-- at the end. Every visit to the den lasts one server tick. Bot Tester 1 is put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 120 rm7_full).
local RM = RavenousMadness
local RMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rm_lib.lua")
local L = RM.LINES
local S = RM.STEP

local rec, T, questDoor, byId, byPos

local function key(pos)
	return string.format("%d,%d,%d", pos.x, pos.y, pos.z)
end

local function itemAt(pos, itemId)
	local tile = Tile(pos)
	return tile and tile:getItemById(itemId)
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

local function joined(lines)
	return table.concat(lines, " ")
end

-- the den, between Hector's report and his next line (each step in its own line, 1.2 s apart)
local den = {}

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Hector the Mentor", lines = {
		{ "hi", L.GREETING },
		{ "mission", joined(L.OFFER) },
		{ "yes", one(L.ACCEPT, function(bot)
			local ok = RM.step(bot) == S.TAKEN
			bot:setStorageValue(RM.STORAGE.WolfKills, 19)
			RMT.kill(bot, "rabid wolf")
			return ok, "step 1; 19 kills set, the 20th killed now"
		end) },
		-- a death is processed a moment after the killing blow: one line in between
		{ "name", function(answers, bot)
			return RM.kills(bot) == 20 and RM.step(bot) == S.REPORT, "the 20th kill counted: step 2"
		end },
		{ "mission", function(answers, bot)
			-- the kill was processed before this line was said: Hector already sees step 2
			return #answers == 1 and answers[1] == joined(L.STEP2) and RM.step(bot) == S.CAUSE and bot:getStorageValue(RM.STORAGE.TrollwutDoor) == 1, table.concat(answers, " | ") .. " (the 20th kill counted; step 3, the door key)"
		end },
		{ "bye", function(answers, bot)
			return den.door(bot), "Hector: " .. table.concat(answers, " | ") .. "; the quest door let the bot in"
		end },
	} },
	-- the den steps run in the checks of these lines; each visit takes the bot out of Hector's range, which ends his
	-- talk, so the bot greets him again before the next step (his answers are not checked here)
	{ npc = "Hector the Mentor", lines = {
		{ "hi", function(answers, bot)
			return den.trollwut(bot), "Trollwut died with the bot in his room: step 4, the den gate's key"
		end },
		{ "hi", function(answers, bot)
			return den.gate(bot), "the den gate opened"
		end, channel = "say" },
		{ "hi", function(answers, bot)
			return den.remains(bot), "the remains: the mushroom, step 5"
		end, channel = "say" },
		{ "hi", function(answers, bot)
			return den.bones(bot), "the blue gate, the pile of bones (a protection amulet), out again"
		end, channel = "say" },
		{ "hi", L.GREETING, channel = "say" },
		{ "mission", one(joined(L.STEP5), function(bot)
			return RM.step(bot) == S.BENJAMIN, "step 6"
		end) },
		{ "bye", "Farewell, traveller and take care!" },
	} },
	{ npc = "Benjamin", lines = {
		{ "hi", "Hello. How may I help you Bot Tester 1? Ask me for a {trade} if you want to buy something. I can also explain the {mail} system." },
		{ "mushroom", L.BENJAMIN_ASK },
		{ "yes", one(L.BENJAMIN_SENT, function(bot)
			return RM.step(bot) == S.DONE and bot:getItemCount(RM.ITEM.MUSHROOM) == 0, "step 7, the mushroom sent"
		end) },
		{ "bye", "It was a pleasure to help you." },
	} },
	{ npc = "Hector the Mentor", lines = {
		{ "hi", L.GREETING },
		{ "mission", one(L.STEP7, function(bot)
			return RM.questLog(bot) == RM.LOG[7], "the Quest Log: " .. RM.questLog(bot)
		end) },
		{ "bye", function(answers, bot)
			local amulet = bot:getItemCount(3084) - rec.items[3084]
			local fixed = RMT.restore(bot, rec)
			return #answers == 1 and answers[1] == "Farewell, traveller and take care!" and amulet == 1, string.format("%s (the amulet was there: %d; restored: %s)", table.concat(answers, " | "), amulet, fixed == "" and "nothing to fix" or fixed)
		end },
	} },
})

-- the quest door into Trollwut's room, with the key Hector gave
function den.door(bot)
	local pos = Position(32531, 32176, 9)
	local door = itemAt(pos, 6260)
	if not door then
		return false
	end
	local stood = RMT.visit(bot, Position(32531, 32177, 9), bot:getPosition(), function(b)
		questDoor.onUse(b, door, b:getPosition(), nil, pos, false)
		return b:getPosition()
	end)
	local open = itemAt(pos, 6261)
	if open then
		open:transform(6260)
	end
	return stood == pos
end

function den.trollwut(bot)
	local room = RMT.freeSquare(Position(32531, 32171, 9), 4, RM.inBossArea)
	if not room then
		return false
	end
	RMT.visit(bot, room, bot:getPosition(), function(b)
		RM.onDeath(RMT.standIn("Trollwut", { b }))
	end)
	return RM.step(bot) == S.TROLLWUT and bot:getStorageValue(RM.STORAGE.DenGate) == 1
end

function den.gate(bot)
	local pos = Position(32529, 32161, 9)
	local gate = itemAt(pos, RM.ITEM.GATE_H)
	if not gate then
		return false
	end
	local front = RMT.freeSquare(Position(32529, 32162, 9), 1, RM.inBossArea)
	local stood = front and RMT.visit(bot, front, bot:getPosition(), function(b)
		questDoor.onUse(b, gate, b:getPosition(), nil, pos, false)
		return b:getPosition()
	end)
	local open = itemAt(pos, 36548)
	if open then
		open:transform(RM.ITEM.GATE_H)
	end
	return stood == pos
end

function den.remains(bot)
	local item = itemAt(RM.POS.remains, RM.ITEM.REMAINS)
	local handler = byPos[key(RM.POS.remains)]
	if not item or not handler then
		return false
	end
	RMT.visit(bot, Position(32529, 32159, 9), bot:getPosition(), function(b)
		handler.onUse(b, item, b:getPosition(), nil, RM.POS.remains, false)
	end)
	return RM.step(bot) == S.MUSHROOM and bot:getItemCount(RM.ITEM.MUSHROOM) == 1
end

function den.bones(bot)
	local gate = RM.GATES[1]
	local gateItem, bonesItem = itemAt(gate.pos, gate.itemId), itemAt(RM.BONES[1].pos, RM.ITEM.BONES)
	local gateUse, bonesUse = byPos[key(gate.pos)], byId[RM.AID.BONES]
	if not gateItem or not bonesItem or not gateUse or not bonesUse then
		return false
	end
	local inside, out = RMT.visit(bot, gate.outside, bot:getPosition(), function(b)
		gateUse.onUse(b, gateItem, b:getPosition(), nil, gate.pos, false)
		local first = b:getPosition()
		bonesUse.onUse(b, bonesItem, b:getPosition(), nil, RM.BONES[1].pos, false)
		gateUse.onUse(b, gateItem, b:getPosition(), nil, gate.pos, false)
		return first, b:getPosition()
	end)
	return inside == gate.inside and out == gate.outside and bot:getStorageValue(RM.STORAGE.Reward) == 1 and bot:getItemCount(3084) == rec.items[3084] + 1
end

return function(t)
	T = t
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	if not t.check(bot:getVocation():getBaseId() == 4, "Bot Tester 1 is a knight (the blue gate)") then
		return t.done()
	end
	rec = RMT.record(bot)
	RMT.reset(bot, rec.tibiaTales)
	questDoor = t.capture("data/scripts/actions/doors/quest_door.lua")[1]
	byId, byPos = RMT.handlers(t, "data-otservbr-global/scripts/quests/ravenous_madness/ravenous_madness_places.lua")
	return dialogue(t)
end
