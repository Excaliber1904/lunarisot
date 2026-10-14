-- The server half of the livestream viewer test (the livestream viewer chat, 2026-10-08/14; the owner's viewer crash,
-- report LR-QNC2D6; engine fix f05-livestream-known-creatures, client fix c13-known-creature-guard). Run by
-- deploy\ltc\feasibility\livestream-run.ps1 (run.ps1 [-Server 2] -Bots 2 -Seconds 150 ls1_viewer_scene) while a test
-- build of the Lunaris Client watches Bot Tester 1 as a livestream viewer. Bot Tester 1 streams from a plain square near
-- its temple. Its client meets two creatures before the viewer comes: a Rabbit, then sent out of sight, and Bot Tester 2,
-- then logged out (a player keeps its creature id: the adversarial review's case). The viewer joins; the Rabbit comes
-- back ("known creature" to the streamer: the packet that killed the owner's viewer); Bot Tester 2 logs in again (the
-- runner starts it) and stands beside the streamer; then the streamer teleports (a full map) and the Rabbit follows. A
-- Rabbit never attacks (the streamer's skills stay as they are), and it is held on its square (setMoveLocked; a teleport
-- still moves it). Then the Lunaris Client leaves, and a bot viewer that pings by hand watches alone (f06, 2026-10-14:
-- deploy/tests/ls2_viewer_ping.php, started by the runner). Each step is a line added to logs/livestream-scene.txt for
-- the runner and the client's half (deploy\ltc\feasibility\livestream_test\): "ready <rabbit> <bot 2>",
-- "back <rabbit> <x,y,z>", "relog <bot 2>", "back2 <bot 2> <x,y,z>", "moved <rabbit> <x,y,z>", "leave", "ping", "done".
-- Everything is put back: the Rabbit removed, the stream off, both bots where they logged in, Bot Tester 1 with its own
-- level, its livestream keys and its row in active_livestream_casters as they were (the runner and the engine suite
-- compare both bots with bot_snapshot.php).
local PHASE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/livestream-scene.txt"
local STREAMER = "Bot Tester 1"
local SECOND = "Bot Tester 2"
local ANIMAL = "Rabbit"
-- the streamer's keys the livestream script and the engine write ("live-record": the engine, as a whole number)
local KEYS = { "client", "live-record", "experience-bonus", "password", "description" }

-- a plain square: ground, no house, no protection zone, nothing scripted on it, no creature, free for `who`
local SPECIAL = { TILESTATE_TELEPORT, TILESTATE_FLOORCHANGE, TILESTATE_MAGICFIELD, TILESTATE_MAILBOX, TILESTATE_TRASHHOLDER, TILESTATE_BED, TILESTATE_DEPOT, TILESTATE_PROTECTIONZONE }
local function free(pos, who)
	local tile = Tile(pos)
	if not (tile and tile:getGround() and not tile:getHouse() and tile:getCreatureCount() == 0 and tile:queryAdd(who, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR) then
		return false
	end
	for _, flag in ipairs(SPECIAL) do
		if tile:hasFlag(flag) then
			return false
		end
	end
	local things = tile:getItems() or {}
	things[#things + 1] = tile:getGround()
	for _, item in ipairs(things) do
		if item:getActionId() > 0 or item:getUniqueId() > 0 and item:getUniqueId() < 65536 then
			return false
		end
	end
	for _, creature in ipairs(Game.getSpectators(pos, false, false, 4, 4, 4, 4)) do
		if creature:isMonster() and not creature:getMaster() then
			return false
		end
	end
	return true
end

-- a free square with a free one east of it, in the rings rMin..rMax around (x, y) on floor z, out of sight of `from`
-- when given (the client sees 8 squares west, 9 east, 6 north and 7 south: 12 and 10 are clear of it)
local function square(who, x, y, z, rMin, rMax, from)
	for r = rMin, rMax do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(x + dx, y + dy, z)
					local clear = not from or math.abs(pos.x - from.x) >= 12 or math.abs(pos.y - from.y) >= 10
					if clear and free(pos, who) and free(Position(pos.x + 1, pos.y, z), who) then
						return pos
					end
				end
			end
		end
	end
	return nil
end

-- a free square one or two squares from `center`, not `taken`
local function near(who, center, taken)
	for r = 1, 2 do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					if pos ~= taken and free(pos, who) then
						return pos
					end
				end
			end
		end
	end
	return nil
end

-- each step is a line of its own (the runner and the client look for a step's word, never miss one)
local function phase(t, text)
	local file = io.open(PHASE, "a")
	if file then
		file:write(text .. "\n")
		file:close()
	end
	t.log("phase " .. text)
end

local function experienceFor(level)
	local l = level - 1
	return math.floor((50 * l * l * l - 150 * l * l + 400 * l) / 3)
end

return function(t)
	if os.remove(PHASE) then
		t.log("an old phase file removed")
	end
	local bot, second = Player(STREAMER), Player(SECOND)
	if not t.check(bot ~= nil and second ~= nil, STREAMER .. " and " .. SECOND .. " are online") then
		phase(t, "done")
		return t.done()
	end
	local botId, guid = bot:getId(), bot:getGuid()
	local secondId = second:getId()
	local home, secondHome = bot:getPosition(), second:getPosition()
	local temple = bot:getTown():getTemplePosition()

	local onSay
	for _, c in ipairs(t.capture("data/scripts/talkactions/player/livestream_system.lua")) do
		if c.kind == "TalkAction" and c.args[1] == "!livestream" then
			onSay = c.onSay
		end
	end
	if not t.check(onSay ~= nil, "the script's !livestream loads") then
		phase(t, "done")
		return t.done()
	end
	local function say(param)
		local p = Player(botId)
		if p then
			onSay(p, "!livestream", param)
		end
	end
	local function viewers()
		local p = Player(botId)
		return p and p:getLivestreamViewersCount() or 0
	end

	-- what is put back at the end: the level and stats, the livestream keys, the stream's row
	local saved = { experience = bot:getExperience(), maxHealth = bot:getMaxHealth(), maxMana = bot:getMaxMana(), capacity = bot:getCapacity(), keys = {} }
	for _, key in ipairs(KEYS) do
		saved.keys[key] = bot:kv():scoped("livestream-system"):get(key)
	end
	local hadRow = false
	local row = db.storeQuery("SELECT `caster_id` FROM `active_livestream_casters` WHERE `caster_id` = " .. guid)
	if row then
		hadRow = true
		Result.free(row)
	end
	-- the streaming level for the run (the engine checks the streamer's level when a viewer joins)
	local minLevel = configManager.getNumber(configKeys.LIVESTREAM_CASTER_MIN_LEVEL)
	if bot:getLevel() < minLevel then
		bot:addExperience(experienceFor(minLevel) - bot:getExperience(), false)
	end
	t.check(bot:getLevel() >= minLevel, STREAMER .. " has the streaming level " .. minLevel .. " (level " .. bot:getLevel() .. ")")

	local animalId = nil
	local function finish(t)
		local animal = animalId and Creature(animalId)
		if animal then
			animal:remove()
		end
		local p2 = Player(SECOND)
		if p2 then
			p2:teleportTo(secondHome)
			p2:removeCondition(CONDITION_INFIGHT)
		end
		local p = Player(botId)
		if p then
			say("off")
			say("password off")
			say("desc, remove")
			local kv = p:kv():scoped("livestream-system")
			local changed = {}
			for _, key in ipairs(KEYS) do
				local before = saved.keys[key]
				if before == nil then
					kv:remove(key)
				elseif kv:get(key) ~= before then
					-- (a key the engine wrote as a whole number is never written back from Lua, which writes numbers as
					-- decimals: the snapshot would see another value; one viewer never raises a record of 1 or more)
					if key == "live-record" then
						changed[#changed + 1] = key
					else
						kv:set(key, before)
					end
				end
			end
			if not hadRow then
				db.query("DELETE FROM `active_livestream_casters` WHERE `caster_id` = " .. guid)
			end
			p:teleportTo(home)
			p:removeCondition(CONDITION_INFIGHT)
			if p:getExperience() > saved.experience then
				p:removeExperience(p:getExperience() - saved.experience, false)
			end
			p:setMaxHealth(saved.maxHealth)
			p:setMaxMana(saved.maxMana)
			p:setCapacity(saved.capacity)
			p:addHealth(p:getMaxHealth())
			p:addMana(p:getMaxMana())
			t.check(#changed == 0, STREAMER .. "'s livestream keys are as before (" .. (#changed > 0 and ("not put back: " .. table.concat(changed, ", ")) or "yes") .. ")")
			t.check(p:getExperience() == saved.experience and p:getPosition() == home, STREAMER .. " is back where it logged in, with its own level (" .. p:getLevel() .. ")")
		else
			t.check(false, STREAMER .. " stayed online to the end")
		end
		t.check(p2 == nil or p2:getPosition() == secondHome, SECOND .. " is back where it logged in")
		phase(t, "done")
		t.done()
	end
	local function guarded(fn)
		return function(t, ...)
			local ok, err = pcall(fn, t, ...)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				finish(t)
			end
		end
	end
	-- calls fn every second until it returns true or seconds run out, then nextStep(t, ok)
	local function waitFor(seconds, fn, nextStep)
		local left = seconds
		local function poll(t)
			local ok, result = pcall(fn)
			if not ok then
				t.check(false, "Lua error: " .. tostring(result))
				return finish(t)
			end
			if result or left <= 0 then
				return nextStep(t, result == true)
			end
			left = left - 1
			t.after(1000, poll)
		end
		poll(t)
	end
	-- the animal to a square (unlocked for the move, held there again after it)
	local function moveAnimal(to)
		local animal = Creature(animalId)
		animal:setMoveLocked(false)
		animal:teleportTo(to)
		animal:setMoveLocked(true)
		return animal:getPosition() == to
	end

	-- the squares: the streamer's, the animal's beside it, Bot Tester 2's near it, and a far one out of sight (with a
	-- square beside it too)
	local base = square(bot, temple.x, temple.y, temple.z, 0, 25)
	if not t.check(base ~= nil, "a plain square near the temple for the streamer") then
		return finish(t)
	end
	bot:teleportTo(base)
	local beside = Position(base.x + 1, base.y, base.z)
	local beside2 = near(second, base, beside)
	if not t.check(beside2 ~= nil, "a plain square near the streamer for " .. SECOND) then
		return finish(t)
	end
	second:teleportTo(beside2)
	local animal = Game.createMonster(ANIMAL, beside, false, true)
	if not t.check(animal ~= nil and animal:getPosition() == beside, "a " .. ANIMAL .. " beside the streamer (the streamer's client learns it)") then
		return finish(t)
	end
	animalId = animal:getId()
	-- (the far square is looked for before the animal is held: Tile:queryAdd refuses a held creature every square)
	local far = square(animal, base.x, base.y, base.z, 14, 40, base)
	animal:setMoveLocked(true)
	if not t.check(far ~= nil, "a plain square out of the streamer's sight for the " .. ANIMAL) then
		return finish(t)
	end
	local farBeside = Position(far.x + 1, far.y, far.z)

	say("off")
	say("password off")
	say("on")
	local p1 = Player(botId)
	t.check(p1 and p1:kv():scoped("livestream-system"):get("experience-bonus") == true, "!livestream on: " .. STREAMER .. " streams openly")

	t.after(1500, guarded(function(t)
		if not t.check(moveAnimal(far), string.format("the %s (id %d) sent out of sight to %d,%d,%d; the streamer's client still knows it", ANIMAL, animalId, far.x, far.y, far.z)) then
			return finish(t)
		end
		-- the streamer's client met Bot Tester 2 on its square; now it logs out, and keeps its id for its next login
		local p2 = Player(SECOND)
		t.check(p2 ~= nil and p2:getPosition() == beside2, SECOND .. " (id " .. secondId .. ") stood beside the streamer, met by its client")
		if p2 then
			p2:remove()
		end
		t.after(1500, guarded(function(t)
			t.check(Player(SECOND) == nil, SECOND .. " logged out")
			phase(t, string.format("ready %d %d", animalId, secondId))

			waitFor(100, function()
				return viewers() >= 1
			end, guarded(function(t, joined)
				if not t.check(joined, "a viewer logged in with @livestream and watches (" .. viewers() .. ")") then
					return finish(t)
				end
				-- (a moment for the viewer's client to finish its login and the map)
				t.after(5000, guarded(function(t)
					t.check(moveAnimal(beside), "the " .. ANIMAL .. " comes back beside the streamer: a creature the streamer's client knows")
					phase(t, string.format("back %d %d,%d,%d", animalId, beside.x, beside.y, beside.z))

					t.after(6000, guarded(function(t)
						-- Bot Tester 2 logs in again (the runner starts it), with the id the streamer's client knows
						phase(t, "relog " .. secondId)
						waitFor(60, function()
							return Player(SECOND) ~= nil
						end, guarded(function(t, back)
							if not t.check(back, SECOND .. " logged in again") then
								return finish(t)
							end
							t.after(2000, guarded(function(t)
								local again = Player(SECOND)
								if again:getPosition() ~= beside2 then
									again:teleportTo(beside2)
								end
								t.check(again:getId() == secondId and again:getPosition() == beside2, SECOND .. " is beside the streamer again, with the id the streamer's client knew (" .. again:getId() .. ")")
								phase(t, string.format("back2 %d %d,%d,%d", secondId, beside2.x, beside2.y, beside2.z))

								t.after(6000, guarded(function(t)
									-- the streamer teleports (a full map for its client), and the animal follows: known again
									local p3 = Player(botId)
									p3:teleportTo(far)
									t.check(p3:getPosition() == far, "the streamer teleports out of sight of the " .. ANIMAL .. " (a full map for its client)")
									t.after(2500, guarded(function(t)
										t.check(moveAnimal(farBeside), "the " .. ANIMAL .. " follows beside the streamer: known once more")
										phase(t, string.format("moved %d %d,%d,%d", animalId, farBeside.x, farBeside.y, farBeside.z))
										t.after(6000, guarded(function(t)
											t.check(viewers() >= 1, "the viewer is still watching at the end (" .. viewers() .. ")")
											-- (f06, 2026-10-14) the Lunaris Client logs out at "leave"; then the bot viewer that pings
											-- by hand watches alone (the runner starts it at "ping"). Alone: two viewers at once would
											-- raise the streamer's live-record, which is never written back from Lua (see finish)
											phase(t, "leave")
											waitFor(30, function()
												return viewers() == 0
											end, guarded(function(t, left)
												if not t.check(left, "the Lunaris Client left the stream (" .. viewers() .. " watching)") then
													return finish(t)
												end
												phase(t, "ping")
												waitFor(30, function()
													return viewers() >= 1
												end, guarded(function(t, joined)
													t.check(joined, "the viewer that pings by hand joined, alone (" .. viewers() .. " watching)")
													waitFor(40, function()
														return viewers() == 0
													end, guarded(function(t, gone)
														t.check(gone, "the viewer that pings by hand left (" .. viewers() .. " watching)")
														finish(t)
													end))
												end))
											end))
										end))
									end))
								end))
							end))
						end))
					end))
				end))
			end))
		end))
	end))
end
