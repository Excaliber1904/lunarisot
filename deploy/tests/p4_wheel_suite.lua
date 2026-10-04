-- Lunaris Client Wheel of Destiny suite, server side (D52, and the engine fixes D54/D55: deploy/canary/fixes). Runs while
-- a test build of the Lunaris Client plays "Wheel Tester" with the client timeline deploy/ltc/feasibility/wheel_suite.lua
-- (same seconds, counted from the character's login), via deploy/ltc/feasibility/wheel-run.ps1. Needs our own Canary
-- build (deploy/canary/build-canary.ps1 -Install): the official exe fails rounds 2 to 6.
--
-- Before the login: the supreme mod c06 upgrades and every basic mod at grade II or III back to grade I (the grades live
-- in the KV store, which the runner cannot put back: each run used up one more supreme mod)
-- Round 1, the wheel message (0x5F) and our client's own parser of it:
--   T+6   one network packet with three messages back to back: a whole wheel message with known values, a second
--         one for a character who may not use the wheel, and a text message. OTClient 4.1's own parser read past the
--         first and threw the rest of the packet away; ours must read each exactly (the client checks every field)
--   T+12  the client asks for the real wheel (a level 120 Elite Knight: 70 points from levels)
--   T+16  the character becomes an unpromoted knight; T+18 the client asks again: "may not use" (no reason sent); T+18.5
--         a gem action: refused with its reason (a04)
--   T+22  promoted again
-- Round 2 (T+28), saves and points: the client saves wheels and crafted ones; here the level, the place and the stats
--   a02 whole-save check, a03 points after a level loss and gain (real experience, not setLevel: the bonuses go, and come
--   back once points are out), a04/a05 the place rule (any protection zone), b08 slice 3 through slice 2, b05 Combat
--   Mastery's stage
-- Round 3 (T+90), gems and the Fragment Workshop: b09/c11 starter gems at once with elemental first mods, a07 checks
--   before anything is taken (the Atelier's and the Workshop's), a06 two-byte gem numbers, a01 foreign mod ids, c06 the
--   supreme grade III price, b04 grade IV mods and revelation, c04 the vessel bonus, b06 a socketed gem switched out of
--   its vessel, #4118 one dismantled, c05 the grade cap
-- Round 4 (T+172), server only: b01/b02 Gift of Life's countdown, b12 Battle Instinct's melee part (a03: a level up keeps
--   it), c09 The Way of the Monk's points for a knight (the shrines themselves: p4_wheel_shrines)
-- Round 5 (T+192), the client's window itself (Apply with every point, the presets, layouts); the character logs out
--   (a08: the database holds its gems, written by its own save) and in: what the wheel gives is the same
-- Round 6 (T+257), a03 at a login: the level falls below the wheel's points; logged out and in, the wheel still gives
--   nothing; the levels back, everything is back
-- The character's rows are put back by wheel-run.ps1; its gems and mod grades live in the KV store (they may change).
local NAME = "Wheel Tester"
local KNIGHT_LESSER, KNIGHT_GREATER = 44602, 44604
local LESSER_FRAGMENT, GREATER_FRAGMENT = 46625, 46626
local GIFT_OF_LIFE_COOLDOWN, MONK_SHRINES = 43200, 49102 -- (storages, utils/const.hpp)
local BANK = 200000000
-- the supreme mod c06 upgrades (General_Dodge, the first of a knight's; the client uses the same one)
local SUPREME_MOD = 0
-- a08: a key only a server save writes to the database (it writes every gem too, so the check cannot tell then)
local MARKER = "tibiaot-test"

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

local function count(set)
	local n = 0
	for _ in pairs(set) do
		n = n + 1
	end
	return n
end

return function(t)
	local start, guid
	local saved = {} -- values one step keeps for a later one
	local function player()
		return Player(NAME)
	end
	-- (a step returns a text when it passed, or false and what it found; nil and maybe a text: a step without a check)
	local function report(seconds, label, ok, err, found)
		if not ok or err == false then
			t.check(false, string.format("T+%d %s%s", seconds, label, ok and (found and (": " .. tostring(found)) or "") or (": " .. tostring(err))))
		elseif type(err) == "string" then
			t.check(true, string.format("T+%d %s: %s", seconds, label, err))
		else
			t.log(string.format("T+%d %s%s", seconds, label, found and (": " .. tostring(found)) or ""))
		end
	end
	local function at(seconds, label, fn)
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), function(t)
			local p = player()
			if not p then
				-- (a step the character missed fails: the client stopped, crashed or logged out early)
				return t.check(false, string.format("T+%d %s: %s is not online", seconds, label, NAME))
			end
			report(seconds, label, pcall(fn, p))
		end)
	end
	-- a step while the character is out of the game (after a logout, before the next login): it waits up to 3 s for the
	-- logout
	local function offline(seconds, label, fn)
		local tries = 0
		local function step(t)
			if player() then
				tries = tries + 1
				if tries > 15 then
					return t.check(false, string.format("T+%d %s: %s is still online (the client did not log out)", seconds, label, NAME))
				end
				return t.after(200, step)
			end
			report(seconds, label, pcall(fn))
		end
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), step)
	end
	local function goTo(p, pos)
		p:teleportTo(pos)
		return p:getPosition() == pos
	end
	local function gemsKV()
		return kv.scoped("player"):scoped(tostring(guid)):scoped("wheel-of-destiny"):scoped("gems")
	end
	-- a08: the character's revealed gems as the database holds them (uuid -> true)
	local function storedGems()
		local prefix = string.format("player.%d.wheel-of-destiny.gems.revealed.", guid)
		local rows = {}
		local resultId = db.storeQuery("SELECT `key_name` FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%"))
		if resultId then
			repeat
				rows[Result.getString(resultId, "key_name"):sub(#prefix + 1)] = true
			until not Result.next(resultId)
			Result.free(resultId)
		end
		return rows
	end
	-- a08: the character's revealed gems as the server keeps them (a dismantled one is kept as deleted: get is nil)
	local function heldGems()
		local revealed = gemsKV():scoped("revealed")
		local gems = {}
		for _, uuid in ipairs(revealed:keys()) do
			if revealed:get(uuid) ~= nil then
				gems[uuid] = true
			end
		end
		return gems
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
			return nil, "sent (the client checks what arrived)"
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
			saved.manaGain, saved.capGain = p:getVocation():getManaGain(), p:getVocation():getCapacityGain()
			return nil, string.format("max mana %d, capacity %d", saved.mana, saved.cap)
		end)
		-- (the levels change through experience, as a death or a hunt changes them: setLevel has a wheel call of its own)
		at(45, "a03: down to level 100 by losing experience (50 points, 60 spent): the wheel gives nothing", function(p)
			p:removeExperience(p:getExperience() - Game.getExperienceForLevel(100), false)
			local mana, cap = p:getMaxMana(), p:getCapacity()
			-- (20 levels also take the vocation's mana and capacity)
			local levelMana, levelCap = 20 * saved.manaGain, 20 * saved.capGain
			local found = string.format("level %d, max mana %d (was %d), capacity %d (was %d): want -10 mana (slice 9) and -250 oz (slice 15) besides the levels' -%d and -%d oz",
				p:getLevel(), mana, saved.mana, cap, saved.cap, levelMana, levelCap / 100)
			return p:getLevel() == 100 and mana == saved.mana - 10 - levelMana and cap == saved.cap - 25000 - levelCap and found, found
		end)
		at(55.5, "a03: slice 9 taken out (50 spent): the wheel gives again", function(p)
			local levelMana, levelCap = 20 * saved.manaGain, 20 * saved.capGain
			local mana, cap = p:getMaxMana(), p:getCapacity()
			local found = string.format("max mana %d, capacity %d: want %d (slice 9 out) and %d (slice 15 back), at level 100", mana, cap, saved.mana - 10 - levelMana, saved.cap - levelCap)
			return mana == saved.mana - 10 - levelMana and cap == saved.cap - levelCap and found, found
		end)
		at(57, "a03: level 120 again by gaining experience, every bonus kept; out of the protection zone", function(p)
			p:addExperience(Game.getExperienceForLevel(120) - p:getExperience(), false)
			local mana, cap = p:getMaxMana(), p:getCapacity()
			if p:getLevel() ~= 120 or mana ~= saved.mana - 10 or cap ~= saved.cap then
				return false, string.format("level %d, max mana %d (want %d: slice 9 out), capacity %d (want %d)", p:getLevel(), mana, saved.mana - 10, cap, saved.cap)
			end
			local pos = freeSquare(p, false, false)
			if not pos then
				return false, "no free square outside the protection zone near the temple"
			end
			return goTo(p, pos) and string.format("max mana %d, capacity %d; outside at %d,%d,%d", mana, cap, pos.x, pos.y, pos.z), "the teleport failed"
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
			local flags = p:kv():scoped("wheel-of-destiny"):scoped("gems")
			flags:remove("initialGems")
			saved.lesserGems = p:getItemCount(KNIGHT_LESSER)
			-- a08: the gems the database holds before this round changes any, and the marker a server save would write
			saved.stored = storedGems()
			saved.marker = "wheel-suite-" .. start
			kv.scoped(MARKER):set(saved.marker, true)
			local lf, gf = p:getItemCount(LESSER_FRAGMENT), p:getItemCount(GREATER_FRAGMENT)
			local found = string.format("%d lesser gems, %d/%d fragments, bank %d, starter flag %s; %d gems stored", saved.lesserGems, lf, gf, p:getBankBalance(), tostring(flags:get("initialGems")), count(saved.stored))
			return saved.lesserGems >= 5 and lf >= 60 and gf >= 30 and p:getBankBalance() == BANK and flags:get("initialGems") == nil and found, found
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
			return nil, string.format("bank %d, %d lesser and %d greater fragments", saved.bank, saved.lf, saved.gf)
		end)
		at(117.5, "a01: the foreign mod ids took nothing", function(p)
			local bank, lf, gf = p:getBankBalance(), p:getItemCount(LESSER_FRAGMENT), p:getItemCount(GREATER_FRAGMENT)
			local found = string.format("bank %d (was %d), fragments %d/%d (were %d/%d)", bank, saved.bank, lf, gf, saved.lf, saved.gf)
			saved.bankBefore = bank
			return bank == saved.bank and lf == saved.lf and gf == saved.gf and found, found
		end)
		at(119.5, "c06: after the first supreme upgrade", function(p)
			saved.bankMiddle = p:getBankBalance()
			return nil, string.format("bank %d (%d less)", saved.bankMiddle, saved.bankBefore - saved.bankMiddle)
		end)
		-- (the mod was at grade 0: reset before the login, so both upgrades happen every run)
		at(121.5, "c06: a supreme mod to grade II costs 5,000,000 and to grade III 12,500,000", function(p)
			local bank = p:getBankBalance()
			local first, second = saved.bankBefore - saved.bankMiddle, saved.bankMiddle - bank
			local found = string.format("first upgrade %d (want 5,000,000), second %d (want 12,500,000)", first, second)
			return first == 5000000 and second == 12500000 and found, found
		end)
		at(133, "b04: Blue 249 with a grade IV mod: no stage (the mod added a point to every quarter)", function(p)
			local stage = p:revelationStageWOD("Combat Mastery")
			return stage == 0 and "stage 0", "stage " .. tostring(stage)
		end)
		at(136, "Blue 250: stage 1", function(p)
			local stage = p:revelationStageWOD("Combat Mastery")
			return stage == 1 and "stage 1", "stage " .. tostring(stage)
		end)
		-- a07, the Fragment Workshop's two refusals (the client asks for an upgrade at T+161.2 and T+163.7): each says why
		-- (the client checks) and takes nothing
		at(160, "a07: the lesser fragments put aside (the Workshop's 'needs fragments')", function(p)
			saved.workshop = { lf = p:getItemCount(LESSER_FRAGMENT), bank = p:getBankBalance(), stash = p:getStashItemCount(LESSER_FRAGMENT) }
			p:removeItem(LESSER_FRAGMENT, saved.workshop.lf)
			local left = p:getItemCount(LESSER_FRAGMENT)
			local found = string.format("%d lesser fragments put aside, %d left, %d in the stash; bank %d", saved.workshop.lf, left, saved.workshop.stash, saved.workshop.bank)
			return left == 0 and saved.workshop.stash == 0 and found, found
		end)
		at(162.5, "a07: the upgrade without fragments took nothing; the fragments back, no gold now", function(p)
			local bank, lf = p:getBankBalance(), p:getItemCount(LESSER_FRAGMENT)
			p:addItem(LESSER_FRAGMENT, saved.workshop.lf)
			saved.workshop.money = p:getMoney()
			p:setBankBalance(0)
			p:removeMoney(saved.workshop.money)
			local gold = p:getBankBalance() + p:getMoney()
			local found = string.format("bank %d (was %d), %d lesser fragments (want 0); now %d fragments and %d gold", bank, saved.workshop.bank, lf, p:getItemCount(LESSER_FRAGMENT), gold)
			return bank == saved.workshop.bank and lf == 0 and p:getItemCount(LESSER_FRAGMENT) == saved.workshop.lf and gold == 0 and found, found
		end)
		at(165, "a07: the upgrade without gold took nothing; the gold back", function(p)
			local lf, gold = p:getItemCount(LESSER_FRAGMENT), p:getBankBalance() + p:getMoney()
			p:setBankBalance(saved.workshop.bank)
			if saved.workshop.money > 0 then
				p:addMoney(saved.workshop.money)
			end
			local found = string.format("%d lesser fragments (want %d), %d gold (want 0); bank back to %d", lf, saved.workshop.lf, gold, p:getBankBalance())
			return lf == saved.workshop.lf and gold == 0 and found, found
		end)
	end

	local function round4()
		at(172, "round 4: Gift of Life stage 1, its countdown at 3 s, in the temple", function(p)
			goTo(p, temple())
			p:revelationStageWOD("Gift of Life", 1)
			p:setStorageValue(GIFT_OF_LIFE_COOLDOWN, 3)
			p:reloadData() -- (sends the countdown: paused here)
			return p:revelationStageWOD("Gift of Life") >= 1 and "set", "Gift of Life not set"
		end)
		at(175, "b02: paused in a protection zone (it counted everywhere)", function(p)
			local left = p:getStorageValue(GIFT_OF_LIFE_COOLDOWN)
			local pos = freeSquare(p, false, false)
			fight(p, 15)
			if pos then
				goTo(p, pos)
			end
			return left == 3 and "still 3 s; now fighting outside", "countdown at " .. tostring(left)
		end)
		at(180, "b01: counted down while fighting outside, and ready again (it stayed at 1 s for ever)", function(p)
			local left = p:getStorageValue(GIFT_OF_LIFE_COOLDOWN)
			return left == 0 and "0 s: ready", "countdown at " .. tostring(left)
		end)
		at(181, "b12: Battle Instinct with five monsters next to it: +1 melee and +6 shielding; a03: a level up keeps it", function(p)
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
			-- a03: a level up on a wheel that stays usable rebuilds nothing, so the fight-time state stays (a rebuild
			-- dropped Battle Instinct's boost until its next check); the level goes back at once
			local level = p:getLevel()
			p:addExperience(Game.getExperienceForLevel(level + 1) - p:getExperience(), false)
			local level2 = p:getLevel()
			local sword3, shield3 = p:getEffectiveSkillLevel(SKILL_SWORD), p:getEffectiveSkillLevel(SKILL_SHIELD)
			p:removeExperience(p:getExperience() - Game.getExperienceForLevel(level), false)
			p:instantSkillWOD("Battle Instinct", false)
			for _, rat in ipairs(rats) do
				rat:remove()
			end
			goTo(p, temple())
			local found = string.format("%d monsters: sword %d -> %d, shielding %d -> %d; after a level up (%d -> %d): sword %d, shielding %d; back at level %d",
				#rats, sword, sword2, shield, shield2, level, level2, sword3, shield3, p:getLevel())
			return #rats == 5 and sword2 == sword + 1 and shield2 == shield + 6 and level2 == level + 1 and sword3 == sword2 and shield3 == shield2 and p:getLevel() == level and found, found
		end)
		at(185, "c09: The Way of the Monk done by a knight (the shrines' own path: p4_wheel_shrines)", function(p)
			p:setStorageValue(MONK_SHRINES, 11)
			return nil, "storage set (the client reads its points)"
		end)
	end

	-- rounds 5 and 6: what the wheel gives, as one text (health, mana and capacity hold its per-point bonuses; the stages
	-- and spell grades what a login must rebuild)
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
	-- the stages and spell grades the wheel gives now (how many are above 0)
	local function gives(p)
		local stages, grades = 0, 0
		for _, name in ipairs(STAGES) do
			stages = stages + ((tonumber(p:revelationStageWOD(name)) or 0) > 0 and 1 or 0)
		end
		for _, name in ipairs(SPELLS) do
			grades = grades + ((tonumber(p:upgradeSpellsWOD(name)) or 0) > 0 and 1 or 0)
		end
		return stages, grades
	end

	-- round 5: the client uses the window itself; here what the wheel gives before it logs out (T+219.5) and after it
	-- logged in again (about T+224): the same
	local function round5()
		-- (the client applied a wheel with Gift of Life's first stage and a spell's grade at T+203.3: all zeros would
		-- make "the same" below say nothing)
		at(216, "round 5: what the wheel gives before logging out (a stage and a spell grade at least)", function(p)
			saved.given = given(p)
			local stages, grades = gives(p)
			return stages >= 1 and grades >= 1 and saved.given, saved.given
		end)
		-- a08: logged out, the database holds the gems the character had: written by its own saves, in the transaction
		-- with its items and gold, never waiting for the server save. This round kept a new gem (revealed at T+100) and
		-- dismantled one that was stored before it (both: the client's cleanup at T+166.5)
		offline(220, "a08: logged out: the database's gems are the character's", function()
			if not saved.stored then
				return false, "no gems recorded at T+90"
			end
			local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` = " .. db.escapeString(MARKER .. "." .. saved.marker))
			local serverSave = resultId and Result.getNumber(resultId, "n") > 0
			if resultId then
				Result.free(resultId)
			end
			kv.scoped(MARKER):remove(saved.marker)
			if serverSave then
				return nil, "not checked: a server save ran during the run (it writes the gems too); run again"
			end
			local stored, held = storedGems(), heldGems()
			local missing, extra, kept, dismantled = 0, 0, 0, 0
			for uuid in pairs(held) do
				missing = missing + (stored[uuid] and 0 or 1)
				kept = kept + (saved.stored[uuid] and 0 or 1)
			end
			for uuid in pairs(stored) do
				extra = extra + (held[uuid] and 0 or 1)
			end
			for uuid in pairs(saved.stored) do
				dismantled = dismantled + (held[uuid] and 0 or 1)
			end
			local found = string.format("%d gems held, %d stored: %d without a row, %d rows too many (want 0, 0); since T+90 %d new gems kept and %d stored ones dismantled (want 1 or more of each)",
				count(held), count(stored), missing, extra, kept, dismantled)
			return missing == 0 and extra == 0 and kept >= 1 and dismantled >= 1 and found, found
		end)
		at(236, "after logging out and in: the same", function(p)
			local now = given(p)
			return now == saved.given and "the same", "before: " .. tostring(saved.given) .. "; now: " .. now
		end)
	end

	-- round 6: a03 at a login. The wheel (300 points, T+203.3) over the points of level 250 gives nothing; the client
	-- logs out (T+258.5) and in; the login gives nothing either, and the levels back give everything back
	local function round6()
		at(257, "round 6: down to level 250 by losing experience: the wheel's 300 points are over its limit, it gives nothing", function(p)
			-- (its level 700 came from setLevel, without the levels' own health, mana and capacity: 450 levels' worth
			-- taken off took its maximum health to 0, which the server treats as dead, and the logout then only dropped
			-- the connection and left the character in the game; the totals are not compared, T+270)
			local levels = p:getLevel() - 250
			local vocation = p:getVocation()
			p:setMaxHealth(p:getMaxHealth() + levels * vocation:getHealthGain())
			p:addHealth(levels * vocation:getHealthGain())
			p:setMaxMana(p:getMaxMana() + levels * vocation:getManaGain())
			p:setCapacity(p:getCapacity() + levels * vocation:getCapacityGain())
			-- (each login moves this on, at least by one: T+270 checks the relog happened; the id stays, it comes from the
			-- character's number)
			saved.round6Login = p:getLastLoginSaved()
			p:removeExperience(p:getExperience() - Game.getExperienceForLevel(250), false)
			local stages, grades = gives(p)
			local found = string.format("level %d: %d stages and %d spell grades (want 0): %s", p:getLevel(), stages, grades, given(p))
			return p:getLevel() == 250 and stages == 0 and grades == 0 and found, found
		end)
		at(270, "a03: logged in over the limit: still nothing; level 700 again: the wheel gives the same as before (T+216)", function(p)
			local stages, grades = gives(p)
			local level = p:getLevel()
			local relogged = saved.round6Login ~= nil and (p:getLastLoginSaved() or 0) > saved.round6Login
			p:addExperience(Game.getExperienceForLevel(700) - p:getExperience(), false)
			-- (its stages and spell grades: the totals moved with the levels' own gains, 450 levels off and on again on a
			-- character whose level 700 came from setLevel)
			local function wheelPart(text)
				return (tostring(text):gsub("^health %-?%d+, mana %-?%d+, capacity %-?%d+, ", ""))
			end
			local now = given(p)
			local found = string.format("logged in again %s; after the login at level %d: %d stages and %d spell grades (want 0); at level %d: %s", tostring(relogged), level, stages, grades, p:getLevel(), wheelPart(now))
			return relogged and level == 250 and stages == 0 and grades == 0 and wheelPart(now) == wheelPart(saved.given) and found, found .. "; want: " .. wheelPart(saved.given)
		end)
	end

	local function schedule()
		round1()
		round2()
		round3()
		round4()
		round5()
		round6()
		t.after(math.max(0, (start + 274) * 1000 - os.time() * 1000), function(t)
			-- (the a08 marker, should its step not have run: a server save would leave its row behind)
			if saved.marker then
				kv.scoped(MARKER):remove(saved.marker)
			end
			t.done()
		end)
	end

	-- before the login (the engine reads the grades at login and writes those above 0 back at logout): the c06 mod back
	-- to grade 0, and every basic mod at grade II or III back to grade I (c05 raises one a run); grade IV mods stay (b04)
	local function resetGrades()
		local resultId = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = " .. db.escapeString(NAME))
		if not resultId then
			return t.check(false, NAME .. " is in the database (wheel-run.ps1 makes it)")
		end
		guid = Result.getNumber(resultId, "id")
		Result.free(resultId)
		if player() then
			return t.log(NAME .. " is online already: its grades were not reset")
		end
		gemsKV():scoped("Greater"):scoped(tostring(SUPREME_MOD)):remove("grade")
		local reset = {}
		for pos = 0, 48 do
			local grade = gemsKV():scoped("Lesser"):scoped(tostring(pos)):get("grade")
			if grade == 1 or grade == 2 then
				gemsKV():scoped("Lesser"):scoped(tostring(pos)):remove("grade")
				reset[#reset + 1] = string.format("%d (was %d)", pos, grade)
			end
		end
		t.log(string.format("before the login: supreme mod %d at grade 0 (I); basic mods back to grade 0 (I): %s", SUPREME_MOD, #reset > 0 and table.concat(reset, ", ") or "none"))
	end

	local waited = 0
	local function wait(t)
		if waited == 0 then
			resetGrades()
		end
		if player() then
			start = os.time()
			t.log(NAME .. " logged in, starting the timeline")
			return schedule()
		end
		waited = waited + 1
		if waited > 1200 then
			t.check(false, NAME .. " logged in within 120 s")
			return t.done()
		end
		-- (every 100 ms: the timeline starts at most that long after the login, the client's starts at it)
		t.after(100, wait)
	end
	t.after(0, wait)
end
