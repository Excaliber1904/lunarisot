-- The Phase Regalia: a real bow shot (C4 step 4; the tracker row "Findings (C4 Phase Regalia chat)" (2); test pr12 of
-- deploy/quests/phase-regalia.md 13). "Regalia Tester", a throwaway level-300 royal paladin (made and removed by
-- deploy/tests/pr12_bow_shot.ps1), is logged in as a real game client (deploy/tests/pr_client.php) and does what a
-- player does: puts on the ascendant bow, a quiver of onyx arrows and the ascendant leggings by moving them from the
-- backpack (the engine's own wield checks: level 300 and the vocation; a knight's zenith helm is refused), then attacks
-- a creature held in place, so every shot is the engine's real one (Weapon::useWeapon, the arrow taken after the hit).
-- Proves: Long Light adds 5% to each hit from 5 or more squares and nothing from 3; Endless Quiver gives back the
-- arrow of a shot that hits (the dice forced: every hit refunded, the quiver loses only misses; the dice against: it
-- loses one an hit at least), only the shot's own arrow from the quiver. The creature never dies (its health raised),
-- the perks' dice are put back on every path. Start it with deploy/tests/pr12_bow_shot.ps1 (run.ps1 -Seconds 75 pr12_bow_shot).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

local NAME = "Regalia Tester"
local BACKPACK, QUIVER, ONYX = 2854, 35562, 7365
local BOW, LEGGINGS, HELM = 64021, 64005, 64000
local ORIGIN = Position(32312, 32122, 7) -- just outside the Thais temple (no protection zone)

local function scale(value, factor)
	if value < 0 then
		return -math.floor(-value * factor + 0.5)
	end
	return math.floor(value * factor + 0.5)
end

