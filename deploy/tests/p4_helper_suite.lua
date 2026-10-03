-- Lunaris Client Helper 2 suite, server side (D43, D46, D47). Runs while the Lunaris Client plays "Bot Tester 9" with
-- the client timeline deploy/ltc/feasibility/helper_suite.lua (same seconds, counted from the character's login), via
-- deploy/ltc/feasibility/helper-run.ps1. For each case it sets the scene, then checks on the server what the Helper did:
-- heal slots in order, a mana potion, food when hungry, 100 gold changed (a stack of 37 platinum left alone), a monster
-- targeted and its corpse skinned, never a player or a summon, the ignore list and others' fights, the Caster's spell and
-- rune (and no area attack with a player in it), nothing in a protection zone, nothing in an arena, attacking off after
-- the time away, the pause key, a GM team check, backing off after "Sorry, not possible.", a training round and its
-- next weapon, settings kept and reconnect (not after the time away), gold changed in a bag the server opened again at
-- login. Everything given is taken back; the runner puts
-- the character's level, skills, magic level and bestiary back from the database after it logged out.
local NAME = "Bot Tester 9"
local FRIEND = "Bot Tester 1"
local SPOT = Position(32312, 32122, 7) -- outside the Thais temple, not a protection zone (the feasibility run's spot)

local function freeNextTo(pos)
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } }) do
		local p = Position(pos.x + d[1], pos.y + d[2], pos.z)
		local tile = Tile(p)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and tile:getCreatureCount() == 0 then
			return p
		end
	end
	return nil
end

local function walkable(p)
	local tile = Tile(p)
	return tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and tile:getCreatureCount() == 0
end

-- a free square of a PvP zone (the Thais lever arena: the only PvP-zone rooms on the map, Duelling Arenas chat notes)
local function pvpSquare()
	for _, z in ipairs({ 9, 11, 12, 13 }) do
		for x = 32239, 32271 do
			for y = 32166, 32196 do
				local p = Position(x, y, z)
				local tile = Tile(p)
				if tile and tile:hasFlag(TILESTATE_PVPZONE) and walkable(p) then
					return p
				end
			end
		end
	end
	return nil
end

local function clearMonsters(center, range)
	for _, creature in ipairs(Game.getSpectators(center, false, false, range, range, range, range)) do
		if creature:isMonster() then
			creature:remove()
		end
	end
end

