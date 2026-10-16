-- The Lua fixes chat (2026-10-16; the quality backlog chat's (5), part D1, from the reward wall chat's (12)): the pronoun
-- helpers. data/libs/functions/pronouns.lua indexed its table with the player's pronoun unguarded, and the database's
-- default pronoun is 0 (PLAYERPRONOUN_UNSET), so for nearly every character the call raised "attempt to index a nil
-- value" (the Desert Dungeon lever's "... is missing <their> sacrifice on the altar." failed); the wrappers in
-- data/libs/functions/player.lua passed (pronoun, sex, name) to helpers that take (pronoun, name, sex), and
-- Player.getSubjectVerb called a function that does not exist; Player.getMarriageDescription read an undefined `self`
-- and wrote a global. Now: the own pronoun, else by sex (as the engine's Player::getSubjectPronoun). Outside the server,
-- with LuaJIT. Run by lf_pronouns.php:
--   luajit lf_pronouns.lua <pronouns.lua> <player.lua>
local pronounsFile, playerFile = assert(arg[1]), assert(arg[2])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- the engine's enums (creatures_definitions.hpp)
PLAYERPRONOUN_UNSET, PLAYERPRONOUN_THEY, PLAYERPRONOUN_SHE, PLAYERPRONOUN_HE, PLAYERPRONOUN_ZE, PLAYERPRONOUN_NAME = 0, 1, 2, 3, 4, 5
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
MARRIED_STATUS = 1

dofile(pronounsFile)

local f = assert(io.open(playerFile, "rb"))
local src = f:read("*a"):gsub("\r\n", "\n")
f:close()
local function region(fromHeader, toHeader)
	local s = assert(src:find(fromHeader, 1, true), "no " .. fromHeader)
	local t = assert(src:find(toHeader, s, true), "no " .. toHeader)
	local e = assert(src:find("\nend\n", t, true))
	return src:sub(s, e + 4)
end
Player = {}
Player.__index = Player
assert(loadstring(region("function Player.getSubjectPronoun(", "function Player.getSubjectVerb("), "=wrappers"))()
local m = src:find("function Player:getMarriageDescription(", 1, true) or src:find("function Player.getMarriageDescription(", 1, true)
assert(loadstring(src:sub(m, src:find("\nend\n", m, true) + 4), "=marriage"))()
string.titleCase = string.titleCase or function(s) return (s:gsub("^%l", string.upper)) end

local function player(name, sex, pronoun, guid)
	return setmetatable({
		getName = function() return name end,
		getSex = function() return sex end,
		getPronoun = function() return pronoun end,
		getGuid = function() return guid or 1 end,
	}, Player)
end

local function try(fn, ...)
	local ok, value = pcall(fn, ...)
	return ok and value or ("error: " .. tostring(value))
end

-- the Desert Dungeon lever's line, as actions_desert_dungeon_lever.lua builds it
local function leverLine(p)
	return p:getName() .. " is missing " .. try(p.getPossessivePronoun, p) .. " sacrifice on the altar."
end

local cases = {
	{ "an unset pronoun, female (the database's default)", player("Anna", PLAYERSEX_FEMALE, PLAYERPRONOUN_UNSET), "she", "her", "her", "is" },
	{ "an unset pronoun, male", player("Bob", PLAYERSEX_MALE, PLAYERPRONOUN_UNSET), "he", "him", "his", "is" },
	{ "they", player("Cid", PLAYERSEX_MALE, PLAYERPRONOUN_THEY), "they", "them", "their", "are" },
	{ "she, set by a male character", player("Dan", PLAYERSEX_MALE, PLAYERPRONOUN_SHE), "she", "her", "her", "is" },
	{ "he, set by a female character", player("Eve", PLAYERSEX_FEMALE, PLAYERPRONOUN_HE), "he", "him", "his", "is" },
	{ "ze", player("Fay", PLAYERSEX_FEMALE, PLAYERPRONOUN_ZE), "ze", "zir", "zir", "is" },
	{ "the name", player("Gus", PLAYERSEX_MALE, PLAYERPRONOUN_NAME), "Gus", "Gus", "Gus's", "is" },
	{ "an unknown value (9), female", player("Hal", PLAYERSEX_FEMALE, 9), "she", "her", "her", "is" },
}
for _, c in ipairs(cases) do
	local p = c[2]
	local got = { try(p.getSubjectPronoun, p), try(p.getObjectPronoun, p), try(p.getPossessivePronoun, p), try(p.getSubjectVerb, p) }
	check(got[1] == c[3] and got[2] == c[4] and got[3] == c[5] and got[4] == c[6], string.format("[pronoun] %s: %s, %s, %s, %s (want %s, %s, %s, %s)", c[1], got[1], got[2], got[3], got[4], c[3], c[4], c[5], c[6]))
end
check(try(Player.getSubjectVerb, player("Cid", PLAYERSEX_MALE, PLAYERPRONOUN_THEY), true) == "were", "[pronoun] they, in the past: were")
check(leverLine(player("Anna", PLAYERSEX_FEMALE, PLAYERPRONOUN_UNSET)) == "Anna is missing her sacrifice on the altar.", "[pronoun] the Desert Dungeon lever: " .. leverLine(player("Anna", PLAYERSEX_FEMALE, PLAYERPRONOUN_UNSET)))

-- the marriage line: "You are" to oneself, the pronoun to others, and no global left
getPlayerMarriageStatus = function() return MARRIED_STATUS end
getPlayerSpouse = function() return 42 end
getPlayerNameById = function() return "Wife" end
local anna = player("Anna", PLAYERSEX_FEMALE, PLAYERPRONOUN_UNSET, 7)
local viewer = player("Bob", PLAYERSEX_MALE, PLAYERPRONOUN_UNSET, 8)
check(try(Player.getMarriageDescription, anna, anna) == " You are married to Wife.", "[marriage] to oneself: \"" .. tostring(try(Player.getMarriageDescription, anna, anna)) .. "\"")
check(try(Player.getMarriageDescription, viewer, anna) == " She is married to Wife.", "[marriage] to another: \"" .. tostring(try(Player.getMarriageDescription, viewer, anna)) .. "\"")
check(rawget(_G, "playerSpouse") == nil, "[marriage] no global playerSpouse left")

print("DONE")
