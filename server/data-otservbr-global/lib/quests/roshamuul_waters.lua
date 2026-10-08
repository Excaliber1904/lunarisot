-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Upper Roshamuul, Morax's Waters of Life (truth sheet
-- deploy/quests/truth/roshamuul-quest.md, "Waters of Life"; TibiaWiki's spoiler and TibiaWiki BR). Morax gives a pendulum;
-- in the Roshamuul Cistern the pendulum cuts the poison spines in the way, three levers set the water wheels going (each
-- player pulls all three), the stairway "$" then leads into the Shiversleep chamber, one player at a time: three
-- shiversleeps guard it ("Quickly now! Hypnotise the guardians before they throw you out."), the pendulum turns each into
-- a shimmying butterfly ("The shiversleep believes itself to be a butterfly."), and with no guardian left the instable
-- vortex on the chamber's west side leads into the reward room: a pile of bones with an essence of wishful thinking ("You have
-- found essence of wishful thinking."), "<cough> What a foul stench! Best get out quickly." and stairs out. Too long in
-- the chamber or the reward room: thrown out to the safe zone. Morax hears of it ("waters", "guardian") and lets the
-- player keep the essence (TibiaWiki). Once per character (BR).
-- Ours, no source giving them: the times (the chamber 3 minutes, the reward room 1 minute, a lever 2 minutes as
-- TibiaWiki's screenshots suggest, a cut spine 5 minutes), where the guardians stand, the levers on the ruined
-- foundations beside TibiaWiki's marks (none on our map but the first), the lines when the stairway or the vortex refuses
-- and when a player is thrown out.
local RS = Roshamuul
RS.Waters = RS.Waters or {}
local W = RS.Waters
local K = Storage.Quest.U10_30.RoshamuulQuest

W.PENDULUM, W.ESSENCE = 20141, 20139
W.TAKEN, W.ESSENCE_FOUND, W.DONE = 1, 2, 3 -- WatersOfLife

-- the levers by the water wheels (bit per lever), on and back after 2 minutes
W.LEVER, W.LEVER_PULLED, W.LEVER_AID = 9110, 9111, 41205
W.LEVERS = {
	["33677,32276,8"] = 1, -- on our map (TibiaWiki's first mark)
	["33677,32280,8"] = 2, -- TibiaWiki's 33676,32281,8: on the ruined foundation beside it (the mark's square is a room's floor)
	["33698,32262,8"] = 4, -- TibiaWiki's 33699,32262,8: on the ruined foundation beside it (the mark's square leads to a stair)
}
W.ALL_LEVERS = 7
W.LEVER_BACK_MS = 2 * 60 * 1000

-- the poison spines in the way: cut by the pendulum to a stump that lets players pass, grown back after 5 minutes
W.SPINES = { [20191] = 20194, [20192] = 20195, [20193] = 20197 }
W.SPINE_BACK_MS = 5 * 60 * 1000

-- the stairway "$" into the chamber, the chamber, the vortex, the reward room (its pile of bones: a quest container
-- that does not rot), the ways out
W.STAIRWAY_AID, W.VORTEX_AID, W.BONES_UID, W.EXIT_AID = 41206, 41207, 41208, 41209
W.BONES = 4285
W.CHAMBER_ARRIVAL = Position(33693, 32266, 10)
-- the box the timers and the login look at: it holds every square walked from the arrival (248 on the live server, the
-- pool and its unexplored north part; nothing leads out on foot: test rs10_waters)
W.CHAMBER = { from = Position(33678, 32253, 10), to = Position(33694, 32277, 10) }
W.GUARDIANS = { Position(33688, 32268, 10), Position(33686, 32272, 10), Position(33690, 32274, 10) }
W.ROOM_ARRIVAL = Position(33682, 32272, 11)
W.ROOM = { from = Position(33681, 32270, 11), to = Position(33683, 32274, 11) }
W.EXIT_TO = Position(33675, 32304, 7) -- TibiaWiki: the reward room's stairs lead out here
W.SAFE_ZONE = Position(33673, 32279, 11) -- TibiaWiki: where a player who stays too long is thrown
W.CHAMBER_MS, W.ROOM_MS = 3 * 60 * 1000, 60 * 1000
-- a throw-out the engine refused (its teleport guard) is tried again; a spine waits while someone stands on its stump
W.THROW_RETRY_MS, W.THROW_TRIES = 2000, 5
W.SPINE_WAIT_MS, W.SPINE_WAIT_TRIES = 10 * 1000, 30

W.LINES = {
	guardians = "Quickly now! Hypnotise the guardians before they throw you out.",
	hypnotised = "The shiversleep believes itself to be a butterfly.",
	water = "The water wheel powers up again.",
	essence = "You have found essence of wishful thinking.",
	stench = "<cough> What a foul stench! Best get out quickly.",
	-- ours
	noLevers = "The stairway leads nowhere while the water wheels stand still.",
	occupied = "Someone is already facing the guardians. Try again later.",
	guarded = "The guardians still hold the vortex.",
	thrown = "The guardians have thrown you out.",
	stenchOut = "The foul stench drives you out.",
}

-- The three cistern stairs this task takes over (lib/quests/roshamuul.lua's RS.UPPER_OBJECTS gives them their ids at
-- startup): on the map file they lead to 0,0,0, and their step events by action id do the leading. tools/quest-audit
-- reads StartupTeleports, so it does not report them as stairs that lead nowhere.
StartupTeleports = rawget(_G, "StartupTeleports") or {}
for _, p in ipairs({ Position(33675, 32274, 11), Position(33683, 32274, 10), Position(33682, 32273, 11) }) do
	local listed = false
	for _, e in ipairs(StartupTeleports) do
		local q = e.itemPos
		listed = listed or (q ~= nil and q.x == p.x and q.y == p.y and q.z == p.z) -- once, also after a reload of the libs
	end
	if not listed then
		StartupTeleports[#StartupTeleports + 1] = { itemId = false, itemPos = p, by = "Roshamuul.Waters (action ids 41206, 41207, 41209)" }
	end
end

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local function inside(p, box)
	return p.z == box.from.z and p.x >= box.from.x and p.x <= box.to.x and p.y >= box.from.y and p.y <= box.to.y
end

local function token()
	return os.time() .. ":" .. math.random(1000000)
end

function W.state(player)
	return math.max(0, player:getStorageValue(K.WatersOfLife))
end

-- "yes" to Morax: the task and the pendulum (nothing without room for it). True when taken.
function W.take(player)
	if W.state(player) >= W.TAKEN then
		return false
	end
	if not RS.give(player, W.PENDULUM, 1) then
		return false
	end
	player:setStorageValue(K.WatersOfLife, W.TAKEN)
	RS.startUpper(player)
	return true
end

-- "pendulum" to Morax while the task runs: a lost pendulum comes back ("...but you hold it": CipSoft's line). True when
-- the player holds one afterwards.
function W.pendulumBack(player)
	if player:getItemCount(W.PENDULUM) > 0 then
		return true
	end
	if W.state(player) ~= W.TAKEN then
		return false
	end
	return RS.give(player, W.PENDULUM, 1)
end

-- "guardian" to Morax with the essence found: done (he lets the player keep it)
function W.report(player)
	if W.state(player) ~= W.ESSENCE_FOUND then
		return false
	end
	player:setStorageValue(K.WatersOfLife, W.DONE)
	RS.checkSleepwalking(player)
	return true
end

-- the levers: square -> the token of its timer
W.pulled = W.pulled or {}

local function leverBack(position, t)
	local k = key(position)
	if W.pulled[k] ~= t then
		return
	end
	W.pulled[k] = nil
	local tile = Tile(position)
	local lever = tile and tile:getItemById(W.LEVER_PULLED)
	if lever then
		lever:transform(W.LEVER)
		local back = tile:getItemById(W.LEVER)
		if back then
			back:setActionId(W.LEVER_AID)
		end
	end
end

-- a lever pulled: "pulled" (counted for the player), or false (no task, or not one of the three: the lever stays)
function W.pullLever(player, lever)
	local p = lever:getPosition()
	local bit = W.LEVERS[key(p)]
	if not bit or lever:getId() ~= W.LEVER or W.state(player) ~= W.TAKEN then
		return false
	end
	local levers = math.max(0, player:getStorageValue(K.WatersLevers))
	if math.floor(levers / bit) % 2 == 0 then
		player:setStorageValue(K.WatersLevers, levers + bit)
	end
	local t = token()
	W.pulled[key(p)] = t
	lever:transform(W.LEVER_PULLED)
	-- the transform made a new item: the action id goes on it again (Canary's transform to another type drops it)
	local tile = Tile(p)
	local pulled = tile and tile:getItemById(W.LEVER_PULLED)
	if pulled then
		pulled:setActionId(W.LEVER_AID)
	end
	addEvent(leverBack, W.LEVER_BACK_MS, Position(p.x, p.y, p.z), t)
	p:sendMagicEffect(CONST_ME_WATERSPLASH)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.water)
	return "pulled"
end

-- the spines: square -> the token of its regrowth
W.cut = W.cut or {}

local function spineBack(position, stumpId, spineId, t, tries)
	local k = key(position)
	if W.cut[k] ~= t then
		return
	end
	local tile = Tile(position)
	local stump = tile and tile:getItemById(stumpId)
	tries = tries or 0
	if stump and tile:getTopCreature() and tries < W.SPINE_WAIT_TRIES then
		-- someone stands on the stump: the spine waits, as a gravel stone does (RS.stoneBack)
		addEvent(spineBack, W.SPINE_WAIT_MS, position, stumpId, spineId, t, tries + 1)
		return
	end
	W.cut[k] = nil
	if stump then
		stump:transform(spineId)
	end
end

-- the pendulum used: on a poison spine (cut), on a guardian of the player's visit (hypnotised), else false
function W.usePendulum(player, target)
	if type(target) ~= "userdata" then
		return false
	end
	local creature = Creature(target)
	if creature then
		return W.hypnotise(player, creature)
	end
	local stumpId = W.SPINES[target:getId()]
	if not stumpId then
		return false
	end
	local p = target:getPosition()
	local spineId = target:getId()
	local t = token()
	W.cut[key(p)] = t
	target:transform(stumpId)
	p:sendMagicEffect(CONST_ME_POFF)
	addEvent(spineBack, W.SPINE_BACK_MS, Position(p.x, p.y, p.z), stumpId, spineId, t)
	return "cut"
end

-- The chamber, one visit at a time: W.visit = { playerId, token, guardians = { id = true }, butterflies = { id = true } }
-- while one runs (kept through a reload of the libs: RS.Waters is)

-- the player of the visit, while in the chamber or the reward room
local function visitor()
	local v = W.visit
	local player = v and Player(v.playerId)
	if player and (inside(player:getPosition(), W.CHAMBER) or inside(player:getPosition(), W.ROOM)) then
		return player
	end
	return nil
end

-- the visit's creatures go (guardians and butterflies alike)
local function clearCreatures(v)
	for _, list in ipairs({ v.guardians, v.butterflies }) do
		for id in pairs(list) do
			local creature = Creature(id)
			if creature then
				creature:remove()
			end
		end
	end
end

function W.endVisit()
	local v = W.visit
	if v then
		clearCreatures(v)
		W.visit = nil
	end
end

local function throwOut(t, tries)
	local v = W.visit
	if not v or v.token ~= t then
		return
	end
	local player = visitor()
	if player then
		local inRoom = inside(player:getPosition(), W.ROOM)
		if player:teleportTo(W.SAFE_ZONE) then
			W.SAFE_ZONE:sendMagicEffect(CONST_ME_TELEPORT)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, inRoom and W.LINES.stenchOut or W.LINES.thrown)
		else
			-- refused (the engine's teleport guard): the visit stays, and the throw is tried again
			tries = (tries or 0) + 1
			if tries < W.THROW_TRIES then
				addEvent(throwOut, W.THROW_RETRY_MS, t, tries)
				return
			end
			logger.error("[LunarisOT] Waters of Life: {} could not be thrown out of the chamber ({} tries)", player:getName(), tries)
		end
	end
	W.endVisit()
end

-- the guardians still standing (not hypnotised, not killed)
function W.guardiansLeft(v)
	local n = 0
	for id in pairs(v and v.guardians or {}) do
		if Creature(id) then
			n = n + 1
		end
	end
	return n
end

-- "$" stepped on: "entered", "levers" (not all three pulled with the task), "occupied", or false (no task: the
-- stairway does nothing)
function W.enterChamber(player)
	if W.state(player) ~= W.TAKEN then
		return false
	end
	if math.max(0, player:getStorageValue(K.WatersLevers)) < W.ALL_LEVERS then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.noLevers)
		return "levers"
	end
	if visitor() then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.occupied)
		return "occupied"
	end
	W.endVisit()
	if not player:teleportTo(W.CHAMBER_ARRIVAL) then
		return false
	end
	local v = { playerId = player:getId(), token = token(), guardians = {}, butterflies = {} }
	W.visit = v
	for _, p in ipairs(W.GUARDIANS) do
		local guardian = Game.createMonster("Shiversleep", p, false, true)
		if guardian then
			v.guardians[guardian:getId()] = true
		end
	end
	W.CHAMBER_ARRIVAL:sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.guardians)
	addEvent(throwOut, W.CHAMBER_MS, v.token)
	return "entered"
