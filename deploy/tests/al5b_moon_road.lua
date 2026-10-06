-- The Almanac of the Dark Orders, the moon's road in game (design 3.8, 10.8, D-AL31, D-AL32; test al5b_moon_road of
-- section 11; the tracer itself: al5a_tracer). Bot Tester 1 on stage 4: the Gate of Phases only from its stones, closed
-- to the uninvited while the beta runs, then the bot alone as a team into a free wing (wing 1, FULL's arrival squares,
-- the full moon's relief announced, 15 minutes); a second team (GOD) refused while all three wings are held; the
-- mirrors turned one by one toward the solution with every message (the wall, the new moon out of order, each relief in
-- order once; one turn by the client's Rotate through the guard); the success (the reliefs, the seal sliding aside,
-- stage 5 and Seal 2); the passage's one-way moonlight into the inner hall and the wing's reset when its team is out;
-- the 15-minute end; a wing's way back; a login inside a wing that is not the player's. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 80 al5b_moon_road).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE
local GAP = 700

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, godId = bot:getId(), t.player:getId()
	local home = bot:getPosition()
	local godHome = t.player:getPosition()
	local record = AL.begin(bot)
	local messages = AL.captureMessages(bot)
	local gate = A.itemsOn(A.POS.gate, { 12191 })[1]
	local realPlayers = A.wingPlayers
	local turnGuard
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/almanac/almanac_places.lua")) do
		if object.kind == "EventCallback" and object.playerOnRotateItem then
			turnGuard = object.playerOnRotateItem
		end
	end
	local cleaned = false
	local function cleanUp(t)
		if cleaned then
			return
		end
		cleaned = true
		A.wingPlayers = realPlayers
		messages.stop()
		for w = 1, 3 do
			A.wingReset(w)
		end
		local god = Player(godId)
		if god and god:getPosition() ~= godHome then
			god:teleportTo(godHome)
		end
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
	end, 70000)

	local function has(text)
		for _, m in ipairs(messages.messages) do
			if m == text then
				return true
			end
		end
		return false
	end
	local function said()
		return table.concat(messages.messages, " | ")
	end
	local function mirror(letter)
		return A.itemsOn(A.wingPos(1, A.WING.mirrors[letter]), { 2453, 2454 })[1]
	end
	local function turn(letter, viaRotate)
		messages.clear()
		local m = mirror(letter)
		if viaRotate then
			return turnGuard(Player(botId), m, m:getPosition())
		end
		return A.onMirror(Player(botId), m)
	end
	local relief = function(phase)
		return string.format(A.MSG.RELIEF_LIT, phase)
	end

	local steps = {
		function(t, b)
			A.setStage(b, S.CHART)
			b:setStorageValue(A.STORAGE.Seal, 1)
			b:teleportTo(Position(33098, 33101, 12)) -- the gate hall, off the stones
			messages.clear()
			A.onGate(b, gate)
			t.check(has(A.MSG.GATE_STONES) and A.wings[1].team == nil, "off the stones: \"Stand on one of the five stones before the gate.\"")
			b:teleportTo(A.POS.gateStones[3])
			messages.clear()
			t.check(A.betaGateActive(), "before the launch the beta gate is on by itself")
			A.onGate(b, gate)
			t.check(has(A.MSG.BETA_CLOSED) and A.wings[1].team == nil, "not invited: \"During the beta this part of the Hall of Phases is open only to invited testers.\"")
		end,
		function(t, b)
			b:setStorageValue(A.STORAGE.BetaInvite, 1)
			messages.clear()
			A.onGate(b, gate)
			local w1 = A.wings[1]
			t.check(w1.team ~= nil and w1.team[b:getGuid()] and b:getPosition() == A.wingPos(1, A.WING.arrival[1]) and w1.trace and w1.trace.result == "wall" and has(relief("full")),
				string.format("invited: the bot alone enters wing 1 at FULL's first arrival square (%s); the full moon's relief announced; the light ends at a wall", b:getPosition():toString()))
			t.check(w1.timer ~= nil and w1.startedAt ~= nil and A.roadEvent ~= nil, "the wing holds its team for 15 minutes and the light is drawn")
			-- a second team while all three wings are held: GOD on the stones
			A.wings[2].team, A.wings[3].team = { [1] = true }, { [1] = true }
			A.wingPlayers = function(w)
				if w == 2 or w == 3 then
					return { Player(botId) }
				end
				return realPlayers(w)
			end
			local god = Player(godId)
			local godMessages = AL.captureMessages(god)
			god:teleportTo(A.POS.gateStones[2])
			A.onGate(god, gate)
			godMessages.stop()
			t.check(godMessages.messages[1] == A.MSG.GATE_COLD, "all three wings held: \"The Gate of Phases is cold. Others walk the moon's road now...\" (" .. tostring(godMessages.messages[1]) .. ")")
			A.wingPlayers = realPlayers
			A.wings[2].team, A.wings[3].team = nil, nil
			god:teleportTo(godHome)
		end,
		function(t, b)
			-- b "\": through WANING past d into NEW before the waning moon: out of order, then a wall
			t.check(turn("b") and has(A.MSG.TURN) and has(A.MSG.OUT_OF_ORDER.new) and has(A.MSG.WALL) and A.MIRROR_SETTING[mirror("b"):getId()] == "\\",
				"mirror b: \"You turn the mirror.\", the new moon out of order, the wall (" .. said() .. ")")
		end,
		function(t, b)
			t.check(turn("d", true) == false and has(A.MSG.TURN) and has(relief("waning")) and has(A.MSG.WALL) and A.MIRROR_SETTING[mirror("d"):getId()] == "\\",
				"mirror d by the client's Rotate (the guard returns false and turns it the quest's way): the waning moon lit, the wall (" .. said() .. ")")
		end,
		function(t, b)
			turn("e")
			t.check(has(A.MSG.WALL) and not has(relief("waning")), "mirror e: a wall; the waning moon is not announced twice (" .. said() .. ")")
		end,
		function(t, b)
			turn("f")
			t.check(has(A.MSG.WALL) and not has(A.MSG.OUT_OF_ORDER.new), "mirror f: into NEW in order, then a wall (" .. said() .. ")")
		end,
		function(t, b)
			turn("g")
			t.check(has(A.MSG.WALL), "mirror g: a wall (" .. said() .. ")")
		end,
		function(t, b)
			turn("h")
			t.check(has(relief("new")) and has(A.MSG.WALL), "mirror h: the new moon lit, a wall (" .. said() .. ")")
		end,
		function(t, b)
			turn("j")
			t.check(has(A.MSG.WALL) and A.wings[1].solved == false, "mirror j: a wall (" .. said() .. ")")
		end,
		function(t, b)
			turn("k")
			t.check(has(relief("waxing")) and has(A.MSG.SUCCESS) and not has(A.MSG.WALL) and A.wings[1].solved, "mirror k: the waxing moon lit, \"The light runs along the moon's road...\" (" .. said() .. ")")
			messages.clear()
		end,
		function(t, b)
		end,
		function(t, b)
		end,
		function(t, b)
		end,
		function(t, b)
		end,
		function(t, b)
		end,
		function(t, b)
			local seal = A.sealItem(1)
			t.check(has(A.MSG.SEAL_OPENS) and seal and seal:getId() == 9568 and A.stage(b) == S.ROAD and A.seal(b) == 2,
				string.format("four seconds later: \"Silver light floods the seal...\", the seal open, stage %d, Seal %d (%s)", A.stage(b), A.seal(b), said()))
			-- turning a mirror now keeps the seal open
			turn("a")
			t.check(A.sealItem(1):getId() == 9568, "a mirror turned after the success: the seal stays open")
			-- through the passage: the one-way moonlight into the inner hall
			b:teleportTo(A.wingPos(1, A.WING.oneWay))
		end,
		function(t, b)
			t.check(b:getPosition() == A.POS.innerHall, string.format("the passage's moonlight: into the inner hall (%s)", b:getPosition():toString()))
			local w1 = A.wings[1]
			t.check(w1.team == nil and A.sealItem(1):getId() == 9567 and mirror("k"):getId() == A.MIRROR_ID[A.WING.start.k] and mirror("a"):getId() == A.MIRROR_ID[A.WING.start.a],
				"the team is out: the wing resets (team gone, seal closed, mirrors in their start settings)")
			-- the 15-minute end
			b:teleportTo(A.POS.gateStones[3])
			A.onGate(b, gate)
		end,
		function(t, b)
			local w = 1
			t.check(A.wings[w].team ~= nil and A.wingAt(b:getPosition()) == w, "a new attempt: wing 1 again")
			messages.clear()
			A.wingTimeout(w, A.wings[w].startedAt)
			t.check(has(A.MSG.WING_TIMEOUT) and b:getPosition() == A.POS.gateHallBack and A.wings[w].team == nil, "15 minutes up: \"The moonlight fades. The hall sends you back to its gate.\", the bot at the gate, the wing free")
			b:teleportTo(A.POS.gateStones[3])
			A.onGate(b, gate)
		end,
		function(t, b)
			b:teleportTo(A.wingPos(1, A.WING.wayBack))
		end,
		function(t, b)
			t.check(b:getPosition() == A.POS.gateHallBack and A.wings[1].team == nil, "a wing's way back: to the gate hall, the wing free")
			-- a login inside a wing that is not the player's
			b:teleportTo(A.wingPos(2, A.WING.arrival[1]))
			local moved = A.onLoginPlace(b)
			t.check(moved and b:getPosition() == A.POS.vestibule, "a login inside a wing without its team: to the vestibule")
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
