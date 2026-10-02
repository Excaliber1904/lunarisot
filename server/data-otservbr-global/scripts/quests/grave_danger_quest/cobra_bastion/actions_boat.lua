-- LunarisOT (2026-10-01): the way onto the Cobra Bastion island. TibiaWiki ("Cobra Bastion"): only players of level 250
-- or higher reach it; TibiaWiki BR: use the small boat at the broken bridge north of Ankrahmun. The boat (action id
-- 30255, 33315,32647,6) takes a player of level 250+ to the island, the hawser there (30256, 33384,32626,7) brings
-- anyone back. Both ends are protection zones; a free square comes first, so arriving players don't share a square
-- (on Optional PvP the engine refuses every spell to a player who isn't the first on its square).
local LEVEL = 250
local ISLAND = { Position(33385, 32627, 7), Position(33384, 32627, 7) }
local BRIDGE = { Position(33314, 32647, 6), Position(33313, 32647, 6) }

CobraBastionBoat = { level = LEVEL, island = ISLAND, bridge = BRIDGE }

local function sail(player, spots)
	local destination = spots[1]
	for _, spot in ipairs(spots) do
		local tile = Tile(spot)
		if tile and not tile:getTopCreature() then
			destination = spot
			break
		end
	end
	player:getPosition():sendMagicEffect(CONST_ME_WATERSPLASH)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_WATERSPLASH)
end

local boat = Action()

function boat.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getLevel() < LEVEL then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Only adventurers of level " .. LEVEL .. " or higher may sail to the Cobra Bastion.")
		return true
	end
	sail(player, ISLAND)
	return true
end

boat:aid(30255)
boat:register()

local hawser = Action()

function hawser.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	sail(player, BRIDGE)
	return true
end

hawser:aid(30256)
hawser:register()
