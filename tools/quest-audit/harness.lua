-- The quest audit's Lua side (LunarisOT, Q0 quest foundation chat, 2026-10-05; base: the quest research chat's
-- coverage harness, deploy/content-research/tools/coverage-harness/). Loads the datapack the way Canary does, with
-- stand-ins for the engine, records what every file registers and dumps it for check.php.
--
--   cd server
--   luajit ..\tools\quest-audit\harness.lua <outdir> <filelist.tsv>
--
-- filelist.tsv holds "<phase>\t<path>" lines in Canary's load order (quest-audit.php writes it). The phases follow
-- CanaryServer::loadModules: data/core.lua (it loads the datapack lib, the startup tables and the core libs), then
-- "corelib" (data/scripts/lib), "core" (data/scripts), data/npclib/load.lua, "dplib" (datapack scripts/lib), "dp"
-- (datapack scripts), "monster" and "npc". Read-only: files can only be opened for reading, os/io side effects are
-- blocked, and only this harness writes, into <outdir>.
local OUT, LIST, CONSTANTS = arg[1], arg[2], arg[3]
assert(OUT and LIST, "usage: luajit harness.lua <outdir> <filelist.tsv> [engine-constants.lua]")

local realOpen, realLoadfile, realPrint = io.open, loadfile, print
local realSethook = debug.sethook

-- ---------------------------------------------------------------- sandbox
io.open = function(path, mode)
	mode = mode or "r"
	if mode:find("[wa+]") then
		return nil, "blocked by the quest audit harness"
	end
	return realOpen(path, mode)
end
io.popen = nil
io.output = function()
	return io.stdout
end
os.remove = function()
	return nil, "blocked"
end
os.rename = function()
	return nil, "blocked"
end
os.execute = function()
	return nil
end
os.exit = function()
	error("os.exit blocked by the quest audit harness")
end
os.tmpname = function()
	error("os.tmpname blocked by the quest audit harness")
end
print = function() end

DATA_DIRECTORY = "data-otservbr-global"
CORE_DIRECTORY = "data"
package.path = "./?.lua;./?/init.lua;" .. package.path

-- ---------------------------------------------------------------- permissive stand-ins
local stubmt = {}
local function stub()
	return setmetatable({}, stubmt)
end
stubmt.__index = function(t, k)
	local v = stub()
	rawset(t, k, v)
	return v
end
stubmt.__call = function()
	return stub()
end
for _, mm in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm" }) do
	stubmt[mm] = function()
		return stub()
	end
end
stubmt.__concat = function(a, b)
	return tostring(a) .. tostring(b)
end
stubmt.__tostring = function()
	return "<stub>"
end
stubmt.__lt = function()
	return false
end
stubmt.__le = function()
	return false
end
local function isStub(v)
	return type(v) == "table" and getmetatable(v) == stubmt
end

-- unknown globals: UPPER_CASE constants are numbers (comparisons and arithmetic work), Capitalised names (engine
-- classes and tables) and the engine's global functions are stand-ins, other lowercase names are nil as in the
-- real server (so `if not someTable then someTable = {} end` in a lib works)
local ENGINE_GLOBALS = {} -- registered by the C++ (src/lua/functions/core/game/global_functions.cpp and others)
for name in ([[addEvent cleanMap createCombatArea debugPrint doAddContainerItem doAreaCombatCondition doAreaCombatDispel
	doAreaCombatHealth doAreaCombatMana doChallengeCreature doPlayerAddItem doTargetCombatCondition doTargetCombatDispel
	doTargetCombatHealth doTargetCombatMana getDepotId getWaypointPositionByName getWorldLight getWorldTime getWorldUpTime
	isDepot isInWar isMovable isValidUID saveServer sendChannelMessage sendGuildChannelMessage stopEvent createTable
	getFormattedTimeRemaining isType rawgetmetatable reportError systemTime db kv metrics]]):gmatch("%S+") do
	ENGINE_GLOBALS[name] = true