return function(t)
	local start
	local made = {} -- items given: id -> count before
	local friendHome
	local function bot()
		return Player(NAME)
	end
	local function friend()
		return Player(FRIEND)
	end
	local function at(seconds, label, fn)
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), function(t)
			local p = bot()
			if not p then
				t.log(string.format("T+%d %s: %s is not online", seconds, label, NAME))
				return
			end
			local ok, err = pcall(fn, p)
			if not ok or err == false then
				t.check(false, string.format("T+%d %s%s", seconds, label, ok and "" or (": " .. tostring(err))))
			elseif type(err) == "string" then
				t.check(true, string.format("T+%d %s: %s", seconds, label, err))
			else
				t.log(string.format("T+%d %s", seconds, label))
			end
		end)
	end
	local function give(p, id, count)
		if made[id] == nil then
			made[id] = p:getItemCount(id)
		end
		return p:addItem(id, count) ~= nil
	end
	local function setHealthPercent(p, percent)
		p:addHealth(math.floor(p:getMaxHealth() * percent / 100) - p:getHealth())
	end
	-- a case's health with full mana (the Caster case spends it; the heal spells need it)
	local function fresh(p, percent)
		setHealthPercent(p, percent)
		p:addMana(p:getMaxMana() - p:getMana())
	end
	-- no wandering monster near the spot (a wolf once took the Helper's attack from the case's minotaur)
	local function quiet()
		clearMonsters(SPOT, 8)
	end
	local function friendTo(pos)
		local f = friend()
		if f then
			friendHome = friendHome or f:getPosition()
			f:teleportTo(pos)
		end
		return f ~= nil
	end
	local function friendHomeAgain()
		local f = friend()
		if f and friendHome then
			f:teleportTo(friendHome)
			f:removeCondition(CONDITION_INFIGHT)
			f:addHealth(f:getMaxHealth() - f:getHealth())
		end
	end
	local function east(n)
		return Position(SPOT.x + (n or 1), SPOT.y, SPOT.z)
	end
	local function strongRat(pos, name)
		local monster = Game.createMonster(name or "Rat", pos, false, true)
		if monster then
			monster:setMaxHealth(100000)
			monster:addHealth(100000)
		end
		return monster
	end

	local function schedule()
		-- the scene: a level 100 Elite Knight (the runner), magic level 5 for the great fireball rune, supplies
		at(4, "outside the temple with supplies", function(p)
			if not _G.TibiaotHelperZoneLive then
				-- the zone note (data/scripts/eventcallbacks/player/tibiaot_helper_zone.lua) for a server started before it
				-- existed; a restart loads it anyway (a second copy only sends the same note twice)
				dofile("data/scripts/eventcallbacks/player/tibiaot_helper_zone.lua")
				_G.TibiaotHelperZoneLive = true
			end
			p:setMagicLevel(5, 0)
			quiet()
			p:teleportTo(SPOT)
			p:addHealth(p:getMaxHealth())
			p:addMana(p:getMaxMana())
			give(p, 266, 10)
			give(p, 268, 5)
			give(p, 3582, 1)
			give(p, 3191, 10)
			if p:getItemCount(5908) == 0 then
				give(p, 5908, 1)
			end
			return not Tile(SPOT):hasFlag(TILESTATE_PROTECTIONZONE) and "at " .. SPOT.x .. "," .. SPOT.y .. "," .. SPOT.z .. ", outside a protection zone"
		end)

		-- heal slots in order: slot 1 a potion below 30%, slot 2 exura ico below 60% (client at 9)
		at(8, "health to 50% (heal_order: the spell slot fits, the potion slot not yet)", function(p)
			quiet()
			fresh(p, 50)
		end)
		at(13, "health to 20% (heal_order: now the potion slot fits too)", function(p)
			made.potionsBefore = p:getItemCount(266)
			setHealthPercent(p, 20)
		end)
		at(17, "heal_order: a health potion was drunk at 20%", function(p)
			local used = (made.potionsBefore or 0) - p:getItemCount(266)
			return used >= 1 and string.format("%d health potion(s) used", used)
		end)

		-- a mana potion below 30% (the slot moved over from the first Helper's settings)
		at(18, "mana to 0", function(p)
			made.manaPotionsBefore = p:getItemCount(268)
			p:addMana(-p:getMana())
		end)
		at(24, "mana: a mana potion was drunk", function(p)
			local used = (made.manaPotionsBefore or 0) - p:getItemCount(268)
			return used >= 1 and p:getMana() >= 50 and string.format("%d mana potion(s), mana %d/%d", used, p:getMana(), p:getMaxMana())
		end)

		-- food when hungry: no food time left
		at(26, "hungry (the regeneration condition taken away)", function(p)
			p:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
		end)
		at(32, "food: something was eaten", function(p)
			local condition = p:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
			return condition ~= nil and string.format("food time %d s", math.floor(condition:getTicks() / 1000))
		end)

		-- change gold: a bag with exactly 100 gold coins and a stack of 37 platinum (which must stay as it is)
		at(34, "a bag with 100 gold and 37 platinum in the backpack", function(p)
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			made.gold, made.platinum = p:getItemCount(3031), p:getItemCount(3035)
			local bag = backpack and backpack:addItem(2853, 1)
			made.bag = bag and bag.uid
			return bag ~= nil and bag:addItem(3031, 100) ~= nil and bag:addItem(3035, 37) ~= nil
		end)
		at(45, "gold: the 100 gold became 1 platinum, the 37 platinum stayed", function(p)
			local gold, platinum = p:getItemCount(3031), p:getItemCount(3035)
			return gold == made.gold and platinum == made.platinum + 38 and string.format("gold %d (was %d), platinum %d (was %d + 37 + 1)", gold, made.gold, platinum, made.platinum)
		end)

		-- a monster targeted and its corpse skinned: a minotaur next to the character, killed once the Helper attacks it
		-- (its experience 0 for the moment: no experience or weapon proficiency to take back)
		at(46, "the bag and its coins taken back; a minotaur east of the character", function(p)
			local bag = made.bag and Item(made.bag)
			if bag then
				bag:remove()
			end
			if p:getItemCount(3035) > made.platinum then
				p:removeItem(3035, p:getItemCount(3035) - made.platinum)
			end
			if p:getItemCount(3031) > made.gold then
				p:removeItem(3031, p:getItemCount(3031) - made.gold)
			end
			quiet()
			made.minotaur = Game.createMonster("Minotaur", east(1), false, true)
			return made.minotaur ~= nil
		end)
		at(49, "the minotaur, attacked by the Helper, killed", function(p)
			local m = made.minotaur
			if not m or not Creature(m:getId()) then
				return false
			end
			local targeted = p:getTarget() and p:getTarget():getId() == m:getId()
			local mType = MonsterType("Minotaur")
			made.minotaurExp = mType:experience()
			mType:experience(0)
			made.minotaurPos = m:getPosition()
			doTargetCombatHealth(0, m, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_NONE)
			addEvent(function()
				mType:experience(made.minotaurExp)
			end, 200)
			return targeted and "the character was attacking it"
		end)
		at(55, "skin: the corpse next to the character was skinned", function(p)
			-- (skinning.lua turns the corpse into the skinned one, 4012, whether the leather came out or not)
			local tile = Tile(made.minotaurPos or east(1))
			local skinned = tile and tile:getItemById(4012)
			local corpse = tile and (tile:getItemById(5969) or tile:getItemById(4011))
			local text = string.format("skinned corpse %s, fresh corpse %s", tostring(skinned ~= nil), tostring(corpse ~= nil))
			for _, id in ipairs({ 4012, 5969, 4011 }) do
				local item = tile and tile:getItemById(id)
				if item then
					item:remove()
				end
			end
			return skinned ~= nil and corpse == nil and text
		end)

		-- never a player or a summon: Bot Tester 1 west, its summoned rat north
		at(57, "Bot Tester 1 west of the character with a summoned rat", function(p)
			quiet()
			friendTo(Position(SPOT.x - 1, SPOT.y, SPOT.z))
			local summon = Game.createMonster("Rat", Position(SPOT.x, SPOT.y - 1, SPOT.z), false, true)
			if summon and friend() then
				summon:setMaster(friend())
			end
			made.summon = summon
			return summon ~= nil
		end)
		at(63, "never_players_summons: the character attacks nobody", function(p)
			local target = p:getTarget()
			if made.summon then
				made.summon:remove()
			end
			return target == nil and "no target"
		end)

		-- the ignore list and someone else's fight: a rat north (ignored), a hurt cave rat next to Bot Tester 1
		at(64, "a rat north and a hurt cave rat next to Bot Tester 1", function(p)
			-- (a tough rat: a normal one dies at the first hit, and a kill would give experience and weapon proficiency)
			made.rat = strongRat(Position(SPOT.x, SPOT.y - 1, SPOT.z))
			made.caveRat = Game.createMonster("Cave Rat", Position(SPOT.x - 2, SPOT.y, SPOT.z), false, true)
			if made.caveRat then
				made.caveRat:addHealth(-math.floor(made.caveRat:getHealth() / 2))
			end
			return made.rat ~= nil and made.caveRat ~= nil
		end)
		at(71, "ignore_and_others: the character attacks nothing", function(p)
			return p:getTarget() == nil and "no target"
		end)
		at(77, "ignore list emptied: the rat is attacked, not the cave rat", function(p)
			local target = p:getTarget()
			local text = "target " .. (target and target:getName() or "none")
			clearMonsters(SPOT, 3)
			friendHomeAgain()
			return target ~= nil and target:getName() == "Rat" and text
		end)

		-- the Caster: a tough rat east; then Bot Tester 1 north, inside the areas: no area attack
		at(79, "a tough rat east for the Caster", function(p)
			quiet()
			fresh(p, 100)
			made.runesBefore = p:getItemCount(3191)
			made.caster = strongRat(east(1))
			return made.caster ~= nil
		end)
		at(88, "Bot Tester 1 north (inside exori's and the rune's areas)", function(p)
			made.runesAfter = p:getItemCount(3191)
			return friendTo(Position(SPOT.x, SPOT.y - 1, SPOT.z))
		end)
		at(89, "caster: the rune was used", function(p)
			local used = (made.runesBefore or 0) - (made.runesAfter or 0)
			return used >= 1 and string.format("%d great fireball rune charge(s) used", used)
		end)
		at(95, "the rat and Bot Tester 1 gone", function(p)
			clearMonsters(SPOT, 3)
			friendHomeAgain()
		end)

		-- a protection zone: no attacking, no haste (inside the temple)
		at(97, "into the temple without haste", function(p)
			p:removeCondition(CONDITION_HASTE)
			p:teleportTo(p:getTown():getTemplePosition())
			return Tile(p:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE) and "in a protection zone"
		end)

		-- an arena (a PvP zone): the whole Helper waits, healing too
		at(106, "into a PvP zone at half health", function(p)
			local square = pvpSquare()
			if not square then
				return false
			end
			p:teleportTo(square)
			fresh(p, 50)
			return string.format("at %d,%d,%d", square.x, square.y, square.z)
		end)
		at(113, "back outside the temple", function(p)
			quiet()
			p:teleportTo(SPOT)
			p:addMana(p:getMaxMana() - p:getMana())
		end)

		-- time away (the client shortens it to 10 s for attacking, 20 s for everything)
		at(120, "a tough rat east, health 60%", function(p)
			quiet()
			made.awayRat = strongRat(east(1))
			fresh(p, 60)
			return made.awayRat ~= nil
		end)
		at(128, "health 60% again", function(p)
			fresh(p, 60)
		end)
		at(138, "health 60% again (away 18 s: healing stops at 20)", function(p)
			fresh(p, 60)
		end)

		-- the pause key
		at(153, "health 60% for the pause key", function(p)
			fresh(p, 60)
		end)

		-- a GM team check pauses attacking until the player is back (the rat from the away case is still east)
		at(169, "a team check (/botcheck) of the character", function(p)
			local god = t.player
			local ok, text = AntiBot.startCheck(god, NAME)
			return ok and text
		end)
		at(182, "the team check answered and its row removed", function(p)
			AntiBot.answerCheck(p)
			db.query(string.format("DELETE FROM `lunaris_bot_checks` WHERE `player_id` = %d AND `sent_at` >= %d", p:getGuid(), start))
			clearMonsters(SPOT, 3)
		end)

		-- "Sorry, not possible.": the character on top of Bot Tester 1 (Optional PvP refuses every spell there)
		at(184, "the character on top of Bot Tester 1, half health", function(p)
			p:teleportTo(east(2))
			friendTo(SPOT)
			p:teleportTo(SPOT)
			fresh(p, 50)
			local tile = Tile(SPOT)
			local bottom = tile and tile:getBottomCreature()
			return bottom ~= nil and bottom:getName() == FRIEND and "Bot Tester 1 is the first creature on the square"
		end)
		at(196, "Bot Tester 1 home again", function(p)
			friendHomeAgain()
			p:teleportTo(SPOT)
		end)

		-- exercise training: a dummy next to the character in the temple, two exercise swords of 3 charges each
		at(198, "an exercise dummy next to the character in the temple, two swords of 3 charges", function(p)
			local temple = p:getTown():getTemplePosition()
			local stand
			for dx = -3, 3 do
				for dy = -3, 3 do
					local here = Position(temple.x + dx, temple.y + dy, temple.z)
					local there = Position(here.x + 1, here.y, here.z)
					if not stand and walkable(here) and walkable(there) and Tile(here):hasFlag(TILESTATE_PROTECTIONZONE) and Tile(there):getItemCount() == 0 then
						stand = here
					end
				end
			end
			if not stand then
				return false
			end
			p:teleportTo(stand)
			made.dummy = Game.createItem(28558, 1, Position(stand.x + 1, stand.y, stand.z))
			made.swordsBefore = p:getItemCount(28552)
			for _ = 1, 2 do
				local sword = p:addItem(28552, 1)
				if sword then
					sword:setAttribute(ITEM_ATTRIBUTE_CHARGES, 3)
				end
			end
			return made.dummy ~= nil and p:getItemCount(28552) == made.swordsBefore + 2 and string.format("at %d,%d,%d", stand.x, stand.y, stand.z)
		end)
		at(228, "training: both swords used up", function(p)
			local left = p:getItemCount(28552) - (made.swordsBefore or 0)
			if made.dummy then
				made.dummy:remove()
			end
			return left == 0 and "both exercise swords disappeared"
		end)

		-- everything given taken back before the reconnect cases (the runner restores skills and level after logout)
		at(229, "supplies taken back, home in the temple", function(p)
			for id, before in pairs(made) do
				if type(id) == "number" then
					local extra = p:getItemCount(id) - before
					if extra > 0 then
						p:removeItem(id, extra)
					end
				end
			end
			p:teleportTo(p:getTown():getTemplePosition())
			p:addHealth(p:getMaxHealth())
			p:addMana(p:getMaxMana())
			friendHomeAgain()
		end)

		-- reconnect: kicked, the client logs in again; kicked after the time away (12 s), it does not
		-- containers the server opens again at login: a bag with 100 gold, which the client opens before the kick
		at(229.5, "a bag with 100 gold in the backpack", function(p)
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			made.loginGold, made.loginPlatinum = p:getItemCount(3031), p:getItemCount(3035)
			local bag = backpack and backpack:addItem(2853, 1)
			return bag ~= nil and bag:addItem(3031, 100) ~= nil
		end)
		at(233, "kicked (reconnect is on)", function(p)
			p:remove()
		end)
		at(242.5, "login gold: the bag opened again at login, its 100 gold became 1 platinum", function(p)
			local gold, platinum = p:getItemCount(3031), p:getItemCount(3035)
			local ok = gold == made.loginGold and platinum == made.loginPlatinum + 1
			if platinum > made.loginPlatinum then
				p:removeItem(3035, platinum - made.loginPlatinum)
			end
			if gold > made.loginGold then
				p:removeItem(3031, gold - made.loginGold)
			end
			-- the bag (first in the backpack, now empty) taken back too
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			local bag = backpack and backpack:getItem(0)
			if bag and bag:getId() == 2853 and bag:getSize() == 0 then
				bag:remove()
			end
			return ok and string.format("gold %d (was %d), platinum %d (was %d + 1)", gold, made.loginGold, platinum, made.loginPlatinum)
		end)
		t.after(math.max(0, (start + 243) * 1000 - os.time() * 1000), function(t)
			t.check(bot() ~= nil, "T+243 reconnect: the character is online again")
		end)
		t.after(math.max(0, (start + 258) * 1000 - os.time() * 1000), function(t)
			local p = bot()
			if p then
				p:remove()
				t.log("T+258 kicked again (the client is away 12 s or more)")
			end
		end)
		t.after(math.max(0, (start + 272) * 1000 - os.time() * 1000), function(t)
			t.check(bot() == nil, "T+272 no reconnect after the time away: the character stays out")
			friendHomeAgain()
			t.done()
		end)
	end

	local waited = 0
	local function wait(t)
		if bot() then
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
