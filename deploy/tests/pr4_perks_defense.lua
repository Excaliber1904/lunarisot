-- The Phase Regalia: the defensive perks (deploy/quests/phase-regalia.md 7; test pr4_perks_defense of 13): Moonward,
-- Hunter's Calm, Starless Veil, Receding Wounds, Still Water and Undertow's cut on a creature's hit of 1,000
-- (PhaseRegalia.onHealthChange as the health event calls it); the last stands with the bot's real health: Last Light
-- heals 12% once every 2 minutes and its cooldown survives a relog, Starless Veil's 4 seconds, Low Tide armed, Deep
-- Reserve's new magic shield when a creature broke the old one (none without mana); a player or a player's summon
-- never counts; and one real creature hit through the engine (damage over time on a stand-in waning mantle) is 30%
-- lower. Creatures beside the bot only during one-tick visits; the rat that plays the attacker at home stands outside
-- the temple and cannot reach the bot. Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 pr4_perks_defense).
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
	local function taken(st, attacker, value, origin)
		PR.wearers[botId] = st
		local p = PR.onHealthChange(bot, attacker, value or -1000, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, origin or ORIGIN_MELEE)
		return math.abs(p)
	end
	local rat
	local function finish(t)
		local fixed = PRT.finish(Player("Bot Tester 1"), r)
		t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		t.done()
	end
	local function guard(t, fn)
		local ok, err = pcall(fn)
		if not ok then
			t.check(false, "no Lua error: " .. tostring(err))
			finish(t)
			return false
		end
		return true
	end

	local ok = guard(t, function()
		PRT.visit(r, bot, function(bot)
			local free = PRT.freeAround(bot:getPosition(), 6)
			t.check(#free >= 6, "six free squares around the bot outside the temple (" .. #free .. ")")
			-- creatures already standing beside that square (a wild one may wander there): counted first
			local here = bot:getPosition()
			local already = 0
			for _, c in ipairs(Game.getSpectators(here, false, false, 1, 1, 1, 1)) do
				if PR.isCreature(c) and here:getDistance(c:getPosition()) <= 1 then
					already = already + 1
				end
			end
			t.log("creatures already beside the square: " .. already)
			local function want(n)
				return 1000 - 10 * math.min(5, n + already)
			end
			local attacker = PRT.monster(r, "Demon", free[1])
			-- Moonward: 1% less per creature beside the wearer, at most 5%
			local st = PRT.state(bot, { "moonward" })
			local v = taken(st, attacker)
			t.check(v == want(1), string.format("Moonward: one more creature beside the bot: %d (want %d)", v, want(1)))
			PRT.monster(r, "Demon", free[2])
			PRT.monster(r, "Demon", free[3])
			st.adjacentAt = -1
			v = taken(st, attacker)
			t.check(v == want(3), string.format("Moonward: three more beside it: %d (want %d)", v, want(3)))
			for i = 4, 6 do
				PRT.monster(r, "Demon", free[i])
			end
			st.adjacentAt = -1
			v = taken(st, attacker)
			t.check(v == 950, string.format("Moonward: six more: %d (at most 5%%: 950)", v))

			-- Hunter's Calm: the first creature hit after 3 s without being hit is 30% weaker
			st = PRT.state(bot, { "huntersCalm" })
			st.lastTaken = systemTime() - 3001
			t.check(taken(st, attacker) == 700, "Hunter's Calm: after 3 quiet seconds: 700")
			t.check(taken(st, attacker) == 1000, "Hunter's Calm: the next hit: 1,000")
			st.lastTaken = systemTime() - 3001
			t.check(taken(st, attacker, -1000, ORIGIN_CONDITION) == 1000, "Hunter's Calm: a damage-over-time tick is no hit: no cut")
			t.check(taken(st, attacker) == 700, "...and it does not start the quiet time again: the next real hit 700")

			-- Starless Veil (its window): 20% less
			st = PRT.state(bot, { "starlessVeil" })
			st.veilUntil = systemTime() + 4000
			t.check(taken(st, attacker) == 800, "Starless Veil's 4 seconds: 800")
			st.veilUntil = systemTime() - 1
			t.check(taken(st, attacker) == 1000, "after them: 1,000")

			-- Receding Wounds: damage over time 30% lower
			st = PRT.state(bot, { "recedingWounds" })
			t.check(taken(st, attacker, -1000, ORIGIN_CONDITION) == 700, "Receding Wounds: damage over time: 700")
			t.check(taken(st, attacker, -1000, ORIGIN_MELEE) == 1000, "Receding Wounds: a direct hit: 1,000")
			t.check(taken(st, nil, -1000, ORIGIN_CONDITION) == 700, "Receding Wounds: damage over time whose creature is gone: 700")

			-- Still Water: 5% less after 2 s without moving
			st = PRT.state(bot, { "stillWater" })
			st.movedAt = systemTime() - 2001
			t.check(taken(st, attacker) == 950, "Still Water: 2 seconds still: 950")
			PR.onWalk(bot, st)
			t.check(taken(st, attacker) == 1000, "Still Water: after a step: 1,000")
			-- moved without a step (a push, a teleport): still only from that hit on
			st.movedAt = systemTime() - 5000
			st.stillPos = Position(bot:getPosition().x + 1, bot:getPosition().y, bot:getPosition().z)
			st.stillCheckAt = systemTime() - 1000
			t.check(taken(st, attacker) == 1000, "Still Water: pushed since the last hit (no step): 1,000")
			st.movedAt = systemTime() - 2001
			t.check(taken(st, attacker) == 950, "...standing where the push left it, 2 seconds later: 950")

			-- Undertow: the marked creature deals 5% less
			st = PRT.state(bot, { "undertow" })
			st.undertow[attacker:getId()] = systemTime() + 3000
			t.check(taken(st, attacker) == 950, "Undertow: the creature the rod marked: 950")
			local other = Monster(r.monsters[2])
			t.check(taken(st, other) == 1000, "Undertow: another creature: 1,000")

			-- together they multiply: Moonward (6 beside: 5%), Still Water 5%, Hunter's Calm 30%
			st = PRT.state(bot, { "moonward", "stillWater", "huntersCalm" })
			st.movedAt = systemTime() - 2001
			st.lastTaken = systemTime() - 3001
			t.check(taken(st, attacker) == 632, "three perks together multiply: 1,000 x 0.95 x 0.95 x 0.70 = 632")

			-- creatures only
			st = PRT.state(bot, { "stillWater", "huntersCalm", "recedingWounds" })
			st.movedAt = systemTime() - 2001
			st.lastTaken = systemTime() - 3001
			t.check(taken(st, t.player, -1000, ORIGIN_CONDITION) == 1000, "a player's hit (damage over time too): unchanged")
			local summon = PRT.monster(r, "Rat", free[6]) or PRT.monster(r, "Rat", PRT.freeAround(bot:getPosition(), 1)[1])
			if summon then
				summon:setMaster(bot)
				t.check(taken(st, summon) == 1000, "a player's summon: unchanged")
			else
				t.check(false, "a rat for the summon check")
			end

			-- a real creature hit through the engine: damage over time on a stand-in waning mantle (druid)
			PRT.vocation(r, 2)
			PRT.standIn(r, bot, CONST_SLOT_ARMOR, "waning mantle", 3357)
			local wearer = PR.refresh(bot)
			t.check(wearer ~= nil and wearer.perks.recedingWounds and wearer.healthEvent, "the stand-in mantle: Receding Wounds and the health event")
			local hp = bot:getHealth()
			doTargetCombatHealth(attacker, bot, COMBAT_EARTHDAMAGE, -200, -200, CONST_ME_NONE, ORIGIN_CONDITION)
			local withPerk = hp - bot:getHealth()
			bot:addHealth(bot:getMaxHealth())
			wearer.perks.recedingWounds = nil
			hp = bot:getHealth()
			doTargetCombatHealth(attacker, bot, COMBAT_EARTHDAMAGE, -200, -200, CONST_ME_NONE, ORIGIN_CONDITION)
			local without = hp - bot:getHealth()
			t.check(without > 0 and math.abs(withPerk - math.floor(without * 0.7 + 0.5)) <= 1, string.format("a real damage-over-time hit through the engine: %d with the mantle, %d without (30%% lower)", withPerk, without))
			PR.baseVocation = r.real.baseVocation
			PR.removeStandIns()
			PR.refresh(bot)
		end)
		-- the attacker at home: a rat outside the temple (it cannot reach the bot)
		rat = PRT.monster(r, "Rat", PRT.OUTSIDE)
		t.check(rat ~= nil, "a rat outside the temple plays the attacker")
		-- Last Light: below 25% after a creature's hit: 12% of the maximum health, once every 2 minutes
		PRT.standIn(r, bot, CONST_SLOT_ARMOR, "zenith plate", 3357)
		local st = PR.refresh(bot)
		t.check(st ~= nil and st.perks.lastLight, "the stand-in plate: Last Light")
		local max = bot:getMaxHealth()
		bot:setHealth(math.floor(max * 0.30))
		local after = bot:getHealth() - 100
		PR.onHealthChange(bot, rat, -100, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
		t.check(st.lowPending, "a hit that leaves the bot below 25%: a check queued for the next tick")
		bot:setHealth(after) -- the engine applies the hit after the event
		r.lastLight = { before = after, heal = math.floor(max * 12 / 100) }
	end)
	if not ok then
		return
	end
	t.after(200, function(t)
		local bot = Player("Bot Tester 1")
		if not guard(t, function()
			local st = PR.wearers[botId]
			-- (natural regeneration may add a few points meanwhile)
			local gained = bot:getHealth() - r.lastLight.before
			t.check(gained >= r.lastLight.heal and gained <= r.lastLight.heal + 30, string.format("Last Light: healed %d (12%% of %d): %d -> %d", r.lastLight.heal, bot:getMaxHealth(), r.lastLight.before, bot:getHealth()))
			local readyAt = tonumber(bot:kv():scoped(PR.KV_SCOPE):get("cd-lastLight")) or 0
			t.check(readyAt >= os.time() + 118 and readyAt <= os.time() + 121, "its cooldown: ready again in 2 minutes (" .. (readyAt - os.time()) .. " s, in the player's KV)")
			-- a relog keeps it
			PR.onLogout(bot)
			st = PR.refresh(bot)
			bot:setHealth(math.floor(bot:getMaxHealth() * 0.20))
			r.lastLight.before = bot:getHealth()
			PR.onHealthChange(bot, rat, -10, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
			-- Starless Veil (sorcerer): the robe's 4 seconds; Low Tide (druid) armed; checked on the next tick
		end) then
			return
		end
		t.after(200, function(t)
			local bot = Player("Bot Tester 1")
			if not guard(t, function()
				t.check(bot:getHealth() - r.lastLight.before < r.lastLight.heal, "after a relog, within the cooldown: no heal (" .. r.lastLight.before .. " -> " .. bot:getHealth() .. ")")
				bot:kv():scoped(PR.KV_SCOPE):set("cd-lastLight", os.time() - 1)
				-- Starless Veil: a sorcerer in a stand-in moonless robe
				PR.removeStandIns()
				PRT.vocation(r, 1)
				PRT.standIn(r, bot, CONST_SLOT_ARMOR, "moonless robe", 3357)
				PRT.standIn(r, bot, CONST_SLOT_LEGS, "moonless leggings", 3557)
				local st = PR.refresh(bot)
				t.check(st ~= nil and st.perks.starlessVeil and st.perks.deepReserve, "a sorcerer's stand-in robe and leggings: Starless Veil and Deep Reserve")
				bot:setHealth(math.floor(bot:getMaxHealth() * 0.20))
				PR.onHealthChange(bot, rat, -10, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
				-- Deep Reserve: a magic shield the next creature hit breaks
				local shield = Condition(CONDITION_MANASHIELD)
				shield:setParameter(CONDITION_PARAM_TICKS, 60000)
				shield:setParameter(CONDITION_PARAM_MANASHIELD, 50)
				bot:addCondition(shield)
				if bot:getMana() < 10 then
					bot:addMana(50)
				end
				st.shieldPending = false
				PR.onHealthChange(bot, rat, -100, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
				t.check(st.shieldPending, "a creature hits the shielded sorcerer: a check queued")
				bot:removeCondition(CONDITION_MANASHIELD) -- the hit broke it
			end) then
				return
			end
			t.after(200, function(t)
				local bot = Player("Bot Tester 1")
				if not guard(t, function()
					local st = PR.wearers[botId]
					t.check(st and st.veilUntil > systemTime() and st.veilUntil <= systemTime() + 4000, "Starless Veil: below 30% after a creature's hit: 20% less for 4 seconds")
					t.check(taken(st, rat) == 800, "...a hit meanwhile: 800")
					t.check(bot:getCondition(CONDITION_MANASHIELD) ~= nil, "Deep Reserve: the broken shield is back")
					local want = math.max(1, math.floor(bot:getMaxMana() * 10 / 100))
					t.log(string.format("Deep Reserve: a new shield of %d (10%% of %d mana)", want, bot:getMaxMana()))
					local readyAt = tonumber(bot:kv():scoped(PR.KV_SCOPE):get("cd-deepReserve")) or 0
					t.check(readyAt >= os.time() + 118 and readyAt <= os.time() + 121, "Deep Reserve's cooldown: 2 minutes")
					-- no mana: no refill (after the cooldown)
					bot:kv():scoped(PR.KV_SCOPE):set("cd-deepReserve", os.time() - 1)
					bot:addMana(-bot:getMana())
					st.shieldPending = false
					PR.onHealthChange(bot, rat, -100, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
					bot:removeCondition(CONDITION_MANASHIELD)
				end) then
					return
				end
				t.after(200, function(t)
					local bot = Player("Bot Tester 1")
					if not guard(t, function()
						t.check(bot:getCondition(CONDITION_MANASHIELD) == nil, "Deep Reserve without mana: no shield")
						-- Low Tide: a druid in a stand-in waning sarong
						PR.removeStandIns()
						PRT.vocation(r, 2)
						PRT.standIn(r, bot, CONST_SLOT_LEGS, "waning sarong", 3557)
						local wearer = PR.refresh(bot)
						t.check(wearer ~= nil and wearer.perks.lowTide and not wearer.perks.deepReserve, "a druid's stand-in sarong: Low Tide")
						bot:setHealth(math.floor(bot:getMaxHealth() * 0.20))
						PR.onHealthChange(bot, rat, -10, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
					end) then
						return
					end
					t.after(200, function(t)
					local bot = Player("Bot Tester 1")
					guard(t, function()
						local st = PR.wearers[botId]
						t.check(st and st.lowTideUntil > systemTime() and st.lowTideUntil <= systemTime() + 4000, "Low Tide: armed for 4 seconds (the doubled heal: pr5)")
						local readyAt = tonumber(bot:kv():scoped(PR.KV_SCOPE):get("cd-lowTide")) or 0
						t.check(readyAt >= os.time() + 118, "Low Tide's cooldown: 2 minutes")
						-- a player's hit never arms a last stand
						bot:kv():scoped(PR.KV_SCOPE):set("cd-lowTide", os.time() - 1)
						st.lowTideUntil, st.lowPending = 0, false
						PR.onHealthChange(bot, t.player, -10, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
						t.check(not st.lowPending, "a player's hit: no last stand")
					end)
					finish(t)
					end)
				end)
			end)
		end)
	end)
end
