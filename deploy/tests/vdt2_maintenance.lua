-- Venore Daily Tasks, the can of oil (deploy/quests/norman-the-foreman.md, vdt2), through its captured handler with the
-- real machines as targets (no walking: the handler reads only the target and its square): refused without the job;
-- each of the nine machines gives its kind's message and its bit (the northern treadmill from an arm square), the same
-- machine twice our "already" line, the ninth finishes the job; the ground-floor treadmill of the northern site and an
-- ordinary item are refused; a finished job refuses. The Quest Log's "done" / "not yet". The bot put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 60 vdt2_maintenance).
local VDT = VenoreDailyTasks
local VDTT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/vdt_lib.lua")
local S = VDT.STORAGE

local GROUND_FLOOR_TREADMILL = Position(33016, 32026, 7)

--- The machine's item on one of its squares (`index`: which square; the first by default).
local function machineItem(machine, index)
	local s = machine.squares[index or 1]
	local pos = Position(s[1], s[2], s[3])
	local tile = Tile(pos)
	if not tile then
		return nil, pos
	end
	for _, id in ipairs(machine.ids) do
		local item = tile:getItemById(id)
		if item then
			return item, pos
		end
	end
	return nil, pos
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = VDTT.record(bot)
	VDTT.reset(bot)
	local messages = VDTT.captureMessages(bot)
	local oil = VDTT.handlers(t, VDTT.OIL_SCRIPT)[VDT.ITEM.CAN]

	local function last()
		return messages.messages[#messages.messages] or "(none)"
	end
	local function use(target, pos)
		messages.clear()
		return oil.onUse(bot, bot:getItemById(VDT.ITEM.CAN, true), bot:getPosition(), target, pos, false)
	end

	local ok, err = pcall(function()
		t.check(oil ~= nil, "the can's handler is registered")
		bot:addItem(VDT.ITEM.CAN, 1)
		for _, machine in ipairs(VDT.MACHINES) do
			local item = machineItem(machine)
			t.check(item ~= nil, string.format("the %s %s stands on the map", machine.site, machine.kind))
		end
		local first, firstPos = machineItem(VDT.MACHINES[1])
		t.check(use(first, firstPos) == false, "without the job: refused")
		bot:setStorageValue(S.Maintenance, 1)
		bot:setStorageValue(S.MaintenanceMachines, 0)
		for i, machine in ipairs(VDT.MACHINES) do
			-- the northern treadmill from one of its arms
			local item, pos = machineItem(machine, machine.bit == 2 and 2 or 1)
			if item then
				local used = use(item, pos)
				local mask = bot:getStorageValue(S.MaintenanceMachines)
				t.check(used == true and last() == VDT.MACHINE_TEXT[machine.kind] and VDT.hasBit(mask, machine.bit), string.format("%s %s: its message and its bit", machine.site, machine.kind))
				if i == 1 then
					t.check(VDT.questLog(bot, "Maintenance"):find("Northern site: saw done, treadmill not yet, crane not yet", 1, true) ~= nil, "the Quest Log: \"Northern site: saw done, treadmill not yet, crane not yet\"")
					t.check(use(item, pos) == true and last() == VDT.OURS.already and bot:getStorageValue(S.MaintenanceMachines) == mask, "the same machine again: already maintained")
					local ground = Tile(GROUND_FLOOR_TREADMILL) and Tile(GROUND_FLOOR_TREADMILL):getItemById(16572)
					t.check(ground ~= nil and use(ground, GROUND_FLOOR_TREADMILL) == false, "the ground-floor treadmill: refused")
					local floor = Tile(VDTT.SPOT):getGround()
					t.check(use(floor, VDTT.SPOT) == false, "an ordinary item: refused")
				end
				if i < #VDT.MACHINES then
					t.check(bot:getStorageValue(S.Maintenance) == 1, "still running after " .. i)
				end
			end
		end
		t.check(bot:getStorageValue(S.MaintenanceMachines) == VDT.ALL_MACHINES and bot:getStorageValue(S.Maintenance) == 2, "the ninth finishes the job (all nine bits, state 2)")
		t.check(use(first, firstPos) == false, "a finished job: refused")
		t.check(VDT.questLog(bot, "Maintenance"):find("You maintained all nine machines.", 1, true) ~= nil, "the Quest Log: all nine maintained")
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))

	messages.stop()
	local fixed = VDTT.restore(bot, rec)
	t.check(VDTT.statsKept(bot, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
	t.done()
end
