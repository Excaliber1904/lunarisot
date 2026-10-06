-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, mission 7: the binding circle and Antirra Grayhound
-- (deploy/quests/almanac-of-the-dark-orders.md 3.10, 5.9, 8.5, 8.6, 9, 10.6). Extends `Almanac` (loaded after
-- almanac_hall.lua). The lever (BossLever) and the creature events: scripts/quests/almanac/almanac_boss.lua; the use of
-- the circle's mirrors: almanac_items.lua; the reward chest's hook: data/scripts/systems/reward_chest.lua; the boss:
-- monster/quests/almanac/antirra_grayhound.lua. Every line here is ours (D-AL20).
-- One circle, one fight at a time (BossLever keys its zone by the boss's name). The fight lives in `Almanac.fight` (the
-- reward chest's hook gets neither the creature nor its fight): nothing of it survives a restart.
local A = Almanac
local S = A.STAGE

A.BOSS = {
	name = "Antirra Grayhound",
	fullMoonType = "Antirra Grayhound Full Moon", -- named Antirra Grayhound in game (200,000 health, spells x1.25)
	race = 10001, -- her Bosstiary race (an archfoe)
	bound = "Bound Werehyaena",
}

A.FIGHT = {
	mirrorShare = 0.15, -- every lit mirror takes this share off the damage she receives (all four: 60%)
	healFrom = 3, -- lit mirrors from which she heals
	heal = { 1500, 2500 },
	healEvery = 10, -- seconds
	relightEvery = 30, -- seconds; under the full moon:
	relightEveryFull = 20,
	ringEvery = 20, -- a player's ring clouds a mirror once every 20 seconds
	packAt = { 80, 60, 40, 20 }, -- health %: the bound pack
	pack = 2, -- werehyaenas per call; under the full moon:
	packFull = 3,
	freeRange = 2, -- squares around a clouded mirror
	markFrom = 50, -- health %: Moon's Mark
	markEvery = 12, -- seconds; under the full moon:
	markEveryFull = 9,
	markDelay = 3000, -- ms from the mark to the burst
	markDamage = { 600, 900 }, -- the burst (both variants)
	beamEvery = 2, -- seconds: the mirrors' beams
	timeToFightAgain = 20 * 60 * 60,
}

-- what Antirra says (orange monster speech; her idle lines are the monster's voices)
A.BOSS_SAYS = {
	start = "You have walked my road, reader. Now walk my circle.",
	startFull = "The moon is full. My hour is come.",
	relight = "Rise again, little moons.",
	pack = "Come, my moonbound! Come to the circle!",
	half = "The moon wanes. And so do you.",
	freed = "Ungrateful animal!",
	death = "The moon... will rise... again...",
}

-- the boss room's messages (design 5.9)
A.MSG.LEVER_FULL_MOON = "The full moon looks down the shafts of the binding circle."
A.MSG.LEVER_NO_SUN = "The lever does not move for you. Antirra's circle is no place for one who carries no sunlight."
A.MSG.LEVER_TEAM_NO_SUN = "The lever does not move. One of your team carries no sunlight." -- ours (C3): for the one who pulled
A.MSG.MIRROR_CLOUDS = "Sunlight flares in your lion ring. The mirror clouds over."
A.MSG.BOUND_FREED = "The werehyaena shakes off the binding and flees into the dark."
A.MSG.RING_COOL = "Your lion ring is still cool. Wait a moment."
A.MSG.MIRROR_CLOUDED = "The glass is already clouded."
A.MSG.MIRROR_BARE = "The moonlight pours out of the glass. Your bare hands can do nothing against it."
A.MSG.RING_COLD = "Your lion ring stays cold."
A.MSG.MARK = "Moonlight gathers under your feet!"

-- the circle's wall mirrors (map notes 2.2): clear glass (lit) <-> cracked (clouded), per wall
A.CIRCLE_MIRROR_CLOUD = { [8667] = 8754, [8689] = 8753 }
A.CIRCLE_MIRROR_LIGHT = { [8754] = 8667, [8753] = 8689 }

A.fight = nil

-- ------------------------------------------------------------------------------------------------- the circle

--- BossLever's zone (the circle): the same key BossLever:getZone() builds.
function A.circleZone()
	return Zone("boss." .. toKey(A.BOSS.name:lower()))
end

function A.circlePlayers()
	local zone = A.circleZone()
	return zone and zone:getPlayers() or {}
end

function A.circleMirror(index)
	return A.itemsOn(A.POS.circleMirrors[index], { 8667, 8689, 8753, 8754 })[1]
end

function A.circleMirrorIndex(pos)
	for i, p in ipairs(A.POS.circleMirrors) do
		if p == pos then
			return i
		end
	end
	return nil
end

function A.isMirrorLit(item)
	return item ~= nil and A.CIRCLE_MIRROR_CLOUD[item:getId()] ~= nil
end

function A.litMirrors()
	local lit = 0
	for i = 1, #A.POS.circleMirrors do
		if A.isMirrorLit(A.circleMirror(i)) then
			lit = lit + 1
		end
	end
	return lit
end

--- Lights or clouds one of the circle's mirrors (its action id and look text kept: a transform may drop them).
function A.setCircleMirror(index, lit)
	local item = A.circleMirror(index)
	if not item then
		return nil
	end
	if A.isMirrorLit(item) ~= lit then
		item:transform(lit and A.CIRCLE_MIRROR_LIGHT[item:getId()] or A.CIRCLE_MIRROR_CLOUD[item:getId()])
	end
	item:setActionId(A.AID.CIRCLE_MIRROR_FIRST + index - 1)
	item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, lit and A.LOOK.circleMirror or A.LOOK.circleMirrorClouded)
	return item
end

function A.lightAllMirrors()
	for i = 1, #A.POS.circleMirrors do
		A.setCircleMirror(i, true)
	end
end

local function bossSays(boss, text)
	if boss then
		boss:say(text, TALKTYPE_MONSTER_SAY)
	end
end

-- ------------------------------------------------------------------------------------------------- the lever

--- BossLever's extra condition for each player on the lever's five squares, after its own level and cooldown checks:
--- stage 9 or later (the ring blessed: helpers who finished may come), and invited while the beta runs (D-AL32). Staff
--- pass the stage, as BossLever's level check lets them. The one who pulled stands on the first square (the only one
--- beside the lever) and is told too.
function A.leverAllows(creature, infoPositions)
	local player = creature and creature:getPlayer()
	if not player then
		return true
	end
	local first = infoPositions and infoPositions[1] and infoPositions[1].creature
	local puller = first and first:getPlayer()
	local other = puller and puller:getId() ~= player:getId() and puller or nil
	if not A.betaAllowed(player) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.BETA_CLOSED)
		if other then
			other:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.BETA_CLOSED)
		end
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end
	if player:getAccountType() < ACCOUNT_TYPE_GAMEMASTER and A.stage(player) < S.BINDING then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.LEVER_NO_SUN)
		if other then
			other:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.LEVER_TEAM_NO_SUN)
		end
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end
	return true
