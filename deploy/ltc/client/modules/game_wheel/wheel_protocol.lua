-- Lunaris Client: the Wheel of Destiny's messages with our server (Canary v3.6.1, protocol 15.11), our own code.
--
-- Receiving: our own exact parser of the wheel message (0x5F). OTClient 4.1's own parser reads one byte our server
-- never sends (and two more when the task board feature is on), then throws away everything left in the network
-- packet: Canary sends its messages in batches, so a message right after a 0x5F (a step, a stats update) was lost.
-- The layout below is Canary's PlayerWheel::sendOpenWheelWindow (player_wheel.cpp), deploy/WHEEL-RESEARCH.md 2.1.
-- The parse only reads; the window gets the result in addEvent, outside the parse, so a window error can never make
-- OTClient parse the same message a second time (it does when our handler fails: it rewinds and runs its own).
-- g_game.onDestinyWheel still fires, with the arguments OTClient's own parser passes, for any other module.
--
-- Sending: the wheel again (0x61, our own creature id), the save (0x62, g_game.sendApplyWheelPoints: a dense list of
-- the 36 slices and 65535 for an empty vessel) and the gem actions (0xE7, written here: a gem's index as two bytes,
-- which our server reads when two come, deploy/canary/fixes/a06-gem-index.diff, so all 600 gems can be reached). The
-- server refuses any of them within 250 ms of another window action, and a save within 1 s ("You are exhausted.",
-- nothing else): every send goes through one queue that keeps those gaps. A save or gem action can say when it really
-- went out (onSent): its answer is a wheel message parsed after that (WheelNet.serial), never an older one.

WheelNet = {}

local OPCODE_WHEEL = 0x5F
local OPCODE_GEM_ACTION = 0xE7
local PROTOCOL = 1511 -- the only version our server speaks; any other: OTClient's own parser
WheelNet.NO_GEM = 65535
WheelNet.GEM_ACTIONS = { dismantle = 0, reveal = 1, rotate = 2, lock = 3, upgrade = 4 }

-- the server's message as a table (msg: anything with getU8/getU16/getU32, so the tests can feed their own bytes)
--   ownerId, canUse; then options (0 not the owner, 1 may add and remove, 2 may only add), vocation (1 knight,
--   2 paladin, 3 sorcerer, 4 druid, 5 monk), points (from levels), extraPoints (scrolls and the monk quest, the
--   monk byte below is already in it), slots[1..36], scrolls { itemId, points }, monkBonus, socketed (gem indexes in
--   vessel order Green, Red, Blue, Purple, empty vessels left out), gems { index, locked,
--   domain (0 Green, 1 Red, 2 Blue, 3 Purple), quality (0 lesser, 1 regular, 2 greater), mods {basic 1[, basic 2[,
--   supreme]]} }, basicGrades / supremeGrades { [modId] = grade 0-3 } with basicOrder / supremeOrder (the ids as sent)
function WheelNet.parse(msg)
	local w = { ownerId = msg:getU32(), canUse = msg:getU8() ~= 0 }
	if not w.canUse then
		return w
	end
	w.options = msg:getU8()
	w.vocation = msg:getU8()
	w.points = msg:getU16()
	w.extraPoints = msg:getU16()
	w.slots = {}
	for i = 1, 36 do
		w.slots[i] = msg:getU16()
	end
	w.scrolls = {}
	for i = 1, msg:getU16() do
		w.scrolls[i] = { itemId = msg:getU16(), points = msg:getU8() }
	end
	w.monkBonus = msg:getU8()
	w.socketed = {}
	for i = 1, msg:getU8() do
		w.socketed[i] = msg:getU16()
	end
	w.gems = {}
	for i = 1, msg:getU16() do
		local gem = { index = msg:getU16(), locked = msg:getU8() ~= 0, domain = msg:getU8(), quality = msg:getU8() }
		gem.mods = { msg:getU8() }
		if gem.quality >= 1 then
			gem.mods[2] = msg:getU8()
		end
		if gem.quality >= 2 then
			gem.mods[3] = msg:getU8()
		end
		w.gems[i] = gem
	end
	w.basicGrades, w.basicOrder = {}, {}
	for i = 1, msg:getU8() do
		local id = msg:getU8()
		w.basicGrades[id] = msg:getU8()
		w.basicOrder[i] = id
	end
	w.supremeGrades, w.supremeOrder = {}, {}
	for i = 1, msg:getU8() do
		local id = msg:getU8()
		w.supremeGrades[id] = msg:getU8()
		w.supremeOrder[i] = id
	end
	return w
end

-- the arguments OTClient 4.1's own parser passes to g_game.onDestinyWheel
function WheelNet.legacyArguments(w)
	if not w.canUse then
		return w.ownerId, 0, 0, 0, 0, 0, {}, {}, {}, {}, {}, {}, 0
	end
	local scrolls, gems = {}, {}
	for i, scroll in ipairs(w.scrolls) do
		scrolls[i] = scroll.itemId
	end
	for i, gem in ipairs(w.gems) do
		gems[i] = {
			gemID = gem.index, locked = gem.locked and 1 or 0, gemDomain = gem.domain, gemType = gem.quality,
			lesserBonus = gem.mods[1], regularBonus = gem.mods[2] or 0, supremeBonus = gem.mods[3] or 0,
		}
	end
	return w.ownerId, 1, w.options, w.vocation, w.points, w.extraPoints, w.slots, scrolls, w.socketed, gems,
		w.basicGrades, w.supremeGrades, 0
end

WheelNet.last = nil -- the latest wheel message
WheelNet.received = 0
WheelNet.parsed = 0 -- wheel messages parsed so far (counted in the parse, before the window gets them)
WheelNet.listeners = {} -- function(w), called outside the parse
-- the number each message was parsed as (kept beside the message: the tests compare its fields)
local serials = setmetatable({}, { __mode = 'k' })

