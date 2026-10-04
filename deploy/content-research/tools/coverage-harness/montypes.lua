-- record every monster type name created by the monster files (variables included)
local OUT, LIST = arg[1], arg[2]
local stubmt = {}
local function stub() return setmetatable({}, stubmt) end
stubmt.__index = function(t, k) local v = stub() rawset(t, k, v) return v end
stubmt.__call = function() return stub() end
for _, mm in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__unm" }) do stubmt[mm] = function() return stub() end end
stubmt.__concat = function(a, b) return tostring(a) .. tostring(b) end
setmetatable(_G, { __index = function(t, k) if type(k) == "string" and k:match("^[A-Z][A-Z0-9_]+$") then rawset(t, k, 1) return 1 end local v = stub() rawset(t, k, v) return v end })
local names = {}
Game = stub()
Game.createMonsterType = function(name) if type(name) == "string" then names[#names + 1] = name end return stub() end
logger = stub()
local errs = 0
for line in io.open(LIST):lines() do
  local f = loadfile(line)
  if f then local ok = pcall(f) if not ok then errs = errs + 1 end else errs = errs + 1 end
end
local o = io.open(OUT, "w")
for _, n in ipairs(names) do o:write(n, "\n") end
o:close()
print(#names .. " types, " .. errs .. " files with errors")
