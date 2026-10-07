-- Shared helpers of The Shattered Isles tests (P0-D, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-shattered-isles.md).
--   local SI_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/si_lib.lua")
-- The walkthroughs run through qw_lib.lua with opts.bring: every NPC comes to Bot Tester 1 on a quiet square and goes
-- home after its talk.
local SI_T = {}
local S = Storage.Quest.U7_8.TheShatteredIsles

-- every storage the quest writes, and the other quests' values the batch reads or sets
SI_T.KEYS = {}
local function addKeys(tbl)
	for _, value in pairs(tbl) do
		if type(value) == "table" then
			addKeys(value)
		elseif type(value) == "number" then
			SI_T.KEYS[#SI_T.KEYS + 1] = value
		end
	end
end
addKeys(S)
SI_T.OTHER_KEYS = { Storage.Quest.U8_0.TheIceIslands.Questline, Storage.Quest.U7_8.PirateOutfits.PirateBaseOutfit, Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask }
-- Raymond's pirate task (Killing in the Name of...): its state, its count and its repeat counter
SI_T.TASK_REPEAT = REPEATSTORAGE_BASE and tasks and tasks.GrizzlyAdams and (REPEATSTORAGE_BASE + #tasks.GrizzlyAdams + 1) or nil
for _, key in ipairs({ Storage.Quest.U8_5.KillingInTheNameOf.PirateTask, Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.PirateCount, SI_T.TASK_REPEAT }) do
	SI_T.OTHER_KEYS[#SI_T.OTHER_KEYS + 1] = key
end

-- every item the quest gives or takes (coins are counted as money)
SI_T.ITEMS = {
	3600, 6106, 6113, 3506, 6108, 5810, 6120, 4330, 3994, 4095, 6119, 6093, 6105, 2994, 6125, 5467,
	6096, 6095, 5918, 5461, 3723, 3725, 3732, 3728, 3002, 5014,
}
SI_T.ACHIEVEMENTS = { "Matchmaker", "Animal Activist" }
SI_T.OUTFITS = { 151, 155 } -- the pirate outfit
SI_T.ADDONS = { { 154, 1 }, { 154, 2 }, { 158, 1 }, { 158, 2 } } -- the shaman addons (Chondur)
SI_T.QUESTS = { "The Shattered Isles" }

function SI_T.save(bot)
	local saved = { keys = {}, items = {}, money = bot:getMoney(), bank = bot:getBankBalance(), achievements = {}, outfits = {}, addons = {}, capacity = bot:getCapacity(), experience = bot:getExperience() }
	for i, addon in ipairs(SI_T.ADDONS) do
		saved.addons[i] = bot:hasOutfit(addon[1], addon[2])
	end
	for _, list in ipairs({ SI_T.KEYS, SI_T.OTHER_KEYS }) do
		for _, key in ipairs(list) do
			saved.keys[key] = bot:getStorageValue(key)
		end
	end
	for _, id in ipairs(SI_T.ITEMS) do
		saved.items[id] = bot:getItemCount(id)
	end
	for _, name in ipairs(SI_T.ACHIEVEMENTS) do
		saved.achievements[name] = bot:hasAchievement(name)
	end
	for _, looktype in ipairs(SI_T.OUTFITS) do
		saved.outfits[looktype] = bot:hasOutfit(looktype)
	end
	return saved
end

-- every quest storage to "never started"
function SI_T.reset(bot)
	for _, key in ipairs(SI_T.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

-- puts back what save() recorded; returns a list of what it changed (for the log)
function SI_T.restore(bot, saved, forgetTracker)
	local fixed = {}
	if saved.capacity and bot:getCapacity() ~= saved.capacity then
		bot:setCapacity(saved.capacity)
		fixed[#fixed + 1] = "capacity"
	end
	for key, value in pairs(saved.keys) do
		if bot:getStorageValue(key) ~= value then
			bot:setStorageValue(key, value)
		end
	end
	for id, before in pairs(saved.items) do
		local now = bot:getItemCount(id)
		if now > before then
			bot:removeItem(id, now - before, -1, false)
			fixed[#fixed + 1] = string.format("-%d x %d", now - before, id)
		elseif now < before then
			bot:addItem(id, before - now)
			fixed[#fixed + 1] = string.format("+%d x %d", before - now, id)
		end
	end
	local money = bot:getMoney()
	if money > saved.money then
		bot:removeMoney(money - saved.money)
		fixed[#fixed + 1] = string.format("-%d gold", money - saved.money)
	elseif money < saved.money then
		bot:addMoney(saved.money - money)
		fixed[#fixed + 1] = string.format("+%d gold", saved.money - money)
	end
	if bot:getBankBalance() ~= saved.bank then
		fixed[#fixed + 1] = string.format("bank %+d", saved.bank - bot:getBankBalance())
		bot:setBankBalance(saved.bank)
	end
	for name, had in pairs(saved.achievements) do
		if not had and bot:hasAchievement(name) then
			bot:removeAchievement(name)
			fixed[#fixed + 1] = "achievement " .. name
		end
	end
	for looktype, had in pairs(saved.outfits) do
		if not had and bot:hasOutfit(looktype) then
			bot:removeOutfit(looktype)
			fixed[#fixed + 1] = "outfit " .. looktype
		end
	end
	for i, addon in ipairs(SI_T.ADDONS) do
		if not saved.addons[i] and bot:hasOutfit(addon[1], addon[2]) then
			bot:removeOutfitAddon(addon[1], addon[2])
			fixed[#fixed + 1] = string.format("addon %d/%d", addon[1], addon[2])
		end
	end
	local gainedExperience = bot:getExperience() - (saved.experience or bot:getExperience())
	if gainedExperience > 0 then
		bot:removeExperience(gainedExperience)
		fixed[#fixed + 1] = string.format("-%d experience", gainedExperience)
	end
	if forgetTracker then
		for _, quest in ipairs(SI_T.QUESTS) do
			forgetTracker(bot, quest)
		end
	end
	return table.concat(fixed, ", ")
end

-- the map squares the quest uses (our map; truth sheet "Items and Positions")
SI_T.MAP = {
	catapult = { Position(31978, 32887, 6), 2273 }, -- Nargor's harbour, the catapult's unique id
	hubGoromaOn = Position(32046, 32559, 8), -- to Ramoa
	hubRamoaBack = Position(31937, 32555, 8), -- to Goroma
	citadelOuter = Position(32121, 32706, 7), -- the barrier's southern row
	citadelInner = Position(32121, 32705, 7),
	citadelSouth = Position(32121, 32707, 7), -- outside
	citadelNorth = Position(32121, 32704, 7), -- inside
	basins = { -- the mushroom sacrifice (white NW, brown SW, green NE, dark SE)
		{ Position(31918, 32598, 10), 3723 }, { Position(31918, 32599, 10), 3725 },
		{ Position(31920, 32598, 10), 3732 }, { Position(31920, 32599, 10), 3728 },
	},
	mushroomTeleporter = Position(31919, 32600, 10),
}

-- the item with this unique id on a square (ground included)
function SI_T.byUid(pos, uid)
	local tile = Tile(pos)
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if item:getUniqueId() == uid then
			return item
		end
	end
	local ground = tile and tile:getGround()
	return ground and ground:getUniqueId() == uid and ground or nil
end

-- where fn's teleportTo calls would have taken the bot (the bot does not move); nil = no teleport
function SI_T.teleportsOf(bot, fn)
	local moved
	local real = rawget(Creature, "teleportTo")
	rawset(Creature, "teleportTo", function(self, pos, ...)
		if self:getId() == bot:getId() then
			moved = pos
			return true
		end
		return real(self, pos, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Creature, "teleportTo", real)
	if not ok then
		error(err, 2)
	end
	return moved
end

-- the messages the server sent the bot while fn ran
function SI_T.messagesOf(bot, fn)
	local got = {}
	local real = rawget(Player, "sendTextMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return real(self, kind, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", real)
	if not ok then
		error(err, 2)
	end
	return got
end

-- the Quest Log: a mission's name and text as the client shows them (nil when the quest or mission does not show)
function SI_T.mission(bot, index)
	local questId = Game.getQuestIdByName("The Shattered Isles")
	if not questId or not bot:questIsStarted(questId) or not bot:missionIsStarted(questId, index) then
		return nil
	end
	return bot:getMissionName(questId, index), bot:getMissionDescription(questId, index)
end

-- an answer check for qw_lib: exactly these answers, in this order
function SI_T.exactly(...)
	local want = { ... }
	return function(answers)
		local ok = #answers == #want
		for i, w in ipairs(want) do
			ok = ok and answers[i] == w
		end
		return ok, (ok and "" or ("expected " .. table.concat(want, " | ") .. "; got ")) .. (#answers == 0 and "(nothing)" or table.concat(answers, " | "):sub(1, 400))
	end
end

-- the NPCs' homes (spawn file, main map); Captain Waverider has two spawns and is not brought
SI_T.NPCS = {
	Eleonore = Position(32331, 32763, 5),
	Charlotta = Position(32268, 32841, 7),
	["Raymond Striker"] = Position(32350, 32588, 7),
	Marina = Position(32329, 32528, 7),
	Ocelus = Position(32311, 32622, 4),
	Chondur = Position(32361, 32550, 7),
	Ariella = Position(32336, 32593, 7),
	Morgan = Position(32324, 32599, 7),
	Duncan = Position(32330, 32605, 7),
	Sebastian = Position(32349, 32624, 7),
	Karl = Position(32317, 31797, 8),
	Eremo = Position(33327, 31882, 7),
	Sandra = Position(33257, 31839, 7),
	Zoltan = Position(33266, 31847, 4),
	["Jack Fate"] = Position(32286, 32891, 6),
	Vulturenose = Position(31977, 32856, 3),
	Klaus = Position(31981, 32826, 2),
}

return SI_T
