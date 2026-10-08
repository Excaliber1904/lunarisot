-- LunarisOT (owner, 2026-10-02): Grimvale's five minis (Bloodback, Darkfang, Sharpclaw, Shadowpelt, Black Vixen) can be
-- fought every 20 hours: TibiaWiki EN gives each of them a 20-hour cooldown (their infoboxes, "Category:Bosses with 20
-- Hours Cooldown"). The cooldown starts when the slab takes the player in (setBossCooldown below).
local config = {
	[1] = {
		teleportPosition = { x = 33167, y = 31977, z = 8 },
		bossName = "Bloodback",
		timeToFightAgain = 20, -- In hour (TibiaWiki: 20 hours; Canary had 10)
		timeToDefeat = 10, -- In minutes
		destination = Position(33182, 32012, 8),
		bossPosition = Position(33184, 32016, 8),
		specPos = {
			from = Position(33174, 32007, 8),
			to = Position(33191, 32020, 8),
		},
		exitPosition = Position(33167, 31978, 8),
	},
	[2] = {
		teleportPosition = { x = 33055, y = 31910, z = 9 },
		bossName = "Darkfang",
		timeToFightAgain = 20, -- In hour (TibiaWiki: 20 hours; Canary had 10)
		timeToDefeat = 10, -- In minutes
		destination = Position(33055, 31889, 9),
		bossPosition = Position(33062, 31890, 9),
		specPos = {
			from = Position(33050, 31883, 9),
			to = Position(33066, 31896, 9),
		},
		exitPosition = Position(33055, 31911, 9),
	},
	[3] = {
		teleportPosition = { x = 33128, y = 31971, z = 9 },
		bossName = "Sharpclaw",
		timeToFightAgain = 20, -- In hour (TibiaWiki: 20 hours; Canary had 10)
		timeToDefeat = 10, -- In minutes
		destination = Position(33121, 31998, 9),
		bossPosition = Position(33120, 32002, 9),
		specPos = {
			from = Position(33113, 31994, 9),
			to = Position(33126, 32007, 9),
		},
		exitPosition = Position(33128, 31972, 9),
	},
	[4] = {
		teleportPosition = { x = 33402, y = 32097, z = 9 },
		bossName = "Shadowpelt",
		timeToFightAgain = 20, -- In hour (TibiaWiki: 20 hours; Canary had 10)
		timeToDefeat = 10, -- In minutes
		destination = Position(33395, 32112, 9),
		bossPosition = Position(33384, 32114, 9),
		specPos = {
			from = Position(33376, 32107, 9),
			to = Position(33396, 32119, 9),
		},
		exitPosition = Position(33403, 32097, 9),
	},
	[5] = {
		teleportPosition = { x = 33442, y = 32051, z = 9 },
		bossName = "Black Vixen",
		timeToFightAgain = 20, -- In hour (TibiaWiki: 20 hours; Canary had 10)
		timeToDefeat = 10, -- In minutes
		destination = Position(33448, 32038, 9),
		bossPosition = Position(33450, 32034, 9),
		specPos = {
			from = Position(33442, 32027, 9),
			to = Position(33456, 32041, 9),
		},
		exitPosition = Position(33442, 32052, 9),
	},
	[6] = {
		teleportPosition = { x = 33180, y = 32011, z = 8 },
		exitPosition = Position(33167, 31978, 8),
	},
	[7] = {
		teleportPosition = { x = 33056, y = 31890, z = 9 },
		exitPosition = Position(33055, 31911, 9),
	},
	[8] = {
		teleportPosition = { x = 33120, y = 31996, z = 9 },
		exitPosition = Position(33128, 31972, 9),
	},
	[9] = {
		teleportPosition = { x = 33395, y = 32111, z = 9 },
		exitPosition = Position(33403, 32097, 9),
	},
	[10] = {
		teleportPosition = { x = 33446, y = 32040, z = 9 },
		exitPosition = Position(33442, 32052, 9),
	},
}

-- LunarisOT (P0-F, quest lane 2, 2026-10-08): each room's visits are counted, and a visit's ten-minute timer sends out
-- only its own visit: a player who went in after an earlier visit ended early was sent out by that visit's timer
-- (lesson L54; test deploy/tests/boss_portal_rooms.php)
local visits = {}

-- LunarisOT (P0-F, 2026-10-08): every square of a room's box counts. Spectators centres its box on whole squares and
-- halves its size downwards, so a room an odd number of squares across lost its last row or column: a player standing
-- there was not seen (a newcomer was let in and the fight's boss removed) nor sent out (lesson L54)
local function inRoom(box, onlyPlayers)
	local rx = math.ceil((box.to.x - box.from.x) / 2)
	local ry = math.ceil((box.to.y - box.from.y) / 2)
	local list = {}
	for _, creature in ipairs(Game.getSpectators(Position(box.from.x + rx, box.from.y + ry, box.from.z), false, onlyPlayers, rx, rx, ry, ry)) do
		local pos = creature:getPosition()
		if pos.z == box.from.z and pos.x >= box.from.x and pos.x <= box.to.x and pos.y >= box.from.y and pos.y <= box.to.y then
			list[#list + 1] = creature
		end
	end
	return list
end

local teleportBoss = MoveEvent()
function teleportBoss.onStepIn(creature, item, position, fromPosition)
	if not creature or not creature:isPlayer() then
		return false
	end
	for index, value in pairs(config) do
		if Tile(position) == Tile(value.teleportPosition) then
			if not value.specPos then
				creature:teleportTo(value.exitPosition)
				creature:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				return true
			end
			local spec = Spectators()
			spec:setOnlyPlayer(false)
			spec:setRemoveDestination(value.exitPosition)
			spec:setCheckPosition(value.specPos)
			spec:setCreatureDetect(inRoom(value.specPos, false))
			if spec:getPlayers() > 0 then
				creature:teleportTo(fromPosition, true)
				creature:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				creature:say("There's someone fighting with " .. value.bossName .. ".", TALKTYPE_MONSTER_SAY)
				return true
			end
			if not creature:canFightBoss(value.bossName) then
				creature:teleportTo(fromPosition, true)
				creature:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have to wait " .. value.timeToFightAgain .. " hours to face " .. value.bossName .. " again!")
				return true
			end
			spec:removeMonsters()
			local monster = Game.createMonster(value.bossName, value.bossPosition, true, true)
			if not monster then
				return true
			end
			creature:teleportTo(value.destination)
			creature:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			creature:setBossCooldown(value.bossName, os.time() + value.timeToFightAgain * 3600)
			creature:sendBosstiaryCooldownTimer()
			visits[index] = (visits[index] or 0) + 1
			local visit = visits[index]
			addEvent(function()
				if visits[index] ~= visit then
					return -- a later visit has the room now
				end
				spec:clearCreaturesCache()
				spec:setOnlyPlayer(true)
				spec:setCreatureDetect(inRoom(value.specPos, true))
				spec:removePlayers()
			end, value.timeToDefeat * 60 * 1000)
		end
	end
end

for index, value in pairs(config) do
	teleportBoss:position(value.teleportPosition)
end

teleportBoss:type("stepin")
teleportBoss:register()
