-- Child of Destiny tests (iod1-iod9, deploy/quests/isle-of-destiny.md): shared helpers, loaded with
--   local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
-- Bot Tester 1 is a level 48 knight living in Thais. A test sets its vocation to none only for the steps that need it
-- and always puts back vocation, town, place, health, mana, the quest storages and the items, also after a failure
-- (IODT.restore). Never fake the level while ChildOfDestiny.becomeVocation runs (LevelStats.check would rewrite the
-- bot's base health, mana and capacity to level-8 values): fake it only around the Oracle's greeting. Only z7 and z8 of
-- the Isle are visited (no hostile monsters there); the sorcerer hole leads next to skeletons: one server tick.
local COD = ChildOfDestiny
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local IODT = setmetatable({}, { __index = AFT })

local S = COD.STORAGE
IODT.KEYS = { S.Questline, S.Festival, S.Gate, S.SwordTime, S.StaffTime, S.RuneTime, S.SpearTime, S.Boxes, S.Chests, S.KnightDoor, S.PaladinDoor, S.SorcererDoor, S.DruidDoor, S.Weapon, S.StoneChest, S.LevelTen }

-- every item a test may give the bot
IODT.ITEMS = { 17109, 17110, 17111, 17512, 3426, 3577, 268, 266, 3375, 3359, 3372, 3409, 3327, 7773, 7774, 3571, 8095, 3350, 3447, 3277, 7992, 7991, 3059, 3074, 3066, 2853, 16277, 2835 }

--- Quest storages back to "never started".
function IODT.reset(bot)
	for _, key in ipairs(IODT.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

--- Everything a test changes on the bot.
function IODT.record(bot)
	return {
		items = AFT.snapshot(bot, IODT.ITEMS),
		vocation = bot:getVocation():getId(),
		town = bot:getTown():getId(),
		home = bot:getPosition(),
		health = bot:getHealth(),
		mana = bot:getMana(),
		mainland = bot:getStorageValue(Storage.Dawnport.Mainland),
		maxHealth = bot:getMaxHealth(),
		maxMana = bot:getMaxMana(),
		capacity = bot:getCapacity(),
		exp = bot:getExperience(),
	}
end

--- Puts the bot back as recorded; returns what it fixed.
function IODT.restore(bot, r)
	local fixed = {}
	IODT.reset(bot)
	if bot:getVocation():getId() ~= r.vocation then
		bot:setVocation(Vocation(r.vocation))
		fixed[#fixed + 1] = "vocation"
	end
	if bot:getTown():getId() ~= r.town then
		bot:setTown(Town(r.town))
		fixed[#fixed + 1] = "town"
	end
	if bot:getStorageValue(Storage.Dawnport.Mainland) ~= r.mainland then
		bot:setStorageValue(Storage.Dawnport.Mainland, r.mainland)
		fixed[#fixed + 1] = "Mainland"
	end
	local items = AFT.restoreItems(bot, r.items)
	if items ~= "" then
		fixed[#fixed + 1] = "items " .. items
	end
	if bot:getHealth() ~= r.health then
		bot:addHealth(r.health - bot:getHealth())
	end
	if bot:getMana() ~= r.mana then
		bot:addMana(r.mana - bot:getMana())
	end
	local pos = bot:getPosition()
	if pos.x ~= r.home.x or pos.y ~= r.home.y or pos.z ~= r.home.z then
		bot:teleportTo(r.home)
		fixed[#fixed + 1] = "place"
	end
	AFT.forgetTracker(bot, "Child of Destiny")
	return table.concat(fixed, ", ")
end

--- The bot's base stats as recorded? (the level 8/9 guard must never have touched them)
function IODT.statsKept(bot, r)
	return bot:getMaxHealth() == r.maxHealth and bot:getMaxMana() == r.maxMana and bot:getCapacity() == r.capacity and bot:getExperience() == r.exp
end

--- Fakes a Player method for the bot only (getLevel, getFreeCapacity...); returns the undo.
function IODT.fake(bot, name, value)
	local botId = bot:getId()
	local own, real = rawget(Player, name), Player[name]
	rawset(Player, name, function(self, ...)
		if self:getId() == botId then
			return value
		end
		return real(self, ...)
	end)
	return function()
		rawset(Player, name, own)
	end
end

--- The bot without a vocation (for the festival and the masters); returns the undo.
function IODT.noVocation(bot)
	local before = bot:getVocation():getId()
	bot:setVocation(Vocation(VOCATION.ID.NONE))
	return function()
		bot:setVocation(Vocation(before))
	end
end

-- the 16 cellar chests' squares (our map, logs/mapaudit-20260928-p2/map-ids.tsv): Item(uid) finds a unique item only
-- once its tile was loaded (Canary's map cache), so the tests take the chest from its square, as a player's use does
IODT.CHEST_POS = {
	[61900] = { 32078, 31976 }, [61901] = { 32079, 31976 }, [61902] = { 32091, 31976 }, [61903] = { 32092, 31976 },
	[61907] = { 32110, 31976 }, [61908] = { 32112, 31976 }, [61909] = { 32111, 31977 }, [61910] = { 32105, 31978 },
	[61911] = { 32083, 32012 }, [61912] = { 32087, 32012 }, [61913] = { 32081, 32007 }, [61914] = { 32089, 32007 },
	[61915] = { 32114, 32008 }, [61916] = { 32117, 32008 }, [61917] = { 32119, 32011 }, [61918] = { 32108, 32007 },
}

--- The cellar chest with this unique id, taken from its square (nil when it is not there).
function IODT.chest(uid)
	local p = IODT.CHEST_POS[uid]
	local tile = p and Tile(Position(p[1], p[2], 8))
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if item:getAttribute(ITEM_ATTRIBUTE_UNIQUEID) == uid then
			return item
		end
	end
	return nil
end

return IODT