end

--- Ends a fight that is left (the bound pack removed, the mirrors lit); the circle's monsters are BossLever's to clear.
function A.bossClear()
	local f = A.fight
	if f then
		for id in pairs(f.adds) do
			local m = Monster(id)
			if m then
				m:remove()
			end
		end
	end
	A.fight = nil
	A.lightAllMirrors()
end

--- BossLever's createFunction: Antirra (the full moon's type when the moon is full: read here, once; the fight keeps
--- it), her four mirrors lit, a new fight. The team still stands on the lever's squares (BossLever moves it in next).
function A.bossStart()
	A.bossClear()
	local full = A.isFullMoon()
	local boss = Game.createMonster(full and A.BOSS.fullMoonType or A.BOSS.name, A.POS.boss, true, true)
	if not boss then
		logger.error("[Almanac] Antirra Grayhound could not be created at {}", A.POS.boss:toString())
		return false
	end
	-- BossLever registers its death event only on a boss it creates itself (the 60 seconds to leave after the kill)
	boss:registerEvent("BossLeverOnDeath")
	local now = os.time()
	A.fight = {
		bossId = boss:getId(),
		full = full,
		startedAt = now,
		packs = {}, -- health % -> called
		adds = {}, -- creature id -> true (the bound pack now in the circle)
		called = 0,
		freed = 0,
		killed = 0,
		ring = {}, -- player guid -> when the ring last clouded a mirror
		credited = {}, -- player guid -> the kill counted
		half = false,
		relightAt = now,
		healAt = now,
		markAt = now,
		beamAt = 0,
		over = false,
	}
	A.lightAllMirrors()
	if full then
		for _, pos in ipairs(A.POS.leverSquares) do
			local tile = Tile(pos)
			local creature = tile and tile:getBottomCreature()
			if creature and creature:isPlayer() then
				creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.LEVER_FULL_MOON)
			end
		end
	end
	local bossId = boss:getId()
	addEvent(function()
		bossSays(Monster(bossId), A.BOSS_SAYS.start)
	end, 1000)
	if full then
		addEvent(function()
			bossSays(Monster(bossId), A.BOSS_SAYS.startFull)
		end, 4000)
	end
	return true
