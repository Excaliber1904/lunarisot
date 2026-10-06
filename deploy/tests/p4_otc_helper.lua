-- Phase 4 feasibility helper: runs on the server while OTClient (deploy/ltc/feasibility, same timeline) plays
-- "Bot Tester 9". It waits for that character to log in, then does what a client can't ask for by itself: opens the
-- forge, the market, the imbuing window, a house guest list and LunarisOT's welcome window (a modal window), puts the
-- character next to a shop NPC and next to Orion, outside the temple with "Bot Tester 1" and a rat, sets up the Lunaris
-- Client helpers' cases (half health, no mana + potions, a ring to put on) and finally kills it (with all blessings) for
-- the death window. Started by deploy/ltc/feasibility/run.ps1 (-Bots 1, a long -Seconds).
local NAME = "Bot Tester 9"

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

return function(t)
	local start
	local function bot()
		return Player(NAME)
	end
	local function at(seconds, label, fn)
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), function(t)
			local p = bot()
			if not p then
				t.log(string.format("T+%d %s: %s is not online", seconds, label, NAME))
				return
			end
			local ok, err = pcall(fn, p)
			t.check(ok and err ~= false, string.format("T+%d %s%s", seconds, label, ok and "" or (": " .. tostring(err))))
		end)
	end

	local function schedule()
		-- the forge step (feasibility.lua "forge"): 60 dust, so the window's Convert Dust makes 3 slivers at 63; checked at
		-- 65, then the slivers go and the dust is put back
		local dustBefore, sliversBefore
		at(59, "60 dust for the forge step", function(p)
			dustBefore = p:getForgeDusts()
			sliversBefore = p:getItemCount(37109)
			p:setForgeDusts(60)
		end)
		at(61, "opened the forge", function(p)
			p:openForge()
		end)
		at(65, "the forge window's Convert Dust made 3 slivers", function(p)
			local made = p:getItemCount(37109) - (sliversBefore or 0)
			local dust = p:getForgeDusts()
			if made > 0 then
				p:removeItem(37109, made)
			end
			if dustBefore then
				p:setForgeDusts(dustBefore)
			end
			t.log(string.format("forge: %d slivers made, dust %d (slivers taken out, dust put back to %s)", made, dust, tostring(dustBefore)))
			return made == 3 and dust == 0
		end)
		-- the client makes one buy offer of 19 pieces at 1 gold at 144 (feasibility.lua "market_offer", upstream fix #1816):
		-- 1,000 gold in the bank for it, then the offer is looked up, removed and the bank balance put back
		local bankBefore
		at(139, "opened the market", function(p)
			bankBefore = p:getBankBalance()
			p:setBankBalance(bankBefore + 1000)
			-- the market opens for the depot last used (getDepotChest sets it, as opening a locker does)
			p:getDepotChest(1, true)
			p:openMarket()
		end)
		at(147, "the client's buy offer is in the market with 19 pieces at 1 gold", function(p)
			local amount, price, id
			local result = db.storeQuery("SELECT `id`, `amount`, `price` FROM `market_offers` WHERE `player_id` = " .. p:getGuid() .. " AND `sale` = 0 ORDER BY `id` DESC LIMIT 1")
			if result then
				id, amount, price = Result.getNumber(result, "id"), Result.getNumber(result, "amount"), Result.getNumber(result, "price")
				Result.free(result)
				db.query("DELETE FROM `market_offers` WHERE `id` = " .. id)
			end
			if bankBefore then
				p:setBankBalance(bankBefore)
			end
			t.log(string.format("market offer: %s pieces at %s gold (removed; bank balance put back to %s)", tostring(amount), tostring(price), tostring(bankBefore)))
			return amount == 19 and price == 1
		end)
		at(151, "opened the imbuing window", function(p)
			p:openImbuementWindow()
		end)
		at(157, "sent a house guest list", function(p)
			local house = Game.getHouses()[1]
			p:sendHouseWindow(house, GUEST_LIST)
		end)
		at(163, "showed the welcome window", function(p)
			TibiaOTWelcome.window(p):sendToPlayer(p)
		end)
		at(166, "next to a shop NPC", function(p)
			for _, name in ipairs({ "Gorn", "Sam", "Frodo", "Tom" }) do
				local npc = Npc(name)
				local pos = npc and freeNextTo(npc:getPosition())
				if pos then
					p:teleportTo(pos)
					t.log("next to " .. name .. " at " .. pos.x .. "," .. pos.y .. "," .. pos.z)
					return true
				end
			end
			return false
		end)
		at(178, "next to Orion", function(p)
			local npc = Npc("Orion")
			local pos = npc and freeNextTo(npc:getPosition())
			if not pos then
				return false
			end
			p:teleportTo(pos)
		end)
		-- Bot Tester 1 is moved first and never onto the character's square: on our Optional PvP world a player who is not
		-- the first creature on its square could cast no spell at all before the engine's i08 (2026-10-05; since then only
		-- attack spells and the like are refused there, as Tibia: deploy/tests/a1_spell_stack.lua); in 2 of 4 runs the
		-- character's heals and haste were refused from here on
		local here = Position(32312, 32122, 7)
		local function firstOnSquare(p)
			local tile = Tile(p:getPosition())
			local bottom = tile and tile:getBottomCreature()
			return bottom ~= nil and bottom:getId() == p:getId(), bottom and bottom:getName() or "nobody"
		end
		local friendHome
		at(190, "outside the temple with Bot Tester 1 and a rat", function(p)
			local friend = Player("Bot Tester 1")
			local spot = freeNextTo(Position(here.x + 2, here.y, here.z))
			if friend and spot then
				friendHome = friend:getPosition()
				friend:teleportTo(spot)
			end
			p:teleportTo(here)
			local first, bottom = firstOnSquare(p)
			t.check(first, "T+190 the character is the first creature on its square (" .. bottom .. ")")
			local ratSpot = freeNextTo(Position(here.x - 1, here.y, here.z))
			t.check(not Tile(here):hasFlag(TILESTATE_PROTECTIONZONE), "T+190 the spot is outside a protection zone (the helpers' haste needs that)")
			return ratSpot ~= nil and Game.createMonster("Rat", ratSpot, false, true) ~= nil
		end)
		at(197, "took half the health (for the helpers' heal)", function(p)
			local first, bottom = firstOnSquare(p)
			t.check(first, "T+197 the character is still the first creature on its square (" .. bottom .. ")")
			p:addHealth(-math.floor(p:getHealth() / 2))
		end)
		-- each helper case is set up a few seconds before the client turns that helper on (heal 200, haste 206, mana 212,
		-- ring 218), so a second of difference between the two timelines doesn't matter
		at(211, "emptied the mana and gave 3 mana potions (for the helpers' mana)", function(p)
			p:addMana(-p:getMana())
			return p:addItem(268, 3) ~= nil
		end)
		at(217, "took off the ring and gave a life ring (for the helpers' ring)", function(p)
			local worn = p:getSlotItem(CONST_SLOT_RING)
			if worn then
				worn:remove()
			end
			return p:addItem(3052, 1) ~= nil
		end)
		at(226, "killed (all blessings first)", function(p)
			for id = 1, 8 do
				if not p:hasBlessing(id) then
					p:addBlessing(id, 1)
				end
			end
			doTargetCombatHealth(0, p, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_NONE)
		end)
		t.after(math.max(0, (start + 238) * 1000 - os.time() * 1000), function(t)
			t.check(bot() == nil, "after the death " .. NAME .. " is out of the game")
			-- Bot Tester 1 back where it was, without the rat or the wolves that came to it: left outside, it stayed in fight
			-- after its bot logged off and could have died (2026-10-02)
			local friend = Player("Bot Tester 1")
			if friend and friendHome then
				for _, creature in ipairs(Game.getSpectators(friend:getPosition(), false, false, 3, 3, 3, 3)) do
					if creature:isMonster() then
						creature:remove()
					end
				end
				friend:teleportTo(friendHome)
				friend:removeCondition(CONDITION_INFIGHT)
				friend:addHealth(friend:getMaxHealth() - friend:getHealth())
				t.log("Bot Tester 1 back at " .. friendHome.x .. "," .. friendHome.y .. "," .. friendHome.z)
			end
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
	wait(t)
end
