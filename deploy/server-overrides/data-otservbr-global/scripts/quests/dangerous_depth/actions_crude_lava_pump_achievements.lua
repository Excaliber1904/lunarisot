local transformid = {
	[27500] = 27502,
}

local function explosion(item)
	local centerPosition = item:getPosition()
	for x = centerPosition.x - 1, centerPosition.x + 1 do
		for y = centerPosition.y - 1, centerPosition.y + 1 do
			for z = centerPosition.z, centerPosition.z do
				if Tile(Position(x, y, z)) then
					if Tile(Position(x, y, z)) then
						local sqm = Position(x, y, z)
						sqm:sendMagicEffect(CONST_ME_FIREAREA)
					end
				end
			end
		end
	end
end

local dangerousDepthAchievements = Action()
function dangerousDepthAchievements.onUse(player, item)
	if not player then
		return true
	end

	explosion(item)

	-- the pump (27500) or the funnel south of it (27501): the funnel's square names the warzone
	local positionItem = item:getPosition()
	if item:getId() == 27500 then
		positionItem = Position(positionItem.x, positionItem.y + 1, positionItem.z)
	end
	local WarzoneIV = Position(33673, 32304, 15)
	local WarzoneV = Position(33679, 32310, 15)
	local WarzoneVI = Position(33685, 32304, 15)

	if positionItem == WarzoneIV then -- Warzone IV: The Baron from Below
		if player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheBaronFromBelowAchiev) < 1 then
			player:addAchievement("Buried the Baron")
			player:setStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheBaronFromBelowAchiev, 1)
		end
	end

	if positionItem == WarzoneV then -- Warzone V
		if player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheCountOfTheCoreAchiev) < 1 then
			player:addAchievement("His Days are Counted")
			player:setStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheCountOfTheCoreAchiev, 1)
		end
	end

	if positionItem == WarzoneVI then -- Warzone VI: The Duke of the Depths
		if player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheDukeOfTheDepthsAchiev) < 1 then
			player:addAchievement("Duked It Out")
			player:setStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheDukeOfTheDepthsAchiev, 1)
		end
	end

	if player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.LastAchievement) < 1 then
		if player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheDukeOfTheDepthsAchiev) == 1 and player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheBaronFromBelowAchiev) == 1 and player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.TheCountOfTheCoreAchiev) == 1 then
			player:addAchievement("Death in the Depths")
			player:setStorageValue(Storage.Quest.U11_50.DangerousDepths.Bosses.LastAchievement, 1)
		end
	end
	return true
end

-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): by square. It was bound to action id 57303, which no item on the map has,
-- so the three lava pumps behind the bosses gave nothing ("After killing the boss, exit by the teleporter to a room with
-- his Lava Pump. Destroy (use) it", TibiaWiki's spoiler): Buried the Baron, His Days are Counted, Duked It Out and Death
-- in the Depths were out of reach. The squares: each crude lava pump (27500) and the fragile lava funnel (27501) south of
-- it; nobody can stand on them (lesson L63).
for _, pump in ipairs({ Position(33673, 32303, 15), Position(33679, 32309, 15), Position(33685, 32303, 15) }) do
	dangerousDepthAchievements:position(pump)
	dangerousDepthAchievements:position(Position(pump.x, pump.y + 1, pump.z))
end
dangerousDepthAchievements:register()
