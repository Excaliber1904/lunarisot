-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Upper Roshamuul, the Dream Butterfly's Mend What's Broken (truth sheet
-- deploy/quests/truth/roshamuul-quest.md, "Mend What's Broken"; TibiaWiki's spoiler and "Objects (Broken Dream)",
-- TibiaWiki BR and its screenshots, s2ward's transcript). The talk is npc/dream_butterfly.lua's; the objects, the faces,
-- the pond and the reward room are scripts/quests/roshamuul_quest/actions_mend.lua's; their ids are set at startup
-- (lib/quests/roshamuul.lua, RS.UPPER_OBJECTS).
--
-- "mend" then "free" takes the task: set three of the Dream Butterfly's brethren free. The glimmering plants of Upper
-- Roshamuul give a broken dream now and then (else their rubbish or nothing; plain for 5 minutes after a use); broken
-- dreams also drop from retching horrors and terrorsleeps. A broken dream used on a half-buried face's mouth crumbles,
-- mends a nightmare or frees a shimmying butterfly; after a creature the face is tranquil for 3 minutes. Three freed
-- (at most three a task, 10.36): "mend" reports it, and the southernmost pond near the Dream Butterfly leads into a room
-- with a chest: 2 essences of wishful thinking. Again 2 hours after. 100 butterflies freed: Dream Wright (344). A player
-- who killed a shimmying butterfly is cursed by the Dream Butterfly (TibiaWiki: "when you next speak to it"; BR: a chance
-- at the report, which is then made again).
-- Ours, no source giving them: the chances (TibiaWiki: a broken dream "fairly low"), which rubbish each plant gives,
-- the faces working only for a player with the task and fewer than three freed, a freed butterfly flitting away after
-- 30 seconds, at most three nightmares of a face alive at once, the reward room's minute, the curse's damage and its
-- moment (the greeting, every time).
local RS = Roshamuul
RS.Mend = RS.Mend or {}
local D = RS.Mend
local K = Storage.Quest.U10_30.RoshamuulQuest

D.BROKEN_DREAM, D.ESSENCE = 20029, 20139
D.TAKEN, D.REPORTED, D.DONE = 1, 2, 3 -- MendWhatsBroken
D.FREE = 3 -- butterflies a task
D.WAIT = 2 * 60 * 60 -- again 2 hours after the reward (BR)
D.DREAM_WRIGHT = 100 -- butterflies freed in all (BR; TibiaWiki: the 34th task, 102)

-- The glimmering plants (usable) and their plain look for 5 minutes after a use (paired by the client's pictures), and
-- the rubbish each gives
D.OBJECTS = {
	[20099] = { used = 20118, rubbish = "poke" }, -- sleepless twine
	[20100] = { used = 20119, rubbish = "poke" }, -- sleepless twine
	[20101] = { used = 20116, rubbish = "cypress" }, -- tall dusky cypress
	[20102] = { used = 20117, rubbish = "cypress" }, -- tall gloomy cypress
	[20103] = { used = 20111, rubbish = "crystal" }, -- ether captor
	[20104] = { used = 20112, rubbish = "poke" }, -- rooted evil
	[20105] = { used = 20109, rubbish = "poke" }, -- pester maws
	[20106] = { used = 20113, rubbish = "poke" }, -- crimson fin
	[20107] = { used = 20114, rubbish = "poke" }, -- cormo dementi
	[20108] = { used = 20115, rubbish = "eggs" }, -- blister egg plant
}
-- TibiaWiki's outcomes and their messages (BR's screenshot for "poke")
D.RUBBISH = {
	poke = { { item = 3110, text = "You poke into the thing, but there's only some rubbish inside." } }, -- piece of iron
	cypress = {
		{ item = 3106, text = "A twig dropped out of the cypress. It's rubbish." }, -- old twig
		{ item = 3129, text = "You shook some leaves off the cypress. They're rubbish." }, -- some leaves
	},
	crystal = { { item = 16279, text = "You shake out the glowing contents, but it's only dew and rubbish." } }, -- crystal rubbish
	eggs = { { item = 3109, text = "You cut open the eggs, but there's only rubbish inside." } }, -- rubbish
}
D.ODDS = { dream = 10, rubbish = 30 } -- out of 100, the rest "Nothing happens."
D.OBJECT_BACK_MS = 5 * 60 * 1000

-- The five half-buried faces whose mouths take a broken dream (TibiaWiki's, BR's), by the mouth's square
D.FACES = {
	["33585,32348,7"] = true,
	["33593,32374,7"] = true,
	["33659,32387,7"] = true,
	["33653,32400,7"] = true,
	["33651,32439,7"] = true,
}
D.MOUTHS = { 20032, 20036, 20041, 20044 }
D.FACE_ODDS = { nightmare = 20, butterfly = 30 } -- out of 100, the rest the dream crumbles
D.FACE_REST = 3 * 60
D.FLIT_MS = 30 * 1000
D.NIGHTMARES_PER_FACE = 3

-- The pond and its room
D.POND_AID, D.CHEST_UID, D.ROOM_STAIRS_AID = 41212, 41213, 41214
D.ROOM_ARRIVAL = Position(33719, 32400, 8)
D.ROOM = { from = Position(33716, 32395, 8), to = Position(33721, 32401, 8) } -- every square walked from the arrival (test rs12_mend)
D.POND_OUT = Position(33719, 32396, 7)
D.ROOM_MS = 60 * 1000
D.OUT_RETRY_MS, D.OUT_TRIES = 2000, 5 -- a move out the engine's teleport guard refused is tried again

-- the room's stairs lead to 0,0,0 on the map file and their step event by action id does the leading: listed for
-- tools/quest-audit (as roshamuul_waters.lua's), once
StartupTeleports = rawget(_G, "StartupTeleports") or {}
do
	local listed = false
	for _, e in ipairs(StartupTeleports) do
		local q = e.itemPos
		listed = listed or (q ~= nil and q.x == 33720 and q.y == 32399 and q.z == 8)
	end
	if not listed then
		StartupTeleports[#StartupTeleports + 1] = { itemId = false, itemPos = Position(33720, 32399, 8), by = "Roshamuul.Mend (action id 41214)" }
	end
end

D.LINES = {
	nothing = "Nothing happens.",
	found = "You found a broken dream.",
	crumbles = "The Broken Dream crumbles in your hands.",
	nightmare = "Uh-oh. You mended a nightmare.",
	butterfly = "A dream butterfly emerges and flits, flits, flits away. Hurray!",
	tranquil = "The huge face seems tranquil, now. Its dreams are whole... for a while.",
	tooLong = "You took too long. You find yourself outside again.",
}

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local function token()
	return os.time() .. ":" .. math.random(1000000)
end

function D.state(player)
	return math.max(0, player:getStorageValue(K.MendWhatsBroken))
end

function D.freed(player)
	return math.max(0, player:getStorageValue(K.MendFreed))
end

-- what "mend" is now: "offer" (never taken), "notyet" (taken, fewer than three freed), "report" (three freed),
-- "reward" (reported, the chest not opened), "rest" (done less than 2 hours ago), "again" (done, the wait over)
function D.talkState(player)
	local state = D.state(player)
	if state == D.TAKEN then
		return D.freed(player) >= D.FREE and "report" or "notyet"
	end
	if state == D.REPORTED then
		return "reward"
	end
	if state == D.DONE then
		return RS.value(player, K.MendNext) > os.time() and "rest" or "again"
	end
	return "offer"
end

function D.take(player)
	player:setStorageValue(K.MendWhatsBroken, D.TAKEN)
	player:setStorageValue(K.MendFreed, 0)
	RS.startUpper(player)
end

-- "mend" with three freed: the pond open, the task counted, Dream Wright with the 100th butterfly. True when reported.
function D.report(player)
	if D.state(player) ~= D.TAKEN or D.freed(player) < D.FREE then
		return false
	end
	player:setStorageValue(K.MendWhatsBroken, D.REPORTED)
	player:setStorageValue(K.MendTimes, RS.value(player, K.MendTimes) + 1)
	if RS.value(player, K.MendFreedTotal) >= D.DREAM_WRIGHT and not player:hasAchievement("Dream Wright") then
		player:addAchievement("Dream Wright")
	end
	return true
end

-- the plants: square -> the token of its return
D.usedObjects = D.usedObjects or {}

local function objectBack(position, usedId, glimmerId, t)
	local k = key(position)
	if D.usedObjects[k] ~= t then
		return
	end
	D.usedObjects[k] = nil
	local tile = Tile(position)
	local used = tile and tile:getItemById(usedId)
	if used then
		used:transform(glimmerId)
	end
end

-- a glimmering plant used: "dream", "rubbish", "nothing", "room" (no room for something it could give: the engine's
-- message, nothing rolled, and the plant stays as it is), or false (not one of them)
function D.useObject(player, item)
	local object = D.OBJECTS[item:getId()]
	if not object then
		return false
	end
	-- room for every outcome before the roll: a refused outcome is never a free roll again
	local outcomes = { D.BROKEN_DREAM }
	for _, r in ipairs(D.RUBBISH[object.rubbish]) do
		outcomes[#outcomes + 1] = r.item
	end
	for _, id in ipairs(outcomes) do
		local ok, why = RS.room(player, id, 1)
		if not ok then
			player:sendCancelMessage(why)
			return "room"
		end
	end
	local roll = math.random(100)
	local outcome, give, text = "nothing", nil, D.LINES.nothing
	if roll <= D.ODDS.dream then
		outcome, give, text = "dream", D.BROKEN_DREAM, D.LINES.found
	elseif roll <= D.ODDS.dream + D.ODDS.rubbish then
		local choices = D.RUBBISH[object.rubbish]
		local r = choices[math.random(#choices)]
		outcome, give, text = "rubbish", r.item, r.text
	end
	if give and not RS.give(player, give, 1) then
		return "room"
	end
	local p = item:getPosition()
	local glimmerId, t = item:getId(), token()
	D.usedObjects[key(p)] = t
	item:transform(object.used)
	addEvent(objectBack, D.OBJECT_BACK_MS, Position(p.x, p.y, p.z), object.used, glimmerId, t)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
	return outcome
end

-- the faces: square -> os.time() until which it is tranquil, and the ids of the nightmares it mended
D.faceRest = D.faceRest or {}
D.faceNightmares = D.faceNightmares or {}

local function flitAway(id)
	local butterfly = Creature(id)
	if butterfly then
		butterfly:getPosition():sendMagicEffect(CONST_ME_POFF)
		butterfly:remove()
	end
end

local function nightmaresAlive(k)
	local alive = {}
	for _, id in ipairs(D.faceNightmares[k] or {}) do
		if Creature(id) then
			alive[#alive + 1] = id
		end
	end
	D.faceNightmares[k] = alive
	return #alive
end

-- a broken dream used on a mouth: "butterfly", "nightmare", "crumbles", "tranquil", or false (not a working face, no
-- task, three already freed: the dream is kept)
function D.useFace(player, dream, mouth)
	local p = mouth:getPosition()
	local k = key(p)
	if not D.FACES[k] or D.state(player) ~= D.TAKEN or D.freed(player) >= D.FREE then
		return false
	end
	if (D.faceRest[k] or 0) > os.time() then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, D.LINES.tranquil)
		return "tranquil"
	end
	local roll = math.random(100)
	local outcome = "crumbles"
	if roll <= D.FACE_ODDS.butterfly then
		outcome = "butterfly"
	elseif roll <= D.FACE_ODDS.butterfly + D.FACE_ODDS.nightmare and nightmaresAlive(k) < D.NIGHTMARES_PER_FACE then
		outcome = "nightmare"
	end
	dream:remove(1)
	if outcome == "butterfly" then
		local butterfly = Game.createMonster("Shimmying Butterfly", p, true, false)
		if butterfly then
			addEvent(flitAway, D.FLIT_MS, butterfly:getId())
		end
		local freed = D.freed(player) + 1
		player:setStorageValue(K.MendFreed, freed)
		player:setStorageValue(K.MendFreedTotal, RS.value(player, K.MendFreedTotal) + 1)
		player:refreshTrackedMissions()
		D.faceRest[k] = os.time() + D.FACE_REST
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, D.LINES.butterfly)
	elseif outcome == "nightmare" then
		local nightmare = Game.createMonster("Nightmare", p, true, false)
		if nightmare then
			local list = D.faceNightmares[k] or {}
			list[#list + 1] = nightmare:getId()
			D.faceNightmares[k] = list
		end
		D.faceRest[k] = os.time() + D.FACE_REST
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, D.LINES.nightmare)
	else
		p:sendMagicEffect(CONST_ME_POFF)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, D.LINES.crumbles)
	end
	return outcome
end

-- The reward room: player id -> the token of its minute
D.roomVisits = D.roomVisits or {}

local function inside(p, box)
	return p.z == box.from.z and p.x >= box.from.x and p.x <= box.to.x and p.y >= box.from.y and p.y <= box.to.y
end

local function tooLong(playerId, t, tries)
	if D.roomVisits[playerId] ~= t then
		return
	end
	local player = Player(playerId)
	if player and inside(player:getPosition(), D.ROOM) then
		if not player:teleportTo(D.POND_OUT) then
			-- refused (the engine's teleport guard): the visit stays, and the move is tried again
			tries = (tries or 0) + 1
			if tries < D.OUT_TRIES then
				addEvent(tooLong, D.OUT_RETRY_MS, playerId, t, tries)
				return
			end
			logger.error("[LunarisOT] Mend What's Broken: {} could not be moved out of the pond room ({} tries)", player:getName(), tries)
		else
			D.POND_OUT:sendMagicEffect(CONST_ME_TELEPORT)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, D.LINES.tooLong)
		end
	end
	D.roomVisits[playerId] = nil
end

-- the pond used: into the room with the reward waiting ("room"), else false (the engine's "You cannot use this object.")
function D.usePond(player)
	if D.state(player) ~= D.REPORTED then
		return false
	end
	if not player:teleportTo(D.ROOM_ARRIVAL) then
		return false
	end
	D.ROOM_ARRIVAL:sendMagicEffect(CONST_ME_WATERSPLASH)
	local t = token()
	D.roomVisits[player:getId()] = t
	addEvent(tooLong, D.ROOM_MS, player:getId(), t)
	return "room"
end

-- the chest: the essences once a task (QuestChest's messages; the plural written out: items.xml has none for the
-- essence, and the engine would make "essence of wishful thinkings")
function D.openChest(player)
	if D.state(player) ~= D.REPORTED then
		QuestChest.empty(player, 2472)
		return false
	end
	local what = "2 essences of wishful thinking"
	if not QuestChest.canTake(player, what, ItemType(D.ESSENCE):getWeight() * 2 / 100) then
		return false
	end
	if not RS.room(player, D.ESSENCE, 2) or not player:addItem(D.ESSENCE, 2, false) then
		QuestChest.noRoom(player, what)
		return false
	end
	player:setStorageValue(K.MendWhatsBroken, D.DONE)
	player:setStorageValue(K.MendNext, os.time() + D.WAIT)
	QuestChest.found(player, what)
	return true
end

-- the room's stairs, or a login inside it after the minute: beside the pond (the visit ends only once the player is out)
function D.leaveRoom(player)
	if player:teleportTo(D.POND_OUT) then
		D.roomVisits[player:getId()] = nil
		D.POND_OUT:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end
	return false
end

function D.onLogin(player)
	if inside(player:getPosition(), D.ROOM) and not D.roomVisits[player:getId()] then
		if D.leaveRoom(player) then
			return true
		end
		logger.error("[LunarisOT] Mend What's Broken: {} logged in inside the pond room and could not be moved out", player:getName())
	end
	return false
end

-- A shimmying butterfly killed (its death event): each player who hurt it is cursed at the next talk
function D.butterflyKilled(creature)
	for _, player in ipairs(RS.hitters(creature)) do
		player:setStorageValue(K.ButterflyKilled, 1)
	end
end

-- the Dream Butterfly's greeting: the curse (very minor damage, TibiaWiki), once. True when cursed.
function D.curse(player)
	if player:getStorageValue(K.ButterflyKilled) ~= 1 then
		return false
	end
	player:setStorageValue(K.ButterflyKilled, -1)
	local condition = Condition(CONDITION_CURSED)
	condition:setParameter(CONDITION_PARAM_DELAYED, 1)
	condition:addDamage(5, 2000, -5)
	player:addCondition(condition)
	player:getPosition():sendMagicEffect(CONST_ME_SMALLCLOUDS)
	return true
end

-- The Quest Log's text (ours: no source records it; catalog 060_roshamuul.lua)
function D.questLog(player)
	local state = D.state(player)
	if state >= D.DONE then
		return "You set three dream butterflies free and took the essences from the chest below the pond. Ask the Dream Butterfly about mending again two hours after."
	end
	if state == D.REPORTED then
		return "Three dream butterflies are free. Use the southernmost pond near the Dream Butterfly and take the essences from the chest below it."
	end
	return string.format("The Dream Butterfly wants its brethren set free. Use the glimmering plants of Upper Roshamuul for broken dreams, and use them on the mouths of the half-buried faces until three dream butterflies are free. Set free: %d/3.", math.min(D.freed(player), D.FREE))
end
