-- Goblin Merchant tests (gm1-gm6, deploy/quests/goblin-merchant.md): shared helpers, loaded with
--   local GMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gm_lib.lua")
-- Bot Tester 1 (a level 48 knight) never stays in the swamp or the corym cave: places are visited within one server
-- tick (af_lib's visit), the tools are used through their captured handlers on real map items, creatures are made
-- next to the bot outside the Thais temple and removed or killed in the same tick, chances are forced by wrapping
-- math.random for one call. Everything the tests change is put back (record / restore).
local GM = GoblinMerchant
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local GMT = setmetatable({}, { __index = AFT })

GMT.SPOT = Position(32312, 32122, 7) -- outside the Thais temple: no protection zone, no monsters
GMT.RAFZAN = Position(33052, 32096, 6) -- the free square south of Rafzan (no monster within 12 squares)
GMT.ITEMS_SCRIPT = "data-otservbr-global/scripts/quests/goblin_merchant/goblin_merchant_items.lua"

GMT.KEYS = {}
for _, key in pairs(GM.STORAGE) do
	GMT.KEYS[#GMT.KEYS + 1] = key
end

-- every item a test may give or take: the tools, the gatherers, the cheese, the reward coins
GMT.ITEMS = { 17668, 17669, 17670, 17671, 17672, 17673, 17674, 17675, 17676, 3120, 3031, 3035 }

-- the Bestiary kill counters (storage 61305000 + race id): marsh stalker, rotworm, adventurer, rat
GMT.RACES = { 914, 26, 922, 21 }
GMT.TASK_MANAGER = 325

--- Quest storages back to "never started".
function GMT.reset(bot)
	for _, key in ipairs(GMT.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

local function achievements(bot)
	return bot:kv():scoped("achievements")
end

--- Everything a test changes on the bot, to put back at the end.
function GMT.record(bot)
	local r = {
		items = AFT.snapshot(bot, GMT.ITEMS),
		exp = bot:getExperience(),
		storages = {},
		races = {},
		skill = bot:getSkillLevel(SKILL_SHIELD),
		tries = bot:getSkillTries(SKILL_SHIELD),
		home = bot:getPosition(),
		progress = achievements(bot):get("Task Manager-progress"),
		hadAchievement = bot:hasAchievement(GMT.TASK_MANAGER),
	}
	for _, key in ipairs(GMT.KEYS) do
		r.storages[key] = bot:getStorageValue(key)
	end
	for _, race in ipairs(GMT.RACES) do
		r.races[race] = bot:getStorageValue(61305000 + race)
	end
	return r
end

--- Puts the bot back as recorded; returns a short list of what it fixed.
function GMT.restore(bot, r)
	local fixed = {}
	for key, value in pairs(r.storages) do
		if bot:getStorageValue(key) ~= value then
			bot:setStorageValue(key, value)
		end
	end
	local items = AFT.restoreItems(bot, r.items)
	if items ~= "" then
		fixed[#fixed + 1] = "items " .. items
	end
	local gained = bot:getExperience() - r.exp
	if gained > 0 then
		bot:removeExperience(gained, false)
		fixed[#fixed + 1] = "exp -" .. gained
	end
	for race, value in pairs(r.races) do
		if bot:getStorageValue(61305000 + race) ~= value then
			bot:setStorageValue(61305000 + race, value)
			fixed[#fixed + 1] = "kills of race " .. race
		end
	end
	if bot:getSkillLevel(SKILL_SHIELD) ~= r.skill or bot:getSkillTries(SKILL_SHIELD) ~= r.tries then
		bot:setSkillLevel(SKILL_SHIELD, r.skill, r.tries)
		fixed[#fixed + 1] = "shielding"
	end
	local scope = achievements(bot)
	if scope:get("Task Manager-progress") ~= r.progress then
		if r.progress == nil then
			scope:remove("Task Manager-progress")
		else
			scope:set("Task Manager-progress", r.progress)
		end
		fixed[#fixed + 1] = "Task Manager progress"
	end
	if bot:hasAchievement(GMT.TASK_MANAGER) and not r.hadAchievement then
		bot:removeAchievement(GMT.TASK_MANAGER)
		fixed[#fixed + 1] = "Task Manager"
	end
	if AFT.forgetTracker(bot, "Goblin Merchant") > 0 then
		fixed[#fixed + 1] = "tracker"
	end
	return table.concat(fixed, ", ")
end

--- The bot's level, experience and position as recorded (the tests must leave them exactly).
function GMT.statsKept(bot, r)
	return bot:getExperience() == r.exp
end

--- Calls fn with math.random returning `value` (raw, for the one call), then puts math.random back.
function GMT.forceRandom(value, fn)
	local real = math.random
	math.random = function()
		return value
	end
	local ok, a, b = pcall(fn)
	math.random = real
	if not ok then
		error(a)
	end
	return a, b
end

--- Payment time `secondsAgo` before now for each task named (Advertising = 100, ...); state 3 (paid).
function GMT.setPaid(bot, list)
	for key, secondsAgo in pairs(list) do
		local task = GM.TASK[key]
		bot:setStorageValue(GM.STORAGE[task.key], GM.STATE.PAID)
		bot:setStorageValue(GM.STORAGE[task.done], os.time() - secondsAgo)
	end
end

--- A free walkable square (no creature, no floor change, no teleport) within `radius` of `center`, nearest first.
function GMT.freeSquare(center, radius)
	for r = 0, radius do
		for dy = -r, r do
			for dx = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() then
						return pos
					end
				end
			end
		end
	end
	return nil
end

--- The item `id` on the square `pos` (nil when missing).
function GMT.itemAt(pos, id)
	local tile = Tile(pos)
	return tile and tile:getItemById(id) or nil
end

--- Squares a test changed (pos, id it became, id it was): turned back at the end.
GMT.changed = {}

function GMT.remember(pos, now, was)
	GMT.changed[#GMT.changed + 1] = { pos = pos, now = now, was = was }
end

--- Every sign or smashed trunk the test placed turned back into its stone or junk trunk.
function GMT.restoreMap()
	local fixed = 0
	for _, c in ipairs(GMT.changed) do
		local item = GMT.itemAt(c.pos, c.now)
		if item then
			item:transform(c.was)
			fixed = fixed + 1
		end
	end
	GMT.changed = {}
	return fixed
end

return GMT
