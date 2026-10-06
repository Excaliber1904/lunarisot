-- The Almanac of the Dark Orders, the altar of the sun and the moon (design 3.9; test al6b_altar of section 11), heard
-- by the real listener (An Ancient Feud's phrase talkaction, ancient_feud_events.lua) in one-tick visits (the sanctum's
-- werelions get no turn): the mosaic's four pieces (the sun west, the moon east); on stage 7 the words do nothing; on
-- stage 8 with the lion ring only in the backpack: "Nothing happens. Perhaps the ring Domizian gave you should be on
-- your finger."; with the ring on the finger: nothing off the mosaic, nothing in a private channel or with half the
-- words; on another mosaic square, in any case and punctuation: the sun answers (the message, the ring's description,
-- `Ring` 1, stage 9); on stage 9 without the ring: nothing (no hint); a new ring (as Domizian's "lost lion ring" gives)
-- blessed again with stage and `Ring` unchanged. One visit per step (the engine's teleport guard allows 10 teleports a
-- second and 30 in 10 seconds per creature; a visit is two). GOD's client says the words for real: al6b_altar_setup,
-- "@say ...", al6b_altar_check. Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 al6b_altar).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE
local AF = AncientFeud
local RING = A.ITEM.LION_RING
local WORDS = "The sun guides our hearts. The moon guards our dreams."
local GAP = 700
-- the altar's own messages (anything else the server sends the bot, e.g. leaving a regeneration zone, is not the altar)
local ALTAR = { [A.MSG.ALTAR_BLESSED] = true, [A.MSG.ALTAR_NO_RING] = true }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local listener
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/grimvale/ancient_feud_events.lua")) do
		if object.kind == "TalkAction" then
			listener = object
		end
	end
	if not t.check(listener ~= nil and listener.onSay ~= nil, "the phrase listener (An Ancient Feud's talkaction) is there") then
		return t.done()
	end
	if not t.check(bot:getSlotItem(CONST_SLOT_RING) == nil, "the bot's ring slot is free (the test wears a lion ring there)") then
		return t.done()
	end
	local botId = bot:getId()
	local home = bot:getPosition()
	local record = AL.begin(bot)
	local rings = AL.AFT.snapshot(bot, { RING })
	local messages = AL.captureMessages(bot)
	local off

	-- one-tick visit: the words said on `pos`; returns the altar's message (nil: the altar did not answer)
	local function say(b, pos, text, talkType)
		messages.clear()
		AL.visit(b, pos, home, function(v)
			listener.onSay(v, text, "", talkType or TALKTYPE_SAY)
		end)
		for _, m in ipairs(messages.messages) do
			if ALTAR[m] then
				return m
			end
		end
		return nil
	end
	local function worn(b)
		local ring = b:getSlotItem(CONST_SLOT_RING)
		return ring and ring:getId() == RING and ring or nil
	end
	local function description(ring)
		local text = ring and ring:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
		return type(text) == "string" and text or ""
	end

	local steps = {
		function(t, b)
			-- the mosaic, and a free square beside it
			local sun, moon = 0, 0
			for x = 33096, 33097 do
				for y = 32267, 32268 do
					local tile = Tile(Position(x, y, 11))
					for id = 34000, 34003 do
						if tile and (tile:getItemById(id) or (tile:getGround() and tile:getGround():getId() == id)) then
							if x == 33096 and (id == 34000 or id == 34002) then
								sun = sun + 1
							elseif x == 33097 and (id == 34001 or id == 34003) then
								moon = moon + 1
							end
						end
					end
				end
			end
			t.check(sun == 2 and moon == 2, string.format("the mosaic before the altar: the sun on its west squares (%d of 2), the moon on its east squares (%d of 2)", sun, moon))
			for _, d in ipairs({ { 33098, 32267 }, { 33098, 32268 }, { 33095, 32267 }, { 33095, 32268 }, { 33096, 32269 }, { 33097, 32269 } }) do
				local pos = Position(d[1], d[2], 11)
				local tile = Tile(pos)
				if not off and tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getTopCreature() then
					off = pos
				end
			end
			t.check(off ~= nil, "a free square beside the mosaic: " .. (off and off:toString() or "none"))
			-- stage 7, the ring worn: too early
			A.setStage(b, S.HELIODOR)
			b:addItem(RING, 1, false, 1, CONST_SLOT_RING)
			t.check(worn(b) ~= nil, "a lion ring on the bot's finger")
			local got = say(b, AF.POS.altar, WORDS)
			t.check(got == nil and A.stage(b) == S.HELIODOR and b:getStorageValue(A.STORAGE.Ring) ~= 1, "stage 7: the words do nothing (" .. tostring(got) .. ")")
		end,
		function(t, b)
			-- stage 8, the ring only in the backpack
			A.setStage(b, S.ALTAR)
			worn(b):remove()
			b:addItem(RING, 1)
			t.check(worn(b) == nil and b:getItemCount(RING) >= 1, "the lion ring in the backpack, not on the finger")
			local got = say(b, AF.POS.altar, WORDS)
			t.check(got == A.MSG.ALTAR_NO_RING and A.stage(b) == S.ALTAR, "stage 8 without the ring on the finger: \"Nothing happens. Perhaps the ring Domizian gave you should be on your finger.\" (" .. tostring(got) .. ")")
		end,
		function(t, b)
			-- the ring on the finger now
			AL.AFT.restoreItems(b, rings)
			b:addItem(RING, 1, false, 1, CONST_SLOT_RING)
			local got = say(b, off, WORDS)
			t.check(worn(b) ~= nil and got == nil and A.stage(b) == S.ALTAR, "the ring on the finger, beside the mosaic: nothing (" .. tostring(got) .. ")")
		end,
		function(t, b)
			local got = say(b, AF.POS.altar, WORDS, TALKTYPE_PRIVATE_PN)
			t.check(got == nil and A.stage(b) == S.ALTAR, "in a private channel: nothing (" .. tostring(got) .. ")")
		end,
		function(t, b)
			local got = say(b, AF.POS.altar, "The sun guides our hearts.")
			t.check(got == nil and A.stage(b) == S.ALTAR, "half the words: nothing (" .. tostring(got) .. ")")
			t.check(description(worn(b)) == "", "the ring has no description yet")
		end,
		function(t, b)
			-- on another mosaic square (the sun's south-west piece), in any case and punctuation
			local got = say(b, Position(33096, 32268, 11), "'the SUN guides our hearts, the moon guards our dreams!'")
			local ring = worn(b)
			t.check(got == A.MSG.ALTAR_BLESSED and A.stage(b) == S.BINDING and b:getStorageValue(A.STORAGE.Ring) == 1,
				string.format("stage 8, the ring on the finger, on the mosaic: \"The sun of the mosaic begins to glow. Warmth flows into your lion ring.\", Ring %d, stage %d (%s)", b:getStorageValue(A.STORAGE.Ring), A.stage(b), tostring(got)))
			t.check(ring ~= nil and description(ring) == A.MSG.RING_DESCRIPTION and ring:getDescription(1):find(A.MSG.RING_DESCRIPTION, 1, true) ~= nil,
				"the ring's look: \"It is warm to the touch, as if it held a little of the sun.\"")
			t.check(A.questLog(b, 6) == "The sun answered at the altar. Your lion ring holds its warmth.", "the Quest Log: \"The sun answered at the altar. Your lion ring holds its warmth.\"")
		end,
		function(t, b)
			-- stage 9 without the ring: no hint
			worn(b):remove()
			local got = say(b, AF.POS.altar, WORDS)
			t.check(got == nil and A.stage(b) == S.BINDING and b:getStorageValue(A.STORAGE.Ring) == 1, "stage 9 without the ring: nothing, no hint (Ring stays 1) (" .. tostring(got) .. ")")
		end,
		function(t, b)
			-- a new ring (as Domizian's "lost lion ring" gives) is blessed the same way
			b:addItem(RING, 1, false, 1, CONST_SLOT_RING)
			local got = say(b, AF.POS.altar, WORDS)
			local ring = worn(b)
			t.check(got == A.MSG.ALTAR_BLESSED and description(ring) == A.MSG.RING_DESCRIPTION and A.stage(b) == S.BINDING and b:getStorageValue(A.STORAGE.Ring) == 1,
				"stage 9, a new ring on the finger: blessed again (the description), stage and Ring unchanged")
			t.check(b:getPosition() == home, "the bot is home again after every visit")
		end,
	}

	local cleaned = false
	local function cleanUp(t)
		if cleaned then
			return
		end
		cleaned = true
		messages.stop()
		local b = Player(botId)
		if b then
			if b:getPosition() ~= home then
				b:teleportTo(home)
			end
			local fixedRings = AL.AFT.restoreItems(b, rings)
			local fixed = AL.finish(b, record)
			t.log("put back: rings " .. (fixedRings == "" and "unchanged" or fixedRings) .. "; " .. (fixed == "" and "nothing else to fix" or fixed))
			t.check(b:getSlotItem(CONST_SLOT_RING) == nil and b:getItemCount(RING) == rings[RING], "the bot's rings are as before")
		end
		t.done()
	end
	addEvent(function()
		if not cleaned then
			cleanUp(t)
		end
	end, 20000)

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
