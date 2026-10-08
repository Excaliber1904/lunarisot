FAMILIAR_ID = {
	[VOCATION.BASE_ID.SORCERER] = { id = 994, name = "Sorcerer familiar" },
	[VOCATION.BASE_ID.DRUID] = { id = 993, name = "Druid familiar" },
	[VOCATION.BASE_ID.PALADIN] = { id = 992, name = "Paladin familiar" },
	[VOCATION.BASE_ID.KNIGHT] = { id = 991, name = "Knight familiar" },
	[VOCATION.BASE_ID.MONK] = { id = 1818, name = "Monk familiar" },
}

FAMILIAR_TIMER = {
	[1] = { storage = Global.Storage.FamiliarSummonEvent10, countdown = 10, message = "10 seconds" },
	[2] = { storage = Global.Storage.FamiliarSummonEvent60, countdown = 60, message = "one minute" },
}

function SendMessageFunction(playerId, message)
	if Player(playerId) then
		Player(playerId):sendTextMessage(MESSAGE_LOOT, "Your summon will disappear in less than " .. message)
	end
end

-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4); TibiaWiki "Familiars"): a familiar's 15 minutes stop
-- while its master is offline and while its master is in a room the familiar may not enter (the lever-boss rooms,
-- Zone:blockFamiliars, and Morshabaal's arena: FamiliarTimer.watchRoom); upstream kept only the end time (KV
-- "familiar-summon-time"), so they ran on. While the clock stands, the seconds left are in the KV "familiar-time-left".
-- The end's events (its removal, the last-minute messages) are kept here by player id with the familiar's id, emptied at
-- logout (upstream kept the messages' event ids in player storages, which a save keeps and a restart makes stale: such an
-- id could stop another script's event). The rooms' two zone callbacks: data/scripts/creaturescripts/familiar/on_room.lua.
-- (kept when the libs are loaded again, as a reload does: the clocks and the rooms live on)
FamiliarTimer = FamiliarTimer or {}
FamiliarTimer.events = FamiliarTimer.events or {} -- player id -> { familiar = creature id, ids = event ids }
FamiliarTimer.rooms = FamiliarTimer.rooms or {} -- zone name -> true, or "staff in" (staff's familiars may enter)

-- a room the familiar may not enter: its master's clock stands in it (Morshabaal's arena lets staff's familiars in)
function FamiliarTimer.watchRoom(zone, staffFamiliarsIn)
	FamiliarTimer.rooms[zone:getName()] = staffFamiliarsIn and "staff in" or true
end

-- whether the room of this name keeps the player's familiar out
function FamiliarTimer.keepsOut(zoneName, player)
	local room = FamiliarTimer.rooms[zoneName]
	return room ~= nil and not (room == "staff in" and player:getGroup():getAccess())
end

-- whether the player stands in such a room
function FamiliarTimer.inRoom(player)
	for _, zone in ipairs(player:getPosition():getZones() or {}) do
		if FamiliarTimer.keepsOut(zone:getName(), player) then
			return true
		end
	end
	return false
end

-- whether a familiar may be made for the player (as the login makes one, on_login.lua: premium, level 200)
function FamiliarTimer.allowed(player)
	return FAMILIAR_ID[player:getVocation():getBaseId()] ~= nil and player:isPremium() and player:getLevel() >= 200
end

-- the seconds its familiar has left, for the look texts (the seconds kept while its clock stands)
function FamiliarTimer.secondsLeft(player)
	local kept = player:kv():get("familiar-time-left")
	if type(kept) == "number" then
		return kept
	end
	return math.max(0, (player:kv():get("familiar-summon-time") or 0) - os.time())
end

-- the end's events stop
function FamiliarTimer.stop(playerId)
	local entry = FamiliarTimer.events[playerId]
	for _, event in ipairs(entry and entry.ids or {}) do
		stopEvent(event)
	end
	FamiliarTimer.events[playerId] = nil
end

-- the clock runs: the familiar goes in timeLeft seconds (seconds kept from before go: this clock replaces them). One
-- familiar to a master: another one whose clock ran goes now (left on the map when its master died and came back without
-- a logout, Player::despawn keeps the summons; or a second familiar of staff), as its own end is stopped here.
function FamiliarTimer.start(player, familiar, timeLeft)
	local playerId = player:getId()
	local entry = FamiliarTimer.events[playerId]
	if entry and entry.familiar ~= familiar:getId() then
		local before = Creature(entry.familiar)
		if before then
			before:remove()
		end
	end
	FamiliarTimer.stop(playerId)
	player:kv():remove("familiar-time-left")
	player:kv():set("familiar-summon-time", os.time() + timeLeft)
	local ids = { addEvent(RemoveFamiliar, timeLeft * 1000, familiar:getId(), playerId) }
	for _, warning in ipairs(FAMILIAR_TIMER) do
		ids[#ids + 1] = addEvent(SendMessageFunction, math.max(0, timeLeft - warning.countdown) * 1000, playerId, warning.message)
	end
	FamiliarTimer.events[playerId] = { familiar = familiar:getId(), ids = ids }
end

-- the clock stands: the seconds left are kept
function FamiliarTimer.pause(player)
	local playerKv = player:kv()
	if playerKv:get("familiar-time-left") then
		return false
	end
	local left = (playerKv:get("familiar-summon-time") or 0) - os.time()
	if left <= 0 then
		return false
	end
	playerKv:set("familiar-time-left", left)
	FamiliarTimer.stop(player:getId())
	return true
end

-- the player's familiar, if it is there
function FamiliarTimer.find(player)
	local name = player:getFamiliarName()
	if not name then
		return nil
	end
	for _, summon in ipairs(player:getSummons()) do
		if summon:getName():lower() == name:lower() then
			return summon
		end
	end
	return nil
end

-- the clock runs again from the seconds kept; a familiar gone while it waited comes back (not at its master's death:
-- the next login brings it; not for a master who may no longer have one: the seconds go)
function FamiliarTimer.resume(player, atDeath)
	local playerKv = player:kv()
	local left = playerKv:get("familiar-time-left")
	if type(left) ~= "number" then
		return false
	end
	if left <= 0 then
		playerKv:remove("familiar-time-left")
		return false
	end
	local familiar = FamiliarTimer.find(player)
	if familiar then
		FamiliarTimer.start(player, familiar, left)
		return true
	end
	if atDeath then
		return false
	end
	if not FamiliarTimer.allowed(player) then
		playerKv:remove("familiar-time-left")
		return false
	end
	-- (no room where its master stands: the clock keeps standing; else Player:createFamiliar starts it)
	return player:createFamiliar(player:getFamiliarName(), left) == true
end

-- its master out of such a room (Canary runs every afterLeave before the next room's afterEnter, game.cpp)
function FamiliarTimer.leaveRoom(player)
	if player:getHealth() <= 0 then
		-- (died in the room: the clock runs again now, as Player::death takes the dead out of the game at once and the
		-- respawn is no login; the familiar, which waited outside, stays a summon and comes to its master)
		FamiliarTimer.resume(player, true)
		return
	end
	-- (a moment later, and only for a master still in the game and not in another such room: the afterLeave of a logout
	-- comes after its onLogout, which kept the seconds; a player keeps their creature id across logins)
	local playerId = player:getId()
	addEvent(function()
		local stillHere = Player(playerId)
		if stillHere and not FamiliarTimer.inRoom(stillHere) then
			FamiliarTimer.resume(stillHere)
		end
	end, 0)
end

-- (its master may be out of the game: dead, before the respawn, Player::death keeps the summons)
function RemoveFamiliar(creatureId, playerId)
	local entry = FamiliarTimer.events[playerId]
	if entry and entry.familiar == creatureId then
		FamiliarTimer.events[playerId] = nil
	end
	local creature = Creature(creatureId)
	if creature then
		creature:remove()
	end
	local player = Player(playerId)
	if player then
		for sendMessage = 1, #FAMILIAR_TIMER do
			player:setStorageValue(FAMILIAR_TIMER[sendMessage].storage, -1)
		end
	end
	return true
end
