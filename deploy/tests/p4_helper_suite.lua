-- Lunaris Client Helper 2 suite, server side (D43, D46, D47). Runs while the Lunaris Client plays "Bot Tester 9" with
-- the client timeline deploy/ltc/feasibility/helper_suite.lua (same seconds, counted from the character's login), via
-- deploy/ltc/feasibility/helper-run.ps1. For each case it sets the scene, then checks on the server what the Helper did:
-- heal slots in order, a mana potion, food when hungry, 100 gold changed (a stack of 37 platinum left alone), a monster
-- targeted and its corpse skinned, never a player or a summon, the ignore list and others' fights, the Caster's spell and
-- rune (and no area attack with a player in it), nothing in a protection zone, nothing in an arena, attacking off after
-- the time away, the pause key, a GM team check, backing off after "Sorry, not possible.", a training round and its
-- next weapon, the window key, items dragged onto the Helper's boxes (they stay where they are) and the chosen food and
-- ring used, settings kept and reconnect (not after the time away), gold changed in a bag the server opened again at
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
			-- (a step returns a text when it passed, or false and what it found)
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
			-- (the zone note, data/scripts/eventcallbacks/player/tibiaot_helper_zone.lua, loads at every start: the suite's
			-- old dofile of it only logged "EventCallback is duplicated" since the file exists)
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
			made.bag = bag -- (the object itself: a temporary uid lasts only one script call)
			return bag ~= nil and bag:addItem(3031, 100) ~= nil and bag:addItem(3035, 37) ~= nil
		end)
		at(45, "gold: the 100 gold became 1 platinum, the 37 platinum stayed", function(p)
			local gold, platinum = p:getItemCount(3031), p:getItemCount(3035)
			return gold == made.gold and platinum == made.platinum + 38 and string.format("gold %d (was %d), platinum %d (was %d + 37 + 1)", gold, made.gold, platinum, made.platinum)
		end)

		-- a monster targeted and its corpse skinned: a minotaur next to the character, killed once the Helper attacks it
		-- (its experience 0 for the moment: no experience or weapon proficiency to take back)
		at(46, "the bag and its coins taken back; a minotaur east of the character", function(p)
			local bag = made.bag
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

		-- "Sorry, not possible.": the character on top of Bot Tester 1, a tough rat east. On our Optional PvP world the
		-- engine refuses attack spells there and, since i08 (P0-E2, 2026-10-05, as Tibia), lets healing through: the
		-- Helper heals, and backs off after the refused exori. Health goes back to 50% at 188, 191 and 194, so the heal
		-- slot (below 90%) always has work: the client checks that the heals keep their pace after each refusal
		local stackRat
		at(184, "the character on top of Bot Tester 1, half health, a tough rat east", function(p)
			p:teleportTo(east(2))
			friendTo(SPOT)
			p:teleportTo(SPOT)
			fresh(p, 50)
			stackRat = strongRat(east(1))
			local tile = Tile(SPOT)
			local bottom = tile and tile:getBottomCreature()
			return stackRat ~= nil and bottom ~= nil and bottom:getName() == FRIEND and "Bot Tester 1 is the first creature on the square"
		end)
		for _, second in ipairs({ 188, 191, 194 }) do
			at(second, "health 50% again on the shared square (the heals keep going)", function(p)
				fresh(p, 50)
			end)
		end
		at(196, "healed on the shared square (as Tibia); Bot Tester 1 home again, the rat gone", function(p)
			local percent = math.floor(p:getHealth() * 100 / p:getMaxHealth())
			local rat = stackRat and Creature(stackRat:getId())
			if rat then
				rat:remove()
			end
			friendHomeAgain()
			p:teleportTo(SPOT)
			return percent > 50 and string.format("health %d%% (was 50%%)", percent), percent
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

		-- the window key and items dragged onto the Helper's boxes (owner 2026-10-02; the client drags at 234-238): a bag
		-- with brown mushrooms, a ham, a ring of healing and strong health potions; the dragged items must stay in it.
		-- Then the chosen food is eaten (not the ham, first in the server's list) and the chosen ring put on.
		at(229.5, "a bag with mushrooms, a ham, a ring of healing and potions in the backpack", function(p)
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			local bag = backpack and backpack:addItem(2853, 1)
			if not bag then
				return false
			end
			made.boxBag = bag
			made.boxBefore = {}
			for _, id in ipairs({ 3725, 3582, 3098, 3100, 236 }) do
				made.boxBefore[id] = p:getItemCount(id)
			end
			return bag:addItem(3725, 3) ~= nil and bag:addItem(3582, 1) ~= nil and bag:addItem(3098, 1) ~= nil and bag:addItem(236, 3) ~= nil
		end)
		at(239.5, "the dragged items stayed in the bag (nothing moved or dropped)", function(p)
			local bag = made.boxBag
			local counts = {}
			for _, id in ipairs({ 3725, 3582, 3098, 236 }) do
				counts[#counts + 1] = bag and bag:getItemCountById(id) or -1
			end
			local tile = Tile(p:getPosition())
			local dropped = tile and (tile:getItemById(3725) or tile:getItemById(3098) or tile:getItemById(236))
			local text = string.format("in the bag: %d mushrooms, %d ham, %d ring, %d potions; on the floor: %s", counts[1], counts[2], counts[3], counts[4], dropped and dropped:getName() or "nothing")
			if counts[1] == 3 and counts[2] == 1 and counts[3] == 1 and counts[4] == 3 and not dropped then
				return text
			end
			return false, text
		end)
		-- (1.5 s before the client turns food and the ring on at 240.5: this side's seconds can run up to about a second
		-- behind the client's, and at 241 it once took off the ring the Helper had just put on, client chat 2026-10-05)
		at(239, "no ring on, hungry (the client turns food and the ring on at 240.5)", function(p)
			local worn = p:getSlotItem(CONST_SLOT_RING)
			if worn then
				made.boxOldRing = worn:getId()
				worn:remove()
			end
			p:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
		end)
		at(246.5, "chosen food and ring: a mushroom eaten (not the ham), the ring of healing worn", function(p)
			local before = made.boxBefore
			local mushrooms, ham = p:getItemCount(3725) - before[3725], p:getItemCount(3582) - before[3582]
			local worn = p:getSlotItem(CONST_SLOT_RING)
			local wornId = worn and worn:getId() or 0
			local text = string.format("mushrooms 3 -> %d, ham 1 -> %d, ring slot %d (a worn ring of healing is %d)", mushrooms, ham, wornId, ItemType(3098):getTransformEquipId())
			if mushrooms == 2 and ham == 1 and wornId == ItemType(3098):getTransformEquipId() then
				return text
			end
			return false, text
		end)
		at(253.5, "the bag, the worn ring and what is left taken back", function(p)
			local bag = made.boxBag
			if bag then
				bag:remove()
			end
			local worn = p:getSlotItem(CONST_SLOT_RING)
			if worn and worn:getId() == ItemType(3098):getTransformEquipId() then
				worn:remove()
			end
			for id, before in pairs(made.boxBefore or {}) do
				local extra = p:getItemCount(id) - before
				if extra > 0 then
					p:removeItem(id, extra)
				end
			end
			-- (the character's own ring, if it wore one, comes back with the runner's restore after logout)
		end)

		-- every kind of item by dragging, cures, an amulet, mana training, spirit potions, magic shield (D48 round 2;
		-- the owner: "make sure it works with all items for its respective functions such as mana and health potions,
		-- spirit potions, runes"). One bag for the round, outside the temple: two ultimate healing runes, two cure poison
		-- runes, three great spirit potions, a great fireball rune, a stone skin amulet; nothing on the neck.
		local ROUND2 = { [3160] = 2, [3153] = 2, [7642] = 3, [3081] = 1, [3191] = 1 }
		at(254.5, "a bag with healing and antidote runes, spirit potions and an amulet; outside the temple", function(p)
			quiet()
			p:teleportTo(SPOT)
			fresh(p, 100)
			made.round2Before = {}
			for id in pairs(ROUND2) do
				made.round2Before[id] = p:getItemCount(id)
			end
			local neck = p:getSlotItem(CONST_SLOT_NECKLACE)
			if neck then
				neck:remove()
			end
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			local bag = backpack and backpack:addItem(2853, 1)
			if not bag then
				return false
			end
			made.round2Bag = bag
			for id, count in pairs(ROUND2) do
				if not bag:addItem(id, count) then
					return false, "could not add item " .. id
				end
			end
			return "in the bag"
		end)
		local function used(p, id)
			return made.round2Before[id] + ROUND2[id] - p:getItemCount(id)
		end
		at(259, "health 40% (heal slot 1: the ultimate healing rune below 50%)", function(p)
			made.healthBefore = math.floor(p:getMaxHealth() * 40 / 100)
			setHealthPercent(p, 40)
		end)
		at(263.5, "an ultimate healing rune used, health up", function(p)
			local runes, health = used(p, 3160), p:getHealth()
			local text = string.format("ultimate healing runes used %d, health %d (was %d)", runes, health, made.healthBefore)
			fresh(p, 100)
			if runes >= 1 and health > made.healthBefore then
				return text
			end
			return false, text
		end)
		at(264, "poisoned (the poison cure: the antidote rune)", function(p)
			local poison = Condition(CONDITION_POISON)
			poison:setParameter(CONDITION_PARAM_DELAYED, true)
			poison:addDamage(20, 2000, -5)
			p:addCondition(poison)
			return p:getCondition(CONDITION_POISON) ~= nil and "poisoned"
		end)
		at(269.5, "poison taken away by an antidote rune", function(p)
			local poisoned, runes = p:getCondition(CONDITION_POISON) ~= nil, used(p, 3153)
			p:removeCondition(CONDITION_POISON)
			local text = string.format("poisoned %s, antidote runes used %d", tostring(poisoned), runes)
			if not poisoned and runes >= 1 then
				return text
			end
			return false, text
		end)
		at(270, "paralysed at full health (the paralysis cure: exura ico)", function(p)
			fresh(p, 100)
			local paralyze = Condition(CONDITION_PARALYZE)
			paralyze:setParameter(CONDITION_PARAM_TICKS, 20000)
			paralyze:setFormula(-0.9, 0, -0.9, 0)
			p:addCondition(paralyze)
			return p:getCondition(CONDITION_PARALYZE) ~= nil and "paralysed"
		end)
		at(275.5, "paralysis taken away", function(p)
			local paralysed = p:getCondition(CONDITION_PARALYZE) ~= nil
			p:removeCondition(CONDITION_PARALYZE)
			if not paralysed then
				return "not paralysed any more"
			end
			return false, "still paralysed"
		end)
		at(281.5, "the stone skin amulet worn", function(p)
			local neck = p:getSlotItem(CONST_SLOT_NECKLACE)
			local id = neck and neck:getId() or 0
			if id == 3081 or id == ItemType(3081):getTransformEquipId() then
				return string.format("neck slot %d", id)
			end
			return false, string.format("neck slot %d", id)
		end)
		at(282, "the amulet off again; in the temple with full mana (mana training)", function(p)
			local neck = p:getSlotItem(CONST_SLOT_NECKLACE)
			if neck and (neck:getId() == 3081 or neck:getId() == ItemType(3081):getTransformEquipId()) then
				neck:remove()
			end
			p:teleportTo(p:getTown():getTemplePosition())
			fresh(p, 100)
		end)
		at(288.5, "mana to half (the client's line is now 95%)", function(p)
			p:addMana(math.floor(p:getMaxMana() / 2) - p:getMana())
		end)
		at(295, "a royal paladin in the temple, full health and mana (spirit potions)", function(p)
			made.vocation = p:getVocation():getId()
			p:setVocation(7)
			fresh(p, 100)
			return p:getVocation():getId() == 7 and "vocation 7 (royal paladin)"
		end)
		at(298, "health 50% (heal slot 2: a great spirit potion below 60%)", function(p)
			made.spiritHealth = math.floor(p:getMaxHealth() / 2)
			setHealthPercent(p, 50)
		end)
		at(302, "a great spirit potion drunk for health", function(p)
			local drunk, health = used(p, 7642), p:getHealth()
			local text = string.format("great spirit potions drunk %d, health %d (was %d)", drunk, health, made.spiritHealth)
			if drunk >= 1 and health > made.spiritHealth then
				return text
			end
			return false, text
		end)
		at(302.5, "mana 10% (mana slot 1: a great spirit potion below 30%)", function(p)
			made.spiritDrunk = used(p, 7642)
			p:addMana(math.floor(p:getMaxMana() / 10) - p:getMana())
		end)
		at(305.5, "a great spirit potion drunk for mana", function(p)
			local drunk = used(p, 7642) - made.spiritDrunk
			local text = string.format("great spirit potions drunk for mana %d, mana %d/%d", drunk, p:getMana(), p:getMaxMana())
			if drunk >= 1 then
				return text
			end
			return false, text
		end)
		at(306.5, "a master sorcerer outside the temple with full mana (magic shield)", function(p)
			p:setVocation(5)
			quiet()
			p:teleportTo(SPOT)
			fresh(p, 100)
			return p:getVocation():getId() == 5 and "vocation 5 (master sorcerer)"
		end)
		at(313.5, "magic shield up; the character back as it was, the round's bag and items taken back", function(p)
			local shielded = p:getCondition(CONDITION_MANASHIELD) ~= nil
			p:removeCondition(CONDITION_MANASHIELD)
			p:setVocation(made.vocation or 8)
			p:teleportTo(p:getTown():getTemplePosition())
			fresh(p, 100)
			local bag = made.round2Bag
			if bag then
				bag:remove()
			end
			for id, before in pairs(made.round2Before or {}) do
				local extra = p:getItemCount(id) - before
				if extra > 0 then
					p:removeItem(id, extra)
				end
			end
			if shielded then
				return "shielded; back to vocation " .. (made.vocation or 8)
			end
			return false, "no magic shield"
		end)

		-- the attack key and the player alarm (D48 round 4): outside the temple, a tough rat east (attacked only while
		-- attacking is on), then Bot Tester 1 comes on screen
		at(324, "outside the temple (the attack key)", function(p)
			quiet()
			p:teleportTo(SPOT)
			fresh(p, 100)
		end)
		at(325.5, "a tough rat east", function(p)
			made.attackKeyRat = strongRat(east(1))
			return made.attackKeyRat ~= nil
		end)
		at(333.5, "the rat gone", function(p)
			quiet()
		end)
		at(335, "Bot Tester 1 comes on screen (the player alarm)", function(p)
			return friendTo(Position(SPOT.x + 3, SPOT.y, SPOT.z))
		end)
		at(337.5, "Bot Tester 1 home again; the character in the temple", function(p)
			friendHomeAgain()
			p:teleportTo(p:getTown():getTemplePosition())
			fresh(p, 100)
		end)

		-- (B2, the owner 2026-10-14: "have the helper switch to nearest target again when a monster moves off screen") a
		-- target that leaves the game window (15 x 11 squares) is dropped and the nearest monster on it attacked at once;
		-- the player's own Escape still pauses. Tough monsters (a kill would give experience); one taken off the window is
		-- move-locked there (Canary refuses every square to a move-locked creature, so it is locked after its teleport).
		-- Every step counted from B (the client's timeline uses the same B).
		local B = 346
		-- a free square near SPOT + (dx, dy) that is off the game window: 8 or more squares across or 6 or more up or down.
		-- known: one the client still knows (up to 8 west, 9 east, 6 north, 7 south; Canary's attack holds up to 11)
		local function squareNear(dx, dy, known)
			for r = 0, 2 do
				for ox = -r, r do
					for oy = -r, r do
						local x, y = dx + ox, dy + oy
						local q = Position(SPOT.x + x, SPOT.y + y, SPOT.z)
						local off = math.abs(x) >= 8 or math.abs(y) >= 6
						local inView = x >= -8 and x <= 9 and y >= -6 and y <= 7
						if off and (inView or not known) and walkable(q) and not Tile(q):hasFlag(TILESTATE_PROTECTIONZONE) then
							return q
						end
					end
				end
			end
			return nil
		end
		local function offWindow(monster, dx, dy)
			local q = monster and squareNear(dx, dy, true)
			if not q or not monster:teleportTo(q) then
				return false
			end
			monster:setMoveLocked(true)
			return true
		end
		local function freeMonster(m)
			if m and Creature(m:getId()) then
				m:setMoveLocked(false)
				m:remove()
			end
		end
		at(B, "outside the temple: a tough rat 2 squares east, a tough cave rat 5 east (both on the window)", function(p)
			quiet()
			p:teleportTo(SPOT)
			fresh(p, 100)
			made.offA = strongRat(east(2), "Rat")
			made.offB = strongRat(east(5), "Cave Rat")
			return made.offA ~= nil and made.offB ~= nil
		end)
		at(B + 4, "the rat, attacked, taken just off the window (8 squares east, still in the client's view) and held there", function(p)
			local targeted = p:getTarget() and p:getTarget():getId() == made.offA:getId()
			local moved = offWindow(made.offA, 8, 0)
			return targeted and moved and "the character was attacking it; now at " .. made.offA:getPosition().x - SPOT.x .. "," .. made.offA:getPosition().y - SPOT.y
		end)
		at(B + 7, "never the one off the window: the character attacks the cave rat", function(p)
			local target = p:getTarget()
			return target and target:getId() == made.offB:getId() and "target the cave rat"
		end)
		at(B + 13, "the cave rat hurt and taken off the window (6 squares south); a tough rat 3 squares east", function(p)
			local targeted = p:getTarget() and p:getTarget():getId() == made.offB:getId()
			made.offB:addHealth(-math.floor(made.offB:getHealth() / 2))
			local moved = offWindow(made.offB, 0, 6)
			made.offD = strongRat(east(3), "Rat")
			return targeted and moved and made.offD ~= nil and "it was the target; now hurt at " .. made.offB:getPosition().x - SPOT.x .. "," .. made.offB:getPosition().y - SPOT.y
		end)
		at(B + 15, "a hurt target off the window is dropped: the character attacks the new rat", function(p)
			local target = p:getTarget()
			return target and target:getId() == made.offD:getId() and "target the new rat"
		end)
		at(B + 16, "the rat taken out of the server's view (\"Target lost.\"); a tough wolf 2 squares west", function(p)
			made.offE = strongRat(Position(SPOT.x - 2, SPOT.y, SPOT.z), "Wolf")
			local q = squareNear(0, -14)
			local moved = q and made.offD:teleportTo(q)
			return moved and made.offE ~= nil and "the rat now 14 squares north"
		end)
		at(B + 18, "the character attacks the wolf", function(p)
			local target = p:getTarget()
			return target and target:getId() == made.offE:getId() and "target the wolf"
		end)
		at(B + 20, "the monsters gone; the character in the temple", function(p)
			for _, key in ipairs({ "offA", "offB", "offD", "offE" }) do
				freeMonster(made[key])
				made[key] = nil
			end
			quiet()
			p:teleportTo(p:getTown():getTemplePosition())
			fresh(p, 100)
		end)

		-- reconnect: kicked, the client logs in again; kicked after the time away (12 s), it does not. Every step
		-- counted from R (the client's timeline uses the same R)
		local R = 370
		-- containers the server opens again at login: a bag with 100 gold, which the client opens before the kick
		at(R + 0.5, "a bag with 100 gold in the backpack", function(p)
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			made.loginGold, made.loginPlatinum = p:getItemCount(3031), p:getItemCount(3035)
			local bag = backpack and backpack:addItem(2853, 1)
			return bag ~= nil and bag:addItem(3031, 100) ~= nil
		end)
		at(R + 4, "kicked (reconnect is on)", function(p)
			p:remove()
		end)
		at(R + 13.5, "login gold: the bag opened again at login, its 100 gold became 1 platinum", function(p)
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
		t.after(math.max(0, (start + R + 14) * 1000 - os.time() * 1000), function(t)
			t.check(bot() ~= nil, string.format("T+%d reconnect: the character is online again", R + 14))
		end)
		t.after(math.max(0, (start + R + 29) * 1000 - os.time() * 1000), function(t)
			local p = bot()
			if p then
				p:remove()
				t.log(string.format("T+%d kicked again (the client is away 12 s or more)", R + 29))
			end
		end)
		t.after(math.max(0, (start + R + 43) * 1000 - os.time() * 1000), function(t)
			t.check(bot() == nil, string.format("T+%d no reconnect after the time away: the character stays out", R + 43))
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
