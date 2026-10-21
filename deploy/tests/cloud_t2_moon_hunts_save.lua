-- Cloud T2 (2026-10-17; finding T2-02 of deploy/reviews/cloud/t2/FINDINGS.md): Moon Hunts writes a purchase's Marks
-- and a claim's Marks and reset to the database at once (MH.savePlayer, MH.flush: db.query), while what the purchase
-- bought (a mount, an outfit or addon, prey wildcards, the Moon Backpack in the Store inbox) and the claim's experience
-- live in the player's memory until its next save (a logout, the hourly save, the shutdown). A crash before that save
-- lost the goods with the Marks spent, and the claim's experience with the hunt already reset. Now the player is saved
-- after the last of them, as the Store does (engine chat M's (187)). The stand-in player counts what it was given since
-- its last save; a "crash" right after the call loses that. Checks whose text starts with "[fault]" fail on the file
-- before the fix; the others pass on both. The cloud steward for T2 (2026-10-20, after its adversarial review) added:
-- the Marks written before the save, never after; claim all with two hunts (one save per claim); a Marks write the
-- database refused, written again by the next flush. Outside the server, with LuaJIT:
--   luajit cloud_t2_moon_hunts_save.lua <data/libs/systems/moon_hunts.lua>
local mhPath = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- ------------------------------------------------------------------------------------------------ the engine's stubs
local marksWrites, refuseMarks, refuseProgress = 0, 0, 0
db = {
	query = function(q)
		if q:find("lunaris_hunts_progress", 1, true) and refuseProgress > 0 then
			refuseProgress = refuseProgress - 1
			return false
		end
		if q:find("lunaris_hunts_players", 1, true) then
			-- (the steward's case: the database refuses the next Marks writes)
			if refuseMarks > 0 then
				refuseMarks = refuseMarks - 1
				return false
			end
			marksWrites = marksWrites + 1
		end
		return true
	end,
	asyncQuery = function() return true end,
	escapeString = function(s) return "'" .. tostring(s):gsub("'", "''") .. "'" end,
	storeQuery = function() return false end,
	asyncStoreQuery = function() end,
}
Result = {
	getNumber = function() return 0 end,
	getString = function() return "" end,
	next = function() return false end,
	free = function() end,
}
local logs = {}
logger = { info = function() end, warn = function() end, debug = function() end, trace = function() end, error = function(f) logs[#logs + 1] = tostring(f) end }
local function vivify()
	return setmetatable({}, { __index = function(t, k) local v = vivify() rawset(t, k, v) return v end })
end
Storage = vivify()
Storage.MoonHunts = { Started = 66100, Slot1 = 66101, Slot2 = 66102, Slot3 = 66103 }
SKILL_FIST, SKILL_CLUB, SKILL_SWORD, SKILL_AXE, SKILL_DISTANCE, SKILL_SHIELD, SKILL_FISHING, SKILL_MAGLEVEL, SKILL_LEVEL = 0, 1, 2, 3, 4, 5, 6, 7, 8
CONST_ME_GIFT_WRAPS, CONST_ME_MAGIC_BLUE, CONST_ME_FIREWORK_BLUE, MESSAGE_EVENT_ADVANCE, PLAYERSEX_FEMALE = 1, 2, 3, 4, 0
function table.contains(t, v)
	for _, x in pairs(t) do
		if x == v then
			return true
		end
	end
	return false
end
Game = {
	createItem = function(id) return { id = id } end,
	getPlayers = function() return {} end,
}

-- a player: what it was given since its last save is lost by a crash
local function newPlayer(guid)
	local p = { guid = guid, unsaved = {}, saves = 0, mounts = {}, outfits = {}, cards = 0, exp = 0, storages = {} }
	local function given(what)
		p.unsaved[#p.unsaved + 1] = what
	end
	function p:getGuid() return self.guid end
	function p:getId() return 268435456 + self.guid end
	function p:getName() return "Moon Tester" end
	function p:getSex() return 1 end
	function p:getGroup() return { getAccess = function() return false end } end
	function p:getStorageValue(k) return self.storages[k] or -1 end
	function p:setStorageValue(k, v) self.storages[k] = v end
	function p:getStageRateExperience() return 1 end
	function p:getPreyCards() return self.cards end
	function p:hasMount(id) return self.mounts[id] == true end
	function p:hasOutfit(look, addon) return (self.outfits[look] or -1) >= (addon or 0) end
	function p:addMount(id) self.mounts[id] = true given("mount " .. id) end
	function p:addOutfit(look) self.outfits[look] = math.max(self.outfits[look] or -1, 0) given("outfit " .. look) end
	function p:addOutfitAddon(look, addon) self.outfits[look] = math.max(self.outfits[look] or -1, addon) given("addon " .. look) end
	function p:addPreyCards(n) self.cards = self.cards + n given(n .. " wildcards") end
	function p:getStoreInbox() return {} end
	function p:addItemStoreInboxEx(item) given("item " .. item.id) return item end
	function p:addExperience(n) self.exp = self.exp + n given(n .. " experience") end
	function p:save()
		-- (the steward's review: the Marks must be written before the save, never after it)
		self.marksAtFirstSave = self.marksAtFirstSave or marksWrites
		self.saves = self.saves + 1
		self.unsaved = {}
		return true
	end
	function p:getPosition() return { sendMagicEffect = function() end } end
	function p:sendTextMessage() end
	return p
end

local ok, err = pcall(dofile, mhPath)
check(ok, "moon_hunts.lua loads with the stubs (" .. tostring(err) .. ")")
if not ok then
	print("DONE")
	return
end
local MH = MoonHunts

local function state(guid, o)
	o = o or {}
	MH.players[guid] = { marks = o.marks or 100000, earned = o.earned or 100000, spent = 0, finished = 0, firsts = 0, wildcardWeek = 0, wildcardsBought = 0, hunts = o.hunts or {}, slots = o.slots or {}, dirty = {} }
	return MH.players[guid]
end

-- 1. every kind of offer: after the purchase the Marks are written, and nothing bought is left unsaved
local kinds = { mount = nil, outfit = nil, addon = nil, wildcards = nil, item = nil }
for _, offer in ipairs(MH.offers) do
	local kind = offer.mount and "mount" or offer.item and "item" or offer.wildcards and "wildcards" or offer.addon and "addon" or offer.outfit and "outfit"
	if kind and not kinds[kind] then
		kinds[kind] = offer
	end
end
local guid = 10
for _, kind in ipairs({ "mount", "outfit", "addon", "wildcards", "item" }) do
	local offer = kinds[kind]
	if check(offer ~= nil, "Orion's shop has a " .. kind .. " offer") then
		guid = guid + 1
		local p = newPlayer(guid)
		local s = state(guid)
		if kind == "addon" then
			for _, look in ipairs(offer.outfit) do
				p.outfits[look] = 0
			end
		end
		marksWrites = 0
		local bought, text = MH.buy(p, offer.id)
		check(bought == true, kind .. ": " .. offer.name .. " is bought (" .. tostring(text) .. ")")
		check(marksWrites >= 1 and s.marks == 100000 - offer.price, kind .. ": the Marks are taken and written at once (as before)")
		check(#p.unsaved == 0, "[fault] " .. kind .. ": a crash right after the purchase loses nothing it bought (unsaved: " .. table.concat(p.unsaved, ", ") .. ")")
		check(p.saves == 0 or p.marksAtFirstSave >= 1, kind .. ": the Marks are written before the player is saved, never after (a crash between would keep both)")
	end
end

-- a refused purchase saves nothing and takes nothing
do
	local p = newPlayer(30)
	local s = state(30, { marks = 0 })
	local bought = MH.buy(p, kinds.mount.id)
	check(bought == false and p.saves == 0 and s.marks == 0, "a purchase with too few Marks takes nothing and saves nothing")
end

-- 2. a claim: the hunt's reset and the Marks are written, and the experience is not left unsaved
local function finishedHunt(guid2)
	local hunt = MH.byId.rotworms
	local p = newPlayer(guid2)
	local s = state(guid2, { marks = 0, earned = 0, hunts = { rotworms = { slot = 1, kills = hunt.kills, exp = 40000, restUntil = 0, done = 0, firstAt = 0 } }, slots = { "rotworms" } })
	return p, s
end
do
	local p, s = finishedHunt(40)
	marksWrites = 0
	local claimed, text = MH.claim(p, "rotworms")
	check(claimed == true and p.exp > 0, "a finished hunt is claimed with its experience (" .. tostring(text) .. ")")
	check(marksWrites >= 1 and s.marks > 0 and s.hunts.rotworms.kills == 0, "the claim's Marks and the hunt's reset are written at once (as before)")
	check(#p.unsaved == 0, "[fault] a crash right after the claim loses none of its experience (unsaved: " .. table.concat(p.unsaved, ", ") .. ")")
	local again = MH.claim(p, "rotworms")
	check(again == false, "the same hunt cannot be claimed twice")
end
do
	local p = finishedHunt(41)
	local lines = MH.claimAll(p)
	check(#lines == 1 and #p.unsaved == 0, "[fault] claim all: nothing is left unsaved (unsaved: " .. table.concat(p.unsaved, ", ") .. ")")
	check(p.saves <= 1, "claim all saves the player at most once (" .. p.saves .. ")")
end
-- (the steward's cases) claim all with two finished hunts: each claim saved, at most one save per claim
do
	local hunt = MH.byId.rotworms
	local other
	for id, h in pairs(MH.byId) do
		if id ~= "rotworms" and h.kills then
			other = id
			break
		end
	end
	local p = newPlayer(42)
	local s = state(42, { marks = 0, earned = 0, hunts = {
		rotworms = { slot = 1, kills = hunt.kills, exp = 40000, restUntil = 0, done = 0, firstAt = 0 },
		[other] = { slot = 2, kills = MH.byId[other].kills, exp = 40000, restUntil = 0, done = 0, firstAt = 0 },
	}, slots = { "rotworms", other } })
	local lines = MH.claimAll(p)
	check(#lines == 2 and #p.unsaved == 0 and s.hunts.rotworms.kills == 0 and s.hunts[other].kills == 0, "[fault] claim all with two hunts: both claimed, nothing left unsaved (unsaved: " .. table.concat(p.unsaved, ", ") .. ")")
	check(p.saves <= 2, "claim all saves at most once per claim (" .. p.saves .. ")")
end
-- the database refuses a purchase's Marks write: the next flush writes them again, and the state waits in memory
do
	local p = newPlayer(50)
	local s = state(50)
	refuseMarks, marksWrites = 1, 0
	local bought = MH.buy(p, kinds.wildcards.id)
	local errors = #logs
	check(bought == true and marksWrites == 0, "a purchase whose Marks write the database refused (" .. marksWrites .. " written)")
	MH.lastFlush = 0
	MH.tick() -- the player is offline by now (Game.getPlayers is empty)
	check(marksWrites == 1 and not s.marksUnsaved, "[fault] the next flush writes the refused Marks again (" .. marksWrites .. " written)")
	check(errors == 1, "[fault] the refused write is logged once (" .. errors .. ")")
	logs = {}
end
-- (the second review) a claim whose hunt reset the database refused: the state waits in memory for a flush that writes
-- it (dropped, a relog would read the hunt as finished and claim it again)
do
	local p, s = finishedHunt(51)
	refuseProgress = 2 -- the claim's flush and the next tick's
	MH.claim(p, "rotworms")
	MH.lastFlush = 0
	MH.tick() -- offline by now
	check(MH.players[51] == s, "[fault] a state whose hunt reset was not written stays in memory after the tick")
	MH.lastFlush = 0
	MH.tick() -- the database takes it now
	check(MH.players[51] == nil, "once written, the tick lets it go")
	logs = {}
end

check(#logs == 0, "no error was logged (" .. table.concat(logs, " | ") .. ")")
print("DONE")