return function(t)
	local s = { hits = {}, refunds = 0 }
	local real = { combat = PR.onPlayerCombat, refund = PR.quiverRefund, random = PR.random }
	local finished = false
	local tester

	local function quiverCount()
		local q = tester and tester:getSlotItem(CONST_SLOT_RIGHT)
		if not q or q:getId() ~= QUIVER then
			return -1
		end
		local n = 0
		for _, item in ipairs(q:getItems(true)) do
			if item:getId() == ONYX then
				n = n + item:getCount()
			end
		end
		return n
	end

	local function cleanup()
		if finished then
			return
		end
		finished = true
		PR.onPlayerCombat, PR.quiverRefund, PR.random = real.combat, real.refund, real.random
		if s.rat and Monster(s.rat) then
			Monster(s.rat):remove()
		end
		local p = Player(NAME)
		if p then
			p:setTarget(nil)
			p:teleportTo(p:getTown():getTemplePosition())
		end
		t.log("put back: the perks' dice and hooks, the creature removed, the tester in the temple (the character is deleted by pr12_bow_shot.ps1)")
		pcall(PRT.send, NAME, "quit", {})
		t.done()
	end
	addEvent(function()
		if not finished then
			t.log("the fallback timer puts everything back")
			pcall(cleanup)
		end
	end, 70000)

	local function done(t, ok, why)
		if not ok then
			t.check(false, "the sequence ran to its end: " .. tostring(why))
		end
		cleanup()
	end

	local function slotPos(slot)
		return { tox = 65535, toy = slot, toz = 0 }
	end
	local function moveToSlot(itemId, slot)
		return function()
			local backpack = tester:getSlotItem(CONST_SLOT_BACKPACK)
			for index = 0, backpack:getSize() - 1 do
				local item = backpack:getItem(index)
				if item and item:getId() == itemId then
					local f = slotPos(slot)
					f.fromx, f.fromy, f.fromz, f.id, f.stack, f.count = 65535, 64, index, itemId, index, 1
					return f
				end
			end
			error("no item " .. itemId .. " in the backpack")
		end
	end

	-- a square for the tester and one for the creature, `distance` squares east or south, both free, in sight
	local function spot(distance)
		for dy = 0, 4 do
			for dx = 0, 4 do
				local stand = Position(ORIGIN.x + dx, ORIGIN.y + dy, ORIGIN.z)
				for _, d in ipairs({ { distance, 0 }, { 0, distance } }) do
					local target = Position(stand.x + d[1], stand.y + d[2], stand.z)
					local a, b = Tile(stand), Tile(target)
					if a and b and a:getGround() and b:getGround() and not a:hasProperty(CONST_PROP_BLOCKSOLID) and not b:hasProperty(CONST_PROP_BLOCKSOLID)
						and not a:getTopCreature() and not b:getTopCreature() and not a:hasFlag(TILESTATE_PROTECTIONZONE) and not b:hasFlag(TILESTATE_PROTECTIONZONE)
						and stand:isSightClear(target, true) then
						return stand, target
					end
				end
			end
		end
		return nil
	end

	local steps = {
		{ act = function(t)
			tester = assert(Player(NAME), NAME .. " is online")
			t.check(tester:getLevel() == PR.LEVEL and PR.baseVocation(tester) == 3, string.format("%s: level %d, a %s", NAME, tester:getLevel(), tester:getVocation():getName()))
			local backpack = tester:getSlotItem(CONST_SLOT_BACKPACK) or tester:addItem(BACKPACK, 1, false, 1, CONST_SLOT_BACKPACK)
			assert(backpack and backpack:isContainer(), "a backpack")
			local quiver = backpack:addItem(QUIVER, 1)
			quiver:addItem(ONYX, 100)
			backpack:addItem(HELM, 1)
			backpack:addItem(LEGGINGS, 1)
			backpack:addItem(BOW, 1)
			s.bpId = backpack:getId()
		end },
		{ client = NAME, op = "use", fields = function()
			return { x = 65535, y = CONST_SLOT_BACKPACK, z = 0, id = s.bpId, stack = 0, index = 0 }
		end },
		-- the engine's own wield checks, through the client's moves
		{ client = NAME, op = "move", fields = moveToSlot(BOW, CONST_SLOT_LEFT) },
		{ client = NAME, op = "move", fields = moveToSlot(QUIVER, CONST_SLOT_RIGHT) },
		{ client = NAME, op = "move", fields = moveToSlot(LEGGINGS, CONST_SLOT_LEGS) },
		{ client = NAME, op = "move", fields = moveToSlot(HELM, CONST_SLOT_HEAD), check = function(t, texts)
			local left, right, legs, head = tester:getSlotItem(CONST_SLOT_LEFT), tester:getSlotItem(CONST_SLOT_RIGHT), tester:getSlotItem(CONST_SLOT_LEGS), tester:getSlotItem(CONST_SLOT_HEAD)
			t.check(left and left:getId() == BOW and right and right:getId() == QUIVER and legs and legs:getId() == LEGGINGS, "a level-300 paladin puts on the ascendant bow, a quiver and the ascendant leggings (the engine's own checks)")
			t.check(not (head and head:getId() == HELM), "...but not a knight's zenith helm" .. (#texts > 0 and (" (\"" .. texts[#texts] .. "\")") or ""))
		end },
		{ wait = 300 },
		{ act = function(t)
			local st = PR.wearers[tester:getId()]
			t.check(st ~= nil and st.perks.longLight ~= nil and st.perks.endlessQuiver ~= nil, "the wearer list: Long Light (the bow) and Endless Quiver (the leggings)")
			-- the perks' calls of this tester recorded (the library's own code runs inside)
			PR.onPlayerCombat = function(player, st, target, item, damage)
				if player:getName() ~= NAME then
					return real.combat(player, st, target, item, damage)
				end
				local before = damage.primary.value
				real.combat(player, st, target, item, damage)
				s.hits[#s.hits + 1] = { origin = damage.origin, before = before, after = damage.primary.value, distance = player:getPosition():getDistance(target:getPosition()), item = item and item:getId() or 0, phase = s.phase }
			end
			PR.quiverRefund = function(player, st, item)
				local given = real.refund(player, st, item)
				if given and player:getName() == NAME then
					s.refunds = s.refunds + 1
				end
				return given
			end
			-- phase A: 5 squares away, every hit's arrow given back (the dice forced)
			local stand, target = spot(5)
			assert(stand, "a free spot with a creature 5 squares away in sight")
			tester:teleportTo(stand)
			local rat = PRT.monster({ monsters = {} }, "Rat", target)
			assert(rat, "a rat at " .. target.x .. "," .. target.y)
			rat:setMaxHealth(1000000)
			rat:addHealth(1000000)
			rat:setMoveLocked(true)
			s.rat = rat:getId()
			s.phase = "A"
			PR.random = function(n)
				return 1
			end
			s.arrowsA = quiverCount()
			t.check(s.arrowsA == 100 and tester:getPosition():getDistance(target) == 5, "the tester 5 squares from a rat held in place, 100 onyx arrows in the quiver")
		end },
		{ client = NAME, op = "modes", fields = { fight = 2, chase = 0, secure = 1 } }, -- stand still while attacking
		{ client = NAME, op = "attack", fields = function()
			return { creature = s.rat }
		end },
		{ wait = 12000 },
		{ act = function(t)
			local hitsA, longLight, wrong = 0, 0, {}
			for _, h in ipairs(s.hits) do
				if h.phase == "A" and h.origin == ORIGIN_RANGED then
					hitsA = hitsA + 1
					if h.after == scale(h.before, 1 + PR.PERKS.longLight.bonus[1] / 100) and h.item == ONYX then
						longLight = longLight + 1
					else
						wrong[#wrong + 1] = string.format("%d->%d at %d (item %d)", h.before, h.after, h.distance, h.item)
					end
				end
			end
			local lost = s.arrowsA - quiverCount()
			s.refundsA, s.hitsA = s.refunds, hitsA
			t.check(hitsA >= 3, string.format("the bow's real shots hit the rat %d times in 12 seconds (the shot's own arrow from the quiver)", hitsA))
			t.check(longLight == hitsA, string.format("Long Light: each hit from 5 squares 5%% stronger (%d of %d)%s", longLight, hitsA, #wrong > 0 and (": " .. table.concat(wrong, ", ")) or ""))
			t.check(s.refunds == hitsA and lost < hitsA, string.format("Endless Quiver, the dice forced: every hit's arrow given back (%d of %d), the quiver lost %d (the misses only)", s.refunds, hitsA, lost))
			-- phase B: the dice against: no arrow back
			s.phase = "B"
			PR.random = function(n)
				return n
			end
			s.arrowsB = quiverCount()
		end },
		{ wait = 8000 },
		{ act = function(t)
			local hitsB = 0
			for _, h in ipairs(s.hits) do
				if h.phase == "B" and h.origin == ORIGIN_RANGED then
					hitsB = hitsB + 1
				end
			end
			local lost = s.arrowsB - quiverCount()
			t.check(hitsB >= 1 and lost >= hitsB and s.refunds == s.refundsA, string.format("the dice against: no arrow back (%d hits, the quiver lost %d)", hitsB, lost))
			-- phase C: 3 squares away, no Long Light
			local rat = Monster(s.rat)
			local stand, target = spot(3)
			assert(stand and rat, "a spot with the rat 3 squares away")
			rat:setMoveLocked(false)
			rat:teleportTo(target)
			rat:setMoveLocked(true)
			tester:teleportTo(stand)
			s.phase = "C"
		end },
		{ client = NAME, op = "attack", fields = function()
			return { creature = s.rat }
		end },
		{ wait = 8000 },
		{ act = function(t)
			local hitsC, plain = 0, 0
			for _, h in ipairs(s.hits) do
				if h.phase == "C" and h.origin == ORIGIN_RANGED then
					hitsC = hitsC + 1
					plain = plain + ((h.after == h.before and h.distance < 5) and 1 or 0)
				end
			end
			t.check(hitsC >= 1 and plain == hitsC, string.format("from 3 squares: no Long Light (%d of %d hits unchanged)", plain, hitsC))
			t.check(Monster(s.rat) ~= nil, "the rat never died (its health raised)")
		end },
		{ client = NAME, op = "attack", fields = { creature = 0 } },
	}

	t.after(500, function(t)
		local tries = 0
		local function wait(t)
			if Player(NAME) then
				return PRT.sequence(t, steps, done, function()
					return finished
				end)
			end
			tries = tries + 1
			if tries > 30 then
				t.check(false, NAME .. " online (pr_client.php)")
				return cleanup()
			end
			t.after(500, wait)
		end
		wait(t)
	end)
end