-- the number a message was parsed as; 0 for one that never came through the parse (a test's own)
function WheelNet.serial(w)
	return serials[w] or 0
end

function WheelNet.deliver(w)
	WheelNet.last = w
	WheelNet.received = WheelNet.received + 1
	for _, listener in ipairs(WheelNet.listeners) do
		local ok, err = pcall(listener, w)
		if not ok then
			g_logger.error('[wheel] ' .. tostring(err))
		end
	end
	signalcall(g_game.onDestinyWheel, WheelNet.legacyArguments(w))
end

local function onWheelMessage(protocol, msg)
	if g_game.getProtocolVersion() ~= PROTOCOL then
		error('not our protocol: OTClient parses it') -- (OTClient rewinds and parses it itself)
	end
	local w = WheelNet.parse(msg)
	w.at = g_clock.millis()
	WheelNet.parsed = WheelNet.parsed + 1
	serials[w] = WheelNet.parsed
	addEvent(function()
		WheelNet.deliver(w)
	end)
end

function WheelNet.register()
	ProtocolGame.registerOpcode(OPCODE_WHEEL, onWheelMessage)
end

function WheelNet.unregister()
	ProtocolGame.unregisterOpcode(OPCODE_WHEEL)
	WheelNet.clearQueue()
end

-- ------------------------------------------------------------------------------------------------ sending
-- One queue for the window's requests to the server: the server takes a window action only 250 ms after the last
-- one and a save only 1 s after it (OTClient's other windows count too: a margin, and "You are exhausted." asks for
-- the wheel again, see wheel.lua).
local GAP_ACTION, GAP_SAVE = 300, 1100
local queue, timer = {}, nil
WheelNet.lastSendAt = 0

local function sendNow(entry)
	if not g_game.isOnline() then
		return
	end
	if entry.kind == 'open' then
		g_game.openWheel(g_game.getLocalPlayer():getId())
	elseif entry.kind == 'save' then
		local v = entry.vessels
		g_game.sendApplyWheelPoints(entry.slots, v[1], v[2], v[3], v[4])
	elseif entry.kind == 'gem' then
		local msg = OutputMessage.create()
		msg:addU8(OPCODE_GEM_ACTION)
		msg:addU8(entry.action)
		if entry.action == WheelNet.GEM_ACTIONS.reveal or entry.action == WheelNet.GEM_ACTIONS.upgrade then
			msg:addU8(entry.param)
		else
			msg:addU16(entry.param) -- (a gem's index)
		end
		if entry.action == WheelNet.GEM_ACTIONS.upgrade then
			msg:addU8(entry.pos)
		end
		g_game.getProtocolGame():send(msg)
	end
	WheelNet.lastSendAt = g_clock.millis()
	if entry.onSent then
		-- (its own call: a failing callback must not stop the queue)
		local ok, err = pcall(entry.onSent)
		if not ok then
			g_logger.error('[wheel] ' .. tostring(err))
		end
	end
end

local function pump()
	timer = nil
	local entry = queue[1]
	if not entry then
		return
	end
	local wait = WheelNet.lastSendAt + (entry.kind == 'save' and GAP_SAVE or GAP_ACTION) - g_clock.millis()
	if wait > 0 then
		timer = scheduleEvent(pump, wait)
		return
	end
	table.remove(queue, 1)
	sendNow(entry)
	if queue[1] then
		timer = scheduleEvent(pump, entry.kind == 'save' and GAP_SAVE or GAP_ACTION)
	end
end

local function push(entry)
	queue[#queue + 1] = entry
	if not timer then
		pump()
	end
end

function WheelNet.clearQueue()
	queue = {}
	if timer then
		removeEvent(timer)
		timer = nil
	end
end

function WheelNet.isBusy()
	return #queue > 0
end

-- the wheel again (the server never says when levels, gold, gems or scrolls changed). Asked this way it is for the
-- window (WheelNet.onAsk: wheel.lua opens it with the answer); refresh: only to bring the window's state up to date
function WheelNet.requestWheel(refresh)
	if not refresh and WheelNet.onAsk then
		WheelNet.onAsk()
	end
	for _, entry in ipairs(queue) do
		if entry.kind == 'open' then
			return -- (one is waiting already)
		end
	end
	push({ kind = 'open' })
end

-- slots: the 36 slices' points; vessels: the gem index in each vessel (Green, Red, Blue, Purple) or nil; onSent: called
-- when the queue sends it
function WheelNet.save(slots, vessels, onSent)
	local dense, v = {}, {}
	for i = 1, 36 do
		dense[i] = math.max(0, math.floor(tonumber(slots[i]) or 0))
	end
	for i = 1, 4 do
		v[i] = (vessels and vessels[i]) and vessels[i] or WheelNet.NO_GEM
	end
	push({ kind = 'save', slots = dense, vessels = v, onSent = onSent })
end

-- action: WheelNet.GEM_ACTIONS.*; param: the gem's index (0-65535: the server keeps at most 600), the quality to
-- reveal (0-2), or the fragment kind (0 greater for a supreme mod, 1 lesser for a basic one); pos: the mod id to upgrade;
-- onSent: called when the queue sends it
function WheelNet.gemAction(action, param, pos, onSent)
	local byte = action == WheelNet.GEM_ACTIONS.reveal or action == WheelNet.GEM_ACTIONS.upgrade
	if param < 0 or param > (byte and 255 or 65535) or (pos and (pos < 0 or pos > 255)) then
		return false
	end
	push({ kind = 'gem', action = action, param = param, pos = pos or 0, onSent = onSent })
	return true
end
