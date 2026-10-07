-- The Phase Regalia: the support perks (deploy/quests/phase-regalia.md 7; test pr5_perks_support of 13): Endless
-- Quiver (10%: the shot that hits gets its arrow back, once a shot; a full stack in a container, as in a quiver,
-- gets a new one beside it), Ebb Tide (healing spells +10% on a target below half health; never a
-- potion, never in a PvP zone) and Low Tide's armed heal (doubled once). One real ranged hit through the engine
-- (doTargetCombatHealth from the bot in a stand-in ascendant leggings) gets its arrow back. The arrows stay in a bag of
-- the test's own, removed with them at the end (stacks merge: lesson of 2026-10-07). Needs 1 bot (run.ps1 -Bots 1 -Seconds 20 pr5_perks_support).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local r = PRT.begin(bot)
	PR.moonOverride = false
	local realPvp = PR.inPvpZone
	local ok, err = pcall(function()
		-- Ebb Tide
		local st = PRT.state(bot, { "ebbTide" })
		local function heal(value, origin, target)
			local d = PRT.damage(value, COMBAT_HEALING, origin or ORIGIN_SPELL)
			PR.onPlayerCombat(bot, st, target or bot, nil, d)
			return d.primary.value
		end
		bot:setHealth(math.floor(bot:getMaxHealth() * 0.40))
		t.check(heal(500) == 550, "Ebb Tide: a healing spell on a target below half health: 550")
		bot:setHealth(math.floor(bot:getMaxHealth() * 0.60))
		t.check(heal(500) == 500, "Ebb Tide: above half health: 500")
		bot:setHealth(math.floor(bot:getMaxHealth() * 0.40))
		t.check(heal(500, ORIGIN_NONE) == 500, "Ebb Tide: a heal that is no spell (a heal without an origin): 500")
		PR.potionAt = systemTime()
		t.check(heal(500) == 500, "Ebb Tide: a potion (marked by potions.lua): 500")
		PR.potionAt = -1
		PR.inPvpZone = function()
			return true
		end
		t.check(heal(500) == 500, "Ebb Tide: in a PvP zone: 500")
		PR.inPvpZone = realPvp
		-- Low Tide's armed heal
		st = PRT.state(bot, { "lowTide" })
		st.lowTideUntil = systemTime() + 4000
		t.check(heal(500) == 1000, "Low Tide armed: the next healing spell heals double (1,000)")
		t.check(heal(500) == 500, "Low Tide: used up by that heal")
		st.lowTideUntil = systemTime() - 1
		t.check(heal(500) == 500, "Low Tide: after its 4 seconds: 500")

		-- a potion heals with the spell origin too (doTargetCombatHealth without one): potions.lua marks its heal
		local file = io.open(CORE_DIRECTORY .. "/scripts/actions/items/potions.lua", "r")
		local text = file and file:read("*a") or ""
		if file then
			file:close()
		end
		local markAt = text:find("PhaseRegalia.potionAt = systemTime()", 1, true)
		local healAt = markAt and text:find("doTargetCombatHealth(player, target, COMBAT_HEALING, potion.health[1], potion.health[2]", markAt, true)
		local clearAt = healAt and text:find("PhaseRegalia.potionAt = -1", healAt, true)
		t.check(markAt and healAt and clearAt and clearAt - markAt < 400, "potions.lua marks its heal for the Phase Regalia (before and after the potion's doTargetCombatHealth)")
		-- the real path: a heal through the engine as the potion makes it, marked and not, on a wearer with Low Tide armed
		st = PRT.state(bot, { "ebbTide", "lowTide" })
		PR.wearers[botId] = st
		local function realHeal(asPotion)
			bot:setHealth(math.floor(bot:getMaxHealth() * 0.3))
			local before = bot:getHealth()
			if asPotion then
				PR.potionAt = systemTime()
			end
			doTargetCombatHealth(bot, bot, COMBAT_HEALING, 100, 100, CONST_ME_MAGIC_BLUE)
			PR.potionAt = -1
			return bot:getHealth() - before
		end
		st.lowTideUntil = systemTime() + 4000
		local gained = realHeal(true)
		t.check(gained >= 100 and gained < 115 and st.lowTideUntil > systemTime(), string.format("a potion's heal through the engine: no Ebb Tide, no Low Tide (+%d of 100; Low Tide still armed)", gained))
		gained = realHeal(false)
		t.check(gained >= 220 and gained < 240 and st.lowTideUntil == 0, string.format("the same heal as a spell: Ebb Tide and Low Tide (+%d: 100 x 1.1 x 2 = 220; Low Tide used up)", gained))
		PR.wearers[botId] = nil
		bot:addHealth(bot:getMaxHealth())

		-- Endless Quiver
		local removeAmmo = configManager.getBoolean(configKeys.REMOVE_WEAPON_AMMO)
		t.check(removeAmmo, "our config takes ammunition from the stack (removeWeaponAmmo = true)")
		local arrowId = ItemType("onyx arrow"):getId()
		t.check(arrowId > 0, "onyx arrows exist (" .. arrowId .. ")")
		-- the arrows go in a bag of their own in the backpack: stacks never merge with anything the bot carries, and
		-- removing the bag takes every one of them (onyx arrows are a paladin's: the knight bot cannot wear them in the
		-- ammo slot, CANNOTBEDRESSED; in a container they stand where a quiver's arrows stand)
		local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
		r.arrowId, r.arrowsBefore = arrowId, bot:getItemCount(arrowId)
		local bag = backpack and backpack:addItem(2853, 1) -- a bag (a container; the name "bag" also names other ids)
		t.check(bag ~= nil and bag:isContainer() and r.arrowsBefore == 0, "a bag of its own in the backpack, and no onyx arrows on the bot before (" .. r.arrowsBefore .. ")")
		r.bag = bag
		local arrows = bag:addItem(arrowId, 50)
		t.check(arrows ~= nil and arrows:getCount() == 50, "50 onyx arrows in the bag")
		st = PRT.state(bot, { "endlessQuiver" })
		PR.random = function()
			return 10
		end
		t.check(PR.quiverRefund(bot, st, arrows) and bag:getItemCountById(arrowId) == 51, "Endless Quiver (dice 10 of 100): one arrow put back (" .. bag:getItemCountById(arrowId) .. ")")
		t.check(not PR.quiverRefund(bot, st, arrows) and bag:getItemCountById(arrowId) == 51, "the same shot again (an area arrow's second creature): nothing")
		st.quiverAt = -1
		PR.random = function()
			return 11
		end
		t.check(not PR.quiverRefund(bot, st, arrows) and bag:getItemCountById(arrowId) == 51, "dice 11: nothing")
		-- a full stack in a container (as in a quiver): a new stack beside it
		arrows:transform(arrowId, 100)
		st.quiverAt = -1
		PR.random = function()
			return 1
		end
		t.check(PR.quiverRefund(bot, st, arrows) and bag:getItemCountById(arrowId) == 101 and bag:getSize() == 2, "a full stack: one more arrow beside it (" .. bag:getItemCountById(arrowId) .. " in " .. bag:getSize() .. " stacks)")
		-- a real ranged hit through the engine: the bot (a stand-in paladin's leggings) gets its arrow back
		PRT.vocation(r, 3)
		PRT.standIn(r, bot, CONST_SLOT_LEGS, "ascendant leggings", 3557)
		local wearer = PR.refresh(bot)
		t.check(wearer ~= nil and wearer.perks.endlessQuiver, "the stand-in leggings: Endless Quiver")
		local count = bag:getItemCountById(arrowId)
		PR.random = function()
			return 1
		end
		-- the critical case the review found: a ranged hit whose weapon is no ammunition (a spear, a star; here the bot's
		-- axe) never takes arrows from anywhere, not even with arrows in the ammo slot (a fake for the bot only, put back)
		local realGetSlotItem = Player.getSlotItem
		r.undo[#r.undo + 1] = PRT.fake(bot, "getSlotItem", function(self, slot)
			if slot == CONST_SLOT_AMMO then
				return arrows
			end
			return realGetSlotItem(self, slot)
		end)
		PRT.visit(r, bot, function(bot)
			local m = PRT.monster(r, "Demon", PRT.freeAround(bot:getPosition(), 1)[1])
			doTargetCombatHealth(bot, m, COMBAT_PHYSICALDAMAGE, -100, -100, CONST_ME_NONE, ORIGIN_RANGED)
		end)
		t.check(bag:getItemCountById(arrowId) == count, "a real ranged hit whose weapon is no ammunition (as a spear): no arrow appears (" .. count .. " -> " .. bag:getItemCountById(arrowId) .. ")")
		-- a scripted arrow's hit (diamond, burst, poison: the spell origin) inside PhaseRegalia.shoot: its own stack gets one
		local wearer2 = PR.wearers[botId]
		wearer2.quiverAt = -1
		PR.shooting = bot:getId()
		local d = PRT.damage(-100, COMBAT_PHYSICALDAMAGE, ORIGIN_SPELL)
		local monsterForShot
		PRT.visit(r, bot, function(bot)
			monsterForShot = PRT.monster(r, "Demon", PRT.freeAround(bot:getPosition(), 1)[1])
			PR.onPlayerCombat(bot, wearer2, monsterForShot, arrows, d)
		end)
		PR.shooting = nil
		t.check(bag:getItemCountById(arrowId) == count + 1, "a diamond arrow's shot (the spell origin, inside PhaseRegalia.shoot): one arrow put back on its own stack (" .. bag:getItemCountById(arrowId) .. ")")
		-- a spell (not a shot) with arrows in the quiver: nothing
		wearer2.quiverAt = -1
		PRT.visit(r, bot, function(bot)
			local m = PRT.monster(r, "Demon", PRT.freeAround(bot:getPosition(), 1)[1])
			PR.onPlayerCombat(bot, wearer2, m, arrows, PRT.damage(-100, COMBAT_PHYSICALDAMAGE, ORIGIN_SPELL))
		end)
		t.check(bag:getItemCountById(arrowId) == count + 1, "a spell with arrows in the quiver: no arrow (" .. bag:getItemCountById(arrowId) .. ")")
		-- the scripted arrows shoot through PhaseRegalia.shoot
		local scripts = 0
		for _, name in ipairs({ "diamond_arrow", "burst_arrow", "poison_arrow" }) do
			local fh = io.open(CORE_DIRECTORY .. "/scripts/weapons/scripts/" .. name .. ".lua", "r")
			local src = fh and fh:read("*a") or ""
			if fh then
				fh:close()
			end
			if src:find("return PhaseRegalia.shoot(player, combat, variant)", 1, true) then
				scripts = scripts + 1
			end
		end
		t.check(scripts == 3, "the diamond, burst and poison arrows shoot through PhaseRegalia.shoot (" .. scripts .. " of 3)")
	end)
	PR.inPvpZone = realPvp
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	if r.bag then
		pcall(function()
			r.bag:remove()
		end)
	end
	if r.arrowId then
		t.check(bot:getItemCount(r.arrowId) == r.arrowsBefore, "the test's bag and arrows are gone (" .. bot:getItemCount(r.arrowId) .. " onyx arrows, " .. r.arrowsBefore .. " before)")
	end
	local fixed = PRT.finish(bot, r)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	t.check(PR.wearers[botId] == nil and PR.inPvpZone == realPvp, "after the test: off the list, the fakes gone")
	t.done()
end
