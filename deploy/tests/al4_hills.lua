-- The Almanac of the Dark Orders, mission 4 (design 3.5, 10.7; test al4_hills of section 11): the shaman rule with
-- real deaths of shamans the Wyrm Hills' spawner makes (on the hilltops; the bot never goes there). The bot is credited
-- through Moon Hunts' own list (its damage-map and party rule: p3_moon_hunts) and never hits: a shaman finished by no
-- one keeps its last attacker as the kill's last hit, and that player's weapon would gain proficiency. A player
-- on stage 3 without that hill's piece gets it (the message, the piece marked with its hill, the Hills bit); a second
-- shaman of that hill gives nothing while the piece is held; a player on another stage gets nothing; staff never (GOD
-- hits one for real); every player Moon Hunts credits gets one, also without a hit of its own (the party share); a
-- shaman that is not the spawner's gives nothing. Experience and Bestiary counters are put back.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 al4_hills).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE
local GAP = 700

local function shaman(hill)
	local slot = hill == "north" and A.HILL_SLOTS[2] or A.HILL_SLOTS[4]
	return A.spawnOnHill({ pos = slot.pos, hill = hill }, "werehyaena shaman")
end

-- the bot credited for this shaman's death (MoonHunts.creditedPlayers wrapped in the test)
local credited = {}
local function credit(player, monster)
	credited[monster:getId()] = player:getId()
end

local function scratch(attacker, monster)
	doTargetCombatHealth(attacker:getId(), monster, COMBAT_ENERGYDAMAGE, -5, -5, CONST_ME_NONE)
end

local function finish(monster)
	monster:setTarget(nil)
	local amount = monster:getMaxHealth() * 5
	doTargetCombatHealth(0, monster, COMBAT_PHYSICALDAMAGE, -amount, -amount, CONST_ME_NONE)
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, godId = bot:getId(), t.player:getId()
	local record = AL.begin(bot)
	local godStage = t.player:getStorageValue(A.STORAGE.Questline)
	local realCredited = MoonHunts.creditedPlayers
	-- the bot's credit without a hit (credit above); every other death goes through Moon Hunts' own rule
	-- (an entry stays until the cleanup: Moon Hunts' own kill hook and other quests' ask for the same death first)
	MoonHunts.creditedPlayers = function(monster)
		local id = credited[monster:getId()]
		if id then
			local p = Player(id)
			return p and { p } or {}
		end
		return realCredited(monster)
	end
	A.hillPaused = true
	local messages = AL.captureMessages(bot)
	local cleaned = false
	local function cleanUp(t)
		if cleaned then
			return
		end
		cleaned = true
		messages.stop()
		MoonHunts.creditedPlayers = realCredited
		credited = {}
		A.hillPaused = false
		local god = Player(godId)
		if god then
			god:setStorageValue(A.STORAGE.Questline, godStage)
			AL.forgetTracker(god)
		end
		local b = Player(botId)
		if b then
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

	local steps = {
		function(t, b)
			A.setStage(b, S.SEARCH)
			messages.clear()
			local m = shaman("north")
			t.check(m ~= nil and A.hillShamans[m:getId()] == "north", "a shaman of the north hill (the spawner's)")
			credit(b, m)
			finish(m)
		end,
		function(t, b)
			local piece = A.carried(b, A.ITEMS.piece.aid)
			t.check(messages.messages[#messages.messages] == A.MSG.SHAMAN_PIECE and piece ~= nil and A.hasPiece(b, "north") and A.value(b, "Hills") == 1,
				"stage 3: the north hill's piece, its message and Hills bit 1")
			messages.clear()
			local m = shaman("north")
			credit(b, m)
			finish(m)
		end,
		function(t, b)
			t.check(A.countCarried(b, A.ITEMS.piece.aid) == 1 and #messages.messages == 0, "a second north shaman: nothing while that piece is held")
			A.setStage(b, S.PAGE)
			local m = shaman("south")
			credit(b, m)
			finish(m)
		end,
		function(t, b)
			t.check(not A.hasPiece(b, "south") and A.value(b, "Hills") == 1, "stage 2: a south shaman gives nothing")
			A.setStage(b, S.SEARCH)
			local m = shaman("south")
			credit(b, m)
			finish(m)
		end,
		function(t, b)
			t.check(A.hasPiece(b, "south") and A.hasPiece(b, "north") and A.value(b, "Hills") == 3, "stage 3: the south hill's piece too (Hills 3)")
			-- staff never: GOD on stage 3 hits a shaman; the bot does not
			local god = Player(godId)
			god:setStorageValue(A.STORAGE.Questline, S.SEARCH)
			A.takeItem(b, A.ITEMS.piece.aid, "north")
			local m = shaman("north")
			scratch(god, m)
			finish(m)
		end,
		function(t, b)
			local god = Player(godId)
			t.check(not A.hasPiece(b, "north") and god and A.countCarried(god, A.ITEMS.piece.aid) == 0, "staff never: GOD's real hit and kill give no piece (and the bot, not credited, none either)")
			-- every credited player gets it, also one who never hit the shaman (the party share)
			local m = shaman("north")
			credit(b, m)
			finish(m)
		end,
		function(t, b)
			t.check(A.hasPiece(b, "north"), "a player Moon Hunts credits (here without a hit of its own) gets the piece: the party share")
			-- a shaman the spawner did not make (any other werehyaena shaman) gives nothing
			A.takeItem(b, A.ITEMS.piece.aid, "north")
			-- (outside the Thais temple: no protection zone, nobody around; the place does not matter to the rule)
			local other = Game.createMonster("werehyaena shaman", Position(32313, 32122, 7), true, false)
			local given = other and A.onHillShamanDeath(other) or -1
			if other then
				other:remove()
			end
			t.check(given == 0 and not A.hasPiece(b, "north"), string.format("a shaman that is not the spawner's gives nothing (%s)", other and ("given " .. given) or "not created"))
		end,
	}
	local function run(i)
		return function(t)
			local b = Player(botId)
			if cleaned then
				return
			end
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
