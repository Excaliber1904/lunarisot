-- TibiaOT: /hit - deal an exact amount of damage to a monster, for testing bosses as a god.
-- A god's own attacks are tiny (level 2, magic level 0, and the god group cannot gain skills or magic
-- level). The damage goes through the normal combat path, so the monster's resistances and scripted
-- mechanics apply exactly as for players (e.g. Morshabaal's forms, damage reduction and heals).
--
--   /hit                  10,000 death damage to your attack target (or the nearest monster next to you)
--   /hit 50000            50,000 death damage
--   /hit 10000, fire      same, as fire damage (physical, fire, energy, earth, ice, holy, death)
--   /hit kill             keeps hitting until it dies

local ELEMENTS = {
	physical = { COMBAT_PHYSICALDAMAGE, CONST_ME_DRAWBLOOD },
	fire = { COMBAT_FIREDAMAGE, CONST_ME_FIREAREA },
	energy = { COMBAT_ENERGYDAMAGE, CONST_ME_ENERGYHIT },
	earth = { COMBAT_EARTHDAMAGE, CONST_ME_GREEN_RINGS },
	ice = { COMBAT_ICEDAMAGE, CONST_ME_ICEATTACK },
	holy = { COMBAT_HOLYDAMAGE, CONST_ME_HOLYDAMAGE },
	death = { COMBAT_DEATHDAMAGE, CONST_ME_MORTAREA },
}

local function findTarget(player)
	local target = player:getTarget()
	if target and target:isMonster() then
		return target
	end
	-- the monster in front of the player, else any monster on or next to its square
	local position = player:getPosition()
	local front = Position(position)
	front:getNextPosition(player:getDirection())
	local candidates = { front }
	for dx = -1, 1 do
		for dy = -1, 1 do
			table.insert(candidates, Position(position.x + dx, position.y + dy, position.z))
		end
	end
	for _, candidate in ipairs(candidates) do
		local tile = Tile(candidate)
		for _, creature in ipairs(tile and tile:getCreatures() or {}) do
			if creature:isMonster() then
				return creature
			end
		end
	end
	return nil
end

local function describe(monster)
	return string.format("%s: %d/%d health (%.1f%%)", monster:getName(), monster:getHealth(), monster:getMaxHealth(), monster:getHealth() * 100 / math.max(1, monster:getMaxHealth()))
end

local hit = TalkAction("/hit")

function hit.onSay(player, words, param)
	logCommand(player, words, param)

	local split = param:split(",")
	local amountParam = (split[1] or ""):trim():lower()
	if amountParam == "" then
		amountParam = "10000" -- plain /hit
	end
	local elementName = (split[2] or "death"):trim():lower()
	local element = ELEMENTS[elementName]
	if not element then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("Unknown element \"%s\". Use physical, fire, energy, earth, ice, holy or death, for example: /hit 50000, fire", elementName))
		return true
	end

	local monster = findTarget(player)
	if not monster then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "No monster to hit: attack one first, or stand right next to it.")
		return true
	end

	if amountParam == "kill" then
		-- repeated hits, because a monster's defences can reduce each one (Morshabaal takes less damage on low health)
		local monsterId = monster:getId()
		for _ = 1, 50 do
			monster = Monster(monsterId)
			if not monster or monster:getHealth() <= 0 then
				break
			end
			doTargetCombatHealth(player, monster, element[1], -monster:getMaxHealth(), -monster:getMaxHealth(), element[2], ORIGIN_SPELL)
		end
		monster = Monster(monsterId)
		if monster and monster:getHealth() > 0 then
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, "It survived (immune to " .. elementName .. "?). " .. describe(monster))
		else
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Killed.")
		end
		return true
	end

	local amount = tonumber(amountParam)
	if not amount or amount < 1 then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Write the damage as a number, for example: /hit 50000 (or /hit kill).")
		return true
	end
	amount = math.min(math.floor(amount), 100000000)

	local before = monster:getHealth()
	doTargetCombatHealth(player, monster, element[1], -amount, -amount, element[2], ORIGIN_SPELL)
	local dealt = before - (monster:isRemoved() and 0 or monster:getHealth())
	if monster:isRemoved() or monster:getHealth() <= 0 then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("Hit for %d %s: it took %d and died.", amount, elementName, dealt))
	else
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("Hit for %d %s: it took %d. %s", amount, elementName, dealt, describe(monster)))
	end
	return true
end

hit:separator(" ")
hit:groupType("god")
hit:register()
