local versperothPosition = Position(33075, 31878, 12)

-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): Versperoth's fight ends. OTServBR's loop ran until he died: a team that
-- left or died kept the battle on (no mound, Battle 1) and warzone 3's boss could not be reached by anyone until a
-- restart; a failed Game.createMonster did the same. Now a fight is a token (`fight.run`): it ends when no player is in
-- the room at a turn, or after FIGHT_LIMIT_SECONDS (ours; no source gives a limit), and the mound comes back. TibiaWiki's
-- spoiler: "Versperoth will appear for 20 seconds and then disappear for 10, repeating this many times. Each time
-- Versperoth disappears, 10 or so minions of Versperoth will spawn ... they have a lifetime of about 20 seconds."
-- Versperoth is a reward boss: each appearance is a new monster, and each removal left its participants in
-- _G.GlobalBosses for good (Player.inBossFight read them); they now pass to the next appearance.
local FIGHT_LIMIT_SECONDS = 30 * 60
-- his room, measured by a walk over the map (tools/mapaudit DUMPBOX + reach.php, 2026-10-14): x 33064-33086, y
-- 31869-31885, open to the warzone's path in the south-west
local ROOM = { fromX = 33064, toX = 33086, fromY = 31869, toY = 31885, z = 12 }

local fight = { run = 0, startedAt = 0, carried = nil }

local function removeMinion(mid)
	local monster = Monster(mid)
	if monster then
		monster:getPosition():sendMagicEffect(CONST_ME_POFF)
		monster:remove()
	end
end

local function playersInRoom()
	for _, player in ipairs(Game.getSpectators(versperothPosition, false, true, 11, 11, 9, 9)) do
		local p = player:getPosition()
		if p.z == ROOM.z and p.x >= ROOM.fromX and p.x <= ROOM.toX and p.y >= ROOM.fromY and p.y <= ROOM.toY then
			return true
		end
	end
	return false
end

-- the mound back (the hole away): the fight can start again
local function restoreMound()
	local tile = Tile(versperothPosition)
	if not tile then
		return
	end
	local hole = tile:getItemById(16172)
	if hole then
		hole:remove()
	end
	if not tile:getItemById(16173) then
		Game.createItem(16173, 1, versperothPosition)
	end
end

local function endFight(mid)
	local monster = mid and Monster(mid)
	if monster then
		_G.GlobalBosses[mid] = nil
		monster:remove()
	end
	fight.carried = nil
	fight.run = fight.run + 1
	Game.setStorageValue(Storage.Quest.U9_60.BigfootsBurden.Versperoth.Battle, 0)
	restoreMound()
end

local function executeVersperothBattle(run, mid)
	if run ~= fight.run or Game.getStorageValue(Storage.Quest.U9_60.BigfootsBurden.Versperoth.Battle) ~= 1 then
		return false
	end

	if mid then
		local monster = Monster(mid)
		if not monster then
			return false
		end

		Game.setStorageValue(Storage.Quest.U9_60.BigfootsBurden.Versperoth.Health, monster:getHealth())
		if not playersInRoom() or os.time() - fight.startedAt >= FIGHT_LIMIT_SECONDS then
			endFight(mid)
			return false
		end
		-- his participants so far go with him
		fight.carried = _G.GlobalBosses[mid]
		_G.GlobalBosses[mid] = nil
		monster:remove()
		local blood = Tile(versperothPosition):getItemById(2889)
		if blood then
			blood:remove()
		end

		local hole = Tile(versperothPosition):getItemById(16172)
		if not hole then
			Game.createItem(16172, 1, versperothPosition)
		end
		versperothPosition:sendMagicEffect(CONST_ME_POFF)

		local position, minionMonster
		for i = 1, 10 do
			position = Position(math.random(33070, 33081), math.random(31874, 31883), 12)
			minionMonster = Game.createMonster("Minion of Versperoth", position)
			position:sendMagicEffect(CONST_ME_TELEPORT)
			if minionMonster then
				addEvent(removeMinion, 20 * 1000, minionMonster:getId())
			end
		end
		addEvent(executeVersperothBattle, 10 * 1000, run)
		return
	end

	if fight.carried and not playersInRoom() then
		endFight(nil)
		return false
	end
	local monster = Game.createMonster("Versperoth", versperothPosition, false, true)
	if not monster then
		endFight(nil)
		return false
	end
	local id = monster:getId()
	if fight.carried then
		local stats = _G.GlobalBosses[id] or {}
		for guid, entry in pairs(fight.carried) do
			if stats[guid] == nil then
				stats[guid] = entry
			end
		end
		_G.GlobalBosses[id] = stats
		fight.carried = nil
	end
	local holee = Tile(versperothPosition):getItemById(16172)
	if holee then
		holee:remove()
	end
	versperothPosition:sendMagicEffect(CONST_ME_GROUNDSHAKER)
	monster:setHealth(Game.getStorageValue(Storage.Quest.U9_60.BigfootsBurden.Versperoth.Health))
	addEvent(executeVersperothBattle, 20 * 1000, run, id)
end

local versperothSpawn = MoveEvent()

function versperothSpawn.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if Game.getStorageValue(Storage.Quest.U9_60.BigfootsBurden.Versperoth.Battle) >= 1 then
		player:say("Versperoth has already been defeated in the last 30 minutes.", TALKTYPE_MONSTER_SAY)
		return true
	end
	player:teleportTo(Position(33072, 31877, 12))
	Game.setStorageValue(Storage.Quest.U9_60.BigfootsBurden.Versperoth.Battle, 1)
	Game.setStorageValue(Storage.Quest.U9_60.BigfootsBurden.Versperoth.Health, 100000)
	fight.run = fight.run + 1
	fight.startedAt = os.time()
	fight.carried = nil
	item:remove()
	executeVersperothBattle(fight.run)
	return true
end

versperothSpawn:type("stepin")
versperothSpawn:id(16173)
versperothSpawn:register()