end

--- The fight of this boss creature, while it lasts.
function A.fightOf(creature)
	local f = A.fight
	if f and not f.over and creature and f.bossId == creature:getId() then
		return f
	end
	return nil
end

-- ------------------------------------------------------------------------------------------------- the fight

--- The bound pack: two werehyaenas (three under the full moon) from as many of the four kennel gates.
function A.callPack(boss)
	local f = A.fightOf(boss)
	if not f then
		return 0
	end
	local gates = {}
	for i, pos in ipairs(A.POS.kennels) do
		gates[i] = pos
	end
	for i = #gates, 2, -1 do
		local j = math.random(i)
		gates[i], gates[j] = gates[j], gates[i]
	end
	bossSays(boss, A.BOSS_SAYS.pack)
	local made = 0
	for i = 1, math.min(f.full and A.FIGHT.packFull or A.FIGHT.pack, #gates) do
		local add = Game.createMonster(A.BOSS.bound, gates[i], true, true)
		if add then
			add:registerEvent("AlmanacBoundDeath")
			f.adds[add:getId()] = true
			f.called = f.called + 1
			made = made + 1
			add:getPosition():sendMagicEffect(CONST_ME_MORTAREA)
		end
	end
	return made
end

--- Her health crossed a mark: the bound pack at 80/60/40/20%, the waning at half health (Moon's Mark from now on).
function A.bossHealthCheck(boss)
	local f = A.fightOf(boss)
	if not f then
		return
	end
	local percent = boss:getHealth() * 100 / math.max(1, boss:getMaxHealth())
	for _, at in ipairs(A.FIGHT.packAt) do
		if percent <= at and not f.packs[at] then
			f.packs[at] = true
			A.callPack(boss)
		end
	end
	if percent <= A.FIGHT.markFrom and not f.half then
		f.half = true
		f.markAt = os.time()
		bossSays(boss, A.BOSS_SAYS.half)
	end
end

--- Damage she receives (her health-change event): every lit mirror takes 15% off. The marks are checked right after
--- the hit (not inside it: the pack is created outside the combat).
function A.onBossHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	local f = A.fightOf(creature)
	if f and primaryType ~= COMBAT_HEALING then
		local keep = 1 - A.FIGHT.mirrorShare * A.litMirrors()
		primaryDamage = math.floor(primaryDamage * keep + 0.5)
		secondaryDamage = math.floor(secondaryDamage * keep + 0.5)
		if not f.checkPending then
			f.checkPending = true
			local bossId = creature:getId()
			addEvent(function()
				f.checkPending = false
				local boss = Monster(bossId)
				if boss then
					A.bossHealthCheck(boss)
				end
			end, 0)
		end
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end

--- Moon's Mark: the square of a random participant who is not paralysed (staff never), a red warning to that player,
--- and three seconds later a 3x3 burst of death there. Returns the player and the square.
function A.moonMark(boss)
	local candidates = {}
	for _, player in ipairs(A.circlePlayers()) do
		if not player:getGroup():getAccess() and not player:getCondition(CONDITION_PARALYZE) and player:getHealth() > 0 then
			candidates[#candidates + 1] = player
		end
	end
	if #candidates == 0 then
		return nil
	end
	local target = candidates[math.random(#candidates)]
	local pos = target:getPosition()
	target:sendTextMessage(MESSAGE_GAME_HIGHLIGHT, A.MSG.MARK)
	pos:sendMagicEffect(CONST_ME_ICETORNADO)
	local bossId = boss:getId()
	addEvent(function()
		if Monster(bossId) then
			pos:sendMagicEffect(CONST_ME_ICETORNADO)
		end
	end, A.FIGHT.markDelay / 2)
	addEvent(A.markBurst, A.FIGHT.markDelay, bossId, pos)
	return target, pos
end

--- The mark's burst: death on the marked square and the eight around it (600-900, before resistances), hers.
function A.markBurst(bossId, pos)
	local boss = Monster(bossId)
	if not boss or not A.fightOf(boss) then
		return false
	end
	for dx = -1, 1 do
		for dy = -1, 1 do
			doAreaCombatHealth(bossId, COMBAT_DEATHDAMAGE, Position(pos.x + dx, pos.y + dy, pos.z), 0, -A.FIGHT.markDamage[1], -A.FIGHT.markDamage[2], CONST_ME_MORTAREA)
		end
	end
	return true
end

--- Her think event (about once a second): the beams, the healing, the relighting, the marks.
function A.onBossThink(creature, interval)
	local f = A.fightOf(creature)
	if not f then
		return true
	end
	local now = os.time()
	local lit = A.litMirrors()
	if now - f.beamAt >= A.FIGHT.beamEvery then
		f.beamAt = now
		local pos = creature:getPosition()
		for i, mirrorPos in ipairs(A.POS.circleMirrors) do
			if A.isMirrorLit(A.circleMirror(i)) then
				mirrorPos:sendDistanceEffect(pos, CONST_ANI_SMALLICE)
			end
		end
	end
	if now - f.healAt >= A.FIGHT.healEvery then
		f.healAt = now
		if lit >= A.FIGHT.healFrom and creature:getHealth() < creature:getMaxHealth() then
			creature:addHealth(math.random(A.FIGHT.heal[1], A.FIGHT.heal[2]))
			creature:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		end
	end
	if now - f.relightAt >= (f.full and A.FIGHT.relightEveryFull or A.FIGHT.relightEvery) then
		f.relightAt = now
		if lit < #A.POS.circleMirrors then
			A.lightAllMirrors()
			bossSays(creature, A.BOSS_SAYS.relight)
		end
	end
	if f.half and now - f.markAt >= (f.full and A.FIGHT.markEveryFull or A.FIGHT.markEvery) then
		f.markAt = now
		A.moonMark(creature)
	end
	A.bossHealthCheck(creature)
	return true
end

--- Clouding a mirror frees every bound werehyaena within 2 squares of it (it flees: removed, no fight). Returns how many.
function A.freeBound(player, center)
	local f = A.fight
	local freed = 0
	if not f then
		return 0
	end
	for id in pairs(f.adds) do
		local m = Monster(id)
		if not m then
			f.adds[id] = nil
		else
			local p = m:getPosition()
			if p.z == center.z and math.abs(p.x - center.x) <= A.FIGHT.freeRange and math.abs(p.y - center.y) <= A.FIGHT.freeRange then
				p:sendMagicEffect(CONST_ME_HOLYAREA)
				m:remove()
				f.adds[id] = nil
				f.freed = f.freed + 1
				freed = freed + 1
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.BOUND_FREED)
			end
		end
	end
	return freed
end

--- A circle mirror used (aids 41115-41118). During the fight: wearing the blessed lion ring, a lit mirror clouds over
--- until she lights them again (each player's ring once every 20 seconds) and frees the bound pack near it; the
--- design's lines for every other case. Without a fight it is a mirror on a wall (false: the engine's own answer).
function A.onCircleMirror(player, item)
	local index = A.circleMirrorIndex(item:getPosition())
	local f = A.fight
	local boss = f and not f.over and Monster(f.bossId)
	if not index or not boss then
		return false
	end
	if not A.isMirrorLit(item) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.MIRROR_CLOUDED)
		return true
	end
	local ring = player:getSlotItem(CONST_SLOT_RING)
	if not ring or ring:getId() ~= A.ITEM.LION_RING then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.MIRROR_BARE)
		return true
	end
	if player:getStorageValue(A.STORAGE.Ring) ~= 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.RING_COLD)
		return true
	end
	local guid, now = player:getGuid(), os.time()
	if f.ring[guid] and now - f.ring[guid] < A.FIGHT.ringEvery then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.RING_COOL)
		return true
	end
	f.ring[guid] = now
	local mirrorPos = A.POS.circleMirrors[index]
	A.setCircleMirror(index, false)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.MIRROR_CLOUDS)
	player:getPosition():sendMagicEffect(CONST_ME_HOLYDAMAGE)
	mirrorPos:sendMagicEffect(CONST_ME_HOLYAREA)
	if A.freeBound(player, mirrorPos) > 0 then
		bossSays(boss, A.BOSS_SAYS.freed)
	end
	return true
