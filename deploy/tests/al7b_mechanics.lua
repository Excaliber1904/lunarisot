-- The Almanac of the Dark Orders, the fight in the binding circle (design 3.10, 5.9, 8.5, 8.6; test al7b_mechanics of
-- section 11) with a created Antirra (Almanac.bossStart, as the lever calls it) and Bot Tester 1 outside the circle
-- except in one-tick visits: her start line; the four mirrors lit with their action ids; the damage she receives by lit
-- mirrors (4 lit: 40% of it; 3: 55%; 0: all; healing untouched); a lit mirror used through the real handler (its
-- Action) without the ring, with the ring not blessed, with the blessed ring (clouded until her next relight: the
-- cracked sprite, its aid and look text; the bound werehyaena within 2 squares freed and removed, the far one not;
-- "Ungrateful animal!"), again within 20 seconds, on a clouded mirror; a killed bound werehyaena counted; the healing
-- only with three lit; the relight every 30 seconds with her line; the bound pack at 80/60/40/20% from the kennels
-- (two each, three under the full moon) and the waning at half health; Moon's Mark (the red warning to a player in the
-- circle, none for a paralysed one; the burst three seconds later on a square the bot left: nothing; the burst on the
-- bot's square: 600-900, two squares away: nothing); the full moon's numbers; her death events (BossLever's 60 seconds
-- to leave, ours: the kill credited to the bot in the circle, stage 10, the pack gone, the mirrors lit, her last
-- words). Antirra is removed after. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 al7b_mechanics).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE
local GAP = 1000
local NAME = A.BOSS.name
local RING = A.ITEM.LION_RING

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	if not t.check(bot:getSlotItem(CONST_SLOT_RING) == nil, "the bot's ring slot is free (the test wears a lion ring there)") then
		return t.done()
	end
	if not t.check(A.fight == nil and #A.circlePlayers() == 0, "no fight in the circle now") then
		return t.done()
	end
	local lever = BossLever[NAME:lower()]
	local botId = bot:getId()
	local home = bot:getPosition()
	local record = AL.begin(bot)
	local rings = AL.AFT.snapshot(bot, { RING })
	local messages = AL.captureMessages(bot)
	local handlers = AL.handlers(t, "data-otservbr-global/scripts/quests/almanac/almanac_items.lua")
	local deathHandler
	for _, object in ipairs(t.capture("data/scripts/creaturescripts/monster/boss_lever_death.lua")) do
		if object.kind == "CreatureEvent" and object.onDeath then
			deathHandler = object
		end
	end
	local kvBefore = { kills = A.kv(bot):get("kills"), full = A.kv(bot):get("fullmoon-kills") }
	local realFull = A.isFullMoon
	A.isFullMoon = function()
		return false
	end
	-- what Antirra says
	local said = {}
	local realSay = rawget(Creature, "say")
	rawset(Creature, "say", function(self, text, ...)
		if self:getName() == NAME then
			said[#said + 1] = text
		end
		return realSay(self, text, ...)
	end)
	local function hasSaid(text)
		for _, s in ipairs(said) do
			if s == text then
				return true
			end
		end
		return false
	end
	local function has(text)
		for _, m in ipairs(messages.messages) do
			if m == text then
				return true
			end
		end
		return false
	end
	local function useMirror(b, index)
		messages.clear()
		local item = A.circleMirror(index)
		return handlers[A.AID.CIRCLE_MIRROR_FIRST + index - 1].onUse(b, item, item:getPosition(), nil, item:getPosition(), false)
	end
	local function boss()
		local f = A.fight
		return f and Monster(f.bossId)
	end
	local function setHealthPercent(m, percent)
		local want = math.floor(m:getMaxHealth() * percent / 100)
		m:addHealth(want - m:getHealth(), COMBAT_PHYSICALDAMAGE)
	end
	-- (Game.getSpectators with a small range can hand back creatures further away, a wider cached set: the distance is
	-- checked here)
	local function boundNear(pos, range)
		local list = {}
		for _, c in ipairs(Game.getSpectators(pos, false, false, range, range, range, range)) do
			local p = c:getPosition()
			if c:isMonster() and c:getName() == "Bound Werehyaena" and p.z == pos.z and math.abs(p.x - pos.x) <= range and math.abs(p.y - pos.y) <= range then
				list[#list + 1] = c
			end
		end
		return list
	end
	local near, far, markPos, healthBeforeMark

	local steps = {
		function(t, b)
			local aids = {}
			for i = 1, 4 do
				local m = A.circleMirror(i)
				aids[i] = m and m:getActionId() or 0
			end
			t.check(aids[1] == 41115 and aids[2] == 41116 and aids[3] == 41117 and aids[4] == 41118, "the circle's four mirrors carry aids 41115-41118 in the order of POS.circleMirrors (" .. table.concat(aids, ",") .. ")")
			t.check(A.bossStart() == true, "Almanac.bossStart creates her (the lever's createFunction)")
			local m = boss()
			t.check(m ~= nil and m:getName() == NAME and m:getMaxHealth() == 170000 and A.litMirrors() == 4 and not A.fight.full, "Antirra (170,000 health) on the mosaic, four mirrors lit, not the full moon")
			-- the damage she receives
			local p, pt, s = A.onBossHealthChange(m, nil, -1000, COMBAT_PHYSICALDAMAGE, -100, COMBAT_ICEDAMAGE, ORIGIN_MELEE)
			t.check(p == -400 and pt == COMBAT_PHYSICALDAMAGE and s == -40, string.format("four lit mirrors: 1,000 + 100 damage become %d + %d (40%%)", p, s))
			local h = A.onBossHealthChange(m, nil, 1000, COMBAT_HEALING, 0, COMBAT_NONE, ORIGIN_NONE)
			t.check(h == 1000, "healing untouched")
			-- the ring and the mirrors: two bound werehyaenas, one near mirror 1 and one far
			A.setStage(b, S.BINDING)
			local mirror1 = A.POS.circleMirrors[1]
			near = Game.createMonster(A.BOSS.bound, Position(mirror1.x, mirror1.y + 2, mirror1.z), false, true)
			far = Game.createMonster(A.BOSS.bound, Position(33058, 33108, 12), false, true)
			for _, add in ipairs({ near, far }) do
				if add then
					add:registerEvent("AlmanacBoundDeath")
					A.fight.adds[add:getId()] = true
					A.fight.called = A.fight.called + 1
				end
			end
			t.check(near ~= nil and far ~= nil, "two bound werehyaenas: one two squares from mirror 1, one far from every mirror")
			-- no ring
			local r = useMirror(b, 1)
			t.check(r == true and has(A.MSG.MIRROR_BARE) and A.litMirrors() == 4, "without the ring: \"The moonlight pours out of the glass. Your bare hands can do nothing against it.\"")
			-- the ring, not blessed
			b:addItem(RING, 1, false, 1, CONST_SLOT_RING)
			b:setStorageValue(A.STORAGE.Ring, -1)
			useMirror(b, 1)
			t.check(has(A.MSG.RING_COLD) and A.litMirrors() == 4, "the ring not blessed: \"Your lion ring stays cold.\"")
			-- blessed
			b:setStorageValue(A.STORAGE.Ring, 1)
			local nearId, farId = near:getId(), far:getId()
			useMirror(b, 1)
			local item = A.circleMirror(1)
			local text = item and item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
			t.check(has(A.MSG.MIRROR_CLOUDS) and item:getId() == 8754 and item:getActionId() == 41115 and text == A.LOOK.circleMirrorClouded and A.litMirrors() == 3,
				"the blessed ring: \"Sunlight flares in your lion ring. The mirror clouds over.\", the cracked mirror (8754) keeps aid 41115 and reads \"Its glass is clouded...\"")
			t.check(Monster(nearId) == nil and Monster(farId) ~= nil and has(A.MSG.BOUND_FREED) and A.fight.freed == 1, "the bound werehyaena near it shakes off the binding (removed, one line), the far one stays")
			p = A.onBossHealthChange(m, nil, -1000, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
			t.check(p == -550, "three lit mirrors: 1,000 damage become " .. p .. " (55%)")
			-- again within 20 seconds, and the clouded one
			useMirror(b, 2)
			t.check(has(A.MSG.RING_COOL) and A.litMirrors() == 3, "another mirror at once: \"Your lion ring is still cool. Wait a moment.\"")
			useMirror(b, 1)
			t.check(has(A.MSG.MIRROR_CLOUDED), "the clouded mirror: \"The glass is already clouded.\"")
			-- the far one is killed: its death event, without a real death (a monster that dies with no player's hit
			-- credits the player it targets, Monster::death, and that player's weapon gains proficiency: the bot's here)
			local events = {}
			for _, name in ipairs(far:getEvents(CREATURE_EVENT_DEATH) or {}) do
				events[name:lower()] = true
			end
			t.check(events["almanacbounddeath"] == true, "a bound werehyaena carries its death event (AlmanacBoundDeath)")
			A.onBoundDeath(far)
			far:remove()
		end,
		function(t, b)
			local f = A.fight
			t.check(hasSaid(A.BOSS_SAYS.start), "her start line: \"You have walked my road, reader. Now walk my circle.\"")
			t.check(hasSaid(A.BOSS_SAYS.freed), "a freed werehyaena: \"Ungrateful animal!\"")
			t.check(f.killed == 1 and not A.leashKept(f), "a killed bound werehyaena is counted (no \"Off the Leash\" now)")
			-- the ring again after 20 seconds, on all three
			for i = 2, 4 do
				f.ring[b:getGuid()] = os.time() - A.FIGHT.ringEvery
				useMirror(b, i)
			end
			local m = boss()
			local p = A.onBossHealthChange(m, nil, -1000, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, ORIGIN_MELEE)
			t.check(A.litMirrors() == 0 and p == -1000, "all four clouded (the ring every 20 seconds): the full 1,000 damage")
			-- no healing below three lit; the relight
			setHealthPercent(m, 90)
			local before = m:getHealth()
			f.healAt = os.time() - A.FIGHT.healEvery
			A.onBossThink(m, 1000)
			t.check(m:getHealth() == before, "no mirror lit: no healing")
			f.relightAt = os.time() - A.FIGHT.relightEvery
			A.onBossThink(m, 1000)
			t.check(A.litMirrors() == 4 and hasSaid(A.BOSS_SAYS.relight), "30 seconds: all four lit again, \"Rise again, little moons.\"")
			f.healAt = os.time() - A.FIGHT.healEvery
			before = m:getHealth()
			A.onBossThink(m, 1000)
			local healed = m:getHealth() - before
			t.check(healed >= A.FIGHT.heal[1] and healed <= A.FIGHT.heal[2], "four lit: she heals " .. healed .. " (1,500-2,500 every 10 seconds)")
		end,
		function(t, b)
			-- the bound pack and the waning
			local f = A.fight
			local m = boss()
			local calledBefore = f.called
			said = {}
			setHealthPercent(m, 79)
			A.bossHealthCheck(m)
			local atKennels = 0
			for _, pos in ipairs(A.POS.kennels) do
				atKennels = atKennels + #boundNear(pos, 1)
			end
			local where = {}
			for id in pairs(f.adds) do
				local add = Monster(id)
				where[#where + 1] = add and add:getPosition():toString() or "gone"
			end
			t.check(f.called == calledBefore + 2 and atKennels == 2 and hasSaid(A.BOSS_SAYS.pack), string.format("79%%: two bound werehyaenas at the kennel gates (%d new, %d by a gate; the pack now at %s), \"Come, my moonbound! Come to the circle!\" (%s)",
				f.called - calledBefore, atKennels, table.concat(where, " "), tostring(hasSaid(A.BOSS_SAYS.pack))))
			setHealthPercent(m, 79)
			A.bossHealthCheck(m)
			t.check(f.called == calledBefore + 2, "the 80% call only once")
			setHealthPercent(m, 59)
			A.bossHealthCheck(m)
			t.check(f.called == calledBefore + 4 and not f.half, "59%: two more; not yet half")
			setHealthPercent(m, 49)
			A.bossHealthCheck(m)
			t.check(f.half and hasSaid(A.BOSS_SAYS.half), "49%: \"The moon wanes. And so do you.\" (Moon's Mark from now on)")
			setHealthPercent(m, 19)
			A.bossHealthCheck(m)
			t.check(f.called == calledBefore + 8 and f.packs[40] and f.packs[20], "19%: the 40% and 20% calls (eight in all)")
			-- the full moon calls three
			f.full = true
			local made = A.callPack(m)
			f.full = false
			t.check(made == 3, "under the full moon a call brings three")
			-- Moon's Mark: the bot in the circle for one tick
			messages.clear()
			local pos = A.POS.teamSquares[3]
			local target
			AL.visit(b, pos, home, function(v)
				target, markPos = A.moonMark(m)
			end)
			t.check(target ~= nil and target:getId() == b:getId() and markPos == pos and has(A.MSG.MARK), "Moon's Mark on the bot's square: \"Moonlight gathers under your feet!\"")
			healthBeforeMark = b:getHealth()
		end,
		function(t, b)
			-- a paralysed player is not marked
			local m = boss()
			local paralyze = Condition(CONDITION_PARALYZE)
			paralyze:setParameter(CONDITION_PARAM_TICKS, 5000)
			paralyze:setFormula(-0.9, 0, -0.9, 0)
			b:addCondition(paralyze)
			local target
			AL.visit(b, A.POS.teamSquares[3], home, function(v)
				target = A.moonMark(m)
			end)
			b:removeCondition(CONDITION_PARALYZE)
			t.check(target == nil, "a paralysed player in the circle is not marked")
		end,
		function(t, b)
			-- the first mark's burst came three seconds after it: the bot had left the square
			t.check(b:getHealth() == healthBeforeMark, "the bot left the marked square: the burst three seconds later did nothing to it")
			-- the burst on the bot's square, and two squares away
			local m = boss()
			b:addHealth(b:getMaxHealth())
			local pos = A.POS.teamSquares[3]
			local onSquare, beside
			AL.visit(b, pos, home, function(v)
				local h = v:getHealth()
				A.markBurst(m:getId(), pos)
				onSquare = h - v:getHealth()
				h = v:getHealth()
				A.markBurst(m:getId(), Position(pos.x + 2, pos.y, pos.z))
				beside = h - v:getHealth()
			end)
			b:addHealth(b:getMaxHealth())
			t.check(onSquare > 0 and onSquare <= A.FIGHT.markDamage[2], "the burst on the bot's square: " .. onSquare .. " death damage (600-900 before resistances)")
			t.check(beside == 0, "the burst two squares away: nothing to the bot")
			-- the full moon's numbers
			local normal, full = MonsterType(NAME):getAttackList(), MonsterType(A.BOSS.fullMoonType):getAttackList()
			local spells, scaled, pairsSeen = 0, 0, {}
			for i, spell in ipairs(normal) do
				local other = full[i]
				if spell.isMelee == 1 then
					t.check(other and other.isMelee == 1 and other.maxCombatValue == spell.maxCombatValue, "her melee is the same under the full moon (" .. spell.maxCombatValue .. ")")
				elseif spell.minCombatValue ~= 0 or spell.maxCombatValue ~= 0 then
					spells = spells + 1
					local function times(v)
						return -math.floor(-v * 1.25 + 0.5)
					end
					if other and other.minCombatValue == times(spell.minCombatValue) and other.maxCombatValue == times(spell.maxCombatValue) then
						scaled = scaled + 1
					end
					pairsSeen[#pairsSeen + 1] = string.format("%d/%d -> %d/%d", spell.minCombatValue, spell.maxCombatValue, other and other.minCombatValue or 0, other and other.maxCombatValue or 0)
				end
			end
			t.check(spells == 3 and scaled == 3, "the full moon's spells x1.25 (ice beam, death ring, life drain): " .. table.concat(pairsSeen, ", "))
			t.check(A.FIGHT.relightEveryFull == 20 and A.FIGHT.markEveryFull == 9 and A.FIGHT.packFull == 3, "under the full moon: relit every 20 seconds, a mark every 9, three a call")
		end,
		function(t, b)
			-- her death: BossLever's event is on her (the 60 seconds to leave) and ours
			local m = boss()
			local events = {}
			for _, name in ipairs(m:getEvents(CREATURE_EVENT_DEATH) or {}) do
				events[name] = true
			end
			t.check(events["BossLeverOnDeath"] and events["AlmanacAntirraDeath"], "her death events: BossLeverOnDeath (registered by bossStart) and AlmanacAntirraDeath")
			if deathHandler and lever then
				deathHandler.onDeath(m)
				t.check(lever.timeoutEvent ~= nil and lever.timeAfterKill == 60, "BossLever's death event: 60 seconds to leave the circle")
				if lever.timeoutEvent then
					stopEvent(lever.timeoutEvent)
					lever.timeoutEvent = nil
				end
			else
				t.check(false, "BossLever's death handler and the lever found")
			end
			-- ours, with the bot in the circle for one tick (cloud a mirror first: the circle is lit again after)
			local f = A.fight
			f.ring[b:getGuid()] = nil
			useMirror(b, 4)
			said = {}
			local kills = A.kv(b):get("kills") or 0
			AL.visit(b, A.POS.teamSquares[3], home, function(v)
				A.onBossDeath(m)
			end)
			local left = 0
			for _, pos in ipairs(A.POS.kennels) do
				left = left + #boundNear(pos, 4)
			end
			t.check(f.over and A.stage(b) == S.DESTROYED and (A.kv(b):get("kills") or 0) == kills + 1, "the bot in the circle at her death: stage 10, one kill counted")
			t.check(left == 0 and next(f.adds) == nil and A.litMirrors() == 4, "the bound pack gone, the four mirrors lit again")
			t.check(hasSaid(A.BOSS_SAYS.death), "her last words: \"The moon... will rise... again...\"")
			t.check(not A.creditKill(b), "the kill counts once per fight")
		end,
	}

	local cleaned = false
	local function cleanUp(t)
		if cleaned then
			return
		end
		cleaned = true
		rawset(Creature, "say", realSay)
		A.isFullMoon = realFull
		messages.stop()
		local m = boss()
		if m then
			m:remove()
		end
		A.bossClear()
		for _, pos in ipairs({ A.POS.boss }) do
			for _, c in ipairs(boundNear(pos, 9)) do
				c:remove()
			end
		end
		local b = Player(botId)
		if b then
			if b:getPosition() ~= home then
				b:teleportTo(home)
			end
			b:addHealth(b:getMaxHealth())
			b:removeCondition(CONDITION_PARALYZE)
			local kv = A.kv(b)
			if kvBefore.kills == nil then
				kv:remove("kills")
			else
				kv:set("kills", kvBefore.kills)
			end
			if kvBefore.full == nil then
				kv:remove("fullmoon-kills")
			else
				kv:set("fullmoon-kills", kvBefore.full)
			end
			local fixedRings = AL.AFT.restoreItems(b, rings)
			local fixed = AL.finish(b, record)
			t.log("put back: rings " .. (fixedRings == "" and "unchanged" or fixedRings) .. "; " .. (fixed == "" and "nothing else to fix" or fixed))
			t.check(b:getSlotItem(CONST_SLOT_RING) == nil and b:getPosition() == home, "the bot's ring slot and place as before")
		end
		t.check(A.fight == nil and #boundNear(A.POS.boss, 9) == 0, "Antirra, her fight and the bound pack removed")
		t.done()
	end
	addEvent(function()
		if not cleaned then
			cleanUp(t)
		end
	end, 50000)

	local function run(i)
		return function(t)
			if cleaned then
				return
			end
			local b = Player(botId)
			if not b or i > #steps then
				if not b then
					t.check(false, "Bot Tester 1 stayed online")
				end
				return cleanUp(t)
			end
			local ok, err = pcall(steps[i], t, b)
			if not ok then
				t.check(false, "step " .. i .. ": " .. tostring(err))
			end
			-- Moon's Mark's burst comes 3 seconds after the mark (step 3): step 5 checks after it (4 seconds)
			t.after((i == 3 or i == 4) and 2000 or GAP, run(i + 1))
		end
	end
	run(1)(t)
end
