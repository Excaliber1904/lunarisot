-- Cloud T2 (2026-10-17; finding T2-05 of deploy/reviews/cloud/t2/FINDINGS.md): the guild leader's "!outfit"
-- (data/scripts/talkactions/player/tibiaot_commands.lua) read each member's outfit with creature:getOutfit(), which
-- is the outfit shown now (Creature::getCurrentOutfit: a disguise while one is on), and wrote it back with
-- creature:setOutfit(), which sets the saved default outfit (creature_functions.cpp: `creature->defaultOutfit =`). So a
-- member under an illusion (utevo res ina, a costume, a quest's look) kept that look for good: when the condition ended
-- the engine went back to the default (ConditionOutfit::endCondition), now the monster's or the item's look, saved and
-- loaded at every login with no check that the player may wear it. The stand-in members keep the shown and the saved
-- outfit apart, as Canary does. Checks whose text starts with "[fault]" fail on the file before the fix; the others
-- pass on both. Outside the server, with LuaJIT:
--   luajit cloud_t2_guild_outfit.lua <data/scripts/talkactions/player/tibiaot_commands.lua>
local path = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local talk = {}
TalkAction = function(words)
	local t = { words = words }
	setmetatable(t, { __index = function() return function() return true end end })
	t.register = function(self)
		talk[self.words] = self
		return true
	end
	return t
end
MESSAGE_EVENT_ADVANCE, CONDITION_OUTFIT = 1, 12
SERVER_NAME = "LunarisOT"
logger = { info = function() end, warn = function() end, error = function() end }
configManager = { getString = function() return "06:00:00" end }
configKeys = setmetatable({}, { __index = function(_, k) return k end })

local OWNED = { [128] = 3, [136] = 3 } -- the citizen outfits, both addons
local function copy(o)
	local c = {}
	for k, v in pairs(o) do
		c[k] = v
	end
	return c
end
local function newMember(id, outfit, disguise)
	local m = { id = id, saved = copy(outfit), shown = copy(disguise or outfit), disguised = disguise ~= nil, messages = 0, sets = 0 }
	function m:getId() return self.id end
	function m:getName() return "Member " .. self.id end
	function m:isInGhostMode() return false end
	function m:getOutfit() return copy(self.shown) end -- Creature::getCurrentOutfit
	function m:setOutfit(o) -- creature->defaultOutfit = outfit, then shown
		self.saved = copy(o)
		self.shown = copy(o)
		self.sets = self.sets + 1
	end
	function m:hasCondition(t) return t == CONDITION_OUTFIT and self.disguised end
	function m:hasOutfit(lookType, addons)
		local have = OWNED[lookType]
		return have ~= nil and bit.band(have, addons or 0) == (addons or 0)
	end
	function m:sendTextMessage() self.messages = self.messages + 1 end
	function m:sendCancelMessage() end
	-- the illusion ends: back to the saved outfit (ConditionOutfit::endCondition)
	function m:endDisguise()
		self.disguised = false
		self.shown = copy(self.saved)
	end
	return m
end

local ok, err = pcall(dofile, path)
check(ok, "tibiaot_commands.lua loads with the stubs (" .. tostring(err) .. ")")
local cmd = talk["!outfit"]
if not (ok and check(cmd and cmd.onSay, "the !outfit command is registered")) then
	print("DONE")
	return
end

local citizen = { lookType = 128, lookHead = 1, lookBody = 2, lookLegs = 3, lookFeet = 4, lookAddons = 3, lookMount = 0 }
local leader = newMember(1, { lookType = 128, lookHead = 90, lookBody = 91, lookLegs = 92, lookFeet = 93, lookAddons = 0, lookMount = 0 })
local plain = newMember(2, citizen)
local illusion = newMember(3, citizen, { lookType = 35, lookHead = 0, lookBody = 0, lookLegs = 0, lookFeet = 0, lookAddons = 0, lookMount = 0 }) -- a demon
local item = newMember(4, citizen, { lookType = 0, lookTypeEx = 3031, lookHead = 0, lookBody = 0, lookLegs = 0, lookFeet = 0, lookAddons = 0, lookMount = 0 }) -- a gold coin
local members = { leader, plain, illusion, item }
local guild = { getId = function() return 77 end, getMembersOnline = function() return members end, getName = function() return "Moon" end }
function leader:getGuild() return guild end
function leader:getGuildLevel() return 3 end

cmd.onSay(leader, "!outfit", "")
check(plain.saved.lookType == 128 and plain.saved.lookBody == 91 and plain.saved.lookAddons == 3, "a member in their own outfit gets the leader's colours and keeps outfit and addons (as before)")
illusion:endDisguise()
check(illusion.shown.lookType == 128, "[fault] a member under an illusion is back in their own outfit when it ends, not the demon's look (" .. illusion.shown.lookType .. ")")
item:endDisguise()
check(item.shown.lookType == 128, "[fault] a member disguised as an item is back in their own outfit when it ends (" .. item.shown.lookType .. ")")
check(leader.sets == 0, "the leader's own outfit is not touched")

print("DONE")
