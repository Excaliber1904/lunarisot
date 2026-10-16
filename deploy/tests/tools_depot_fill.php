<?php
// p0e2_depot_limits fills Bot Tester 1's depot to 15,000 items in one game tick; it hung server 2 once (5 Oct, while it
// was written) and still recounted every item of the 20 boxes at each of its filling steps (R1, the beta readiness
// chat, 2026-10-15; RUNNER-GROUPING.md section 15). The test runs here in LuaJIT against a small model of the depot (its
// boxes, backpacks of ropes, the 15,000 limit on a normal add) that counts every item a holding count visits: the whole
// test must stay under 1,000,000 visits (with the old fill it made 13.9 million, 2026-10-15; now about 270,000), its own
// checks must pass, and everything it added must be gone at its end.
//   tools\php\php.exe deploy\tests\tools_depot_fill.php        (in deploy/tests/tools-suite.ps1; a second)
// QG_DEPOT_LIMITS=<file>: test that copy instead (to run this test on an earlier version).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$test = getenv('QG_DEPOT_LIMITS') ?: "$R/deploy/tests/p0e2_depot_limits.lua";
$driver = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_depot_fill_' . getmypid() . '.lua';
register_shutdown_function(fn() => @unlink($driver));

file_put_contents($driver, <<<'LUA'
local MAX_VISITS = 1000000
local visits = 0
INDEX_WHEREEVER, FLAG_NOLIMIT = -1, 1
RETURNVALUE_NOERROR, RETURNVALUE_DEPOTISFULL = 0, 99
local LIMIT = 15000

-- items: a backpack (2854) holds others; every item knows its parent (a box, a backpack or the bot)
local Item = {}
Item.__index = Item
local function newItem(id)
	return setmetatable({ id = id, children = {} }, Item)
end
function Item:getId() return self.id end
function Item:isContainer() return self.id == 2854 end
function Item:addItem(id)
	local child = newItem(id)
	child.parent = self
	table.insert(self.children, child)
	return child
end
function Item:getItem(i) return self.children[i + 1] end
local function detach(item)
	local list = item.parent and (item.parent.children or item.parent.items)
	if list then
		for i, x in ipairs(list) do
			if x == item then
				table.remove(list, i)
				break
			end
		end
	end
	item.parent = nil
end
function Item:remove() detach(self) return true end

local function holding(list)
	local n = 0
	for _, x in ipairs(list) do
		visits = visits + 1
		n = n + 1 + holding(x.children)
	end
	return n
end
local boxes, bot = {}, nil
local function depotTotal()
	local n = 0
	for i = 1, 20 do
		n = n + holding(boxes[i].children)
	end
	return n
end
local Box = {}
Box.__index = Box
function Box:getItemHoldingCount() return holding(self.children) end
function Box:addItemEx(item, _, flags)
	if flags ~= FLAG_NOLIMIT and depotTotal() >= LIMIT then
		return RETURNVALUE_DEPOTISFULL
	end
	detach(item)
	item.parent = self
	table.insert(self.children, item)
	return RETURNVALUE_NOERROR
end
function Box:getItems()
	local copy = {}
	for i, x in ipairs(self.children) do copy[i] = x end
	return copy
end
function Box:getItemCountById(id)
	local n = 0
	for _, x in ipairs(self.children) do
		if x.id == id then n = n + 1 end
	end
	return n
end
for i = 1, 20 do
	boxes[i] = setmetatable({ children = {} }, Box)
end
-- a few items of the bot's own in box 1 (the test keeps them)
boxes[1]:addItemEx(newItem(3031), 0, FLAG_NOLIMIT)
boxes[1]:addItemEx(newItem(3031), 0, FLAG_NOLIMIT)

-- moves: into the depot only below the limit, unless it is already in the depot; out to the bot always
function Item:moveTo(dest)
	local inDepot = false
	local p = self.parent
	while p do
		if getmetatable(p) == Box then inDepot = true end
		p = p.parent
	end
	if dest == bot then
		detach(self)
		self.parent = bot
		table.insert(bot.items, self)
		return true
	end
	if not inDepot and depotTotal() >= LIMIT then return false end
	detach(self)
	self.parent = dest
	table.insert(dest.children, self)
	return true
end

bot = { items = {} }
function bot:getMaxDepotItems() return LIMIT end
function bot:getTown() return { getId = function() return 1 end } end
function bot:getDepotLocker() return true end
function bot:getDepotChest(i) return boxes[i] end
function bot:getItemCount(id)
	local n = 0
	for _, x in ipairs(self.items) do if x.id == id then n = n + 1 end end
	return n
end
function bot:removeItem(id)
	for i, x in ipairs(self.items) do
		if x.id == id then table.remove(self.items, i) return true end
	end
	return false
end
Player = function() return bot end
Game = { createItem = function(id) return newItem(id) end }

local lines, failed, finished = {}, 0, false
local t = {
	check = function(cond, text)
		lines[#lines + 1] = (cond and "PASS " or "FAIL ") .. tostring(text)
		if not cond then failed = failed + 1 end
		return cond
	end,
	log = function(text) lines[#lines + 1] = "LOG " .. tostring(text) end,
	done = function() finished = true end,
}
local started = os.clock()
dofile(arg[1])(t)
for _, l in ipairs(lines) do print("    (test) " .. l) end
local ok = 0
local function check(cond, text)
	print((cond and "PASS " or "FAIL ") .. text)
	if not cond then ok = ok + 1 end
end
check(finished and failed == 0, "the test's own checks pass and it ends (" .. failed .. " failed)")
check(visits < MAX_VISITS, ("the whole test visits %d items in holding counts (under %d); %.2f s in LuaJIT"):format(visits, MAX_VISITS, os.clock() - started))
local rest = 0
for i = 15, 20 do rest = rest + holding(boxes[i].children) end
check(rest == 0 and holding(boxes[1].children) == 2 and #bot.items == 0, "boxes 15-20 empty again, box 1's own items kept, nothing left on the bot")
os.exit(ok == 0 and 0 or 1)
LUA);

$p = proc_open([$luajit, $driver, $test], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['redirect', 1]], $pipes);
fclose($pipes[0]);
echo stream_get_contents($pipes[1]);
fclose($pipes[1]);
$code = proc_close($p);
echo $code === 0 ? "tools_depot_fill: all passed\n" : "tools_depot_fill: failed\n";
exit($code === 0 ? 0 : 1);
