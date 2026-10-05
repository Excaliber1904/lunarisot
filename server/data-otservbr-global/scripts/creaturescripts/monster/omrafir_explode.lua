-- Omrafir (Roshamuul Prison, a raid): "When Omrafir drops to about 50% of health, the server will continuously check
-- whether Flame of Omrafir have been killed or not. If any flames have been killed, Omrafir will despawn and 9 Hellfire
-- Fighters will appear all over the room. Once all Hellfire Fighters have been killed Omrafir respawns in the center of
-- the room. However, this scenario will not happen more than three times." and "If you managed not to kill a single
-- flame he will fight until death without exploding." (TibiaWiki "Omrafir", revision 1077955 of 2024-09-19; this text
-- since revision 563141 of 2014-06-16). He comes back with full health (revision 556732; the later text does not say),
-- after "Omrafir will burst into flames!" (TibiaWiki's first notes, revision 555624, "to be verified").
-- TibiaOT (P0-E2, 2026-10-05; LAUNCH-PLAN finding (26b)): OTServBR's event was on no creature, took fewer than four
-- summons for a killed flame, brought him back after a fixed 27 seconds, counted the explosions for good in a global
-- storage and called "Omrafir2" (a creature that does not exist) at 3% health. Our room: 33581-33598, 32370-32388, 12
-- (the map), its centre 33589,32379. The state is one fight at a time (he is a raid boss) and starts over at his death.
OmrafirFight = OmrafirFight or { explosions = 0, flameKilled = false, fighters = 0 }
local F = OmrafirFight
F.ROOM = { from = Position(33581, 32370, 12), to = Position(33598, 32388, 12) }
F.CENTER = Position(33589, 32379, 12)
F.FIGHTERS = 9
F.MAX_EXPLOSIONS = 3
F.HALF = 50 -- percent of his health

function F.reset()
	F.explosions, F.flameKilled, F.fighters, F.current = 0, false, 0, nil
end

function F.randomRoomPosition()
	return Position(math.random(F.ROOM.from.x, F.ROOM.to.x), math.random(F.ROOM.from.y, F.ROOM.to.y), F.ROOM.from.z)
end

-- he despawns into the Hellfire Fighters (called outside his own think)
function F.explode(omrafirId)
	local omrafir = Monster(omrafirId)
	if not omrafir then
		return false
	end
	F.explosions = F.explosions + 1
	F.flameKilled = false
	omrafir:say("Omrafir will burst into flames!", TALKTYPE_MONSTER_YELL)
	omrafir:getPosition():sendMagicEffect(CONST_ME_FIREAREA)
	for _, summon in ipairs(omrafir:getSummons()) do
		summon:remove()
	end
	omrafir:remove()
	F.fighters = 0
	for _ = 1, F.FIGHTERS do
		local fighter = Game.createMonster("Hellfire Fighter", F.randomRoomPosition(), true, true)
		if fighter then
			fighter:registerEvent("OmrafirHellfireFighterDeath")
			F.fighters = F.fighters + 1
		end
	end
	if F.fighters == 0 then
		F.respawn()
	end
	return true
end

-- the last Hellfire Fighter died: he is back in the centre, healed in full (a new creature)
function F.respawn()
	F.flameKilled = false
	local omrafir = Game.createMonster("Omrafir", F.CENTER, true, true)
	if omrafir then
		F.current = omrafir:getId()
		F.CENTER:sendMagicEffect(CONST_ME_FIREAREA)
	end
	return omrafir
end

function F.fighterDied()
	if F.fighters <= 0 then
		return
	end
	F.fighters = F.fighters - 1
	if F.fighters == 0 then
		F.respawn()
	end
end

-- his think: at half health or less, once a flame was killed, at most three times
function F.check(omrafir)
	F.current = omrafir:getId()
	if F.explosions >= F.MAX_EXPLOSIONS or not F.flameKilled or F.pending then
		return false
	end
	if omrafir:getHealth() * 100 > omrafir:getMaxHealth() * F.HALF then
		return false
	end
	F.pending = true
	addEvent(function(id)
		F.pending = false
		F.explode(id)
	end, 0, omrafir:getId())
	return true
end

local explode = CreatureEvent("OmrafirExplode")

function explode.onThink(creature)
	local monster = creature:getMonster()
	if monster then
		F.check(monster)
	end
	return true
end

explode:register()

local fightEnd = CreatureEvent("OmrafirFightEnd")

function fightEnd.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	F.reset()
	return true
end

fightEnd:register()

local flameDeath = CreatureEvent("OmrafirFlameDeath")

function flameDeath.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	-- while the Omrafir of this fight lives (flames that die with him count nothing for the next fight); his own think
	-- keeps F.current (a dead summon may no longer know its master)
	local omrafir = F.current and Monster(F.current)
	if omrafir and omrafir:getHealth() > 0 then
		F.flameKilled = true
	end
	return true
end

flameDeath:register()

local fighterDeath = CreatureEvent("OmrafirHellfireFighterDeath")

function fighterDeath.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	F.fighterDied()
	return true
end

fighterDeath:register()

local startup = GlobalEvent("OmrafirExplodeStartup")

function startup.onStartup()
	local types = Game.getMonsterTypes()
	for name, events in pairs({ ["omrafir"] = { "OmrafirExplode", "OmrafirFightEnd" }, ["flame of omrafir"] = { "OmrafirFlameDeath" } }) do
		local mType = types[name]
		if mType then
			for _, event in ipairs(events) do
				mType:registerEvent(event)
			end
		else
			logger.warn("[OmrafirExplode] creature '{}' does not exist", name)
		end
	end
	return true
end

startup:register()
