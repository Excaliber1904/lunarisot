-- Cloud T2 (2026-10-17; finding T2-10 of deploy/reviews/cloud/t2/FINDINGS.md): at the start, HirelingsInit's
-- spawnNPCs checks each hireling's house (checkHouseAccess, data/libs/systems/hireling.lua). For a hireling whose
-- owner lost the house it loads the owner with Game.getOfflinePlayer, nil for a character that cannot be loaded (its
-- vocation or group is gone: IOLoginDataLoad::loadPlayerBasicInfo), and used it unchecked: the Lua error ended
-- spawnNPCs, and none of the hirelings after that one was placed. The stand-ins of cloud_t2_hireling_row.lua. Checks
-- whose text starts with "[fault]" fail on the file before the fix; the others pass on both. With LuaJIT:
--   luajit cloud_t2_hireling_owner.lua <data/libs/systems/hireling.lua>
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
	function o:save() self.saves = self.saves + 1 self.savedLamps = self.lamps return true end
	function o:getStoreInbox()
		local owner = self
		return {
			getItems = function() return {} end,
			getMaxCapacity = function() return 100 end,
			addItem = function()
				owner.lamps = owner.lamps + 1
				return { setAttribute = function() end, setCustomAttribute = function() end }
			end,
		}
	end
	return o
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

-- three hirelings: the first's owner lost the house and cannot be loaded, the other two stand in their owners' houses
OWNERS[21] = nil
local placed = {}
local realSpawn = Hireling.spawn
Hireling.spawn = function(self)
	placed[#placed + 1] = self.id
end
newHireling(11, 21, 1, { x = 400, y = 400, z = 7 })
houseOwner["400,400,7"] = 99
OWNERS[22], OWNERS[23] = newOwner(22), newOwner(23)
newHireling(12, 22, 1, { x = 401, y = 400, z = 7 })
houseOwner["401,400,7"] = 22
newHireling(13, 23, 1, { x = 402, y = 400, z = 7 })
houseOwner["402,400,7"] = 23
-- spawnNPCs is local: the same loop over HIRELINGS, through the exported check
local fine, why = pcall(function()
	for i = 1, #HIRELINGS do
		if Hireling.checkHouseAccess(HIRELINGS[i]) then
			HIRELINGS[i]:spawn()
		end
	end
end)
Hireling.spawn = realSpawn
check(fine, "[fault] an owner that cannot be loaded raises no error at the start (" .. tostring(why) .. ")")
check(#placed == 2 and placed[1] == 12 and placed[2] == 13, "[fault] the hirelings after it are still placed (" .. table.concat(placed, ", ") .. ")")
check(rows[11].active == 1, "the first hireling's row is left as it was (the next start tries again)")
print("DONE")
