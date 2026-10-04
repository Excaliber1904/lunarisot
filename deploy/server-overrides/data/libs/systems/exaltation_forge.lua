if not ForgeMonster then
	ForgeMonster = {
		timeLeftToChangeMonsters = {},
		names = {
			[FORGE_NORMAL_MONSTER] = "normal",
			[FORGE_INFLUENCED_MONSTER] = "influenced",
			[FORGE_FIENDISH_MONSTER] = "fiendish",
		},
		chanceToAppear = {
			fiendish = 80,
			influenced = 20,
		},
		maxFiendish = 3,
		eventName = "ForgeMonster",
	}
end

function getFiendishMinutesLeft(leftTime)
	local secLeft = leftTime - os.time()
	local desc = "This monster will stay fiendish for less than"

	if math.floor(secLeft / 60) >= 1 then
		desc = desc .. " " .. math.floor(secLeft / 60) .. " minutes and"
		secLeft = secLeft - math.floor(secLeft / 60) * 60
	end

	if secLeft < 60 then
		desc = desc .. " " .. secLeft .. " seconds."
	end
	return desc
end

function ForgeMonster:getTimeLeftToChangeMonster(creature)
	local monster = Monster(creature)
	if monster then
		local leftTime = monster:getTimeToChangeFiendish()
		leftTime = leftTime or 0
		return getFiendishMinutesLeft(leftTime)
	end
	return 0
end

-- TibiaOT (forge chat, 2026-10-04): dust as in real Tibia (TibiaWiki "Fiendish and Influenced Creatures"). The killer
-- (or the summon's master) gets 1 to 3 dust a stack, and every member of its party who has a logout block and stands
-- within shared experience range of the creature (30 squares, the same floor or one above or below) gets the same
-- amount; only Premium characters get dust. Canary gave every member of a party with shared experience switched on a
-- roll of their own wherever they were (a member resting in a depot or another town got dust from every kill), and in
-- a party without it, nobody but the killer
local DUST_SHARE_RANGE = 30

local function giveForgeDust(player, amount)
	local totalDusts = player:getForgeDusts()
	local limitDusts = player:getForgeDustLevel()
	if totalDusts < limitDusts then
		-- (the amount really added: the limit can cut it)
		local given = math.min(amount, limitDusts - totalDusts)
		player:addForgeDusts(given)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You received " .. given .. " dust for the Exaltation Forge. You now have " .. player:getForgeDusts() .. " out of a maximum of " .. limitDusts .. " dust.")
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You did not receive " .. amount .. " dust" .. " for the Exaltation Forge because you have already reached the maximum of " .. limitDusts .. " dust.")
	end
end

-- the players who get a forge creature's dust: the killer, and its party's members with a logout block within range
function ForgeMonster.dustReceivers(creature, playerKiller)
	local receivers = { playerKiller }
	local party = playerKiller:getParty()
	if not party then
		return receivers
	end
	local position = creature:getPosition()
	local members = party:getMembers() or {}
	members[#members + 1] = party:getLeader()
	local seen = { [playerKiller:getId()] = true }
	for _, member in ipairs(members) do
		if member and not seen[member:getId()] then
			seen[member:getId()] = true
			local where = member:getPosition()
			if where and math.abs(where.z - position.z) <= 1 and math.abs(where.x - position.x) <= DUST_SHARE_RANGE and math.abs(where.y - position.y) <= DUST_SHARE_RANGE and member:hasCondition(CONDITION_INFIGHT) then
				receivers[#receivers + 1] = member
			end
		end
	end
	return receivers
end

function ForgeMonster:onDeath(creature, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
	if not creature then
		return true
	end

	local stack = creature:getForgeStack()
	if stack <= 0 or not killer then
		return true
	end

	local playerKiller = nil
	if killer:isPlayer() then
		playerKiller = killer
	elseif killer:getMaster() and killer:getMaster():isPlayer() then
		playerKiller = killer:getMaster()
	end
	if not playerKiller then
		return true
	end

	-- one roll for everyone: each stack 1 to 3 dust (a fiendish creature counts as 15 stacks)
	local forgeAmountMultiplier = (configManager.getFloat(configKeys.FORGE_AMOUNT_MULTIPLIER) or 3)
	local amount = math.random(stack, forgeAmountMultiplier * stack)
	for _, player in ipairs(ForgeMonster.dustReceivers(creature, playerKiller)) do
		if player:isPremium() then
			giveForgeDust(player, amount)
		end
	end
	return true
end

function ForgeMonster:onSpawn(creature)
	local monster = Monster(creature)
	if not monster then
		return false
	end

	local monsterType = monster:getType()
	if not monsterType then
		return false
	end

	local pos = monster:getPosition()
	local tile = Tile(pos)
	if tile and tile:hasFlag(TILESTATE_NOLOGOUT) then
		return false
	end

	Game.addInfluencedMonster(monster)
end

function ForgeMonster:pickFiendish()
	for _, cid in pairs(Game.getFiendishMonsters()) do
		if Monster(cid) then
			return cid
		end
	end
	return 0
end

function ForgeMonster:pickInfluenced()
	for _, cid in pairs(Game.getInfluencedMonsters()) do
		if Monster(cid) then
			return cid
		end
	end
	return 0
end

function ForgeMonster:pickClosestFiendish(creature)
	local player = Player(creature)
	if not player then
		return 0
	end

	local creatures = {}

	local playerPosition = player:getPosition()
	for _, cid in pairs(Game.getFiendishMonsters()) do
		if Monster(cid) then
			creatures[#creatures + 1] = { cid = cid, distance = Monster(cid):getPosition():getDistance(playerPosition) }
		end
	end

	if #creatures == 0 then
		return false
	end

	table.sort(creatures, function(a, b)
		return a.distance < b.distance
	end)
	return creatures[1].cid
end

function ForgeMonster:exceededMaxInfluencedMonsters()
	local totalMonsters = 0
	for _, cid in pairs(Game.getInfluencedMonsters()) do
		if Monster(cid) then
			totalMonsters = totalMonsters + 1
		end
	end
	local configMaxMonsters = configManager.getNumber(configKeys.FORGE_INFLUENCED_CREATURES_LIMIT)
	if totalMonsters >= configMaxMonsters then
		return true
	end
	return false
end