end
setmetatable(_G, {
	__index = function(t, k)
		if type(k) ~= "string" then
			return nil
		end
		if k:match("^[A-Z][A-Z0-9_]+$") then
			rawset(t, k, 1)
			return 1
		end
		if k:match("^[A-Z]") or ENGINE_GLOBALS[k] then
			local v = stub()
			rawset(t, k, v)
			return v
		end
		return nil
	end,
})

-- the database has no rows here: a stand-in result is truthy and a stand-in Result.next never returns false, so a
-- file that reads a table while it loads (`repeat ... until not Result.next(id)`) looped for ever (P0-D, 2026-10-07)
db = stub()
rawset(db, "storeQuery", function()
	return false
end)
Result = stub()
rawset(Result, "next", function()
	return false
end)

-- the engine's own constants (C++ enums: ITEM_GOLD_COIN = 3031 ...), read from its headers by quest-audit.php
if CONSTANTS then
	local ok, t = pcall(dofile, CONSTANTS)
	if ok and type(t) == "table" then
		for k, v in pairs(t) do
			if rawget(_G, k) == nil then -- never over DATA_DIRECTORY and the like set above
				rawset(_G, k, v)
			end
		end
	end
end

local function noop() end
logger = { info = noop, warn = noop, error = noop, debug = noop, trace = noop }
configKeys = setmetatable({}, {
	__index = function(t, k)
		return k
	end,
})
configManager = {
	getString = function(key)
		if key == "DATA_DIRECTORY" then
			return DATA_DIRECTORY
		elseif key == "CORE_DIRECTORY" then
			return CORE_DIRECTORY
		elseif key == "MAP_NAME" then
			return "otservbr"
		elseif type(key) == "string" and key:find("TIME") then
			return "06:00:00" -- e.g. GLOBAL_SERVER_SAVE_TIME (raids.lua parses it at load time)
		end
		return ""
	end,
	getNumber = function()
		return 1
	end,
	getBoolean = function()
		return false
	end,
	getFloat = function()
		return 1
	end,
}
addEvent = function()
	return 0
end
stopEvent = noop

-- Position: real arithmetic and equality, other methods are stand-ins
local posmt = {}
posmt.__index = function(t, k)
	local m = rawget(Position, k)
	if m ~= nil then
		return m
	end
	return function()
		return stub()
	end
end
posmt.__add = function(a, b)
	if type(a) == "table" and type(b) == "table" and type(a.x) == "number" and type(b.x) == "number" then
		return Position(a.x + b.x, a.y + b.y, (a.z or 0) + (b.z or 0))
	end
	return stub()
end
posmt.__sub = function(a, b)
	if type(a) == "table" and type(b) == "table" and type(a.x) == "number" and type(b.x) == "number" then
		return Position(a.x - b.x, a.y - b.y, (a.z or 0) - (b.z or 0))
	end
	return stub()
end
posmt.__eq = function(a, b)
	return a.x == b.x and a.y == b.y and a.z == b.z
end
posmt.__tostring = function(p)
	return string.format("%s,%s,%s", tostring(p.x), tostring(p.y), tostring(p.z))
end
posmt.__concat = function(a, b)
	return tostring(a) .. tostring(b)
end
Position = setmetatable({}, {
	__call = function(_, x, y, z, s)
		if type(x) == "table" then
			return setmetatable({ x = x.x, y = x.y, z = x.z, stackpos = x.stackpos }, posmt)
		end
		return setmetatable({ x = x or 0, y = y or 0, z = z or 0, stackpos = s }, posmt)
	end,
})

-- engine (C++) tables and functions some files use while they load
Game = stub()
rawset(Game, "getStorageValue", function()
	return -1
end)
KV = stub() -- a class, not a constant (the UPPER_CASE rule above would make it a number)
-- classes the libs add methods to (data/libs/systems/zones.lua, data/libs/functions/itemtype.lua): raw fields are
-- the libs' methods, anything else is a stand-in
local function engineClass(call)
	return setmetatable({}, {
		__call = call,
		__index = function()
			return function()
				return stub()
			end
		end,
	})
end
Zone = engineClass(function()
	return stub()
end)
getWorldTime = function()
	return 0