end

-- a guardian of the player's own visit hypnotised: it becomes a shimmying butterfly
function W.hypnotise(player, creature)
	local v = W.visit
	if not v or v.playerId ~= player:getId() or not v.guardians[creature:getId()] then
		return false
	end
	local p = creature:getPosition()
	v.guardians[creature:getId()] = nil
	creature:remove()
	local butterfly = Game.createMonster("Shimmying Butterfly", p, false, true)
	if butterfly then
		v.butterflies[butterfly:getId()] = true
	end
	p:sendMagicEffect(CONST_ME_SOUND_PURPLE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.hypnotised)
	return "hypnotised"
end

-- the vortex stepped on: "room" (into the reward room), "guarded", or false (not the visit's player)
function W.useVortex(player)
	local v = W.visit
	if not v or v.playerId ~= player:getId() then
		return false
	end
	if W.guardiansLeft(v) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.guarded)
		return "guarded"
	end
	if not player:teleportTo(W.ROOM_ARRIVAL) then
		return false
	end
	-- the chamber's butterflies stay there; the reward room has its own, shorter time
	v.token = token()
	addEvent(throwOut, W.ROOM_MS, v.token)
	W.ROOM_ARRIVAL:sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.stench)
	return "room"
end

-- the pile of bones: the essence of wishful thinking, once (QuestChest's messages)
function W.openBones(player)
	if W.state(player) ~= W.TAKEN then
		QuestChest.empty(player, W.BONES)
		return false
	end
	local what = QuestChest.describe(W.ESSENCE, 1)
	if not QuestChest.canTake(player, what, ItemType(W.ESSENCE):getWeight() / 100) then
		return false
	end
	if not RS.room(player, W.ESSENCE, 1) or not player:addItem(W.ESSENCE, 1, false) then
		QuestChest.noRoom(player, what)
		return false
	end
	player:setStorageValue(K.WatersOfLife, W.ESSENCE_FOUND)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, W.LINES.essence)
	return true
