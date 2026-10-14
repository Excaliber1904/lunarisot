-- The Cobra Bastion's fire walls in its basement (P0-F, quest lane 2, 2026-10-14; truth sheet
-- deploy/quests/truth/grave-danger-quest.md; the quest audit's dead id 36568). Bot Tester 1:
--   * at startup the id stands on one burning wall of each of the 13 squares: the flames east of the Custodian's room
--     (33386,32822-32828,8) and the burning wall across the corridor's north end (33388-33393,32692,8);
--   * the flames as TibiaWiki's spoiler says ("only once. If you go back to his room, you'll have to kill it again"):
--     each death of the Custodian gives a pass (the kill event, as the engine calls it), the pass east uses it up and
--     sends the player 2 squares on, without a pass he is sent back into the room (OTServBR sent him back and then through
--     anyway), back into the room from the east always; his kill itself stays set, so Quaid's den stays open after a pass
--     (it reads that key: the adversarial review's catch, 2026-10-14);
--   * the north wall: from the north only after the flames were passed once, from the south always;
--   * whoever is on the fire some other way (standing on it at a login, walking along it) is sent off to the locked side,
--     and when the engine's teleport guard refuses a teleport (more than 30 of a creature in 10 seconds) a step does it;
--   * a creature that is no player passes untouched (no Lua error);
--   * the Custodian and Gaffir carry the kill event.
-- The handlers are called as the engine calls them; the bot's teleports and steps are recorded, not made (the Cobra
-- Bastion is full of monsters). The two bosses are made outside the Thais temple for one tick, far from the bot, and
-- removed (a removal is no death). Everything is put back (storages, the stubs). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 40 gd3_cobra_ids
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys, ids and squares: the old code's run must fail in its checks, not when the test
-- loads; lesson L31)
local GD = Storage.Quest.U12_20.GraveDanger
local PASS = GD.CustodianPass or 46953
local KEYS = { GD.CustodianKilled, PASS, GD.FireWall, GD.GaffirKilled, GD.Cobra }
local FIRE_AID = 36568
local FIRE_WALLS = { [32021] = true, [5061] = true, [5062] = true, [5063] = true, [5064] = true, [5065] = true, [5066] = true, [5067] = true }
local PASSED = "You pass the fire without taking any damage. It's now or never..."
local QUAID_DEN_OUT = Position(33401, 32658, 3)
local OUTSIDE = Position(32312, 32122, 7) -- the bosses are made there for one tick, far from the bot

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local saved = KM.saveStorages(bot, KEYS)
	local home = bot:getPosition()
	local STUBBED = { "teleportTo", "move" }
	local real = {}
	for _, name in ipairs(STUBBED) do
		real[name] = rawget(Player, name)
	end
	local moved, stepped, refuseTeleports = {}, {}, false

	local function isBot(self)
		local ok, yes = pcall(function()
			return self:getId() == botId
		end)
		return ok and yes
	end
	local function capture(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
	end
	local function handler(path, kind, method, value)
		for _, o in ipairs(capture(path)) do
			if o.kind == kind then
				for _, call in ipairs(o.calls) do
					if call[1] == method then
						for i = 2, #call do
							if call[i] == value then
								return o
							end
						end
					end
				end
			end
		end
		return nil
	end

	local ok, err = pcall(function()
		-- the bot's teleports and steps recorded, not made; a refused teleport on demand (the engine's guard)
		local teleportTo, move = Player.teleportTo, Player.move
		rawset(Player, "teleportTo", function(self, pos, ...)
			if isBot(self) then
				if refuseTeleports then
					return false
				end
				moved[#moved + 1] = Position(pos.x, pos.y, pos.z)
				return true
			end
			return teleportTo(self, pos, ...)
		end)
		rawset(Player, "move", function(self, direction, ...)
			if isBot(self) then
				stepped[#stepped + 1] = direction
				return RETURNVALUE_NOERROR
			end
			return move(self, direction, ...)
		end)
		local heard = KM.listen(bot)

		-- ------------------------------------------------ the id at startup
		local squares, right = 0, 0
		local function fireSquare(pos)
			squares = squares + 1
			local tile = Tile(pos)
			local tagged = 0
			for _, item in ipairs(tile and tile:getItems() or {}) do
				if FIRE_WALLS[item:getId()] and item:getActionId() == FIRE_AID then
					tagged = tagged + 1
				end
			end
			if tagged == 1 then
				right = right + 1
			end
		end
		for y = 32822, 32828 do
			fireSquare(Position(33386, y, 8))
		end
		for x = 33388, 33393 do
			fireSquare(Position(x, 32692, 8))
		end
		t.check(right == squares and squares == 13, string.format("the fire walls: one burning wall with action id 36568 on each of the 13 squares (%d of %d)", right, squares))

		-- ------------------------------------------------ the kills
		for _, name in ipairs({ "Custodian", "Gaffir" }) do
			local m = Game.createMonster(name, OUTSIDE, false, true)
			local has = false
			if m then
				local id = m:getId()
				for _, e in ipairs(m:getEvents(CREATURE_EVENT_DEATH)) do
					if e == "grave_danger_death" then
						has = true
					end
				end
				m:remove()
				if _G.GlobalBosses then
					_G.GlobalBosses[id] = nil -- (a reward boss gets an entry when it appears)
				end
			end
			t.check(has, name .. " carries the kill event that records the kill (grave_danger_death)")
		end
		local kill
		for _, o in ipairs(capture("data-otservbr-global/scripts/quests/grave_danger_quest/creaturescripts_boss_kill.lua")) do
			if o.kind == "CreatureEvent" and o.args[1] == "grave_danger_death" then
				kill = o
			end
		end
		local function dies(name)
			return kill ~= nil and pcall(kill.onDeath, {
				getName = function()
					return name
				end,
				getDamageMap = function()
					return { [botId] = { total = 100, ticks = 1 } }
				end,
			})
		end

		-- ------------------------------------------------ the flames east of the Custodian's room
		local fire = handler("data-otservbr-global/scripts/quests/grave_danger_quest/movements_cobra_mini_bosses.lua", "MoveEvent", "aid", FIRE_AID)
		t.check(fire ~= nil, "the fire walls' step-in, by action id 36568")
		local function step(at, from, who)
			moved, stepped = {}, {}
			local done, why = pcall(fire.onStepIn, who or bot, nil, at, from)
			if not done then
				t.log("onStepIn: " .. tostring(why))
			end
			return done
		end
		local function onlyTo(pos)
			return #moved == 1 and moved[1] == pos and #stepped == 0
		end
		local flame = Position(33386, 32825, 8)
		local room, beyond = Position(33385, 32825, 8), Position(33388, 32825, 8)
		bot:setStorageValue(GD.CustodianKilled, 1) -- (a kill from before: no pass)
		bot:setStorageValue(PASS, -1)
		bot:setStorageValue(GD.FireWall, -1)
		t.check(step(flame, room) and onlyTo(room), "into the flames from his room without a pass (an old kill): sent back into the room")
		t.check(dies("Custodian") and bot:getStorageValue(PASS) == 1 and bot:getStorageValue(GD.CustodianKilled) == 1, "his death gives a pass, also when the kill was recorded before")
		local before = #heard
		t.check(step(flame, room) and onlyTo(beyond) and heard[before + 1] == PASSED, "with the pass: through the flames, 2 squares on, \"" .. tostring(heard[before + 1]) .. "\"")
		t.check(bot:getStorageValue(PASS) == 0 and bot:getStorageValue(GD.FireWall) == 1 and bot:getStorageValue(GD.CustodianKilled) == 1, "the pass used up, his kill still recorded")
		t.check(step(flame, room) and onlyTo(room), "a second pass needs a second death: sent back")
		t.check(step(flame, Position(33387, 32825, 8)) and onlyTo(Position(33384, 32825, 8)), "back into the room from the east: always")
		t.check(step(flame, flame) and onlyTo(room), "standing on the flames (a login there): sent into the room")
		t.check(step(flame, Position(33386, 32824, 8)) and onlyTo(room), "walking along the flames: sent into the room")
		refuseTeleports = true
		t.check(step(flame, room) and #moved == 0 and #stepped == 1 and stepped[1] == DIRECTION_WEST, "the teleport refused by the engine's guard: a step back west instead")
		refuseTeleports = false

		-- ------------------------------------------------ Quaid's den reads the kill, which a pass keeps
		local den = handler("data-otservbr-global/scripts/quests/grave_danger_quest/movements_quaidDen.lua", "MoveEvent", "id", 31733)
		local function intoDen()
			moved = {}
			return den ~= nil and pcall(den.onStepIn, bot, nil, Position(33380, 32660, 3), Position(33381, 32660, 3))
		end
		t.check(intoDen() and #moved == 0, "after the pass, Quaid's den still lets him in")
		bot:setStorageValue(GD.CustodianKilled, -1)
		t.check(intoDen() and #moved == 1 and moved[1] == QUAID_DEN_OUT, "without the Custodian's death the den sends him out (its own check, unchanged)")

		-- ------------------------------------------------ the burning wall across the corridor's north end
		local north = Position(33390, 32692, 8)
		bot:setStorageValue(GD.FireWall, -1)
		t.check(step(north, Position(33390, 32691, 8)) and onlyTo(Position(33390, 32691, 8)), "the north wall from the north before the flames were passed: sent back north")
		bot:setStorageValue(GD.FireWall, 1)
		t.check(step(north, Position(33390, 32691, 8)) and onlyTo(Position(33390, 32694, 8)), "the north wall from the north after the pass: through")
		bot:setStorageValue(GD.FireWall, -1)
		t.check(step(north, Position(33390, 32693, 8)) and onlyTo(Position(33390, 32690, 8)), "the north wall from the south: through, always")
		t.check(step(north, north) and onlyTo(Position(33390, 32691, 8)), "standing on the north wall: sent north")

		-- ------------------------------------------------ no player
		local notPlayer = { getPlayer = function()
			return nil
		end }
		t.check(step(flame, room, notPlayer) and #moved == 0 and #stepped == 0, "a creature that is no player passes untouched")
	end)
	for _, name in ipairs(STUBBED) do
		rawset(Player, name, real[name])
	end
	KM.stopListening()
	KM.restoreStorages(bot, saved)
	t.check(ok, "no Lua error" .. (ok and "" or (" (" .. tostring(err) .. ")")))
	t.check(bot:getPosition() == home and rawget(Player, "teleportTo") == real.teleportTo and rawget(Player, "move") == real.move, "the bot where it was, the stubs put back")
	t.done()
end
