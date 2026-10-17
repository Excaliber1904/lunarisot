-- Cloud T2 (2026-10-17; finding T2-09 of deploy/reviews/cloud/t2/FINDINGS.md): the magic gold converter
-- (data/scripts/actions/items/magic_gold_converter.lua) started a 300 ms loop at every use, and a loop goes on while the
-- player carries a converter that is on. Turned off and on again within 300 ms, the first loop went on too: a player
-- could pile up loops at will, each searching every item carried (getItemById deep, getItemCount twice, the backpack
-- walked) 3 times a second. Now one loop per player. Stand-ins: the event queue, a player with one converter and coins.
-- Checks whose text starts with "[fault]" fail on the file before the fix; the others pass on both. With LuaJIT:
--   luajit cloud_t2_gold_converter.lua <data/scripts/actions/items/magic_gold_converter.lua>
local path = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

ITEM_GOLD_COIN, ITEM_PLATINUM_COIN, ITEM_CRYSTAL_COIN, ITEM_ATTRIBUTE_CHARGES, CONST_SLOT_BACKPACK = 3031, 3035, 3043, 1, 3
local queue = {}
function addEvent(fn, delay, ...)
	queue[#queue + 1] = { fn = fn, args = { ... } }
	return #queue + 1000
end
local function tick()
	local now = queue
	queue = {}
	for _, e in ipairs(now) do
		e.fn(unpack(e.args))
	end
end
local actions = {}
Action = function()
	local a = {}
	function a:id() end
	function a:register() actions[#actions + 1] = self end
	return a
end

-- the player: a converter (its id changes when used) and a backpack of stacks
local converter = { itemid = 28525, charges = 500 }
function converter:transform(id) self.itemid = id end
function converter:decay() end
function converter:hasAttribute() return true end
function converter:getAttribute() return self.charges end
function converter:setAttribute(_, v) self.charges = v end
function converter:remove() self.itemid = 0 end
local backpack = { items = {} }
local function stack(id, count)
	local it = { id = id, count = count }
	function it:isContainer() return false end
	function it:getId() return self.id end
	function it:getCount() return self.count end
	function it:remove()
		for i, x in ipairs(backpack.items) do
			if x == self then
				table.remove(backpack.items, i)
				return
			end
		end
	end
	return it
end
function backpack:getSize() return #self.items end
function backpack:getItem(i) return self.items[i + 1] end
function backpack:isContainer() return true end
function backpack:addItem(id, n) self.items[#self.items + 1] = stack(id, n) return true end
local searches = 0
local player = {}
function player:getId() return 268435457 end
function player:getItemById(id)
	searches = searches + 1
	return converter.itemid == id and converter or nil
end
function player:getItemCount(id)
	local n = 0
	for _, x in ipairs(backpack.items) do
		if x.id == id then
			n = n + x.count
		end
	end
	return n
end
function player:getSlotItem() return backpack end
function player:getStoreInbox() return { getSize = function() return 0 end } end
function player:addItem() end
function Player(id) return id == 268435457 and player or nil end
function Container(uid) return nil end

local ok, err = pcall(dofile, path)
check(ok and actions[1] and actions[1].onUse, "the converter's action loads (" .. tostring(err) .. ")")
if not ok then
	print("DONE")
	return
end
local use = function()
	actions[1].onUse(player, converter, {}, nil, {}, false)
end

-- on, off, on within 300 ms, five times over
for _ = 1, 5 do
	use()
	use()
	use()
end
check(converter.itemid == 28526, "the converter is on")
check(#queue == 1, "[fault] one loop runs, however often it was turned off and on (" .. #queue .. " loops)")
searches = 0
for _ = 1, 10 do
	tick()
end
check(searches <= 10, "[fault] 3 seconds cost at most 10 searches of what the player carries (" .. searches .. ")")

-- it still converts: 100 gold coins become a platinum coin, one charge used
backpack.items = { stack(ITEM_GOLD_COIN, 100) }
local charges = converter.charges
tick()
check(player:getItemCount(ITEM_PLATINUM_COIN) == 1 and player:getItemCount(ITEM_GOLD_COIN) == 0 and converter.charges == charges - 1, "100 gold coins become 1 platinum coin for one charge (as before)")
-- turned off: the loop ends, and on again starts one
use()
tick()
check(#queue == 0, "turned off, the loop ends")
use()
check(#queue == 1, "turned on again, one loop runs")
-- the player leaves: the loop ends
local real = Player
Player = function() return nil end
tick()
Player = real
check(#queue == 0, "a player who is gone: the loop ends")
use() -- off (it was still on)
use() -- on
check(#queue == 1, "back again, turned off and on: one loop runs")
print("DONE")
