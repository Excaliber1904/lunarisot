-- The Phase Regalia tests (pr*, deploy/quests/phase-regalia.md section 13): shared helpers.
--   local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
-- Stand-in ids (C4 step 2: the 26 objects do not exist yet): the bot's OWN worn items play the pieces through
-- PhaseRegalia.addStandIn, so no item is created or moved unless a test does it on purpose. Bot Tester 1 (a level-48
-- knight) is faked to level 300 and, where a test needs another vocation's pieces, to that vocation (PhaseRegalia's
-- own baseVocation, for the bot only). Creatures appear only in one-tick visits outside the temple and are removed in
-- the same tick, so nothing ever hits the bot. PRT.finish puts everything back: the fakes, the KV keys, the light, the
-- achievement, health and mana, the stand-ins, the wearer list, and the bot's square.
local PRT = {}
local PR = PhaseRegalia

PRT.OUTSIDE = Position(32312, 32122, 7) -- just outside the Thais temple (no protection zone): one-tick visits only
PRT.KV_KEYS = { "fights", "pieces", "cd-lastLight", "cd-starlessVeil", "cd-deepReserve", "cd-lowTide" }
for set in pairs(PR.SETS) do
	PRT.KV_KEYS[#PRT.KV_KEYS + 1] = "attuned-" .. set
end

--- Fakes a Player method for the bot only (returns the undo).
local function fake(bot, name, value)
	local botId = bot:getId()
	local own, real = rawget(Player, name), Player[name]
	rawset(Player, name, function(self, ...)
		if self:getId() == botId then
			if type(value) == "function" then
				return value(self, ...)
			end
			return value
		end
		return real(self, ...)
	end)
	return function()
		rawset(Player, name, own)
	end
end
PRT.fake = fake

--- Records what the tests change and sets the fakes every pr test needs (level 300, Hall of Fame calls recorded).
function PRT.begin(bot)
	local r = {
		botId = bot:getId(),
		home = bot:getPosition(),
		health = bot:getHealth(),
		mana = bot:getMana(),
		achievement = bot:hasAchievement(PR.ACHIEVEMENT),
		kv = {},
		undo = {},
		created = {},
		monsters = {},
		reached = {},
		real = { baseVocation = PR.baseVocation, random = PR.random, strike = PR.strike, scheduleStrike = PR.scheduleStrike, reach = HallOfFame and HallOfFame.reach },
	}
	r.light = { bot:getLight() }
	local kv = bot:kv():scoped(PR.KV_SCOPE)
	for _, key in ipairs(PRT.KV_KEYS) do
		r.kv[key] = kv:get(key) or false
	end
	r.undo[#r.undo + 1] = fake(bot, "getLevel", PR.LEVEL)
	if HallOfFame and r.real.reach then
		HallOfFame.reach = function(player, subject, ...)
			if player:getId() == r.botId then
				r.reached[#r.reached + 1] = subject
				return nil
			end
			return r.real.reach(player, subject, ...)
		end
	end
	return r
end

--- The bot counts as this base vocation for the Phase Regalia (1 sorcerer, 2 druid, 3 paladin, 4 knight, 9 monk).
function PRT.vocation(r, base)
	PR.baseVocation = function(player)
		if player:getId() == r.botId then
			return base
		end
		return r.real.baseVocation(player)
	end
end

--- The bot's item in `slot` plays `pieceName`; returns the item (a new one is made in an empty slot, removed at the end).
function PRT.standIn(r, bot, slot, pieceName, fallbackId)
	local item = bot:getSlotItem(slot)
	if not item and fallbackId then
		item = bot:addItem(fallbackId, 1, false, 1, slot)
		if item then
			r.created[#r.created + 1] = item
		end
	end
	if item then
		PR.addStandIn(item:getId(), pieceName)
		-- a stand-in counts only for the players a test names (no other player wearing such an item is touched)
		PR.standInPlayers = PR.standInPlayers or {}
		PR.standInPlayers[r.botId] = true
	end
	return item
end

--- A creature at `pos` (forced placement), removed by PRT.clearMonsters / PRT.finish.
function PRT.monster(r, name, pos)
	local m = Game.createMonster(name, pos, false, true)
	if m then
		r.monsters[#r.monsters + 1] = m:getId()
	end
	return m
end

function PRT.clearMonsters(r)
	for _, id in ipairs(r.monsters) do
		local m = Monster(id)
		if m then
			m:remove()
		end
	end
	r.monsters = {}
end

--- The squares around `center` where a creature can stand (free walkable ground), up to `n`.
function PRT.freeAround(center, n)
	local list = {}
	for dx = -1, 1 do
		for dy = -1, 1 do
			if dx ~= 0 or dy ~= 0 then
				local pos = Position(center.x + dx, center.y + dy, center.z)
				local tile = Tile(pos)
				if tile and tile:getGround() and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:getTopCreature() then
					list[#list + 1] = pos
					if #list >= n then
						return list
					end
				end
			end
		end
	end
	return list
end

--- Runs fn(bot) outside the temple and brings the bot home in the same tick; every creature made meanwhile is gone
--- before the tick ends. Returns fn's results.
function PRT.visit(r, bot, fn)
	bot:addHealth(bot:getMaxHealth())
	bot:teleportTo(PRT.OUTSIDE)
	local ok, a, b, c = pcall(fn, bot)
	PRT.clearMonsters(r)
	bot:teleportTo(r.home)
	bot:addHealth(bot:getMaxHealth())
	if not ok then
		error(a)
	end
	return a, b, c
end

--- A damage table as playerOnCombat gets it (damage negative, healing positive).
function PRT.damage(value, combatType, origin, secondary, secondaryType)
	return {
		primary = { value = value, type = combatType or COMBAT_PHYSICALDAMAGE },
		secondary = { value = secondary or 0, type = secondaryType or COMBAT_NONE },
		origin = origin or ORIGIN_SPELL,
		critical = false,
	}
end

--- A wearer state with exactly these perks (the piece entries as the library keeps them).
function PRT.state(bot, perkKeys)
	local st = PR.newState(bot)
	for _, key in ipairs(perkKeys) do
		for _, piece in ipairs(PR.PIECE_LIST) do
			if piece.perk == key then
				st.perks[key] = piece
				break
			end
		end
	end
	return st
end

--- Records the strikes the perks queue instead of queueing them (PRT.realStrike(r) puts the real queue back).
function PRT.recordStrikes(r)
	r.strikes = {}
	PR.scheduleStrike = function(casterId, targetId, combatType, amount, effect, blocked)
		r.strikes[#r.strikes + 1] = { caster = casterId, target = targetId, type = combatType, amount = amount, effect = effect, blocked = blocked }
		return true
	end
	return r.strikes
end

function PRT.realStrike(r)
	PR.scheduleStrike = r.real.scheduleStrike
end

--- Puts everything back; returns a short list of what it fixed.
function PRT.finish(bot, r)
	local fixed = {}
	PRT.clearMonsters(r)
	for i = #r.undo, 1, -1 do
		pcall(r.undo[i])
	end
	PR.baseVocation = r.real.baseVocation
	PR.random = r.real.random
	PR.strike = r.real.strike
	PR.scheduleStrike = r.real.scheduleStrike
	PR.moonOverride = nil
	PR.busy = false
	PR.resetMoonCache()
	if HallOfFame and r.real.reach then
		HallOfFame.reach = r.real.reach
	end
	PR.removeStandIns()
	for _, item in ipairs(r.created) do
		pcall(function()
			item:remove()
		end)
	end
	if bot then
		PR.refresh(bot) -- no piece now: off the wearer list, events and glow off
		-- the events a test's own logout or death step left behind (the state was dropped without the refresh)
		bot:unregisterEvent("PhaseRegaliaHealth")
		bot:unregisterEvent("PhaseRegaliaDeath")
		local kv = bot:kv():scoped(PR.KV_SCOPE)
		for _, key in ipairs(PRT.KV_KEYS) do
			local before, now = r.kv[key], kv:get(key) or false
			if before ~= now then
				if before == false then
					kv:remove(key)
				else
					kv:set(key, before)
				end
				fixed[#fixed + 1] = "kv " .. key
			end
		end
		if not r.achievement and bot:hasAchievement(PR.ACHIEVEMENT) then
			bot:removeAchievement(PR.ACHIEVEMENT)
			fixed[#fixed + 1] = "achievement"
		end
		local level, color = bot:getLight()
		if level ~= r.light[1] or color ~= r.light[2] then
			bot:setLight(r.light[2] or 0, r.light[1] or 0)
			fixed[#fixed + 1] = "light"
		end
		local cond = bot:getCondition(CONDITION_MANASHIELD)
		if cond then
			bot:removeCondition(CONDITION_MANASHIELD)
			fixed[#fixed + 1] = "magic shield"
		end
		if bot:getPosition() ~= r.home then
			bot:teleportTo(r.home)
			fixed[#fixed + 1] = "position"
		end
		bot:setHealth(math.min(bot:getMaxHealth(), math.max(r.health, 1)))
		if bot:getMana() ~= r.mana then
			bot:addMana(r.mana - bot:getMana())
		end
	end
	return table.concat(fixed, ", ")
end

return PRT
