-- TibiaOT: Morshabaal's Ice Chain (all three stages). TibiaWiki / TibiaQA: an ice attack that jumps from the
-- target to every player standing directly next to a player already hit, getting stronger with each jump
-- ("starting with about 1000 to as much as 30,000"; one player at the end of a chain took 35k+). Keeping a gap
-- between blockers and shooters breaks it. Visual (TibiaWiki scene): the ice explosion effect on each player
-- hit, no missile.
local MIN_START, MAX_START = 1000, 4000
local GROWTH = 1.6 -- per jump: about 1,000-4,000 first, 30,000+ after 5-6 jumps
local MAX_DAMAGE = 35000
local MAX_TARGETS = 30

local function adjacentPlayers(position, visited)
	local found = {}
	for dx = -1, 1 do
		for dy = -1, 1 do
			if dx ~= 0 or dy ~= 0 then
				local tile = Tile(Position(position.x + dx, position.y + dy, position.z))
				local creatures = tile and tile:getCreatures()
				if creatures then
					for _, creature in ipairs(creatures) do
						if creature:isPlayer() and not visited[creature:getId()] then
							visited[creature:getId()] = true
							table.insert(found, creature)
						end
					end
				end
			end
		end
	end
	return found
end

--- Casts the chain from `creature` starting at player `first`. Returns the players hit and the damage dealt.
function MorshabaalIceChain(creature, first)
	local hits = {}
	if not creature or not first or not first:isPlayer() then
		return hits
	end

	local casterId = creature:getId()
	local visited = { [first:getId()] = true }
	local queue = { { player = first, jumps = 0 } }
	local start = math.random(MIN_START, MAX_START)
	local index = 1
	while index <= #queue and index <= MAX_TARGETS do
		local node = queue[index]
		index = index + 1
		local caster = Creature(casterId)
		if not caster then
			break
		end
		local player = node.player
		if player and not player:isRemoved() then
			-- find the next links before the hit (a player killed by it is moved away)
			local position = player:getPosition()
			for _, nextPlayer in ipairs(adjacentPlayers(position, visited)) do
				table.insert(queue, { player = nextPlayer, jumps = node.jumps + 1 })
			end

			local damage = math.min(MAX_DAMAGE, math.floor(start * GROWTH ^ node.jumps))
			doTargetCombatHealth(caster, player, COMBAT_ICEDAMAGE, -damage, -damage, CONST_ME_ICEATTACK, ORIGIN_SPELL)
			table.insert(hits, { player = player:getName(), jumps = node.jumps, damage = damage })
		end
	end
	return hits
end

local spell = Spell("instant")

function spell.onCastSpell(creature, var)
	local first = Creature(var:getNumber())
	if not first or not first:isPlayer() then
		return false
	end
	MorshabaalIceChain(creature, first)
	return true
end

spell:name("morshabaal ice chain")
spell:words("###9171")
spell:isAggressive(true)
spell:needLearn(true)
spell:needTarget(true)
spell:register()
