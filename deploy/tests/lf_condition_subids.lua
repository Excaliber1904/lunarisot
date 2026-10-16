-- The Lua fixes chat (2026-10-16; the quality gate chat's (4)): the buffs of the potions, Jean Pierre's dishes and the
-- spell Mentor Other set their condition's sub-id with names Lua does not have (JeanPierreMelee, JeanPierreMagicLevel,
-- JeanPierreDistance, JeanPierreDefense, JeanPierreFishing, MentorOther: the engine registers them as AttrSubId_<name>,
-- lua_enums.cpp), so each was nil and every one of these buffs had sub-id 0: each replaced the others (a carrot cake
-- ended a berserk potion). TibiaWiki: one per skill (a bullseye potion and a carrot cake do not stack; the tropical fried
-- terrorbird and a mastermind potion do not). Each file is loaded with stand-ins that record its conditions' sub-ids.
-- Outside the server, with LuaJIT. Run by lf_condition_subids.php:
--   luajit lf_condition_subids.lua <potions.lua> <carrot_cake.lua> <demonic_candy_ball.lua> <northern_fishburger.lua>
--     <roasted_dragon_wings.lua> <tropical_fried_terrorbird.lua> <veggie_casserole.lua> <mentor_other.lua>
local files = { ... }
assert(#files == 8, "eight files")

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- the engine's AttrSubId_t (utils_definitions.hpp), as lua_enums.cpp registers them
local ATTR = { "TrainParty", "ProtectParty", "EnchantParty", "JeanPierreMagic", "JeanPierreMelee", "JeanPierreDistance", "JeanPierreDefense", "JeanPierreFishing", "BloodRageProtector", "Sharpshooter", "MentorOther", "Sanctuary", "VirtueOfJustice" }
local env = { AttrSubId_None = 0 }
for i, name in ipairs(ATTR) do
	env["AttrSubId_" .. name] = i
end
env.CONDITION_PARAM_SUBID = "SUBID"
env.CONDITION_PARAM_SKILL_MELEE, env.CONDITION_PARAM_SKILL_FIST, env.CONDITION_PARAM_SKILL_DISTANCE = "MELEE", "FIST", "DISTANCE"
env.CONDITION_PARAM_SKILL_SHIELD, env.CONDITION_PARAM_SKILL_FISHING, env.CONDITION_PARAM_STAT_MAGICPOINTS = "SHIELD", "FISHING", "MAGIC"
env.configManager = { getNumber = function() return 2000 end, getBoolean = function() return true end }
env.configKeys = setmetatable({}, { __index = function(_, k) return k end })
env.VOCATION = { BASE_ID = setmetatable({}, { __index = function() return 1 end }) }

local recorded -- the conditions made by the file being loaded
local function anything()
	local obj = {}
	return setmetatable(obj, { __index = function() return function() return obj end end, __call = function() return obj end })
end
env.Condition = function(kind)
	local c = { params = {} }
	recorded[#recorded + 1] = c
	return setmetatable(c, { __index = function(_, name)
		if name == "setParameter" then
			return function(self, key, value)
				self.params[key] = value
				if key == "SUBID" then
					self.subIdSet = true -- (also when the value is nil: the call was made)
				end
			end
		end
		return function() return c end
	end })
end
-- the bare names are not set: a name Lua does not have stays nil; any other global is a stand-in
local BARE = { JeanPierreMelee = true, JeanPierreMagicLevel = true, JeanPierreDistance = true, JeanPierreDefense = true, JeanPierreFishing = true, MentorOther = true }
setmetatable(env, { __index = function(_, k)
	if BARE[k] then
		return nil
	end
	local v = rawget(_G, k)
	if v ~= nil then
		return v
	end
	return anything()
end })

local function load(path)
	recorded = {}
	local chunk = assert(loadfile(path))
	setfenv(chunk, env)
	local ok, err = pcall(chunk)
	return ok, err, recorded
end

-- every sub-id a file sets, by the name it uses, resolved as Lua resolves it (the files load first)
local names = { "potions", "carrot cake", "demonic candy ball", "northern fishburger", "roasted dragon wings", "tropical fried terrorbird", "veggie casserole", "mentor other" }
local ids = {} -- file -> list of the sub-ids it sets, in its order
local total, resolved, unresolved = 0, 0, {}
for i, path in ipairs(files) do
	local ok, err = load(path)
	check(ok, names[i] .. " loads (" .. tostring(err) .. ")")
	local f = assert(io.open(path, "rb"))
	local text = f:read("*a")
	f:close()
	ids[names[i]] = {}
	for name in text:gmatch("CONDITION_PARAM_SUBID,%s*([%w_]+)%s*%)") do
		local value = env[name]
		ids[names[i]][#ids[names[i]] + 1] = value
		total = total + 1
		if type(value) == "number" and value > 0 then
			resolved = resolved + 1
		else
			unresolved[#unresolved + 1] = names[i] .. ": " .. name
		end
	end
end
check(total == 18, total .. " sub-ids set (18 lines: 4 potions, 4 in the candy ball, 5 in Mentor Other, 5 dishes)")
check(resolved == total, string.format("[subid] every sub-id name is one Lua has: %d of %d (nil: %s)", resolved, total, table.concat(unresolved, ", ")))

-- TibiaWiki: one buff per skill. potions.lua: berserk, mastermind, transcendence, bullseye
local p = ids["potions"]
local berserk, mastermind, transcendence, bullseye = p[1], p[2], p[3], p[4]
check(berserk ~= nil and berserk == ids["veggie casserole"][1] and berserk == transcendence, "[subid] the berserk potion, the transcendence potion and the veggie casserole share the melee buff's sub-id")
check(bullseye ~= nil and bullseye == ids["carrot cake"][1], "[subid] the bullseye potion and the carrot cake share the distance buff's (TibiaWiki: they do not stack)")
check(mastermind ~= nil and mastermind == ids["tropical fried terrorbird"][1], "[subid] the mastermind potion and the tropical fried terrorbird share the magic level buff's (TibiaWiki: they do not stack)")
check(berserk ~= bullseye and berserk ~= mastermind and bullseye ~= mastermind and ids["roasted dragon wings"][1] ~= berserk and ids["northern fishburger"][1] ~= berserk and ids["mentor other"][1] ~= berserk, "[subid] the skills' buffs have different sub-ids: a carrot cake no longer ends a berserk potion")

print("DONE")