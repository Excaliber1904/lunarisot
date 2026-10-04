-- H2 research harness: load every revscript with recording stubs (no engine) and dump what each file registers.
-- cwd must be C:\Users\svega\TibiaOT\server. Usage: luajit harness.lua <outdir> <filelist.txt>
-- Read-only: io.open for writing and os.* side effects are blocked.
local OUT, LIST = arg[1], arg[2]

local realOpen = io.open
local realRemove, realRename, realExecute, realExit = os.remove, os.rename, os.execute, os.exit
io.open = function(path, mode)
	mode = mode or "r"
	if mode:find("[wa+]") then return nil, "blocked by harness" end
	return realOpen(path, mode)
end
os.remove = function() return nil end
os.rename = function() return nil end
os.execute = function() return nil end
os.exit = function() error("os.exit blocked") end
io.popen = function() return nil end

DATA_DIRECTORY = "data-otservbr-global"
CORE_DIRECTORY = "data"
package.path = "./?.lua;./?/init.lua;" .. package.path

local CURFILE = "?"
local REC = {}
local DYN = {} -- dynamic id setters (setActionId etc) are found statically in PHP

-- ---------------------------------------------------------------- permissive stub
local stubmt = {}
local function stub() return setmetatable({}, stubmt) end
stubmt.__index = function(t, k)
	local v = stub()
	rawset(t, k, v)
	return v
end
stubmt.__call = function() return stub() end
for _, mm in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm" }) do
	stubmt[mm] = function() return stub() end
end
stubmt.__concat = function(a, b) return tostring(a) .. tostring(b) end
stubmt.__tostring = function() return "<stub>" end
stubmt.__lt = function() return false end
stubmt.__le = function() return false end
local function isStub(v) return type(v) == "table" and getmetatable(v) == stubmt end

-- globals: anything unknown becomes a stub (cached)
setmetatable(_G, {
	__index = function(t, k)
		if type(k) == "string" and k:match("^[A-Z][A-Z0-9_]+$") then
			-- constants: give a number so comparisons/arithmetic work
			rawset(t, k, 1)
			return 1
		end
		local v = stub()
		rawset(t, k, v)
		return v
	end,
})

logger = { info = function() end, warn = function() end, error = function() end, debug = function() end, trace = function() end }
configManager = { getNumber = function() return 1 end, getBoolean = function() return false end, getString = function() return "" end, getFloat = function() return 1 end }
configKeys = setmetatable({}, { __index = function(t, k) return k end })

-- Position
local posmt = {}
posmt.__index = function(t, k)
	local m = rawget(Position, k)
	if m ~= nil then return m end
	return function(self, ...) return stub() end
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
posmt.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
posmt.__tostring = function(p) return string.format("%s,%s,%s", tostring(p.x), tostring(p.y), tostring(p.z)) end
posmt.__concat = function(a, b) return tostring(a) .. tostring(b) end
Position = setmetatable({}, { __call = function(_, x, y, z, s)
	if type(x) == "table" then
		return setmetatable({ x = x.x, y = x.y, z = x.z, stackpos = x.stackpos }, posmt)
	end
	return setmetatable({ x = x or 0, y = y or 0, z = z or 0, stackpos = s }, posmt)
end })

-- ---------------------------------------------------------------- recorders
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
	if type(v) == "number" then return string.format("%d", v) end
	if type(v) == "table" and getmetatable(v) == posmt then return "P" .. tostring(v) end
	if type(v) == "table" and type(rawget(v, "x")) == "number" then return string.format("P%d,%d,%d", v.x, v.y, v.z or 0) end
	if isStub(v) then return "DYN" end
	return tostring(v)
end

