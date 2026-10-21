-- Cloud T2 (2026-10-17; finding T2-03 of deploy/reviews/cloud/t2/FINDINGS.md): a hireling's row in `player_hirelings`
-- (active, its square) was written only by a clean shutdown (SaveHirelings, from globalevents/hireling_save.lua, and
-- the god commands /save and /reload), while its lamp moves with the owner's save. So a crash lost or doubled them:
--   the lamp used in the house (data/scripts/actions/items/hireling_lamp.lua: the lamp removed, Hireling:spawn), the
--     owner saved (a logout, the hourly save), then a crash: the row still says inactive at 0,0,0 and the lamp is gone:
--     the hireling the Store sold is lost (it is never placed again, and still counts against the ten);
--   (the recall writes nothing: the row stays active until the shutdown, so no crash loses the hireling);
--   the start-up's house check (checkHouseAccess: the owner lost the house) gives a lamp and saves the owner, the row
--     still says active: a crash before the shutdown gives one more lamp at every start.
-- Now Hireling:spawn and the house check write the row too; the cloud steward for T2 (2026-10-20, after its review)
-- added: SaveHirelings saves the owner of a recalled hireling before its row (the shutdown runs it before the players'
-- saves), and the house check changes nothing when the owner's save fails. The stand-in database
-- keeps the rows and each owner's saved lamps; "a crash" is what the database holds. Checks whose text starts with
-- "[fault]" fail on the file before the fix; the others pass on both. Outside the server, with LuaJIT:
--   luajit cloud_t2_hireling_row.lua <data/libs/systems/hireling.lua>
local path = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- ------------------------------------------------------------------------------------------- the stand-in database
local rows = {} -- id -> { active, posx, posy, posz }
db = {
	query = function(q)
		local id = tonumber(q:match("^UPDATE `player_hirelings` SET.-WHERE `id`=(%d+)$"))
		if id and rows[id] then
			rows[id].active = tonumber(q:match("`active`=(%d+)"))
			rows[id].posx = tonumber(q:match("`posx`=(%d+)"))
			rows[id].posy = tonumber(q:match("`posy`=(%d+)"))
			rows[id].posz = tonumber(q:match("`posz`=(%d+)"))
		end
		return true
	end,
	storeQuery = function() return false end,
	escapeString = function(s) return "'" .. tostring(s):gsub("'", "''") .. "'" end,
}
Result = { getNumber = function() return 0 end, getString = function() return "" end, next = function() return false end, free = function() end }
local logs = {}
logger = { info = function() end, warn = function() end, debug = function() end, trace = function() end, error = function(f) logs[#logs + 1] = tostring(f) end }

-- ------------------------------------------------------------------------------------------------ the engine's stubs
local events = {}
function addEvent(fn, delay, ...)
	events[#events + 1] = { fn = fn, args = { ... } }
	return #events
end
local function runEvents()
	local queue = events
	events = {}
	for _, e in ipairs(queue) do
		e.fn(unpack(e.args))
	end
end
HIRELING_LAMP, INDEX_WHEREEVER, FLAG_NOLIMIT, ITEM_ATTRIBUTE_DESCRIPTION = 31215, -1, 1, 1
CONST_ME_TELEPORT, CONST_ME_POFF, CONST_ME_PURPLESMOKE, TALKTYPE_PRIVATE_NP, MESSAGE_FAILURE = 1, 2, 3, 4, 5
function Position(x, y, z)
	return { x = x, y = y, z = z, getTile = function(self) return Tile(self) end, sendMagicEffect = function() end }
end
local houseOwner = {} -- "x,y,z" -> owner guid of the house there
function Tile(pos)
	local owner = houseOwner[pos.x .. "," .. pos.y .. "," .. pos.z]
	return {
		getHouse = function()
			if not owner then
				return nil
			end
			return { getOwnerGuid = function() return owner end, getId = function() return 1 end }
		end,
	}
end
function createHirelingType() end
local npcs = {}
Game = {
	generateNpc = function() return 1 end,
	getOfflinePlayer = function(guid) return OWNERS and OWNERS[guid] end,
}
function Npc()
	local n = { id = #npcs + 1000 }
	function n:setSpeechBubble() end
	function n:place(pos) self.pos = pos end
	function n:getId() return self.id end
	function n:say() end
	function n:getPosition() return Position(0, 0, 0) end
	function n:remove() self.removed = true end
	npcs[n.id] = n
	return n
end
function Creature(npc)
	return { setOutfit = function() end, getPosition = function() return Position(0, 0, 0) end }
end
local function newOwner(guid)
	local o = { guid = guid, lamps = 0, savedLamps = 0, saves = 0 }
	function o:getGuid() return self.guid end
	function o:getName() return "Hireling Owner" end
	function o:getPosition() return Position(0, 0, 0) end
	function o:sendTextMessage() end
	function o:save()
		if self.failSave then -- (the steward's cases: a save the database refused)
			return false
		end
		self.saves = self.saves + 1
		self.savedLamps = self.lamps
		return true
	end
	o.items = {} -- (the lamps given, with their "Hireling" attribute: Player:findHirelingLamp reads them)
	function o:getStoreInbox()
		local owner = self
		return {
			getItems = function() return {} end,
			getMaxCapacity = function() return 100 end,
			getSize = function() return #owner.items end,
			getItem = function(_, i) return owner.items[i + 1] end,
			addItem = function()
				owner.lamps = owner.lamps + 1
				local lamp = { attrs = {} }
				function lamp:setAttribute() end
				function lamp:setCustomAttribute(k, v) self.attrs[k] = v end
				function lamp:getCustomAttribute(k) return self.attrs[k] end
				function lamp:getId() return HIRELING_LAMP end
				owner.items[#owner.items + 1] = lamp
				return lamp
			end,
		}
	end
	-- (Player's methods, as an engine Player has them: findHirelingLamp)
	return setmetatable(o, { __index = function(_, k) return rawget(Player, k) end })
end
OWNERS = {}
-- (a table the file adds methods to, called as Player(guid))
Player = setmetatable({}, {
	__call = function(_, id)
		return OWNERS[id] and OWNERS[id].online and OWNERS[id] or nil
	end,
})

local ok, err = pcall(dofile, path)
check(ok, "hireling.lua loads with the stubs (" .. tostring(err) .. ")")
if not ok then
	print("DONE")
	return
end

local function newHireling(id, ownerGuid, active, pos)
	local h = Hireling:new()
	h.id, h.player_id, h.name, h.active, h.sex = id, ownerGuid, "Hal", active, 1
	h.posx, h.posy, h.posz = pos.x, pos.y, pos.z
	h.lookbody, h.lookfeet, h.lookhead, h.looklegs, h.looktype = 0, 0, 0, 0, 1108
	h.cid = -1
	rows[id] = { active = active, posx = pos.x, posy = pos.y, posz = pos.z }
	table.insert(HIRELINGS, h)
	return h
end

-- 1. the lamp used in the owner's house (hireling_lamp.lua's steps), the owner saved, then a crash
do
	local owner = newOwner(7)
	owner.online, OWNERS[7] = true, owner
	owner.lamps, owner.savedLamps = 1, 1
	local h = newHireling(1, 7, 0, { x = 0, y = 0, z = 0 })
	houseOwner["100,100,7"] = 7
	h:setPosition(Position(100, 100, 7))
	owner.lamps = 0 -- item:remove(1)
	h:spawn()
	owner:save() -- a logout or the hourly save
	-- the crash: what the database holds
	check(owner.savedLamps == 0, "the lamp used up is gone from the owner's save (as before)")
	check(rows[1].active == 1 and rows[1].posx == 100 and rows[1].posy == 100 and rows[1].posz == 7, "[fault] after the lamp's use, a crash keeps the hireling in the database, active in the house (" .. rows[1].active .. " at " .. rows[1].posx .. "," .. rows[1].posy .. "," .. rows[1].posz .. ")")
end

-- 2. the recall to the lamp (Hireling:returnToLamp, its 1 s event), then a crash
do
	local owner = OWNERS[7]
	local h = getHirelingById(1)
	local saves = owner.saves
	h:returnToLamp(7)
	runEvents()
	check(owner.lamps == 1 and h.active == 0, "the recall puts a lamp in the Store inbox and the hireling away (as before)")
	check(owner.saves == saves, "the recall saves no player (a full save a player could repeat at will)")
	-- a crash before the owner's next save: the hireling must still be somewhere
	check(rows[1].active == 1 or owner.savedLamps == 1, "[fault] a crash right after the recall loses nothing: the row says active or the lamp is saved (row " .. rows[1].active .. ", lamps saved " .. owner.savedLamps .. ")")
	owner:save() -- a logout, then a crash: both ways to the same hireling, nothing lost
	check(rows[1].active == 1 and owner.savedLamps == 1, "[fault] a crash after the owner's save keeps the lamp and the hireling (row " .. rows[1].active .. ", lamps saved " .. owner.savedLamps .. ")")
end

-- 3. the start-up's house check: the owner (offline) lost the house; a crash later the same day, then a start
do
	local owner = newOwner(8)
	owner.online, OWNERS[8] = false, owner
	local h = newHireling(2, 8, 1, { x = 200, y = 200, z = 7 })
	houseOwner["200,200,7"] = 99 -- someone else's house now
	local placed = Hireling.checkHouseAccess(h)
	check(placed == nil or placed == false, "a hireling in a house its owner lost is not placed")
	check(owner.savedLamps == 1, "its lamp reaches the owner's saved Store inbox (as before)")
	check(rows[2].active == 0, "[fault] its row says inactive at once (" .. rows[2].active .. ")")
	-- the next start (after a crash: no shutdown's SaveHirelings) reads the rows again
	h.active = rows[2].active
	h.posx, h.posy, h.posz = rows[2].posx, rows[2].posy, rows[2].posz
	Hireling.checkHouseAccess(h)
	check(owner.savedLamps == 1, "[fault] the next start gives no second lamp (" .. owner.savedLamps .. " lamps)")
end

-- 4. a hireling whose owner still has the house is placed, and nothing else changes
do
	local owner = newOwner(9)
	owner.online, OWNERS[9] = false, owner
	local h = newHireling(3, 9, 1, { x = 300, y = 300, z = 7 })
	houseOwner["300,300,7"] = 9
	check(Hireling.checkHouseAccess(h) == true and owner.lamps == 0, "a hireling in its owner's house is placed, no lamp given")
	h:spawn()
	check(rows[3].active == 1 and rows[3].posx == 300, "placing it at the start keeps its row as it was")
end

check(#logs == 0, "no error was logged (" .. table.concat(logs, " | ") .. ")")

-- (the steward's cases, after its adversarial review, 2026-10-20)
-- 5. a recall, then the shutdown: SaveHirelings runs before the players are saved (Game::setGameState), so the row
-- may say inactive only once the lamp is saved with its owner
local function placedAndRecalled(id, guid)
	local owner = newOwner(guid)
	owner.online, OWNERS[guid] = true, owner
	owner.lamps, owner.savedLamps = 1, 1
	local h = newHireling(id, guid, 0, { x = 0, y = 0, z = 0 })
	houseOwner[(400 + id) .. ",400,7"] = guid
	h:setPosition(Position(400 + id, 400, 7))
	owner.lamps = 0
	h:spawn()
	owner:save()
	h:returnToLamp(guid)
	runEvents()
	return owner, h
end
do
	local owner = placedAndRecalled(10, 20)
	SaveHirelings()
	check(rows[10].active == 0 and owner.savedLamps == 1, "[fault] at the shutdown a recalled hireling is written inactive only with its lamp saved (row " .. rows[10].active .. ", lamps saved " .. owner.savedLamps .. ")")
	local saves = owner.saves
	SaveHirelings()
	check(owner.saves == saves, "a second hireling save does not save the owner again (" .. (owner.saves - saves) .. ")")
end
do
	local owner = placedAndRecalled(11, 21)
	owner.failSave = true
	SaveHirelings()
	check(rows[11].active == 1, "[fault] an owner whose save fails keeps the row active: the next start places the hireling (row " .. rows[11].active .. ")")
end
do
	-- (the second review: at /save and /reload an online player's save is only scheduled and answers true, so the lamp
	-- itself must be in the owner's inbox)
	local owner = placedAndRecalled(13, 23)
	owner.items = {}
	SaveHirelings()
	check(rows[13].active == 1, "[fault] a recalled hireling whose lamp is not in its owner's inbox keeps the row active (row " .. rows[13].active .. ")")
end
-- 6. the start-up's house check, the owner's save refused: nothing changes, the next start tries again
do
	logs = {}
	local owner = newOwner(22)
	owner.online, OWNERS[22], owner.failSave = false, owner, true
	local h = newHireling(12, 22, 1, { x = 500, y = 500, z = 7 })
	houseOwner["500,500,7"] = 99
	local placed = Hireling.checkHouseAccess(h)
	check(not placed and rows[12].active == 1 and h.active == 1, "[fault] a lamp whose owner's save failed changes nothing: the hireling stays active for the next start (memory " .. h.active .. ", row " .. rows[12].active .. ")")
	check(#logs == 1, "[fault] it is logged once (" .. #logs .. ")")
	logs = {}
end
print("DONE")
