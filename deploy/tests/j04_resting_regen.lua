-- run.ps1 -Server 2 -Bots 1 -Seconds 75 j04_resting_regen
-- Engine chat J (2026-10-05), `j04-resting-areas` (owner D45, D83; LAUNCH-PLAN Quests finding (38)): health and mana in
-- a protection zone come back only with the daily reward streak's bonus and only on a Resting Area (depot, temple,
-- house, the Adventurers' Guild); day 2 health, day 3 mana, day 5 and 6 doubled; nothing on a boat, in the excluded
-- Krailos depot or with no streak; outside a protection zone as always. Bot Tester 1 gets a test regeneration of 100
-- health and 20 mana a second (its food's +1/+2 ticks are told apart); each case samples its health and mana every
-- half second for three seconds. Then the bot is put back (position, health, mana, streak). A free account (only with
-- freePremium = false and no premium days: never on our server, D5) gets only the first three days' bonuses
-- (freeHp/freeMp).
local HP, MP = 100, 20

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

local function walkable(pos)
	local tile = Tile(pos)
	return tile and tile:getGround() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:getTopCreature()
end

-- the first free square near `center` (radius r) that is (or is not) a resting area, in a protection zone or not
local function find(center, r, wantResting, wantPz)
	for dy = -r, r do
		for dx = -r, r do
			local pos = Position(center.x + dx, center.y + dy, center.z)
			local tile = Tile(pos)
			if walkable(pos) and (tile:hasFlag(TILESTATE_PROTECTIONZONE) == wantPz) and restingSquare(pos) == wantResting then
				return pos
			end
		end
	end
end

-- a free square of a house nobody owns. For the case its guest list is "*" (everyone), put back right after: it cannot
-- name "Bot Tester 1" (Canary's AccessList::parseList drops digits; real character names have none).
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

-- what the samples show: "none", "normal" or "double" (every gain step one tick of the test regeneration)
local function kind(steps, unit)
	local normal, double, other = 0, 0, 0
	for _, s in ipairs(steps) do
		if math.abs(s - unit) <= 2 then
			normal = normal + 1
		elseif math.abs(s - 2 * unit) <= 2 then
			double = double + 1
		elseif s > 2 then
			other = other + 1
		end
	end
	if other > 0 or (normal > 0 and double > 0) then
		return "mixed"
	end
	return double > 0 and "double" or (normal > 0 and "normal" or "none")
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local streakKV = bot:kv():scoped("daily-reward")
	local saved = { pos = bot:getPosition(), health = bot:getHealth(), mana = bot:getMana(), streak = streakKV:get("streak") }

	local premium = bot:isPremium()
	t.log("account: " .. (premium and "premium" or "free"))
	local depot = find(Position(32350, 32228, 8), 9, true, true)
	local house, houseObject = houseSquare()
	local guests = houseObject and houseObject:getAccessList(GUEST_LIST) or ""
	local cases = {
		{ name = "a depot (Thais), no streak", pos = depot, streak = 0, resting = true, hp = "none", mp = "none" },
		{ name = "a depot (Thais), day 2", pos = depot, streak = 2, resting = true, hp = "normal", mp = "none" },
		{ name = "a temple (Thais), day 3", pos = find(Position(32369, 32241, 7), 2, true, true), streak = 3, resting = true, hp = "normal", mp = "normal" },
		{ name = "a house (" .. (houseObject and houseObject:getName() or "?") .. "), day 5", pos = house, streak = 5, resting = true, hp = "double", mp = "normal", freeHp = "normal", everyone = true },
		{ name = "the Adventurers' Guild, day 6", pos = find(Position(32210, 32300, 6), 3, true, true), streak = 6, resting = true, hp = "double", mp = "double", freeHp = "normal", freeMp = "normal" },
		{ name = "a boat (Captain Bluebear's), day 6", pos = find(Position(32310, 32209, 6), 3, false, true), streak = 6, resting = false, hp = "none", mp = "none" },
		{ name = "the Krailos depot (no resting area), day 6", pos = find(Position(33657, 31665, 8), 3, false, true), streak = 6, resting = false, hp = "none", mp = "none" },
		{ name = "outside a protection zone, day 6", pos = find(Position(32312, 32122, 7), 3, false, false), streak = 6, resting = false, hp = "normal", mp = "normal" },
	}

	local function regenCondition(hpGain)
		local regen = Condition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, 4242)
		regen:setParameter(CONDITION_PARAM_HEALTHGAIN, hpGain)
		regen:setParameter(CONDITION_PARAM_HEALTHTICKS, 1000)
		regen:setParameter(CONDITION_PARAM_MANAGAIN, MP)
		regen:setParameter(CONDITION_PARAM_MANATICKS, 1000)
		regen:setParameter(CONDITION_PARAM_TICKS, 120000)
		return regen
	end

	local function putBack(p, s)
		p:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, 4242)
		p:teleportTo(s.pos)
		p:addHealth(s.health - p:getHealth())
		p:addMana(s.mana - p:getMana())
		if s.streak ~= nil then
			p:kv():scoped("daily-reward"):set("streak", s.streak)
		else
			p:kv():scoped("daily-reward"):remove("streak")
		end
		return p:getHealth() == s.health and p:getMana() == s.mana
	end

	local function finish(t)
		if houseObject then
			houseObject:setAccessList(GUEST_LIST, guests)
		end
		local b = Player("Bot Tester 1")
		if b then
			t.check(putBack(b, saved), "the bot is put back (health, mana, streak, position)")
		end
		t.check(not houseObject or houseObject:getAccessList(GUEST_LIST) == guests, "the house's guest list is put back")
		t.done()
	end

	local index = 0
	local function nextCase(t)
		index = index + 1
		local case = cases[index]
		if not case then
			return finish(t)
		end
		local function actor()
			return Player("Bot Tester 1")
		end
		local b = actor()
		if not t.check(b ~= nil and case.pos ~= nil, case.name .. ": the player and a square there") then
			return finish(t)
		end
		if houseObject then
			houseObject:setAccessList(GUEST_LIST, case.everyone and "*" or guests)
		end
		b:teleportTo(case.pos)
		local at = b:getPosition()
		t.check(at == case.pos, string.format("%s: %s stands there (%d,%d,%d)", case.name, b:getName(), at.x, at.y, at.z))
		b:kv():scoped("daily-reward"):set("streak", case.streak)
		b:addCondition(regenCondition(case.hpGain or HP))
		-- room for the ticks, never down to 0 health
		b:addHealth(math.max(1, b:getMaxHealth() - 900) - b:getHealth())
		b:addMana(-b:getMana())
		t.check(b:isInRestingArea() == case.resting, string.format("%s: a resting area: %s", case.name, tostring(case.resting)))
		local hp, mp, hpSteps, mpSteps, samples = b:getHealth(), b:getMana(), {}, {}, 0
		local function sample(t)
			local p = actor()
			if not p then
				return finish(t)
			end
			table.insert(hpSteps, p:getHealth() - hp)
			table.insert(mpSteps, p:getMana() - mp)
			hp, mp = p:getHealth(), p:getMana()
			samples = samples + 1
			if samples < 6 then
				return t.after(500, sample)
			end
			local wantHp = (not premium and case.freeHp) or case.hp
			local wantMp = (not premium and case.freeMp) or case.mp
			t.check(kind(hpSteps, case.hpGain or HP) == wantHp, string.format("%s: health %s (steps %s)", case.name, wantHp, table.concat(hpSteps, " ")))
			if wantMp then
				t.check(kind(mpSteps, MP) == wantMp, string.format("%s: mana %s (steps %s)", case.name, wantMp, table.concat(mpSteps, " ")))
			end
			p:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, 4242)
			t.after(700, nextCase)
		end
		t.after(500, sample)
	end
	t.after(100, nextCase)
end
