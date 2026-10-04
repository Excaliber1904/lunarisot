-- Ravenous Madness tests (rm1-rm7, deploy/quests/ravenous-madness.md): shared helpers, loaded with
--   local RMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rm_lib.lua")
-- Bot Tester 1 (a level 48 knight) never stays in the den: places are visited within one server tick (af_lib's
-- visit), kills are made from Lua next to the bot outside the Thais temple, Trollwut's credit is checked with a
-- stand-in for the dead monster (a real boss kill would change the Bosstiary and the Hall of Fame for good). Other
-- vocations and levels are faked for the bot only (rawset on Player, put back right after).
local RM = RavenousMadness
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local RMT = setmetatable({}, { __index = AFT })

RMT.SPOT = Position(32312, 32122, 7) -- outside the Thais temple: no protection zone, no monsters
RMT.KEYS = { RM.STORAGE.Questline, RM.STORAGE.WolfKills, RM.STORAGE.TrollwutDoor, RM.STORAGE.DenGate, RM.STORAGE.Reward, RM.STORAGE.ChestUpper, RM.STORAGE.ChestLower }

-- every item a test may give the bot: the mushroom, the rewards, the chests' potions, the creatures' loot
RMT.ITEMS = { 44180, 266, 3084, 3050, 3448, 3449, 3188, 3164, 3172, 3152, 3153, 3148, 3031, 3035, 3447, 3577, 3582, 7876, 5897, 268, 3012, 9689, 3003, 3336 }

-- the Bestiary/Bosstiary kill counters (storage 61305000 + race id)
RMT.RACES = { 2417, 2418, 2419 }

--- Quest storages back to "never started" (Tibia Tales' start key back to what it was).
function RMT.reset(bot, tibiaTales)
	for _, key in ipairs(RMT.KEYS) do
		bot:setStorageValue(key, -1)
	end
	if tibiaTales then
		bot:setStorageValue(RM.TIBIA_TALES, tibiaTales)
	end
end

--- Everything a test changes on the bot, to put back at the end.
function RMT.record(bot)
	local r = {
		items = AFT.snapshot(bot, RMT.ITEMS),
		exp = bot:getExperience(),
		tibiaTales = bot:getStorageValue(RM.TIBIA_TALES),
		races = {},
		skill = bot:getSkillLevel(SKILL_SHIELD),
		tries = bot:getSkillTries(SKILL_SHIELD),
		home = bot:getPosition(),
	}
	for _, race in ipairs(RMT.RACES) do
		r.races[race] = bot:getStorageValue(61305000 + race)
	end
	return r
end

--- Puts the bot back as recorded; returns a short list of what it fixed.
function RMT.restore(bot, r)
	local fixed = {}
	RMT.reset(bot, r.tibiaTales)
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
	AFT.forgetTracker(bot, "Tibia Tales")
	return table.concat(fixed, ", ")
end

--- Fakes the bot's base vocation (1 sorcerer, 2 druid, 3 paladin, 4 knight, 9 monk) or level; returns the undo.
function RMT.fake(bot, name, value)
	local botId = bot:getId()
	local own, real = rawget(Player, name), Player[name]
	rawset(Player, name, function(self, ...)
		if self:getId() == botId then
			if name == "getVocation" then
				return Vocation(value)
			end
			return value
		end
		return real(self, ...)
	end)
	return function()
		rawset(Player, name, own)
	end
end

--- Creates the creature next to the bot at the test spot and kills it in the same tick: the bot (or `attacker`) deals
--- 5 energy damage (armor would swallow 1 physical point; the three creatures take energy at 100%), so it is in the
--- damage map and the kill is credited to it (or its master) as the quest counts kills, and an attack by no one
--- finishes it. The last hit decides who gets the kill's weapon proficiency (Monster::death): with
--- no last hitter nobody does, so the bot's proficiency stays as it was. The death is processed a moment later: check
--- in the next step.
function RMT.kill(bot, name, attacker)
	local pos = Position(RMT.SPOT.x + 1, RMT.SPOT.y, RMT.SPOT.z)
	local monster = Game.createMonster(name, pos, false, true)
	if not monster then
		return nil
	end
	RMT.scratch(attacker or bot, monster)
	RMT.finish(monster)
	return monster
end

--- A small hit that puts `attacker` in the creature's damage map.
function RMT.scratch(attacker, monster)
	doTargetCombatHealth(attacker:getId(), monster, COMBAT_ENERGYDAMAGE, -5, -5, CONST_ME_NONE)
end

--- Kills a creature with an attack by no one (no kill credit, no proficiency for anybody). Its target is cleared first:
--- with no last hitter, Monster::death gives the proficiency to the player the monster was attacking.
function RMT.finish(monster)
	monster:setTarget(nil)
	local amount = monster:getMaxHealth() * 5
	doTargetCombatHealth(0, monster, COMBAT_PHYSICALDAMAGE, -amount, -amount, CONST_ME_NONE)
end

--- A free walkable square (no creature, no floor change, no teleport) within `radius` of `center` for which `fits(pos)`
--- holds (any square when nil), nearest first.
function RMT.freeSquare(center, radius, fits)
	for r = 0, radius do
		for dy = -r, r do
			for dx = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and (not fits or fits(pos)) then
						return pos
					end
				end
			end
		end
	end
	return nil
end

--- A stand-in for a dead monster (RavenousMadness.onDeath and MoonHunts.creditedPlayers read only these): its name
--- and the players in its damage map.
function RMT.standIn(name, players)
	local map = {}
	for _, p in ipairs(players) do
		map[p:getId()] = { total = 100, ticks = os.time() }
	end
	return {
		getName = function()
			return name
		end,
		getMaster = function()
			return nil
		end,
		getDamageMap = function()
			return map
		end,
	}
end

return RMT
