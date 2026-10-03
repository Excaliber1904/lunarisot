-- Lunaris Client Wheel of Destiny suite, server side (D52, and the engine fixes D54/D55: deploy/canary/fixes). Runs while
-- a test build of the Lunaris Client plays "Wheel Tester" with the client timeline deploy/ltc/feasibility/wheel_suite.lua
-- (same seconds, counted from the character's login), via deploy/ltc/feasibility/wheel-run.ps1. Needs our own Canary
-- build (deploy/canary/build-canary.ps1 -Install): the official exe fails rounds 2 to 4.
--
-- Round 1, the wheel message (0x5F) and our client's own parser of it:
--   T+6   one network packet with three messages back to back: a whole wheel message with known values, a second
--         one for a character who may not use the wheel, and a text message. OTClient 4.1's own parser read past the
--         first and threw the rest of the packet away; ours must read each exactly (the client checks every field)
--   T+12  the client asks for the real wheel (a level 120 Elite Knight: 70 points from levels)
--   T+16  the character becomes an unpromoted knight; T+18 the client asks again: "may not use" (no reason sent)
--   T+22  promoted again
-- Round 2 (T+28), saves and points: the client saves wheels and crafted ones; here the level, the place and the stats
--   a02 whole-save check, a03 points after a level loss (the bonuses go, and come back once points are out), a04/a05
--   the place rule (any protection zone), b08 slice 3 through slice 2, b05 Combat Mastery's stage
-- Round 3 (T+90), gems and the Fragment Workshop: b09 starter gems at once, a07 checks before anything is taken, a06
--   two-byte gem numbers, a01 foreign mod ids, c06 the supreme grade III price, b04 grade IV mods and revelation, c04 the
--   vessel bonus, b06 a socketed gem switched out of its vessel
-- Round 4 (T+152), server only: b01/b02 Gift of Life's countdown, b12 Battle Instinct's melee part, c09 The Way of the
--   Monk's points for a knight
-- Round 5 (T+172), the client's window itself (Apply with every point, the presets, layouts); the character logs out
--   and in: what the wheel gives is the same
-- The character's rows are put back by wheel-run.ps1; its gems and mod grades live in the KV store (they may change).
local NAME = "Wheel Tester"
local KNIGHT_LESSER, KNIGHT_GREATER = 44602, 44604
local LESSER_FRAGMENT, GREATER_FRAGMENT = 46625, 46626
local GIFT_OF_LIFE_COOLDOWN, MONK_SHRINES = 43200, 49102 -- (storages, utils/const.hpp)
local BANK = 200000000

-- the crafted wheel message: the client timeline expects exactly these values (wheel_suite.lua, crafted())
local function addCraftedWheel(msg, ownerId)
	msg:addByte(0x5F)
	msg:addU32(ownerId)
	msg:addByte(1) -- may use
	msg:addByte(2) -- may only add (outside a protection zone)
	msg:addByte(1) -- knight
	msg:addU16(70) -- points from levels
	msg:addU16(13) -- extra points (one scroll)
	local slots = { [9] = 75, [14] = 30, [15] = 50, [16] = 20, [36] = 200 }
	for i = 1, 36 do
		msg:addU16(slots[i] or 0)
	end
	msg:addU16(1) -- scrolls used
	msg:addU16(43949)
	msg:addByte(13)
	msg:addByte(0) -- the monk quest's points
	msg:addByte(2) -- socketed gems
	msg:addU16(1)
	msg:addU16(0)
	msg:addU16(3) -- revealed gems
	for _, gem in ipairs({ { 0, 0, 0, 2, { 31, 9, 4 } }, { 1, 1, 3, 0, { 48 } }, { 2, 0, 1, 1, { 37, 5 } } }) do
		msg:addU16(gem[1])
		msg:addByte(gem[2])
		msg:addByte(gem[3])
		msg:addByte(gem[4])
		for _, mod in ipairs(gem[5]) do
			msg:addByte(mod)
		end
	end
	msg:addByte(46) -- basic mods: every id 0-48 but 32, 42 and 43, grade = id % 4
	for id = 0, 48 do
		if id ~= 32 and id ~= 42 and id ~= 43 then
			msg:addByte(id)
			msg:addByte(id % 4)
		end
	end
	msg:addByte(23) -- supreme mods: 0-22, grade = (id * 3) % 4
	for id = 0, 22 do
		msg:addByte(id)
		msg:addByte((id * 3) % 4)
	end
end

local function temple()
	return Town(8):getTemplePosition()
end

-- a free square near the temple: in a protection zone or not; outsideStrip: one the old "near a temple" test missed
-- (it took a strip 3 squares wide and 21 tall through the temple's centre, any floor)
local function freeSquare(p, protection, outsideStrip)
	local c = temple()
	for r = 1, 25 do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(c.x + dx, c.y + dy, c.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) == protection
						and (not outsideStrip or math.abs(dx) > 1 or math.abs(dy) > 10)
						and tile:queryAdd(p) == RETURNVALUE_NOERROR then
						return pos, dx, dy
					end
				end
			end
		end
	end
	return nil
end

local function fight(p, seconds)
	local c = Condition(CONDITION_INFIGHT)
	c:setParameter(CONDITION_PARAM_TICKS, seconds * 1000)
	p:addCondition(c)
end

return function(t)
	local start
	local saved = {} -- values one step keeps for a later one
	local function player()
		return Player(NAME)
	end
	local function at(seconds, label, fn)
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), function(t)
			local p = player()
			if not p then
				t.log(string.format("T+%d %s: %s is not online", seconds, label, NAME))
				return
			end
			-- (a step returns a text when it passed, or false and what it found; nothing: a step without a check)
			local ok, err, found = pcall(fn, p)
			if not ok or err == false then
				t.check(false, string.format("T+%d %s%s", seconds, label, ok and (found and (": " .. tostring(found)) or "") or (": " .. tostring(err))))
			elseif type(err) == "string" then
				t.check(true, string.format("T+%d %s: %s", seconds, label, err))
			else
				t.log(string.format("T+%d %s", seconds, label))
			end
		end)
	end
	local function goTo(p, pos)
		p:teleportTo(pos)
		return p:getPosition() == pos
	end

	local function round1()
		at(6, "one packet: a wheel message, a second one and a text message", function(p)
			local msg = NetworkMessage()
			addCraftedWheel(msg, p:getId())
			msg:addByte(0x5F) -- a character who may not use the wheel: the message ends after "may use"
			msg:addU32(p:getId())
			msg:addByte(0)
			msg:addByte(0xB4) -- a text message (green, in the game window and the console)
			msg:addByte(MESSAGE_LOOK)
			msg:addString("[wheel-suite] the message after the wheel")
			msg:sendToPlayer(p)
			msg:delete()
			return "sent (the client checks what arrived)"
		end)
		at(11, "the real wheel: a level 120 Elite Knight", function(p)
			local found = string.format("level %d, vocation %d", p:getLevel(), p:getVocation():getId())
			return p:getLevel() == 120 and p:getVocation():getId() == 8 and found, found
		end)
		at(16, "an unpromoted knight now", function(p)
			p:setVocation(Vocation(4))
			return p:getVocation():getId() == 4 and "vocation 4", string.format("vocation %d", p:getVocation():getId())
		end)
		at(22, "promoted again", function(p)
			p:setVocation(Vocation(8))
			return p:getVocation():getId() == 8 and "vocation 8", string.format("vocation %d", p:getVocation():getId())
		end)
	end

	local function round2()
		at(28, "round 2: in the temple, level 120", function(p)
			p:setLevel(120)
			local ok = goTo(p, temple())
			return ok and "in the temple", "not in the temple"
		end)
		at(35.5, "the wheel's bonuses, slices 15 = 50 and 9 = 10", function(p)
			saved.mana, saved.cap = p:getMaxMana(), p:getCapacity()
			return string.format("max mana %d, capacity %d", saved.mana, saved.cap)
		end)
		at(45, "a03: down to level 100 (50 points, 60 spent): the wheel gives nothing", function(p)
			p:setLevel(100)
			local mana, cap = p:getMaxMana(), p:getCapacity()
			local found = string.format("max mana %d (was %d), capacity %d (was %d): want -10 mana (slice 9) and -250 oz (slice 15)", mana, saved.mana, cap, saved.cap)
			return mana == saved.mana - 10 and cap == saved.cap - 25000 and found, found
		end)
		at(55.5, "a03: slice 9 taken out (50 spent): the wheel gives again", function(p)
			local mana, cap = p:getMaxMana(), p:getCapacity()
			local found = string.format("max mana %d, capacity %d: want %d (slice 9 out) and %d (slice 15 back)", mana, cap, saved.mana - 10, saved.cap)
			return mana == saved.mana - 10 and cap == saved.cap and found, found
		end)
		at(57, "level 120 again, out of the protection zone", function(p)
			p:setLevel(120)
			local pos = freeSquare(p, false, false)
			if not pos then
				return false, "no free square outside the protection zone near the temple"
			end
			return goTo(p, pos) and ("outside at " .. pos.x .. "," .. pos.y .. "," .. pos.z), "the teleport failed"
		end)
		at(71, "a05: a protection zone square the old temple test missed", function(p)
			local pos, dx, dy = freeSquare(p, true, true)
			if not pos then
				return false, "no free protection zone square outside the old strip"
			end
			return goTo(p, pos) and string.format("at %d,%d (%+d,%+d from the temple's centre)", pos.x, pos.y, dx, dy), "the teleport failed"
		end)
		at(76, "level 700 (650 points) for slice 3 through slice 2 and the Blue quarter", function(p)
			p:setLevel(700)
			return p:getLevel() == 700 and "level 700", "level " .. p:getLevel()
		end)
		at(86, "b05: Blue 300 points: Combat Mastery stage 1 (it counted twice)", function(p)
			local stage = p:revelationStageWOD("Combat Mastery")
			return stage == 1 and "stage 1", "stage " .. tostring(stage)
		end)
	end

	local function round3()
		at(90, "round 3: in the temple; gems, fragments and gold; the starter gems' flag cleared", function(p)
			goTo(p, temple())
			-- (a backpack first: the test character has none, and the gems and fragments need room)
			if not p:getSlotItem(CONST_SLOT_BACKPACK) then
				p:addItem(ItemType("backpack"):getId(), 1, true, 1, CONST_SLOT_BACKPACK)
			end
			p:addItem(KNIGHT_LESSER, 5)
			p:addItem(KNIGHT_GREATER, 1)
			p:addItem(LESSER_FRAGMENT, 60)
			p:addItem(GREATER_FRAGMENT, 30)
			p:setBankBalance(BANK)
			p:kv():scoped("wheel-of-destiny"):scoped("gems"):remove("initialGems")
			saved.lesserGems = p:getItemCount(KNIGHT_LESSER)
			return string.format("%d lesser gems, bank %d", saved.lesserGems, p:getBankBalance())
		end)
		at(95, "a07: no gold at all", function(p)
			p:setBankBalance(0)
			p:removeMoney(p:getMoney())
			return p:getBankBalance() == 0 and p:getMoney() == 0 and "no gold", "gold left"
		end)
		at(98.5, "a07: the refused reveal took nothing", function(p)
			local gems = p:getItemCount(KNIGHT_LESSER)
			p:setBankBalance(BANK)
			return gems == saved.lesserGems and (gems .. " lesser gems kept"), string.format("%d lesser gems (had %d)", gems, saved.lesserGems)
		end)
		at(102.5, "a07: the reveal took one gem and its price", function(p)
			local gems, bank = p:getItemCount(KNIGHT_LESSER), p:getBankBalance()
			local found = string.format("%d lesser gems (had %d), bank %d (want %d)", gems, saved.lesserGems, bank, BANK - 125000)
			return gems == saved.lesserGems - 1 and bank == BANK - 125000 and found, found
		end)
		at(111.5, "the gold and fragments before the foreign mod ids", function(p)
			saved.bank, saved.lf, saved.gf = p:getBankBalance(), p:getItemCount(LESSER_FRAGMENT), p:getItemCount(GREATER_FRAGMENT)
			return string.format("bank %d, %d lesser and %d greater fragments", saved.bank, saved.lf, saved.gf)
		end)
		at(117.5, "a01: the foreign mod ids took nothing", function(p)
			local bank, lf, gf = p:getBankBalance(), p:getItemCount(LESSER_FRAGMENT), p:getItemCount(GREATER_FRAGMENT)
			local found = string.format("bank %d (was %d), fragments %d/%d (were %d/%d)", bank, saved.bank, lf, gf, saved.lf, saved.gf)
			saved.bankBefore = bank
			return bank == saved.bank and lf == saved.lf and gf == saved.gf and found, found
		end)
		at(119.5, "c06: after the first supreme upgrade (if any)", function(p)
			saved.bankMiddle = p:getBankBalance()
			return string.format("bank %d (%d less)", saved.bankMiddle, saved.bankBefore - saved.bankMiddle)
		end)
		at(121.5, "c06: a supreme mod to grade III costs 12,500,000", function(p)
			local bank = p:getBankBalance()
			local first, second = saved.bankBefore - saved.bankMiddle, saved.bankMiddle - bank
			local found = string.format("first upgrade %d (0 or 5,000,000), second %d (want 12,500,000)", first, second)
			return (first == 0 or first == 5000000) and second == 12500000 and found, found
		end)
		at(133, "b04: Blue 249 with a grade IV mod: no stage (the mod added a point to every quarter)", function(p)
			local stage = p:revelationStageWOD("Combat Mastery")
			return stage == 0 and "stage 0", "stage " .. tostring(stage)
		end)
		at(136, "Blue 250: stage 1", function(p)
			local stage = p:revelationStageWOD("Combat Mastery")
			return stage == 1 and "stage 1", "stage " .. tostring(stage)
		end)
	end

	local function round4()
		at(152, "round 4: Gift of Life stage 1, its countdown at 3 s, in the temple", function(p)
			goTo(p, temple())
			p:revelationStageWOD("Gift of Life", 1)
			p:setStorageValue(GIFT_OF_LIFE_COOLDOWN, 3)
			p:reloadData() -- (sends the countdown: paused here)
			return p:revelationStageWOD("Gift of Life") >= 1 and "set", "Gift of Life not set"
		end)
		at(155, "b02: paused in a protection zone (it counted everywhere)", function(p)
			local left = p:getStorageValue(GIFT_OF_LIFE_COOLDOWN)
			local pos = freeSquare(p, false, false)
			fight(p, 15)
			if pos then
				goTo(p, pos)
			end
			return left == 3 and "still 3 s; now fighting outside", "countdown at " .. tostring(left)
		end)
		at(160, "b01: counted down while fighting outside, and ready again (it stayed at 1 s for ever)", function(p)
			local left = p:getStorageValue(GIFT_OF_LIFE_COOLDOWN)
			return left == 0 and "0 s: ready", "countdown at " .. tostring(left)
		end)
		at(161, "b12: Battle Instinct with five monsters next to it: +1 melee and +6 shielding", function(p)
			local pos = p:getPosition()
			local rats = {}
			for _, d in ipairs({ { -1, -1 }, { 0, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 } }) do
				local rat = Game.createMonster("rat", Position(pos.x + d[1], pos.y + d[2], pos.z), false, true)
				if rat then
					rats[#rats + 1] = rat
				end
			end
			-- (getEffectiveSkillLevel: with the bonuses; getSkillLevel is the trained level alone)
			local sword, shield = p:getEffectiveSkillLevel(SKILL_SWORD), p:getEffectiveSkillLevel(SKILL_SHIELD)
			fight(p, 10)
			p:instantSkillWOD("Battle Instinct", true)
			p:onThinkWheelOfDestiny(true)
			local sword2, shield2 = p:getEffectiveSkillLevel(SKILL_SWORD), p:getEffectiveSkillLevel(SKILL_SHIELD)
			p:instantSkillWOD("Battle Instinct", false)
			for _, rat in ipairs(rats) do
				rat:remove()
			end
			goTo(p, temple())
			local found = string.format("%d monsters: sword %d -> %d, shielding %d -> %d", #rats, sword, sword2, shield, shield2)
			return #rats == 5 and sword2 == sword + 1 and shield2 == shield + 6 and found, found
		end)
		at(165, "c09: The Way of the Monk done by a knight", function(p)
			p:setStorageValue(MONK_SHRINES, 11)
			return "storage set (the client reads its points)"
		end)
	end

	-- round 5: the client uses the window itself; here what the wheel gives before it logs out (T+199.5) and after it
	-- logged in again (about T+206): the same
	local function round5()
		local STAGES = { "Gift of Life", "Battle Instinct", "Battle Healing", "Combat Mastery", "Executioner's Throw", "Avatar of Steel" }
		local SPELLS = { "Front Sweep", "Groundshaker", "Chivalrous Challenge", "Intense Wound Cleansing", "Fierce Berserk", "Annihilation" }
		local function given(p)
			local parts = { "health " .. p:getMaxHealth(), "mana " .. p:getMaxMana(), "capacity " .. p:getCapacity() }
			for _, name in ipairs(STAGES) do
				parts[#parts + 1] = name .. " " .. tostring(p:revelationStageWOD(name))
			end
			for _, name in ipairs(SPELLS) do
				parts[#parts + 1] = name .. " " .. tostring(p:upgradeSpellsWOD(name))
			end
			return table.concat(parts, ", ")
		end
		at(196, "round 5: what the wheel gives before logging out", function(p)
			saved.given = given(p)
			return saved.given
		end)
		at(216, "after logging out and in: the same", function(p)
			local now = given(p)
			return now == saved.given and "the same", "before: " .. tostring(saved.given) .. "; now: " .. now
		end)
	end

	local function schedule()
		round1()
		round2()
		round3()
		round4()
		round5()
		t.after(math.max(0, (start + 232) * 1000 - os.time() * 1000), function(t)
			t.done()
		end)
	end

	local waited = 0
	local function wait(t)
		if player() then
			start = os.time()
			t.log(NAME .. " logged in, starting the timeline")
			return schedule()
		end
		waited = waited + 1
		if waited > 240 then
			t.check(false, NAME .. " logged in within 120 s")
			return t.done()
		end
		t.after(500, wait)
	end
	t.after(0, wait)
end
