-- Death Priest Shargon (Dark Trails Quest, his room 33477-33497, 32101-32121, 9). TibiaOT (P0-E2, 2026-10-05;
-- LAUNCH-PLAN finding (26a)); OTServBR's two events were on no creature, looked for walls on one random square beside
-- him, called the reapers at 176,386,7 (not our map) and turned any minion into a "necromantic energy" that does not
-- exist. As the sources tell it:
-- - The trap: "do not use any rune that creates fields on the ground (elemental walls and bombs), Magic Wall Runes, Wild
--   Growth Runes or Sudden Death Runes. If you do so, the boss disappears and instead several Death Reapers will spawn in
--   the room" (TibiaWiki "Dark Trails Quest/Spoiler", the text since revision 727189 of 2018); "around 20-30" (TibiaWiki
--   "Death Priest Shargon", revision 1019321 of 2023-07-17); his line from TibiaWiki BR (revision 147737 of 2015-01-05).
--   Here: any magic field on the floor of his room (fields, walls, bombs, Magic Wall, Wild Growth: all magic fields)
--   seen at his think, or a Sudden Death rune cast in his room (scripts/runes/sudden_death.lua calls onForbiddenRune).
--   He is gone for this attempt; the lever's clean-up takes the reapers away (the team leaves and tries again).
-- - The minions: "Lesser Death Minions ... which you must kill very quickly, otherwise they will turn into Greater Death
--   Minions then Superior Death Minions and finally into Necromantic Energies" (the spoiler); "Shargon absorbs necromantic
--   energy to regenerate!", 60,000 health (TibiaWiki BR). No source gives the time of a stage or the numbers of a
--   Necromantic Energy: ours, 30 seconds a stage, and the Superior's energy goes into Shargon at once.
DeathPriestShargon = DeathPriestShargon or { born = {} }
local S = DeathPriestShargon
S.ROOM = { from = Position(33477, 32101, 9), to = Position(33497, 32121, 9) }
S.REAPERS = { 20, 30 }
S.STAGE_SECONDS = 30
S.HEAL = 60000
S.NEXT = { ["lesser death minion"] = "Greater Death Minion", ["greater death minion"] = "Superior Death Minion" }
S.LINE = "Your tricks are older then my minions! You wont trap me! Amuse yourself with my slaves as long was your traps are in place!"
S.ABSORB_LINE = "Shargon absorbs necromantic energy to regenerate!"

function S.inRoom(pos)
	local a, b = S.ROOM.from, S.ROOM.to
	return pos.z == a.z and pos.x >= a.x and pos.x <= b.x and pos.y >= a.y and pos.y <= b.y
end

function S.randomRoomPosition()
	return Position(math.random(S.ROOM.from.x, S.ROOM.to.x), math.random(S.ROOM.from.y, S.ROOM.to.y), S.ROOM.from.z)
end

-- the Shargon in his room, if any
function S.find()
	for _, c in ipairs(Game.getSpectators(Position(33487, 32111, 9), false, false, 10, 10, 10, 10)) do
		if c:isMonster() and c:getName() == "Death Priest Shargon" and S.inRoom(c:getPosition()) then
			return c
		end
	end
	return nil
end

-- a magic field (a field rune's field or bomb, a Magic Wall, a Wild Growth) on the floor of his room
function S.trapped()
	for x = S.ROOM.from.x, S.ROOM.to.x do
		for y = S.ROOM.from.y, S.ROOM.to.y do
			local tile = Tile(Position(x, y, S.ROOM.from.z))
			if tile and tile:getItemByType(ITEM_TYPE_MAGICFIELD) then
				return true
			end
		end
	end
	return false
end

-- he is gone, the Death Reapers come
function S.vanish(shargonId)
	local shargon = Monster(shargonId)
	if not shargon or S.vanishing == shargonId then
		return false
	end
	S.vanishing = shargonId
	shargon:say(S.LINE, TALKTYPE_MONSTER_YELL)
	shargon:getPosition():sendMagicEffect(CONST_ME_MORTAREA)
	for _, summon in ipairs(shargon:getSummons()) do
		summon:remove()
	end
	shargon:remove()
	local reapers = 0
	for _ = 1, math.random(S.REAPERS[1], S.REAPERS[2]) do
		if Game.createMonster("Death Reaper", S.randomRoomPosition(), true, true) then
			reapers = reapers + 1
		end
	end
	S.vanishing = nil
	return reapers
end

-- a Sudden Death rune cast in his room
function S.onForbiddenRune(caster)
	if not caster or not S.inRoom(caster:getPosition()) then
		return false
	end
	local shargon = S.find()
	if shargon then
		addEvent(S.vanish, 0, shargon:getId())
		return true
	end
	return false
end

-- one stage further: Lesser -> Greater -> Superior; the Superior's energy goes into Shargon
function S.evolve(minionId)
	local minion = Monster(minionId)
	S.born[minionId] = nil
	if not minion then
		return nil
	end
	local pos, master = minion:getPosition(), minion:getMaster()
	local nextName = S.NEXT[minion:getName():lower()]
	minion:remove()
	if nextName then
		local evolved = Game.createMonster(nextName, pos, true, true)
		if evolved then
			if master then
				evolved:setMaster(master)
			end
			pos:sendMagicEffect(CONST_ME_MORTAREA)
		end
		return evolved
	end
	pos:sendMagicEffect(CONST_ME_MORTAREA)
	local shargon = master and master:getMonster() or S.find()
	if shargon and shargon:getHealth() > 0 then
		shargon:addHealth(S.HEAL)
		shargon:say(S.ABSORB_LINE, TALKTYPE_MONSTER_SAY)
		shargon:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	end
	return nil
end

local growthCheck = CreatureEvent("ShargonGrowthCheck")

function growthCheck.onThink(creature)
	if S.inRoom(creature:getPosition()) and S.trapped() then
		addEvent(S.vanish, 0, creature:getId())
	end
	return true
end

growthCheck:register()

local minionEvolve = CreatureEvent("ShargonMinionEvolve")

function minionEvolve.onThink(creature)
	local id = creature:getId()
	local born = S.born[id]
	if not born then
		S.born[id] = os.time()
	elseif os.time() - born >= S.STAGE_SECONDS then
		S.born[id] = math.huge -- once
		addEvent(S.evolve, 0, id)
	end
	return true
end

minionEvolve:register()

local startup = GlobalEvent("DeathPriestShargonStartup")

function startup.onStartup()
	local types = Game.getMonsterTypes()
	for _, name in ipairs({ "lesser death minion", "greater death minion", "superior death minion" }) do
		local mType = types[name]
		if mType then
			mType:registerEvent("ShargonMinionEvolve")
		else
			logger.warn("[DeathPriestShargon] creature '{}' does not exist", name)
		end
	end
	return true
end

startup:register()
