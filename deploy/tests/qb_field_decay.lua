-- The quality backlog chat (2026-10-15, part D4; finding (108), lesson L60): the fields three quest scripts make start
-- their decay (Canary starts none for Game.createItem): the Secret Service's fire field (the fire bug), the Outlaw Camp's
-- burning floor and the Paradox Tower's poison fields. Outside the server, with LuaJIT and stubs; whether the decay then
-- runs is the engine's, checked on the server by qb_field_decay_server.lua. Run by qb_field_decay.php:
--   luajit qb_field_decay.lua <actions_fire_bug.lua> <actions_power_burn.lua> <movement_sacrifice_skulls.lua>
local fireBugFile, powerBurnFile, skullsFile = assert(arg[1]), assert(arg[2]), assert(arg[3])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- every capitalised global the scripts read and this file does not set: an object that answers anything with itself
local anything = setmetatable({}, {})
getmetatable(anything).__index = function()
	return anything
end
getmetatable(anything).__call = function()
	return anything
end
setmetatable(_G, {
	__index = function(_, key)
		if type(key) == "string" and key:match("^[A-Z][%w_]*$") then
			return anything
		end
	end,
})

local created -- the items Game.createItem made: { id, decayed }
local tiles -- "x,y,z" -> list of item ids on it
local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end
local function newItem(id)
	local item = { itemid = id, decayed = false }
	function item:decay()
		self.decayed = true
		return true
	end
	function item:remove()
		return true
	end
	function item:transform(to)
		self.itemid = to
		return true
	end
	function item:getId()
		return self.itemid
	end
	function item:isItem()
		return true
	end
	function item:setAttribute() end
	return item
end
Position = setmetatable({}, {
	__call = function(_, x, y, z)
		if type(x) == "table" then
			x, y, z = x.x, x.y, x.z
		end
		local p = { x = x, y = y, z = z }
		function p:sendMagicEffect() end
		return p
	end,
})
Tile = function(pos)
	local list = tiles[key(pos)] or {}
	return {
		getItemById = function(_, id)
			for _, itemId in ipairs(list) do
				if itemId == id then
					return newItem(id)
				end
			end
			return nil
		end,
	}
end
Game = {
	createItem = function(id)
		local item = newItem(id)
		created[#created + 1] = item
		return item
	end,
}
local registered = {}
local function eventObject()
	local object = {}
	setmetatable(object, {
		__index = function()
			return function()
				return true
			end
		end,
	})
	object.register = function(self)
		registered[#registered + 1] = self
	end
	return object
end
Action = eventObject
MoveEvent = eventObject

local storage = {}
local function newPlayer()
	local p = {}
	function p:getStorageValue(k)
		return storage[k] or -1
	end
	function p:setStorageValue(k, v)
		storage[k] = v
	end
	function p:getPlayer()
		return self
	end
	function p:teleportTo() end
	function p:say() end
	return p
end

local function lastHandler(field)
	for i = #registered, 1, -1 do
		local fn = rawget(registered[i], field)
		if fn then
			return fn
		end
	end
end

do -- the fire bug on the Secret Service's spot
	created, tiles, registered, storage = {}, {}, {}, {}
	dofile(fireBugFile)
	local onUse = lastHandler("onUse")
	math.random = function()
		return 10 -- (success)
	end
	-- (the mission's storage reads anything: set the value it checks, 1)
	setmetatable(storage, {
		__index = function()
			return 1
		end,
	})
	local target = newItem(1)
	target.actionid = 12550
	onUse(newPlayer(), newItem(5467), Position(1, 1, 1), target, Position(32893, 32012, 6), false)
	local field = created[1]
	check(field and field.itemid == 2118 and field.decayed, "[decay] the fire bug's fire field on the Secret Service's spot starts its decay (" .. (field and tostring(field.decayed) or "no field") .. ")")
end

do -- the Outlaw Camp's lever: the floor catches fire
	created, tiles, registered, storage = {}, {}, {}, {}
	tiles["32613,32220,10"] = { 3050 }
	tiles["32614,32209,10"] = { 2523 }
	tiles["32614,32205,10"] = { 1270 }
	tiles["32614,32206,10"] = { 1791 }
	dofile(powerBurnFile)
	local onUse = lastHandler("onUse")
	onUse(newPlayer(), newItem(2772), Position(1, 1, 1), nil, Position(1, 1, 1), false)
	local field = created[1]
	check(field and field.itemid == 2118 and field.decayed, "[decay] the Outlaw Camp's burning floor starts its decay (" .. (field and tostring(field.decayed) or "no field") .. ")")
end

do -- the Paradox Tower's four skulls: four poison fields
	created, tiles, registered, storage = {}, {}, {}, {}
	for _, x in ipairs({ 32563, 32565, 32567, 32569 }) do
		tiles[x .. ",31957,1"] = { 3114 }
	end
	dofile(skullsFile)
	local onStepIn = lastHandler("onStepIn")
	onStepIn(newPlayer(), newItem(1), Position(1, 1, 1), Position(1, 1, 1))
	local all = #created == 4
	for _, field in ipairs(created) do
		all = all and field.itemid == 105 and field.decayed
	end
	check(all, "[decay] the Paradox Tower's four poison fields start their decay (" .. #created .. " made)")
end

print("DONE")