local function recorder(kind)
	return function(...)
		local args = { ... }
		local obj = { kind = kind, file = CURFILE, name = type(args[1]) == "string" and args[1] or nil, aids = {}, uids = {}, ids = {}, positions = {}, types = {} }
		local o = {}
		setmetatable(o, {
			__index = function(t, k)
				if k == "aid" then
					return function(self, ...) for _, v in ipairs(flatten({ ... }, {})) do obj.aids[#obj.aids + 1] = valstr(v) end return true end
				elseif k == "uid" then
					return function(self, ...) for _, v in ipairs(flatten({ ... }, {})) do obj.uids[#obj.uids + 1] = valstr(v) end return true end
				elseif k == "id" then
					return function(self, ...) for _, v in ipairs(flatten({ ... }, {})) do obj.ids[#obj.ids + 1] = valstr(v) end return true end
				elseif k == "position" then
					return function(self, ...) for _, v in ipairs(flatten({ ... }, {})) do obj.positions[#obj.positions + 1] = valstr(v) end return true end
				elseif k == "type" then
					return function(self, v) obj.types[#obj.types + 1] = tostring(v) return true end
				elseif k == "register" then
					return function(self)
						obj.registered = true
						REC[#REC + 1] = obj
						return true
					end
				elseif k == "setName" or k == "name" then
					return function(self, v) obj.name = tostring(v) return true end
				end
				return function(self, ...) return true end
			end,
		})
		return o
	end
end

Action = recorder("action")
MoveEvent = recorder("moveevent")
CreatureEvent = recorder("creatureevent")
GlobalEvent = recorder("globalevent")
TalkAction = recorder("talkaction")
EventCallback = recorder("eventcallback")
Weapon = recorder("weapon")
Spell = recorder("spell")

REC_BOSSLEVER = setmetatable({}, {
	__call = function(self, config)
		local obj = { kind = "bosslever", file = CURFILE, aids = {}, uids = {}, ids = {}, positions = {}, types = {} }
		if type(config) == "table" and type(config.boss) == "table" then
			obj.name = type(config.boss.name) == "string" and config.boss.name or "DYN"
			if type(config.monsters) == "table" then
				obj.monsters = {}
				for _, m in ipairs(config.monsters) do
					if type(m) == "table" and type(m.name) == "string" then obj.monsters[#obj.monsters + 1] = m.name end
				end
			end
		end
		local o = {}
		function o:position(p) obj.positions[#obj.positions + 1] = valstr(p) return self end
		function o:uid(u) obj.uids[#obj.uids + 1] = valstr(u) return self end
		function o:aid(a) obj.aids[#obj.aids + 1] = valstr(a) return self end
		function o:register() obj.registered = true REC[#REC + 1] = obj return true end
		return setmetatable(o, { __index = function() return function(self) return self end end })
	end,
})

BossLever = REC_BOSSLEVER
-- Zone() objects are harmless stubs; Game.* is a stub table
Game = stub()
Zone = function() return stub() end

-- ---------------------------------------------------------------- load
local function try(path)
	CURFILE = path
	local f, err = loadfile(path)
	if not f then return false, "syntax: " .. tostring(err) end
	local count = 0
	debug.sethook(function() count = count + 1 if count > 2000 then error("instruction limit") end end, "", 100000)
	local ok, e = pcall(f)
	debug.sethook()
	return ok, e
end

local libErrors = {}
for _, p in ipairs({ "data-otservbr-global/lib/core/storages.lua" }) do
	local ok, e = try(p)
	if not ok then libErrors[#libErrors + 1] = p .. ": " .. tostring(e) end
end

local files = {}
for line in realOpen(LIST):lines() do
	line = line:gsub("\r", "")
	if line ~= "" then files[#files + 1] = line end
end

local status = {}
local function installRecorders()
	Action = recorder("action")
	MoveEvent = recorder("moveevent")
	CreatureEvent = recorder("creatureevent")
	GlobalEvent = recorder("globalevent")
	TalkAction = recorder("talkaction")
	EventCallback = recorder("eventcallback")
	Weapon = recorder("weapon")
	Spell = recorder("spell")
	BossLever = REC_BOSSLEVER
	logger = { info = function() end, warn = function() end, error = function() end, debug = function() end, trace = function() end }
end
local libPhase = true
for _, entry in ipairs(files) do
	local kind, path = entry:match("^(%a) (.+)$")
	if kind == "S" and libPhase then
		libPhase = false
		installRecorders()
	end
	local before = #REC
	local ok, e = try(path)
	status[#status + 1] = { path, ok and "ok" or ("ERR " .. tostring(e):gsub("[\r\n\t]", " ")), #REC - before }
end

-- startup tables: export ids + positions
local function dumpTable(name, t, fh)
	if type(t) ~= "table" or isStub(t) then return end
	for id, v in pairs(t) do
		if type(v) == "table" and type(id) == "number" then
			local poss = {}
			local ip = v.itemPos
			if type(ip) == "table" then
				if ip.x then poss[1] = ip else for _, p in ipairs(ip) do poss[#poss + 1] = p end end
			end
			local ps = {}
			for _, p in ipairs(poss) do if type(p) == "table" then ps[#ps + 1] = string.format("%s,%s,%s", tostring(p.x), tostring(p.y), tostring(p.z)) end end
			fh:write(name, "\t", string.format("%d", id), "\t", tostring(v.itemId), "\t", table.concat(ps, ";"), "\t", tostring(v.storage or v.questName or ""), "\n")
		end
	end
end

local fh = realOpen(OUT .. "/startup-tables.tsv", "w")
fh:write("table\tid\titemId\tpositions\tstorage\n")
for _, name in ipairs({ "ChestAction", "ChestUnique", "CorpseAction", "CorpseUnique", "QuestDoorAction", "QuestDoorUnique", "ItemAction", "ItemUnique",
	"LeverAction", "LeverUnique", "TeleportAction", "TeleportUnique", "TeleportItemAction", "TeleportItemUnique", "TileAction", "TileUnique",
	"KeyDoorAction", "KeyDoorUnique", "LevelDoorAction", "LevelDoorUnique", "TilePickAction", "WriteableUnique", "SignTable", "CreateItemOnMap" }) do
	dumpTable(name, rawget(_G, name), fh)
end
fh:close()

-- registrations
local fr = realOpen(OUT .. "/registrations.tsv", "w")
fr:write("file\tkind\tname\taids\tuids\tids\tpositions\ttypes\tmonsters\n")
for _, r in ipairs(REC) do
	fr:write(r.file, "\t", r.kind, "\t", tostring(r.name or ""), "\t", table.concat(r.aids, ","), "\t", table.concat(r.uids, ","), "\t",
		table.concat(r.ids, ","), "\t", table.concat(r.positions, ";"), "\t", table.concat(r.types, ","), "\t", table.concat(r.monsters or {}, ","), "\n")
end
fr:close()

local fs = realOpen(OUT .. "/harness-status.tsv", "w")
for _, s in ipairs(status) do fs:write(s[1], "\t", s[2], "\t", tostring(s[3]), "\n") end
for _, e in ipairs(libErrors) do fs:write("LIB\t", e, "\n") end
fs:close()
print(#files .. " files, " .. #REC .. " registrations")
