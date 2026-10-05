-- Venore Daily Tasks tests (vdt1-vdt5, deploy/quests/norman-the-foreman.md): shared helpers, loaded with
--   local VDTT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/vdt_lib.lua")
-- Bot Tester 1 (a level 48 knight) never stays in the swamp or the corym cave: places are visited within one server
-- tick (af_lib's visit), the can is used through its captured handler on the real machines, coryms are made next to
-- the test spot outside the Thais temple and killed in the same tick. Everything the tests change is put back.
local VDT = VenoreDailyTasks
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local VDTT = setmetatable({}, { __index = AFT })

VDTT.SPOT = Position(32312, 32122, 7) -- outside the Thais temple: no protection zone, no monsters
VDTT.OIL_SCRIPT = "data-otservbr-global/scripts/quests/venore_daily_tasks/venore_daily_tasks_oil.lua"

VDTT.KEYS = {}
for _, key in pairs(VDT.STORAGE) do
	VDTT.KEYS[#VDTT.KEYS + 1] = key
end

-- every item a test may give or take: the can, the kit, the stone, the reward coins
VDTT.ITEMS = { 17513, 17514, 17617, 3031, 3035 }
VDTT.RACES = { 920, 21 } -- little corym charlatan, rat (Bestiary storage 61305000 + race id)

--- Quest storages back to "never started".
function VDTT.reset(bot)
	for _, key in ipairs(VDTT.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

--- Everything a test changes on the bot, to put back at the end.
function VDTT.record(bot)
	local r = {
		items = AFT.snapshot(bot, VDTT.ITEMS),
		exp = bot:getExperience(),
		storages = {},
		races = {},
		skill = bot:getSkillLevel(SKILL_SHIELD),
		tries = bot:getSkillTries(SKILL_SHIELD),
		home = bot:getPosition(),
	}
	for _, key in ipairs(VDTT.KEYS) do
		r.storages[key] = bot:getStorageValue(key)
	end
	for _, race in ipairs(VDTT.RACES) do
		r.races[race] = bot:getStorageValue(61305000 + race)
	end
	return r
end

--- Puts the bot back as recorded; returns a short list of what it fixed.
function VDTT.restore(bot, r)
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
	if AFT.forgetTracker(bot, "Venore Daily Tasks") > 0 then
		fixed[#fixed + 1] = "tracker"
	end
	return table.concat(fixed, ", ")
end

function VDTT.statsKept(bot, r)
	return bot:getExperience() == r.exp
end

--- Payment time `secondsAgo` before now for each job named (Sabotage = 100, ...); state 3 (paid).
function VDTT.setPaid(bot, list)
	for key, secondsAgo in pairs(list) do
		local job = VDT.JOB[key]
		bot:setStorageValue(VDT.STORAGE[job.key], VDT.STATE.PAID)
		bot:setStorageValue(VDT.STORAGE[job.done], os.time() - secondsAgo)
	end
end

--- A free walkable square (no creature, no floor change, no teleport) within `radius` of `center`, nearest first.
function VDTT.freeSquare(center, radius)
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

--- A text with |PLAYERNAME| filled in for the bot (the NPCs' parsed lines as n3_lib hears them).
function VDTT.named(text, bot)
	return (text:gsub("|PLAYERNAME|", bot:getName()))
end

return VDTT
