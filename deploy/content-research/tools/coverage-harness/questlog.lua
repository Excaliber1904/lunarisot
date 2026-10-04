-- H2 research: load the quest log catalog + storages with LuaJIT (cwd = server/) and dump them.
-- Usage (cwd C:\Users\svega\TibiaOT\server): luajit.exe <this file> <outdir>
local OUT = arg[1]
DATA_DIRECTORY = "data-otservbr-global"
CORE_DIRECTORY = "data"
package.path = "./?.lua;./?/init.lua;" .. package.path

-- permissive stubs for globals a module might touch at load time
local stubmt = {}
stubmt.__index = function(t, k) local v = setmetatable({}, stubmt) rawset(t, k, v) return v end
stubmt.__call = function() return setmetatable({}, stubmt) end
local function stub() return setmetatable({}, stubmt) end
configManager = { getNumber = function() return 3 end, getBoolean = function() return false end, getString = function() return "" end }
configKeys = setmetatable({}, { __index = function(t, k) return k end })
logger = { info = function() end, warn = function() end, error = function() end, debug = function() end }

local ok, err = pcall(dofile, "data-otservbr-global/lib/core/storages.lua")
if not ok then io.stderr:write("storages: " .. tostring(err) .. "\n") end

-- flatten storages
local paths = {}   -- value -> list of paths
local flat = {}
local function walk(t, prefix, seen)
	seen = seen or {}
	if seen[t] then return end
	seen[t] = true
	for k, v in pairs(t) do
		local p = prefix .. "." .. tostring(k)
		if type(v) == "number" then
			flat[#flat + 1] = { p, v }
			paths[v] = paths[v] or {}
			table.insert(paths[v], p)
		elseif type(v) == "table" then
			walk(v, p, seen)
		end
	end
end
walk(Storage or {}, "Storage")
walk(GlobalStorage or {}, "GlobalStorage")
table.sort(flat, function(a, b) return a[1] < b[1] end)
local f = io.open(OUT .. "/storages.tsv", "w")
for _, e in ipairs(flat) do f:write(e[1], "\t", string.format("%d", e[2]), "\n") end
f:close()

-- JSON encoder
local function esc(s)
	return (s:gsub('[%c"\\]', function(c)
		if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" elseif c == "\t" then return "\\t" end
		return string.format("\\u%04x", c:byte())
	end))
end
local function json(v)
	local t = type(v)
	if t == "nil" then return "null"
	elseif t == "boolean" then return tostring(v)
	elseif t == "number" then return string.format("%.14g", v)
	elseif t == "string" then return '"' .. esc(v) .. '"'
	elseif t == "table" then
		if #v > 0 or next(v) == nil then
			local parts = {}
			for i = 1, #v do parts[i] = json(v[i]) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, x in pairs(v) do parts[#parts + 1] = '"' .. esc(tostring(k)) .. '":' .. json(x) end
		table.sort(parts)
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return '"<' .. t .. '>"'
end

local function pathOf(v)
	if type(v) ~= "number" then return nil end
	local p = paths[v]
	if not p then return nil end
	table.sort(p)
	return table.concat(p, " | ")
end

-- read module list from init.lua
local initSrc = io.open("data-otservbr-global/lib/core/quests/catalog/init.lua"):read("*a")
local modules = {}
for name in initSrc:gmatch('"(%d%d%d_[%w_]+)"') do modules[#modules + 1] = name end

local quests = {}
for _, mod in ipairs(modules) do
	local okq, q = pcall(dofile, "data-otservbr-global/lib/core/quests/catalog/" .. mod .. ".lua")
	local rec = { module = mod }
	if not okq then
		rec.error = tostring(q)
	elseif type(q) ~= "table" then
		rec.error = "not a table"
	else
		rec.name = q.name
		rec.startStorageId = q.startStorageId
		rec.startStoragePath = pathOf(q.startStorageId)
		rec.startStorageValue = q.startStorageValue
		rec.missions = {}
		local idx = {}
		for k in pairs(q.missions or {}) do idx[#idx + 1] = k end
		table.sort(idx, function(a, b) return tostring(a) < tostring(b) end)
		if #idx > 0 and type(idx[1]) == "number" then table.sort(idx) end
		for _, k in ipairs(idx) do
			local m = q.missions[k]
			local mr = { index = k, name = m.name, storageId = m.storageId, storagePath = pathOf(m.storageId), missionId = m.missionId,
				startValue = m.startValue, endValue = m.endValue, ignoreEndValue = m.ignoreEndValue }
			if type(m.description) == "string" then
				mr.descriptionType = "string"; mr.descriptionLen = #m.description
				mr.descriptionEmpty = (m.description:gsub("%s", "") == "")
			elseif type(m.description) == "function" then
				mr.descriptionType = "function"
			end
			if type(m.states) == "table" then
				local n, empty, missing = 0, 0, {}
				for sk, sv in pairs(m.states) do
					n = n + 1
					if type(sv) == "function" then rec.fnStates = (rec.fnStates or 0) + 1 elseif type(sv) ~= "string" or sv:gsub("%s", "") == "" then empty = empty + 1 end
				end
				mr.statesCount = n
				mr.statesEmpty = empty
				if type(m.startValue) == "number" and type(m.endValue) == "number" and m.endValue - m.startValue < 500 then
					for v = m.startValue, m.endValue do
						if m.states[v] == nil then missing[#missing + 1] = v end
					end
				end
				mr.statesMissingInRange = missing
			end
			if mr.storageId == nil then mr.storageNil = true end
			table.insert(rec.missions, mr)
		end
	end
	quests[#quests + 1] = rec
end

local fq = io.open(OUT .. "/questlog.json", "w")
fq:write("[\n")
for i, q in ipairs(quests) do fq:write(json(q), i < #quests and ",\n" or "\n") end
fq:write("]\n")
fq:close()
print(#modules .. " modules, " .. #flat .. " storages")