end

--- A bound werehyaena killed (its death event): it counts against "Off the Leash".
function A.onBoundDeath(creature)
	local f = A.fight
	if f and f.adds[creature:getId()] then
		f.adds[creature:getId()] = nil
		f.killed = f.killed + 1
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- the kill

--- "Off the Leash": the pack came, and every one of them was freed with a ring; none was killed, none left behind.
function A.leashKept(f)
	return f ~= nil and f.called > 0 and f.killed == 0 and f.freed == f.called
end

--- One player's part of the kill, once per fight (the reward chest's participants and everyone in the circle at the
--- kill): stage 9 -> 10, the kill counters, "Once in a Full Moon" under the full moon, "Off the Leash".
function A.creditKill(player)
	local f = A.fight
	if not f or not player then
		return false
	end
	local guid = player:getGuid()
	if f.credited[guid] then
		return false
	end
	f.credited[guid] = true
	if A.stage(player) == S.BINDING then
		A.setStage(player, S.DESTROYED)
	end
	local kv = A.kv(player)
	kv:set("kills", (kv:get("kills") or 0) + 1)
	if f.full then
		kv:set("fullmoon-kills", (kv:get("fullmoon-kills") or 0) + 1)
		player:addAchievement(A.ACHIEVEMENT.FULL_MOON)
	end
	if A.leashKept(f) then
		player:addAchievement(A.ACHIEVEMENT.OFF_THE_LEASH)
	end
	return true