end
ItemType = engineClass(function(self, id)
	return setmetatable({}, {
		__index = function(t, k)
			if k == "getId" then
				return function()
					return type(id) == "number" and id or 0
				end
			elseif k == "getName" or k == "getPluralName" or k == "getDescription" then
				return function()
					return ""
				end
			end
			local m = rawget(ItemType, k) -- a method a lib added (ItemType.usesSlot ...)
			if m then
				return m
			end
			return function()
				return stub()
			end
		end,
	})
end)

-- ---------------------------------------------------------------- file loading
local CURFILE, PHASE = "?", "?"
local status = {}
local depth = 0
local steps = 0
local function hook()
	steps = steps + 1
	if steps > 4000 then -- 400 million VM instructions in one top-level file: a loop that never ends
		error("instruction limit")
	end
end

local function runChunk(path, ...)
	local f, err = realLoadfile(path)
	if not f then
		return false, "syntax: " .. tostring(err)
	end
	depth = depth + 1
	if depth == 1 then
		steps = 0
		realSethook(hook, "", 100000)
	end
	local r = { pcall(f, ...) }
	if depth == 1 then
		realSethook()
	end
	depth = depth - 1
	return unpack(r)
end

-- every file Lua loads (top-level, dofile, require through loadfile): the text scans in check.php read these
local LOADED, LOADED_LIST = {}, {}
local function noteLoaded(path)
	if type(path) == "string" and not LOADED[path] then
		LOADED[path] = true
		LOADED_LIST[#LOADED_LIST + 1] = path
	end
end
loadfile = function(path, ...)
	noteLoaded(path)
	return realLoadfile(path, ...)
end

-- the real dofile raises on an error; here each file's error is recorded and loading goes on
dofile = function(path)
	noteLoaded(path)
	local r = { runChunk(path) }
	if not r[1] then
		status[#status + 1] = { PHASE, path, "ERR " .. tostring(r[2]) }
		return nil
	end
	return unpack(r, 2)
end

-- ---------------------------------------------------------------- recorders
local REC = {}
local MONSTERS, NPCS, CREATED = {}, {}, {}
local seq = 0

local function flatten(list, out)
	for _, v in ipairs(list) do
		if type(v) == "table" and not isStub(v) and getmetatable(v) ~= posmt and rawget(v, "x") == nil then
			flatten(v, out)
		else
			out[#out + 1] = v
		end
	end
	return out
end

local function valstr(v)
	if type(v) == "number" then
		return string.format("%d", v)
	end
	if type(v) == "table" and getmetatable(v) == posmt then
		return "P" .. tostring(v)
	end
	if type(v) == "table" and type(rawget(v, "x")) == "number" then
		return string.format("P%d,%d,%d", v.x, v.y, v.z or 0)
	end
	if isStub(v) then
		return "DYN"
	end
	return tostring(v)
end

-- An engine class (Action, MoveEvent, ...) as Canary's Lua sees it: a table whose methods are raw fields (so
-- data/scripts/lib/helper_constructors.lua can wrap its constructor), called to make an object. Objects record
-- their ids, positions, types and words; register() adds the record.
local CALLBACKS = {
	"onUse", "onStepIn", "onStepOut", "onEquip", "onDeEquip", "onAddItem", "onRemoveItem", "onSay", "onLogin", "onLogout",
	"onThink", "onDeath", "onKill", "onPrepareDeath", "onHealthChange", "onManaChange", "onModalWindow", "onTextEdit",
	"onExtendedOpcode", "onAdvance", "onStartup", "onShutdown", "onTime", "onRecord", "onPeriodChange", "onSave",
	"onCastSpell", "onUseWeapon",
}
-- whether a use handler reads its target (lesson L66): its fourth parameter (onUse(player, item, fromPosition, target,
-- ...), whatever it is called; with fewer it cannot) named in the function's own source after its parameter list, string
-- literals and comments taken out. "yes", "no", or "" when the source cannot be read. A handler that hands its target on
-- to a library counts as reading it.
local SOURCES = {}
local function readsTarget(fn)
	local info = type(fn) == "function" and debug.getinfo(fn, "S")
	if not info or info.what ~= "Lua" or type(info.source) ~= "string" or info.source:sub(1, 1) ~= "@" then
		return ""
	end
	local name = debug.getlocal(fn, 4)
	if not name then
		return "no"
	end
	local path = info.source:sub(2)
	local lines = SOURCES[path]
	if not lines then
		local f = realOpen(path, "r")
		if not f then
			return ""
		end
		lines = {}
		for l in f:lines() do
			lines[#lines + 1] = l
		end
		f:close()
		SOURCES[path] = lines
	end
	local body = {}
	for i = info.linedefined, info.lastlinedefined do
		local l = (lines[i] or ""):gsub('"[^"]*"', '""'):gsub("'[^']*'", "''"):gsub("%-%-.*$", "")
		if i == info.linedefined then
			l = l:gsub("^.-function[^%(]*%b()", "") -- (the parameter list names it)
		end
		body[#body + 1] = l
	end
	return table.concat(body, "\n"):find("%f[%w_]" .. name:gsub("%p", "%%%0") .. "%f[^%w_]") and "yes" or "no"
end

local function makeClass(kind)
	local class = {}
	local objmt = {
		__index = function(o, k)
			local m = rawget(class, k)
			if m ~= nil then
				return m
			end
			return function()
				return true
			end
		end,
	}
	local function addTo(field)
		return function(o, ...)
			local rec = type(o) == "table" and rawget(o, "__rec")
			if rec then
				for _, v in ipairs(flatten({ ... }, {})) do
					rec[field][#rec[field] + 1] = valstr(v)
				end
			end
			return true
		end
	end
	class.aid, class.uid, class.id = addTo("aids"), addTo("uids"), addTo("ids")
	class.position, class.words = addTo("positions"), addTo("words")
	class.type = function(o, v)
		local rec = type(o) == "table" and rawget(o, "__rec")
		if rec then
			rec.types[#rec.types + 1] = tostring(v)
		end
		return true
	end
	class.name = function(o, v)
		local rec = type(o) == "table" and rawget(o, "__rec")
		if rec and v ~= nil then
			rec.name = tostring(v)
		end
		return true
	end
	class.setName = class.name
	class.register = function(o)
		local rec = type(o) == "table" and rawget(o, "__rec")
		if rec and not rec.registered then
			seq = seq + 1
			rec.seq, rec.registered = seq, true
			if kind == "action" then
				rec.useTarget = readsTarget(rawget(o, "onUse"))
			end
			REC[#REC + 1] = rec
		end
		return true
	end
	for _, cb in ipairs(CALLBACKS) do
		class[cb] = function()
			return true
		end
	end
	return setmetatable(class, {
		__call = function(self, ...)
			local args = { ... }
			local rec = { kind = kind, file = CURFILE, phase = PHASE, aids = {}, uids = {}, ids = {}, positions = {}, types = {}, words = {} }
			if type(args[1]) == "string" then
				rec.name = args[1]
			end
			if kind == "talkaction" then
				for _, a in ipairs(args) do
					if type(a) == "string" then
						rec.words[#rec.words + 1] = a
					end
				end
			end
			return setmetatable({ __rec = rec }, objmt)
		end,
	})
end

local function bossLeverRecorder(self, config)
	local obj = { kind = "bosslever", file = CURFILE, phase = PHASE, aids = {}, uids = {}, ids = {}, positions = {}, types = {}, words = {}, monsters = {} }
	if type(config) == "table" and type(config.boss) == "table" then
		obj.name = type(config.boss.name) == "string" and config.boss.name or "DYN"
		if type(config.monsters) == "table" then
			for _, m in ipairs(config.monsters) do
				if type(m) == "table" and type(m.name) == "string" then
					obj.monsters[#obj.monsters + 1] = m.name
				end
			end
		end
	end
	local o = {}
	function o:position(p)
		obj.positions[#obj.positions + 1] = valstr(p)
		return self
	end
	function o:uid(u)
		obj.uids[#obj.uids + 1] = valstr(u)
		return self
	end
	function o:aid(a)
		obj.aids[#obj.aids + 1] = valstr(a)
		return self
	end
	function o:register()
		seq = seq + 1
		obj.seq = seq
		REC[#REC + 1] = obj
		return true
	end
	return setmetatable(o, {
		__index = function()
			return function(s)
				return s
			end
		end,
	})
end

local function monsterTypeRecorder(name)
	local rec = { name = tostring(name), file = CURFILE, summons = {}, events = {}, registered = false }
	MONSTERS[#MONSTERS + 1] = rec
	return setmetatable({}, {
		__index = function(t, k)
			if k == "register" then
				return function(self, mask)
					rec.registered = true
					if type(mask) == "table" then
						if type(mask.summon) == "table" and type(mask.summon.summons) == "table" then
							for _, s in ipairs(mask.summon.summons) do
								if type(s) == "table" and type(s.name) == "string" then
									rec.summons[#rec.summons + 1] = s.name
								end
							end
						end
						if type(mask.events) == "table" then
							for _, e in ipairs(mask.events) do
								if type(e) == "string" then
									rec.events[#rec.events + 1] = e
								end
							end
						end
					end
					return true
				end
			elseif k == "registerEvent" then
				return function(self, e)
					if type(e) == "string" then
						rec.events[#rec.events + 1] = e
					end
					return true
				end
			end
			return function()
				return stub()
			end
		end,
	})
end

local function npcTypeRecorder(name)
	local rec = { name = tostring(name), file = CURFILE, registered = false }
	NPCS[#NPCS + 1] = rec
	return setmetatable({}, {
		__index = function(t, k)
			if k == "register" then
				return function(self, config)
					rec.registered = true
					if type(config) == "table" and type(config.name) == "string" then
						rec.shown = config.name
					end
					return true
				end
			end
			return function()
				return true
			end
		end,
	})
end

-- the engine classes exist before any Lua file loads (libs extend them, helper_constructors wraps them)
Action = makeClass("action")
MoveEvent = makeClass("moveevent")
CreatureEvent = makeClass("creatureevent")
GlobalEvent = makeClass("globalevent")
TalkAction = makeClass("talkaction")
EventCallback = makeClass("eventcallback")
Weapon = makeClass("weapon")
Spell = makeClass("spell")

local function createMonsterRecorder(name)
	if type(name) == "string" then
		CREATED[#CREATED + 1] = { name, CURFILE }
	end
	return stub()
end
rawset(Game, "createMonsterType", monsterTypeRecorder)
rawset(Game, "createNpcType", npcTypeRecorder)
rawset(Game, "createMonster", createMonsterRecorder)

-- after the libs: BossLever records its boss and monsters (the lib's own BossLever is replaced), and the Game
-- recorders are put back in case a lib replaced them
local function installRecorders()
	BossLever = setmetatable({}, { __call = bossLeverRecorder })
	rawset(Game, "createMonsterType", monsterTypeRecorder)
	rawset(Game, "createNpcType", npcTypeRecorder)
	rawset(Game, "createMonster", createMonsterRecorder)
	logger = { info = noop, warn = noop, error = noop, debug = noop, trace = noop }
end

-- NPC lines said at the end of a talk (the farewell, the walk-away lines) set as a table: the talk's end cancels a
-- table's delayed lines and a walk-away hands the table itself to npc:say, so the player never sees them (LunarisOT
-- P0-F, lesson L64; deploy/tests/tools_npc_end_lines.php). Recorded with the file that sets them, for the quest audit's
-- pitfall-npc-table-end.
local TABLE_ENDS = {}
local function hookNpcEndLines()
	-- the message ids as npc_handler.lua defines them (here an unknown UPPER_CASE global is 1, the same for all)
	local f = realOpen(CORE_DIRECTORY .. "/npclib/npc_system/npc_handler.lua", "r")
	if f then
		local src = f:read("*a")
		f:close()
		for name, id in src:gmatch("\n%s*(MESSAGE_[%u_]+)%s*=%s*(%d+)") do
			rawset(_G, name, tonumber(id))
		end
	end
	local ends = {}
	for _, name in ipairs({ "MESSAGE_FAREWELL", "MESSAGE_WALKAWAY", "MESSAGE_WALKAWAY_MALE", "MESSAGE_WALKAWAY_FEMALE" }) do
		local id = rawget(_G, name)
		if type(id) == "number" and id ~= 1 then
			ends[id] = name
		end
	end
	if next(ends) == nil then -- (the check reports this line: the hook could not tell the messages apart)
		TABLE_ENDS[#TABLE_ENDS + 1] = { "(harness: npc_handler.lua's MESSAGE ids not found)", "-" }
	end
	local function record(id, message)
		if ends[id] and type(message) == "table" then
			TABLE_ENDS[#TABLE_ENDS + 1] = { CURFILE, ends[id] }
		end
	end
	local handler = NpcHandler
	if isStub(handler) then
		-- npc_handler.lua defines the real class only when NpcHandler is nil, and an unknown capitalised global answers
		-- a stand-in here: the stand-in's instances record setMessage
		rawset(handler, "new", function()
			local obj = stub()
			rawset(obj, "setMessage", function(self, id, message)
				record(id, message)
			end)
			return obj
		end)
	elseif type(handler) == "table" and type(rawget(handler, "setMessage")) == "function" then
		local setMessage = rawget(handler, "setMessage")
		rawset(handler, "setMessage", function(self, id, message, ...)
			record(id, message)
			return setMessage(self, id, message, ...)
		end)
	end
end

-- ---------------------------------------------------------------- load in Canary's order
local function runTop(phase, path)
	PHASE, CURFILE = phase, path
	noteLoaded(path)
	local before = #REC
	local r = { runChunk(path) }
	local s = r[1] and "ok" or ("ERR " .. tostring(r[2]):gsub("[\r\n\t]", " "))
	status[#status + 1] = { phase, path, s, #REC - before }
end

local files = {}
for line in realOpen(LIST):lines() do
	line = line:gsub("\r", "")
	local phase, path = line:match("^(%w+)\t(.+)$")
	if phase then
		files[#files + 1] = { phase, path }
	end
end

-- core.lua: global.lua (the datapack lib + startup tables), libs/libs.lua, stages.lua
runTop("core.lua", "data/core.lua")
local recordersOn = false
local npclibDone = false
for _, e in ipairs(files) do
	local phase, path = e[1], e[2]
	if phase ~= "corelib" and not recordersOn then
		installRecorders()
		recordersOn = true
	end
	if (phase == "dplib" or phase == "dp" or phase == "monster" or phase == "npc") and not npclibDone then
		runTop("npclib", "data/npclib/load.lua")
		npclibDone = true
		hookNpcEndLines()
	end
	runTop(phase, path)
end
if not recordersOn then
	installRecorders()
end

-- ---------------------------------------------------------------- dumps
local function clean(s)
	return (tostring(s or ""):gsub("[\t\r\n]", " "))
end
local function writer(name, header)
	local f = assert(realOpen(OUT .. "/" .. name, "w"))
	f:write(header, "\n")
	return f
end

-- registrations
local fr = writer("registrations.tsv", "seq\tfile\tphase\tkind\tname\twords\taids\tuids\tids\tpositions\ttypes\tmonsters\tusetarget")
for _, r in ipairs(REC) do
	fr:write(
		string.format("%d", r.seq or 0), "\t", clean(r.file), "\t", clean(r.phase), "\t", r.kind, "\t", clean(r.name), "\t",
		clean(table.concat(r.words, "|")), "\t", table.concat(r.aids, ","), "\t", table.concat(r.uids, ","), "\t",
		table.concat(r.ids, ","), "\t", table.concat(r.positions, ";"), "\t", clean(table.concat(r.types, ",")), "\t",
		clean(table.concat(r.monsters or {}, "|")), "\t", r.useTarget or "", "\n"
	)
end
fr:close()

-- NPC end-of-talk lines set as tables (pitfall-npc-table-end)
local fte = writer("npc-table-ends.tsv", "file\tmessage")
for _, e in ipairs(TABLE_ENDS) do
	fte:write(clean(e[1]), "\t", e[2], "\n")
end
fte:close()

-- startup tables (loaded at startup by map_attributes_loader.lua); StartupTeleports (same entry shape) lists squares
-- whose teleport destination a quest's own startup script sets (LunarisOT P0-G: lib/quests/roshamuul.lua), so a map
-- teleport at 0,0,0 there is handled; StartupItems (same shape) lists the items a quest's startup script puts on the map
-- (LunarisOT P0-F: lib/quests/kilmaresh.lua), so a square they block counts as blocked
local fs = writer("startup-tables.tsv", "table\tid\titemId\tpositions")
for _, name in ipairs({
	"ChestAction", "ChestUnique", "CorpseAction", "CorpseUnique", "KeyDoorAction", "LevelDoorAction", "QuestDoorAction",
	"QuestDoorUnique", "ItemAction", "ItemUnique", "ItemUnmovableAction", "LeverAction", "LeverUnique", "TeleportAction",
	"TeleportUnique", "TeleportItemAction", "TeleportItemUnique", "TileAction", "TileUnique", "TilePickAction",
	"StartupTeleports", "StartupItems",
}) do
	local t = rawget(_G, name)
	if type(t) == "table" and not isStub(t) then
		for id, v in pairs(t) do
			if type(id) == "number" and type(v) == "table" then
				local ps = {}
				local ip = v.itemPos
				if type(ip) == "table" then
					if ip.x then
						ip = { ip }
					end
					for _, p in ipairs(ip) do
						if type(p) == "table" and type(p.x) == "number" then
							ps[#ps + 1] = string.format("%d,%d,%d", p.x, p.y, p.z or 0)
						end
					end
				end
				fs:write(name, "\t", string.format("%d", id), "\t", clean(v.itemId), "\t", table.concat(ps, ";"), "\n")
			end
		end
	end
end
fs:close()

-- storages: every number under Storage / GlobalStorage, with its path (player and global storages are different
-- key spaces: the Quest Log reads player storages, so only Storage paths name a mission's storage)
local paths = {}
local fst = writer("storages.tsv", "path\tvalue")
local function walk(t, prefix, seen, record)
	if type(t) ~= "table" or isStub(t) or seen[t] then
		return
	end
	seen[t] = true
	local keys = {}
	for k in pairs(t) do
		keys[#keys + 1] = k
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	for _, k in ipairs(keys) do
		local v = t[k]
		local p = prefix .. "." .. tostring(k)
		if type(v) == "number" then
			fst:write(p, "\t", string.format("%d", v), "\n")
			if record then
				paths[v] = paths[v] or {}
				table.insert(paths[v], p)
			end
		elseif type(v) == "table" then
			walk(v, p, seen, record)
		end
	end
end
walk(rawget(_G, "Storage"), "Storage", {}, true)
walk(rawget(_G, "GlobalStorage"), "GlobalStorage", {}, false)
fst:close()

-- the Quest Log catalog (Quests, built by the datapack lib), with every state's text
local function esc(s)
	return (s:gsub('[%c"\\]', function(c)
		if c == '"' then
			return '\\"'
		elseif c == "\\" then
			return "\\\\"
		elseif c == "\n" then
			return "\\n"
		elseif c == "\t" then
			return "\\t"
		end
		return string.format("\\u%04x", c:byte())
	end))
end
local function json(v)
	local t = type(v)
	if t == "nil" then
		return "null"
	elseif t == "boolean" then
		return tostring(v)
	elseif t == "number" then
		return string.format("%.14g", v)
	elseif t == "string" then
		return '"' .. esc(v) .. '"'
	elseif t == "table" then
		if #v > 0 or next(v) == nil then
			local parts = {}
			for i = 1, #v do
				parts[i] = json(v[i])
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, x in pairs(v) do
			parts[#parts + 1] = '"' .. esc(tostring(k)) .. '":' .. json(x)
		end
		table.sort(parts)
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return '"<' .. t .. '>"'
end
local function pathOf(v)
	if type(v) ~= "number" or not paths[v] then
		return nil
	end
	table.sort(paths[v])
	return table.concat(paths[v], " | ")
end
local function num(v)
	return type(v) == "number" and v or nil
end

local quests = {}
local Q = rawget(_G, "Quests")
if type(Q) == "table" and not isStub(Q) then
	for qi = 1, #Q do
		local q = Q[qi]
		local rec = { index = qi }
		if type(q) ~= "table" then
			rec.error = "not a table"
		else
			rec.name = type(q.name) == "string" and q.name or nil
			rec.startStorageId, rec.startStoragePath = num(q.startStorageId), pathOf(q.startStorageId)
			rec.startStorageValue = num(q.startStorageValue)
			rec.startStorageNil = q.startStorageId == nil
			rec.startStorageType = type(q.startStorageId)
			rec.endStorageId, rec.endStorageValue = num(q.endStorageId), num(q.endStorageValue)
			rec.missions = {}
			if type(q.missions) == "table" then
				local idx = {}
				for k in pairs(q.missions) do
					idx[#idx + 1] = k
				end
				table.sort(idx, function(a, b)
					if type(a) == "number" and type(b) == "number" then
						return a < b
					end
					return tostring(a) < tostring(b)
				end)
				for _, k in ipairs(idx) do
					local m = q.missions[k]
					if type(m) == "table" then
						local mr = {
							index = k, name = type(m.name) == "string" and m.name or nil, missionId = num(m.missionId),
							storageId = num(m.storageId), storagePath = pathOf(m.storageId), storageNil = m.storageId == nil,
							storageType = type(m.storageId),
							startValue = num(m.startValue), endValue = num(m.endValue), ignoreendvalue = m.ignoreendvalue == true,
							ignoreEndValueCamel = m.ignoreEndValue ~= nil,
						}
						if type(m.description) == "string" then
							mr.descriptionType, mr.description = "string", m.description
						elseif type(m.description) == "function" then
							mr.descriptionType = "function"
						elseif m.description ~= nil then
							mr.descriptionType = type(m.description)
						end
						if type(m.states) == "table" then
							mr.states = {}
							for sk, sv in pairs(m.states) do
								if type(sv) == "string" then
									mr.states[#mr.states + 1] = { value = sk, text = sv }
								else
									mr.states[#mr.states + 1] = { value = sk, kind = type(sv) }
								end
							end
							table.sort(mr.states, function(a, b)
								return tostring(a.value) < tostring(b.value)
							end)
						end
						rec.missions[#rec.missions + 1] = mr
					end
				end
			end
		end
		quests[#quests + 1] = rec
	end
end
local fq = writer("questlog.json", "[")
for i, q in ipairs(quests) do
	fq:write(json(q), i < #quests and ",\n" or "\n")
end
fq:write("]\n")
fq:close()

-- monster and NPC types, creatures made while the files load
local fm = writer("monsters.tsv", "name\tfile\tregistered\tsummons\tevents")
for _, m in ipairs(MONSTERS) do
	fm:write(clean(m.name), "\t", clean(m.file), "\t", m.registered and "1" or "0", "\t", clean(table.concat(m.summons, "|")), "\t", clean(table.concat(m.events, "|")), "\n")
end
fm:close()
local fn = writer("npcs.tsv", "name\tshown\tfile\tregistered")
for _, n in ipairs(NPCS) do
	fn:write(clean(n.name), "\t", clean(n.shown), "\t", clean(n.file), "\t", n.registered and "1" or "0", "\n")
end
fn:close()
local fc = writer("created-at-load.tsv", "name\tfile")
for _, c in ipairs(CREATED) do
	fc:write(clean(c[1]), "\t", clean(c[2]), "\n")
end
fc:close()

local fl = writer("loaded-files.tsv", "file")
for _, p in ipairs(LOADED_LIST) do
	fl:write((p:gsub("\\", "/"):gsub("^%./", "")), "\n")
end
fl:close()

local fh = writer("harness-status.tsv", "phase\tfile\tstatus\tregistrations")
local errors = 0
for _, s in ipairs(status) do
	if s[3] ~= "ok" then
		errors = errors + 1
	end
	fh:write(clean(s[1]), "\t", clean(s[2]), "\t", clean(s[3]), "\t", tostring(s[4] or ""), "\n")
end
fh:close()

realPrint(string.format("%d files, %d registrations, %d quests, %d monster types, %d npc types, %d load errors", #status, #REC, #quests, #MONSTERS, #NPCS, errors))
