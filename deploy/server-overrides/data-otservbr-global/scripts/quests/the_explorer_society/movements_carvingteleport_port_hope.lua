local destination = {
	[25018] = { position = Position(32498, 31622, 6) },
	[25019] = { position = Position(32665, 32735, 6) },
}

local carvingTeleportPortHope = MoveEvent()

function carvingTeleportPortHope.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return
	end

	local carvingTP = destination[item.uid]
	if not carvingTP then
		return
	end

	-- LunarisOT (P0-D): The Astral Portals done, premium (Angus: "you need to be a premium explorer to use the astral travel"),
	-- one orichalcum pearl; the mission storage alone (the questline is lib/quests/the_explorer_society.lua's)
	if player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.TheAstralPortals) >= 56 and player:isPremium() and player:removeItem(5021, 1) then
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		player:teleportTo(carvingTP.position)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		player:teleportTo(fromPosition)
	end
	return true
end

carvingTeleportPortHope:type("stepin")

for index, value in pairs(destination) do
	carvingTeleportPortHope:uid(index)
end

carvingTeleportPortHope:register()
