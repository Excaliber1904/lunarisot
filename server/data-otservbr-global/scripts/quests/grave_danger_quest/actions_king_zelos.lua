local config = {
	boss = {
		name = "King Zelos",
		position = Position(33443, 31545, 13),
	},
	requiredLevel = 250,
	playerPositions = {
		{ pos = Position(33485, 31546, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33485, 31547, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33485, 31548, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33485, 31545, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33485, 31544, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33486, 31546, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33486, 31547, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33486, 31548, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33486, 31545, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
		{ pos = Position(33486, 31544, 13), teleport = Position(33436, 31572, 13), effect = CONST_ME_TELEPORT },
	},
	specPos = {
		from = Position(33414, 31520, 13),
		to = Position(33474, 31574, 13),
	},
	exit = Position(32172, 31918, 8),
}

local lever = BossLever(config)

-- The fight: four risen lich knights first, then King Zelos. The lever used to create only Zelos (players were put
-- straight into his chamber, and the zone left out the knight rooms), and the ritual timer was registered on Zelos
-- himself. Zelos' storage 1 holds the start of the ritual until the last knight dies; zelos_init then stores the
-- seconds the knights took, which set how much damage Zelos takes (creaturescripts_king_zelos.lua).
local knights = {
	{ name = "Rewar The Bloody", position = Position(33463, 31562, 13) },
	{ name = "The Red Knight", position = Position(33423, 31562, 13) },
	{ name = "Magnor Mournbringer", position = Position(33463, 31529, 13) },
	{ name = "Nargol the Impaler", position = Position(33423, 31529, 13) },
}

lever.createBoss = function()
	local zelos = Game.createMonster(config.boss.name, config.boss.position, true, true)
	if not zelos then
		return false
	end
	zelos:registerEvent("BossLeverOnDeath")
	zelos:setStorageValue(1, os.time())
	for _, knight in ipairs(knights) do
		local monster = Game.createMonster(knight.name, knight.position, true, true)
		if monster then
			monster:registerEvent("zelos_init")
		end
	end
	return true
end
lever:position(Position(33484, 31546, 13))
lever:register()
