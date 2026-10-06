-- Run with deploy\tests\j04_resting_status.ps1 (server 2): it records what Bot Tester 1's client receives (setup/bot.php
-- TIBIAOT_BOT_RESTING) and compares it with the steps this test logs (j04_resting_status_check.php).
-- Engine chat J (2026-10-05), `j04-resting-areas`: the Resting Area status (0xA9, the "Within (Active) Resting Area"
-- icon and its tooltip) on a Resting Area and nowhere else: sent when the player's square changes between a resting area
-- and anything else (also between two protection zones: a boat, the Krailos depot), never on a step that changes
-- neither; the tooltip lists the bonuses the player really gets (a free account only the first three days'; a streak of
-- 256 days no longer wraps around). Each step is logged as "J04S STEP <n> t=<ms> resting=<0|1> active=<0|1>
-- quiet=<0|1> hook=<0|1> text=<tooltip, \n as \\n> name=<what>" (with begin=<ms>, its first move: a walking step's
-- teleport; the step lasts until the next one begins); "quiet" = no status may arrive for it (a step that
-- changes neither), "hook" = exactly one (a teleport between two protection zones while the bot is still pacified:
-- only j04 can send it). Canary itself resends the icons, and with them the status, when a teleport pacifies the player
-- for "stairJumpExhaustion" (2 s) and when that ends (on the next think, ~3 s); so a walking step first waits 4 s
-- after its teleport. Bot Tester 1 is put back (position, streak; the house's guest list).
local NO_BONUS = "Resting Area (no active bonus)"
local function bonuses(...)
	return "Active Resting Area Bonuses: \n" .. table.concat({ ... }, ",\n") .. "."
end
local DAY2 = bonuses("Hit Points Regeneration")
local DAY3 = bonuses("Hit Points Regeneration", "Mana Points Regeneration")
local DAY6 = bonuses("Double Hit Points Regeneration", "Double Mana Points Regeneration", "Stamina Points Regeneration")
local DAY7 = bonuses("Double Hit Points Regeneration", "Double Mana Points Regeneration", "Stamina Points Regeneration", "Soul Points Regeneration")

local function walkable(pos)
	local tile = Tile(pos)
	return tile and tile:getGround() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:getTopCreature() and true or false
end

local function restingSquare(pos)
	local tile = Tile(pos)
	if not tile or not tile:hasFlag(TILESTATE_PROTECTIONZONE) then
		return false
	end
	if tile:getHouse() then
		return true
	end
	for _, zone in ipairs(Zone.getByPosition(pos) or {}) do
		if zone:getName() == "resting-area" then
			return true
		end
	end
	return false
end

local function pz(pos)
	return Tile(pos):hasFlag(TILESTATE_PROTECTIONZONE)
end

-- the first free square near `center` (radius r) passing test(pos)
local function find(center, r, test)
	for dy = -r, r do
		for dx = -r, r do
			local pos = Position(center.x + dx, center.y + dy, center.z)
			if walkable(pos) and test(pos) then
				return pos
			end
		end
	end
end

-- a resting square with a free resting neighbour (a quiet step) or a free neighbour outside any protection zone (a step
-- out of the temple); returns the square and the direction
local DIRS = { { DIRECTION_NORTH, 0, -1 }, { DIRECTION_EAST, 1, 0 }, { DIRECTION_SOUTH, 0, 1 }, { DIRECTION_WEST, -1, 0 } }
local function stepFrom(center, r, wantNeighbour)
	for dy = -r, r do
		for dx = -r, r do
			local pos = Position(center.x + dx, center.y + dy, center.z)
			if walkable(pos) and restingSquare(pos) then
				for _, d in ipairs(DIRS) do
					local to = Position(pos.x + d[2], pos.y + d[3], pos.z)
					if walkable(to) and wantNeighbour(to) then
						return pos, d[1], to
					end
				end
			end
		end
	end
end

local function houseSquare()
	for _, house in ipairs(Game.getHouses()) do
		if house:getOwnerGuid() == 0 then
			for _, tile in ipairs(house:getTiles() or {}) do
				local pos = tile:getPosition()
				if walkable(pos) and tile:hasFlag(TILESTATE_PROTECTIONZONE) then
					return pos, house
				end
			end
		end
	end
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local premium = bot:isPremium()
	local kv = bot:kv():scoped("daily-reward")
	local saved = { pos = bot:getPosition(), streak = kv:get("streak") }
	local function forAccount(premiumText, freeText)
		return premium and premiumText or freeText
	end

	local templeCenter = Position(32369, 32241, 7)
	local temple = find(templeCenter, 2, restingSquare)
	local walkFrom, walkDir, walkTo = stepFrom(templeCenter, 3, restingSquare)
	local exitFrom, exitDir, exitTo = stepFrom(templeCenter, 14, function(pos)
		return not pz(pos)
	end)
	local house, houseObject = houseSquare()
	local guests = houseObject and houseObject:getAccessList(GUEST_LIST) or ""
	local guildCenter = Position(32210, 32300, 6)
	local guild = find(guildCenter, 3, restingSquare)
	local guildFrom, guildDir = stepFrom(guildCenter, 4, restingSquare)
	local steps = {
		{ name = "outside a protection zone (Thais), day 0", pos = find(Position(32312, 32122, 7), 3, function(pos)
			return not pz(pos)
		end), streak = 0, resting = 0, reset = true },
		{ name = "the Thais temple, day 0", pos = temple, streak = 0, resting = 1, text = NO_BONUS },
		{ name = "one step inside the temple", pos = walkFrom, teleportFirst = true, walk = walkDir, resting = 1, text = NO_BONUS, quiet = true },
		{ name = "a boat (Captain Bluebear's), day 2", pos = find(Position(32310, 32209, 6), 3, function(pos)
			return pz(pos) and not restingSquare(pos)
		end), streak = 2, resting = 0, text = DAY2 },
		{ name = "the Thais depot, day 3", pos = find(Position(32350, 32228, 8), 9, restingSquare), streak = 3, resting = 1, text = DAY3, hook = true },
		{ name = "the Krailos depot (no resting area), day 6", pos = find(Position(33657, 31665, 8), 3, function(pos)
			return pz(pos) and not restingSquare(pos)
		end), streak = 6, resting = 0, text = forAccount(DAY6, DAY3), hook = true },
		{ name = "a house (" .. (houseObject and houseObject:getName() or "?") .. "), day 7", pos = house, streak = 7, resting = 1, text = forAccount(DAY7, DAY3), everyone = true, hook = true },
		{ name = "outside a protection zone (Thais), day 256", pos = find(Position(32312, 32122, 7), 3, function(pos)
			return not pz(pos)
		end), streak = 256, resting = 0, text = forAccount(DAY7, DAY3) },
		{ name = "the Adventurers' Guild, day 256", pos = guild, streak = 256, resting = 1, text = forAccount(DAY7, DAY3) },
		{ name = "one step inside the Adventurers' Guild", pos = guildFrom, teleportFirst = true, walk = guildDir, resting = 1, text = forAccount(DAY7, DAY3), quiet = true },
		{ name = "one step out of the temple, day 3", pos = exitFrom, teleportFirst = true, walk = exitDir, streak = 3, resting = 0, text = DAY3 },
	}
	t.log(string.format("J04S START t=%d resting=%d premium=%d", systemTime(), bot:isInRestingArea() and 1 or 0, premium and 1 or 0))

	local function finish(t)
		if houseObject then
			houseObject:setAccessList(GUEST_LIST, guests)
		end
		local b = Player("Bot Tester 1")
		t.log(string.format("J04S END t=%d", systemTime()))
		if b then
			b:teleportTo(saved.pos)
			local k = b:kv():scoped("daily-reward")
			if saved.streak ~= nil then
				k:set("streak", saved.streak)
			else
				k:remove("streak")
			end
			t.check(b:getPosition() == saved.pos and k:get("streak") == saved.streak, "the bot is put back (position, streak)")
		end
		t.check(not houseObject or houseObject:getAccessList(GUEST_LIST) == guests, "the house's guest list is put back")
		t.done()
	end

	local index = 0
	local function nextStep(t)
		index = index + 1
		local step = steps[index]
		if not step then
			return finish(t)
		end
		local b = Player("Bot Tester 1")
		if not t.check(b ~= nil and step.pos ~= nil, step.name .. ": the player and a square there") then
			return finish(t)
		end
		if houseObject then
			houseObject:setAccessList(GUEST_LIST, step.everyone and "*" or guests)
		end
		-- begin = the step's first move (a walking step's teleport), t = the move the status is about
		local begin = systemTime()
		local function logStep(at)
			t.log(string.format("J04S STEP %d begin=%d t=%d resting=%d active=%d quiet=%d hook=%d text=%s name=%s", index, begin, at, step.resting, step.text == NO_BONUS and 0 or 1, step.quiet and 1 or 0, step.hook and 1 or 0, (step.text:gsub("\n", "\\n")), step.name))
		end
		-- a walking step starts from its square: put the bot there first (its resting area does not change), wait until
		-- the teleport's pacified condition has ended (its icons sent), then step
		if step.teleportFirst then
			b:teleportTo(step.pos)
			t.check(b:getPosition() == step.pos, step.name .. ": the bot stands at the step's start")
			return t.after(4000, function(t)
				local p = Player("Bot Tester 1")
				if not p then
					return finish(t)
				end
				if step.streak then
					p:kv():scoped("daily-reward"):set("streak", step.streak)
				end
				t.check(not p:hasCondition(CONDITION_PACIFIED), step.name .. ": the teleport's pacified condition has ended")
				local at = systemTime()
				local ret = p:move(step.walk)
				t.check(ret == RETURNVALUE_NOERROR, string.format("%s: the step was made (%s)", step.name, tostring(ret)))
				t.check((p:isInRestingArea() and 1 or 0) == step.resting, string.format("%s: on a resting area: %d", step.name, step.resting))
				logStep(at)
				t.after(1500, nextStep)
			end)
		end
		if step.streak then
			b:kv():scoped("daily-reward"):set("streak", step.streak)
		end
		if step.hook then
			-- still pacified from the last teleport: this one only renews it (no icons), and both squares are protection
			-- zones (no zone change): a status can come from j04 only
			t.check(b:hasCondition(CONDITION_PACIFIED) and b:getZoneType() == ZONE_PROTECTION and pz(step.pos), step.name .. ": pacified, from one protection zone to another")
		end
		local at = systemTime()
		b:teleportTo(step.pos)
		t.check(b:getPosition() == step.pos, string.format("%s: the bot stands there (%d,%d,%d)", step.name, step.pos.x, step.pos.y, step.pos.z))
		t.check((b:isInRestingArea() and 1 or 0) == step.resting, string.format("%s: on a resting area: %d", step.name, step.resting))
		if step.reset then
			t.log(string.format("J04S STEP %d begin=%d t=%d resting=%d reset=1 name=%s", index, begin, at, step.resting, step.name))
		else
			logStep(at)
		end
		t.after(1500, nextStep)
	end
	t.after(100, nextStep)
end
