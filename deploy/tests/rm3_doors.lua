-- Ravenous Madness, the doors and gates (deploy/quests/ravenous-madness.md, rm3), with the real handlers on the real
-- map items: Canary's quest door (captured quest_door.lua) on the door to Trollwut's room and on the den gate: sealed
-- without the key, open with it (the bot stands in the doorway); the lair doors open and close (key_door.lua); the
-- four vocation gates (our places script): sealed before step 4, the own vocation's gate moves the bot in and out,
-- another's stays sealed, monks use the blue gate, and from inside every gate lets the bot out. Each visit to the
-- den lasts one server tick; steps are 2 s apart (the engine allows 30 teleports per 10 s). Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 60 rm3_doors).
local RM = RavenousMadness
local RMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rm_lib.lua")
local S = RM.STEP

local SEALED = "The door seems to be sealed against unwanted intruders."
local GAP = 2000

local function itemAt(pos, itemId)
	local tile = Tile(pos)
	return tile and tile:getItemById(itemId)
end

local function key(pos)
	return string.format("%d,%d,%d", pos.x, pos.y, pos.z)
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = RMT.record(bot)
	local home = rec.home
	RMT.reset(bot, rec.tibiaTales)
	local messages = RMT.captureMessages(bot)
	local undo
	local function said(text)
		for _, m in ipairs(messages.messages) do
			if m == text then
				return true
			end
		end
		return false
	end

	local questDoor = t.capture("data/scripts/actions/doors/quest_door.lua")[1]
	local keyDoor = t.capture("data/scripts/actions/doors/key_door.lua")[1]
	local _, byPos = RMT.handlers(t, "data-otservbr-global/scripts/quests/ravenous_madness/ravenous_madness_places.lua")
	local blue, purple, orange, green = RM.GATES[1], RM.GATES[2], RM.GATES[3], RM.GATES[4]

	-- uses the gate from outside, then again from wherever that left the bot; returns both squares
	local function through(gate)
		local item = itemAt(gate.pos, gate.itemId)
		local handler = byPos[key(gate.pos)]
		if not item or not handler then
			return nil
		end
		messages.clear()
		return RMT.visit(bot, gate.outside, home, function(b)
			handler.onUse(b, item, b:getPosition(), nil, gate.pos, false)
			local first = b:getPosition()
			handler.onUse(b, item, b:getPosition(), nil, gate.pos, false)
			return first, b:getPosition()
		end)
	end

	local doors = {
		{ name = "the door to Trollwut's room", pos = Position(32531, 32176, 9), closed = 6260, open = 6261, key = RM.STORAGE.TrollwutDoor, front = Position(32531, 32177, 9) },
		{ name = "the gate to Trollwut's den", pos = Position(32529, 32161, 9), closed = 36547, open = 36548, key = RM.STORAGE.DenGate, front = Position(32529, 32162, 9) },
	}

	local steps = {}
	for _, door in ipairs(doors) do
		steps[#steps + 1] = function()
			local item = itemAt(door.pos, door.closed)
			if not t.check(item ~= nil, door.name .. " is on the map, closed") then
				return
			end
			messages.clear()
			RMT.visit(bot, door.front, home, function(b)
				questDoor.onUse(b, item, b:getPosition(), nil, door.pos, false)
			end)
			t.check(said(SEALED) and itemAt(door.pos, door.closed) ~= nil, door.name .. ": without the key, sealed")
		end
		steps[#steps + 1] = function()
			local item = itemAt(door.pos, door.closed)
			bot:setStorageValue(door.key, 1)
			local stood = item and RMT.visit(bot, door.front, home, function(b)
				questDoor.onUse(b, item, b:getPosition(), nil, door.pos, false)
				return b:getPosition()
			end)
			t.check(stood == door.pos, door.name .. ": with the key, the bot stood in the doorway")
			local opened = itemAt(door.pos, door.open)
			if opened then
				opened:transform(door.closed)
			end
			local closed = itemAt(door.pos, door.closed)
			t.check(closed ~= nil and closed:getActionId() == door.key, door.name .. ": closed again, its key kept")
			bot:setStorageValue(door.key, -1)
		end
	end
	steps[#steps + 1] = function()
		for _, pos in ipairs(RM.POS.lairDoors) do
			local door = itemAt(pos, RM.ITEM.LAIR_DOOR)
			if t.check(door ~= nil, "the lair door at " .. pos:toString() .. " is unlocked") then
				keyDoor.onUse(bot, door, pos, nil, pos, false)
				local open = itemAt(pos, 5734)
				t.check(open ~= nil, "it opens")
				if open then
					keyDoor.onUse(bot, open, pos, nil, pos, false)
				end
				t.check(itemAt(pos, RM.ITEM.LAIR_DOOR) ~= nil, "and closes")
			end
		end
	end
	steps[#steps + 1] = function()
		RM.setStep(bot, S.CAUSE)
		local first = through(blue)
		t.check(first == blue.outside and said(SEALED), "step 3, knight, the blue gate: sealed")
	end
	steps[#steps + 1] = function()
		RM.setStep(bot, S.TROLLWUT)
		local inside, out = through(blue)
		t.check(inside == blue.inside and out == blue.outside, "step 4, knight, the blue gate: in and out again")
	end
	steps[#steps + 1] = function()
		local first = through(purple)
		t.check(first == purple.outside and said(SEALED), "step 4, knight, the purple gate: sealed")
	end
	for _, case in ipairs({ { 3, purple, "paladin", "purple", blue }, { 1, orange, "sorcerer", "orange", blue }, { 2, green, "druid", "green", blue }, { 9, blue, "monk", "blue", purple } }) do
		steps[#steps + 1] = function()
			undo = RMT.fake(bot, "getVocation", case[1])
			local inside, out = through(case[2])
			t.check(inside == case[2].inside and out == case[2].outside, string.format("%s at the %s gate: in and out again", case[3], case[4]))
		end
		steps[#steps + 1] = function()
			local first = through(case[5])
			t.check(first == case[5].outside and said(SEALED), string.format("%s at the %s gate: sealed", case[3], case[5].name == "knight" and "blue" or "purple"))
			undo()
			undo = nil
		end
	end
	-- from inside every gate lets the player out, at any step
	for _, gate in ipairs(RM.GATES) do
		steps[#steps + 1] = function()
			RM.setStep(bot, 0)
			local item = itemAt(gate.pos, gate.itemId)
			local handler = byPos[key(gate.pos)]
			local where = RMT.visit(bot, gate.inside, home, function(b)
				handler.onUse(b, item, b:getPosition(), nil, gate.pos, false)
				return b:getPosition()
			end)
			t.check(where == gate.outside, "without the quest, from inside the " .. gate.name .. " gate: out")
		end
	end

	local function finish(t)
		if undo then
			undo()
			undo = nil
		end
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = RMT.restore(b, rec)
			b:teleportTo(home)
			t.check(b:getPosition() == home, "the bot is back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done()
	end
	local function run(i)
		return function(t)
			if not Player("Bot Tester 1") then
				t.check(false, "Bot Tester 1 stayed online")
				return finish(t)
			end
			if i > #steps then
				return finish(t)
			end
			local ok, err = pcall(steps[i])
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				return finish(t)
			end
			t.after(GAP, run(i + 1))
		end
	end
	t.after(GAP, run(1))
end