end

-- Login in the chamber or the reward room (a relog, a crash, a restart): the visit's own player stays while it lasts
-- (its timer still throws out); anyone else goes to the safe zone, as the chamber has no other way out. True when moved.
function W.onLogin(player)
	local p = player:getPosition()
	if not inside(p, W.CHAMBER) and not inside(p, W.ROOM) then
		return false
	end
	local v = W.visit
	if v and v.playerId == player:getId() then
		return false
	end
	if player:teleportTo(W.SAFE_ZONE) then
		return true
	end
	logger.error("[LunarisOT] Waters of Life: {} logged in inside the chamber and could not be moved out", player:getName())
	return false
end

-- the reward room's stairs: out, and the visit ends
function W.leave(player)
	if not player:teleportTo(W.EXIT_TO) then
		return false
	end
	W.EXIT_TO:sendMagicEffect(CONST_ME_TELEPORT)
	local v = W.visit
	if v and v.playerId == player:getId() then
		W.endVisit()
	end
	return true
end

-- The Quest Log's text (ours: no source records it; catalog 060_roshamuul.lua)
function W.questLog(player)
	local state = W.state(player)
	if state >= W.DONE then
		return "The waters of Roshamuul flow again. Morax let you keep the essence of wishful thinking the guardians watched over."
	end
	if state == W.ESSENCE_FOUND then
		return "You found the essence of wishful thinking the guardians watched over. Tell Morax about the waters and the guardians."
	end
	local levers, pulled = math.max(0, player:getStorageValue(K.WatersLevers)), 0
	for _, bit in pairs(W.LEVERS) do
		if math.floor(levers / bit) % 2 == 1 then
			pulled = pulled + 1
		end
	end
	return string.format("Morax wants the waters of the city to flow again. In the Roshamuul Cistern pull the three levers by the water wheels, cut through the poison spines with his pendulum, hypnotise the shiversleeps that guard the deepest chamber with it and take the essence they guard. Levers pulled: %d/3.", pulled)
end