end

--- Her death event: her last words, the pack runs off (neither freed nor killed), the mirrors lit again (the circle at
--- rest), and every player in the circle gets the kill's quest part (a player who only clouded mirrors and took no hit
--- may have no part in the reward chest).
function A.onBossDeath(creature)
	local f = A.fight
	if not f or f.bossId ~= creature:getId() or f.over then
		return true
	end
	f.over = true
	f.killedAt = os.time()
	bossSays(creature, A.BOSS_SAYS.death)
	for _, player in ipairs(A.circlePlayers()) do
		A.creditKill(player)
	end
	for id in pairs(f.adds) do
		local m = Monster(id)
		if m then
			m:getPosition():sendMagicEffect(CONST_ME_POFF)
			m:remove()
		end
	end
	f.adds = {}
	A.lightAllMirrors()
	return true
end

--- The reward chest (data/scripts/systems/reward_chest.lua, after the loot roll): for Antirra only. Under the full moon
--- one more roll of her equipment lines (the chest's own "equipment only" roll, with its loot factor); and the
--- player's part of the kill. `player` may be an offline player (the chest saves it after).
function A.onBossReward(monsterType, player, loot, lootFactor)
	if not monsterType or monsterType:raceId() ~= A.BOSS.race or not player then
		return
	end
	local f = A.fight
	if not f then
		return
	end
	if f.full and loot then
		monsterType:getBossReward(lootFactor or 1, false, true, loot, player)
	end
	A.creditKill(player)
end
