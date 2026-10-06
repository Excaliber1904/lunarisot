-- The Almanac of the Dark Orders, the seal of the Hall of Phases and the crypt's ways (design 3.7, 7.6; test al5_seal
-- of section 11): every one of the 16 basin items of the four fires gives the ordinary light without the chart (stage 3,
-- and stage 4 without it); with Antaly's chart on stage 4 the fires flare and the bot arrives in the vestibule with
-- Seal 1; from then on the fires remember it without the chart. The vestibule's moonlight down to the Gate of Phases
-- (only with Seal 1+) and back up; the way out to the four fires (a teleport recorder keeps the bot out of Drefia: the
-- destination is checked, the move is not made). The ritual room's arrival square is free floor. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 40 al5_seal).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE
local GAP = 700

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local home = bot:getPosition()
	local record = AL.begin(bot)
	local messages = AL.captureMessages(bot)
	local handlers = AL.handlers(t, "data-otservbr-global/scripts/quests/almanac/almanac_items.lua")
	local fires = handlers[A.AID.FIRES]
	-- the way out to Drefia: recorded, not made
	local realTeleport = rawget(Creature, "teleportTo")
	local recorded = {}
	rawset(Creature, "teleportTo", function(self, pos, ...)
		if self:getId() == botId and pos == A.POS.ritualRoom then
			recorded[#recorded + 1] = pos
			return true
		end
		return realTeleport(self, pos, ...)
	end)
	local cleaned = false
	local function cleanUp(t)
		if cleaned then
			return
		end
		cleaned = true
		rawset(Creature, "teleportTo", realTeleport)
		messages.stop()
		local b = Player(botId)
		if b then
			b:teleportTo(home)
			local fixed = AL.finish(b, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		end
		t.done()
	end
	addEvent(function()
		if not cleaned then
			cleanUp(t)
		end
	end, 30000)

	local function basins()
		local list = {}
		for _, fire in ipairs(A.POS.fires) do
			for x = fire.from.x, fire.to.x do
				for y = fire.from.y, fire.to.y do
					for _, item in ipairs(A.itemsOn(Position(x, y, fire.from.z), A.ITEM.BASINS)) do
						list[#list + 1] = item
					end
				end
			end
		end
		return list
	end
	local function lastMessage()
		return messages.messages[#messages.messages]
	end
	local function stepOn(b, pos)
		messages.clear()
		b:teleportTo(pos)
	end

	local steps = {
		function(t, b)
			local tile = Tile(A.POS.ritualRoom)
			t.check(tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID), "the ritual room's arrival square (between the four fires) is free floor")
			A.setStage(b, S.SEARCH)
			local plain, list = 0, basins()
			for _, item in ipairs(list) do
				messages.clear()
				local r = fires.onUse(b, item, item:getPosition(), nil, item:getPosition(), false)
				plain = plain + ((r == true and lastMessage() == A.MSG.FIRES_PLAIN) and 1 or 0)
			end
			t.check(#list == 16 and plain == 16, string.format("stage 3: all 16 basin items give the ordinary light (%d of %d)", plain, #list))
			A.setStage(b, S.CHART)
			messages.clear()
			fires.onUse(b, list[1], list[1]:getPosition(), nil, list[1]:getPosition(), false)
			t.check(lastMessage() == A.MSG.FIRES_PLAIN and A.seal(b) == 0, "stage 4 without the chart: the ordinary light")
			A.giveItem(b, "chart")
			messages.clear()
			fires.onUse(b, list[9], list[9]:getPosition(), nil, list[9]:getPosition(), false)
			t.check(messages.messages[1] == A.MSG.FIRES_CHART, "stage 4 carrying Antaly's chart: \"...north, east, south, west - and the floor between them gives way to light.\"")
		end,
		function(t, b)
		end,
		function(t, b)
			t.check(b:getPosition() == A.POS.vestibule and A.seal(b) == 1, string.format("the bot arrives in the vestibule (%s) with Seal 1", b:getPosition():toString()))
			A.takeItem(b, A.ITEMS.chart.aid)
			A.setStage(b, S.DONE)
			b:teleportTo(home)
			messages.clear()
			local item = basins()[5]
			fires.onUse(b, item, item:getPosition(), nil, item:getPosition(), false)
		end,
		function(t, b)
			t.check(messages.messages[1] == A.MSG.FIRES_REMEMBER and b:getPosition() == A.POS.vestibule, "Seal 1, no chart, any stage: \"The four fires lean towards you...\" and into the vestibule")
			-- the vestibule's moonlight down: not without Seal 1
			b:setStorageValue(A.STORAGE.Seal, -1)
			stepOn(b, A.POS.moonlightDown)
		end,
		function(t, b)
			t.check(b:getPosition() == A.POS.moonlightDown and #messages.messages == 0, "without Seal 1 the vestibule's moonlight does nothing")
			b:teleportTo(A.POS.vestibule)
			b:setStorageValue(A.STORAGE.Seal, 1)
		end,
		function(t, b)
			stepOn(b, A.POS.moonlightDown)
		end,
		function(t, b)
			t.check(b:getPosition() == A.POS.gateHall and lastMessage() == A.MSG.MOONLIGHT_DOWN, string.format("Seal 1: \"The moonlight carries you down to the Gate of Phases.\" (%s)", b:getPosition():toString()))
			stepOn(b, A.POS.moonlightUp)
		end,
		function(t, b)
			t.check(b:getPosition() == A.POS.vestibule and lastMessage() == A.MSG.MOONLIGHT_UP, "the gate hall's moonlight: \"...back up to the vestibule.\"")
			stepOn(b, A.POS.wayOut)
		end,
		function(t, b)
			t.check(#recorded == 1 and recorded[1] == A.POS.ritualRoom and lastMessage() == A.MSG.WAY_OUT, "the way out: to the four fires (the ritual room's floor), \"The pale light carries you back to the four fires of Drefia.\"")
		end,
	}
	local function run(i)
		return function(t)
			if cleaned then
				return
			end
			local b = Player(botId)
			if not b or i > #steps then
				if not b then
					t.check(false, "Bot Tester 1 stayed online")
				end
				return cleanUp(t)
			end
			local ok, err = pcall(steps[i], t, b)
			if not ok then
				t.check(false, "step " .. i .. ": " .. tostring(err))
			end
			t.after(GAP, run(i + 1))
		end
	end
	run(1)(t)
end
