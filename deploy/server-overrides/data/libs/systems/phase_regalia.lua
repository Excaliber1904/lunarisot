-- LunarisOT (C4, 2026-10-06): the Phase Regalia, Antirra Grayhound's rarest reward (deploy/quests/phase-regalia.md,
-- D84, D-QC28, D-AL33; the numbers: deploy/content-research/phase-regalia-research.md section 5). 26 level-300 pieces
-- in five sets, a perk on every piece (and on each vocation's weapons), half again as strong under the full moon;
-- the drop is rolled here, not as a loot line, so no loot bonus multiplies it.
--
-- Where it runs (every hook checked in Canary v3.6.1's source):
--   - the wearer list: PhaseRegalia.refresh(player) at login, on equip/unequip of a piece (playerOnInventoryUpdate,
--     deferred to the next tick: the engine also fires that callback for a mere "may I wear it?" check), at death and
--     logout. A player without a piece costs one table lookup in each hook below.
--   - offence and healing: playerOnCombat (Combat::CombatHealthFunc, every hit and heal a player makes, before armor;
--     damage values are negative there; the weapon item comes with it). The perk's own strikes (Moonfall, Twin Moons)
--     run on the next tick with PhaseRegalia.busy set, so they never trigger another perk.
--   - damage taken: the "PhaseRegaliaHealth" creature event, registered on wearers with a defensive perk only (runs
--     after armor, before the magic shield; damage over time arrives with ORIGIN_CONDITION). Every player already
--     carries the reward chest's BossParticipation health event, so this adds no new engine path.
--   - walking: playerOnWalk (Tidal Step, Still Water).
-- Creatures only: the other side is a monster that no player commands; healing perks never work in a PvP zone.
-- Cooldowns live in the player's KV (scope "lunaris-regalia"), so they survive a relog; since engine fix j02 a
-- player's KV keys save with the player.

PhaseRegalia = PhaseRegalia or {}
local PR = PhaseRegalia

PR.LEVEL = 300
PR.KV_SCOPE = "lunaris-regalia"
PR.BOSS_RACE = 10001 -- Antirra Grayhound (lib/quests/almanac_fight.lua, Almanac.BOSS.race)
PR.ACHIEVEMENT = "In Full Regalia" -- data/scripts/lib/register_achievements.lua, id 4004 (secret)

-- The drop (the plan, section 10; the owner's R4). Chances in 1/10,000 (20 = 0.2%).
PR.DROP = {
	base = 20, -- 0.2% at the first fight
	step = 1, -- +0.01% after every fight without a piece
	cap = 300, -- at most 3%
	fullMoon = 2, -- doubled under the full moon
	minShare = 0.5, -- at least half of the expected share of the fight (PR.shareOf)
	partFloor = 0.05, -- damage taken and healing count once the team's total reaches 5% of her health
}

-- The five sets (base vocation ids: 1 sorcerer, 2 druid, 3 paladin, 4 knight, 9 monk); light colour = the client's
-- 216-colour index, for Attunement's glow (zenith 214, a pale warm white: 213 is CipSoft's Moonsilver light, D-S2.1).
PR.SETS = {
	zenith = { vocation = 4, phase = "full moon", color = 214 },
	ascendant = { vocation = 3, phase = "waxing crescent", color = 137 },
	moonless = { vocation = 1, phase = "new moon", color = 125 },
	waning = { vocation = 2, phase = "waning moon", color = 64 },
	meridian = { vocation = 9, phase = "half moon", color = 179 },
}
PR.ATTUNED_LIGHT = 3

-- The perks (the plan, section 7; the second value is the full moon). Percentages unless named otherwise.
PR.PERKS = {
	moonfall = { chance = { 10, 15 }, share = 40 },
	lastLight = { below = 25, heal = { 12, 18 }, cooldown = { 120, 90 } },
	moonward = { each = { 1, 1.5 }, max = { 5, 7.5 } },
	risingFocus = { each = { 1, 1.5 }, max = { 6, 9 }, reset = 5000 },
	huntersCalm = { quiet = 3000, cut = { 30, 45 } },
	endlessQuiver = { chance = { 10, 15 } },
	finalDark = { below = 30, bonus = { 10, 15 } },
	starlessVeil = { below = 30, cut = { 20, 30 }, duration = 4000, cooldown = { 120, 90 } },
	deepReserve = { refill = { 10, 15 }, cooldown = { 120, 90 }, duration = 180000 },
	ebbTide = { below = 50, bonus = { 10, 15 } },
	recedingWounds = { cut = { 30, 45 } },
	lowTide = { below = 30, window = 4000, factor = { 2, 2 }, cooldown = { 120, 90 } },
	balanceOfLight = { harmony = 5, bonus = { 8, 12 } },
	stillWater = { after = 2000, cut = { 5, 7.5 } },
	tidalStep = { squares = 3, bonus = { 12, 18 } },
	moonsRhythm = { every = 5, bonus = { 20, 30 } },
	longLight = { range = 5, bonus = { 5, 7.5 } },
	shadowmark = { duration = 4000, bonus = { 4, 6 } },
	undertow = { duration = 3000, cut = { 5, 7.5 } },
	twinMoons = { every = 5, share = { 40, 60 } },
}

-- The perks that need the health event (damage taken, or a check after a hit).
PR.DEFENSIVE = {
	lastLight = true,
	moonward = true,
	huntersCalm = true,
	starlessVeil = true,
	deepReserve = true,
	recedingWounds = true,
	lowTide = true,
	stillWater = true,
	undertow = true,
}

-- The 26 pieces (their ids: PR.ITEM_IDS; their items.xml entries: deploy/content-research/phase-regalia/
-- regalia-items.php). Tests may also map an existing item to a piece (PhaseRegalia.addStandIn).
PR.PIECE_LIST = {
	{ name = "zenith helm", set = "zenith", kind = "armor", slot = CONST_SLOT_HEAD, perk = "moonfall" },
	{ name = "zenith plate", set = "zenith", kind = "armor", slot = CONST_SLOT_ARMOR, perk = "lastLight" },
	{ name = "zenith greaves", set = "zenith", kind = "armor", slot = CONST_SLOT_LEGS, perk = "moonward" },
	{ name = "zenith blade", set = "zenith", kind = "weapon", perk = "moonsRhythm" },
	{ name = "zenith longsword", set = "zenith", kind = "weapon", perk = "moonsRhythm" },
	{ name = "zenith hatchet", set = "zenith", kind = "weapon", perk = "moonsRhythm" },
	{ name = "zenith greataxe", set = "zenith", kind = "weapon", perk = "moonsRhythm" },
	{ name = "zenith mace", set = "zenith", kind = "weapon", perk = "moonsRhythm" },
	{ name = "zenith warhammer", set = "zenith", kind = "weapon", perk = "moonsRhythm" },
	{ name = "ascendant coif", set = "ascendant", kind = "armor", slot = CONST_SLOT_HEAD, perk = "risingFocus" },
	{ name = "ascendant mail", set = "ascendant", kind = "armor", slot = CONST_SLOT_ARMOR, perk = "huntersCalm" },
	{ name = "ascendant leggings", set = "ascendant", kind = "armor", slot = CONST_SLOT_LEGS, perk = "endlessQuiver" },
	{ name = "ascendant bow", set = "ascendant", kind = "weapon", perk = "longLight" },
	{ name = "ascendant crossbow", set = "ascendant", kind = "weapon", perk = "longLight" },
	{ name = "moonless cowl", set = "moonless", kind = "armor", slot = CONST_SLOT_HEAD, perk = "finalDark" },
	{ name = "moonless robe", set = "moonless", kind = "armor", slot = CONST_SLOT_ARMOR, perk = "starlessVeil" },
	{ name = "moonless leggings", set = "moonless", kind = "armor", slot = CONST_SLOT_LEGS, perk = "deepReserve" },
	{ name = "moonless wand", set = "moonless", kind = "weapon", perk = "shadowmark" },
	{ name = "waning circlet", set = "waning", kind = "armor", slot = CONST_SLOT_HEAD, perk = "ebbTide" },
	{ name = "waning mantle", set = "waning", kind = "armor", slot = CONST_SLOT_ARMOR, perk = "recedingWounds" },
	{ name = "waning sarong", set = "waning", kind = "armor", slot = CONST_SLOT_LEGS, perk = "lowTide" },
	{ name = "waning rod", set = "waning", kind = "weapon", perk = "undertow" },
	{ name = "meridian mengu", set = "meridian", kind = "armor", slot = CONST_SLOT_HEAD, perk = "balanceOfLight" },
	{ name = "meridian tanko", set = "meridian", kind = "armor", slot = CONST_SLOT_ARMOR, perk = "stillWater" },
	{ name = "meridian hakama", set = "meridian", kind = "armor", slot = CONST_SLOT_LEGS, perk = "tidalStep" },
	{ name = "meridian claws", set = "meridian", kind = "weapon", perk = "twinMoons" },
}

-- The real ids (S2's objects, deploy/content-research/phase-regalia/ids.json; C4 step 4): name -> item id (assigned
-- plainly: a reload takes the file's ids).
PR.ITEM_IDS = {
	["zenith helm"] = 64000,
	["zenith plate"] = 64001,
	["zenith greaves"] = 64002,
	["ascendant coif"] = 64003,
	["ascendant mail"] = 64004,
	["ascendant leggings"] = 64005,
	["moonless cowl"] = 64006,
	["moonless robe"] = 64007,
	["moonless leggings"] = 64008,
	["waning circlet"] = 64009,
	["waning mantle"] = 64010,
	["waning sarong"] = 64011,
	["meridian mengu"] = 64012,
	["meridian tanko"] = 64013,
	["meridian hakama"] = 64014,
	["zenith blade"] = 64015,
	["zenith longsword"] = 64016,
	["zenith hatchet"] = 64017,
	["zenith greataxe"] = 64018,
	["zenith mace"] = 64019,
	["zenith warhammer"] = 64020,
	["ascendant bow"] = 64021,
	["ascendant crossbow"] = 64022,
	["moonless wand"] = 64023,
	["waning rod"] = 64024,
	["meridian claws"] = 64025,
}

-- The art rounds (the owner's R11, 2026-10-07): a piece drops only once the owner has approved its round's pictures:
-- each set's armor, then its weapons ("zenith-armor", "zenith-weapons", ...). And no round drops before the
-- outdated-client check (S1's D-S1.3) refuses clients without the 26 objects: a piece on the Market makes Canary send
-- such a client a byte it cannot read at login ("client-check"). Gamemasters set them with /regalia (round, clientcheck);
-- each value is written at once to the table below and read back at startup, so it survives a restart. Everything
-- else (the perks, /regalia give, the tests) works whatever the switches say.
PR.SWITCHES_TABLE = "lunaris_regalia_switches"
PR.CLIENT_CHECK = "client-check"
PR.switches = PR.switches or {} -- switch name -> { on = bool, at = os.time, by = name }

PR.SLOTS = { CONST_SLOT_HEAD, CONST_SLOT_ARMOR, CONST_SLOT_LEGS, CONST_SLOT_LEFT, CONST_SLOT_RIGHT }
PR.BASE_VOCATION = { [1] = 1, [5] = 1, [2] = 2, [6] = 2, [3] = 3, [7] = 3, [4] = 4, [8] = 4, [9] = 9, [10] = 9 }

-- runtime
PR.PIECES = {} -- item id -> piece
PR.BY_NAME = {} -- piece name -> piece
PR.wearers = PR.wearers or {} -- player id -> state (see newState)
PR.pendingRefresh = PR.pendingRefresh or {} -- player id -> true while a refresh waits for the next tick
PR.busy = false -- true while a perk's own strike runs (never chained)
PR.potionAt = -1 -- the tick a potion heals in (potions.lua): no healing perk for it
PR.shooting = nil -- the player whose scripted arrow is shooting (PR.shoot)

--- Builds the id map from PIECE_LIST and ITEM_IDS (and the test stand-ins).
function PR.buildPieces()
	PR.PIECES, PR.BY_NAME = {}, {}
	for _, piece in ipairs(PR.PIECE_LIST) do
		piece.vocation = PR.SETS[piece.set].vocation
		PR.BY_NAME[piece.name] = piece
		local id = PR.ITEM_IDS[piece.name]
		piece.id = id
		if id then
			PR.PIECES[id] = piece
		end
	end
	for id, name in pairs(PR.standIns or {}) do
		PR.PIECES[id] = PR.BY_NAME[name]
	end
end

--- Tests only: an existing item id plays a piece until removeStandIns().
function PR.addStandIn(itemId, pieceName)
	assert(PR.BY_NAME[pieceName], "no piece called " .. tostring(pieceName))
	PR.standIns = PR.standIns or {}
	PR.standIns[itemId] = pieceName
	PR.PIECES[itemId] = PR.BY_NAME[pieceName]
end

function PR.removeStandIns()
	PR.standIns = nil
	PR.standInPlayers = nil
	PR.buildPieces()
end

--- The art round a piece belongs to: its set's armor or its set's weapons ("zenith-armor", "zenith-weapons").
function PR.roundOf(piece)
	return piece.set .. (piece.kind == "armor" and "-armor" or "-weapons")
end

--- Every switch: the ten rounds (in PIECE_LIST's order), then the client check.
function PR.switchNames()
	local list, seen = {}, {}
	for _, piece in ipairs(PR.PIECE_LIST) do
		local round = PR.roundOf(piece)
		if not seen[round] then
			seen[round] = true
			list[#list + 1] = round
		end
	end
	list[#list + 1] = PR.CLIENT_CHECK
	return list
end

function PR.switchOn(name)
	local switch = PR.switches[name]
	return switch ~= nil and switch.on == true
end

--- The pieces that can drop: they exist (an id), their art round is on, and so is the client check.
function PR.droppable()
	local list = {}
	if not PR.switchOn(PR.CLIENT_CHECK) then
		return list
	end
	for _, piece in ipairs(PR.PIECE_LIST) do
		if piece.id and PR.switchOn(PR.roundOf(piece)) then
			list[#list + 1] = piece
		end
	end
	return list
end

-- ------------------------------------------------------------------------------------------------- helpers

PR.random = function(n)
	return math.random(n)
end

--- The full moon at this moment: the Almanac's moon (the server-save days 12-14 of every month, or a gamemaster's
--- moon for testers: `/almanac moon full`), cached for 10 seconds. Tests set PR.moonOverride (true/false).
local moonCache = { at = -1, full = false }
function PR.resetMoonCache()
	moonCache.at = -1
end

function PR.isFullMoon()
	if PR.moonOverride ~= nil then
		return PR.moonOverride
	end
	local now = os.time()
	if now - moonCache.at >= 10 then
		local full = false
		if Almanac and Almanac.isFullMoon then
			full = Almanac.isFullMoon()
		elseif GrimvaleMoon and GrimvaleMoon.isFull then
			full = GrimvaleMoon.isFull()
		end
		moonCache.at, moonCache.full = now, full and true or false
	end
	return moonCache.full
end

--- A perk number: the second value under the full moon.
function PR.value(perkKey, field)
	local v = PR.PERKS[perkKey][field]
	if type(v) == "table" then
		return PR.isFullMoon() and v[2] or v[1]
	end
	return v
end

function PR.baseVocation(player)
	return PR.BASE_VOCATION[player:getVocation():getId()] or 0
end

--- A monster that no player commands (summons of players never count).
function PR.isCreature(creature)
	if not creature or not creature:isMonster() then
		return false
	end
	local master = creature:getMaster()
	return not (master and master:isPlayer())
end

function PR.inPvpZone(creature)
	local tile = creature:getTile()
	return tile ~= nil and tile:hasFlag(TILESTATE_PVPZONE)
end

--- A small moonlight effect, at most one a second per wearer.
function PR.effect(st, position, effect)
	local now = systemTime()
	if st and position and now - (st.effectAt or 0) >= 1000 then
		st.effectAt = now
		position:sendMagicEffect(effect)
	end
end

local function scale(value, factor)
	-- damage values are negative, healing positive; rounded to the nearest whole point
	if value < 0 then
		return -math.floor(-value * factor + 0.5)
	end
	return math.floor(value * factor + 0.5)
end

local function prune(map, now)
	local n = 0
	for id, untilAt in pairs(map) do
		if untilAt <= now then
			map[id] = nil
		else
			n = n + 1
		end
	end
	return n
end

-- cooldowns in the player's KV: the time (os.time) it is ready again
function PR.cooldownReady(player, perkKey)
	local readyAt = tonumber(player:kv():scoped(PR.KV_SCOPE):get("cd-" .. perkKey)) or 0
	return os.time() >= readyAt
end

function PR.startCooldown(player, perkKey)
	player:kv():scoped(PR.KV_SCOPE):set("cd-" .. perkKey, os.time() + PR.value(perkKey, "cooldown"))
end

-- ------------------------------------------------------------------------------------------------- the wearer list

function PR.newState(player)
	local now = systemTime()
	return {
		pid = player:getId(),
		perks = {}, -- perk key -> piece
		worn = {}, -- slot -> piece
		attuned = nil, -- set name when the helmet, armor and legs of one set are worn
		healthEvent = false,
		glowOn = false, -- our light is on (Creature:setLight)
		effectAt = 0,
		focus = { target = 0, stacks = 0, at = 0 }, -- Rising Focus
		rhythm = { target = 0, count = 0 }, -- Moon's Rhythm
		twin = { target = 0, count = 0 }, -- Twin Moons
		marks = {}, -- Shadowmark: creature id -> until (ms)
		undertow = {}, -- Undertow: creature id -> until (ms)
		movedAt = now, -- Still Water
		steps = 0, -- Tidal Step
		tidalCharged = false,
		lastTaken = 0, -- Hunter's Calm
		veilUntil = 0, -- Starless Veil
		lowTideUntil = 0, -- Low Tide's armed window
		quiverAt = -1, -- Endless Quiver: one refund a shot
		adjacentAt = -1,
		adjacent = 0, -- Moonward's count, cached for 250 ms
		lowPending = false,
		shieldPending = false,
	}
end

--- The piece in this slot, if this player may use it (vocation, level, the right slot).
local function pieceIn(player, slot, base, level)
	local item = player:getSlotItem(slot)
	local piece = item and PR.PIECES[item:getId()]
	if not piece or piece.vocation ~= base or level < PR.LEVEL then
		return nil
	end
	-- a test's stand-in (an ordinary item playing a piece) counts only for the players the test names
	if PR.standIns and PR.standIns[item:getId()] and not (PR.standInPlayers and PR.standInPlayers[player:getId()]) then
		return nil
	end
	if piece.kind == "armor" and piece.slot ~= slot then
		return nil
	end
	if piece.kind == "weapon" and slot ~= CONST_SLOT_LEFT and slot ~= CONST_SLOT_RIGHT then
		return nil
	end
	return piece
end

--- The Hall of Fame's first: the character's eligibility looked up once in the database when the Hall of Fame does not
--- know it yet (its own login query is asynchronous; an offline finder has none): staff and test accounts never count.
function PR.hallOfFame(player, subject, text)
	if not (HallOfFame and HallOfFame.reach) then
		return nil
	end
	local guid = player:getGuid()
	if HallOfFame.excluded[guid] == nil then
		local resultId = db.storeQuery(string.format("SELECT a.`type`, a.`email` FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` WHERE p.`id` = %d", guid))
		local excluded = true
		if resultId then
			excluded = Result.getNumber(resultId, "type") >= 4 or Result.getString(resultId, "email"):sub(1, 1) == "@"
			Result.free(resultId)
		end
		HallOfFame.excluded[guid] = excluded
	end
	return HallOfFame.reach(player, subject, "hunt", text)
end

--- Attunement: the glow on and off, the achievement and the Hall of Fame's first the first time. quiet (a login):
--- the glow without the message and the effect.
local function setAttuned(player, st, set, quiet)
	if st.attuned == set then
		return
	end
	local old = st.attuned
	st.attuned = set
	if old and not set then
		PR.removeGlow(player, st)
	end
	if set then
		PR.applyGlow(player, st)
		if not quiet then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(PR.MSG.ATTUNED, PR.SETS[set].phase))
			player:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
		end
		local kv = player:kv():scoped(PR.KV_SCOPE)
		if not kv:get("attuned-" .. set) then
			kv:set("attuned-" .. set, os.time())
			if not player:hasAchievement(PR.ACHIEVEMENT) then
				player:addAchievement(PR.ACHIEVEMENT)
			end
			pcall(PR.hallOfFame, player, "regalia:attuned-" .. set, string.format("wear the whole %s regalia", set))
		end
	end
end

--- The glow (the creature's own light, Creature:setLight). While a light spell shines it is left alone (the spell's
--- end puts the creature's light back to normal; refreshGlows brings ours back within a minute). Returns true when set.
function PR.applyGlow(player, st)
	if not st.attuned or player:getCondition(CONDITION_LIGHT) then
		return false
	end
	local level, color = player:getLight()
	if level ~= PR.ATTUNED_LIGHT or color ~= PR.SETS[st.attuned].color then
		player:setLight(PR.SETS[st.attuned].color, PR.ATTUNED_LIGHT)
	end
	st.glowOn = true
	return true
end

--- Our glow off again (tracked by st.glowOn: getLight may answer with an item's light); a light spell's stays.
function PR.removeGlow(player, st)
	if st.glowOn and not player:getCondition(CONDITION_LIGHT) then
		player:setLight(0, 0)
	end
	st.glowOn = false
end

--- Reads the player's slots and updates the wearer list. Returns the state, or nil for a player without a piece.
--- quiet (a login): an attuned player gets the glow without the message.
function PR.refresh(player, quiet)
	if not player then
		return nil
	end
	local pid = player:getId()
	PR.pendingRefresh[pid] = nil
	local old = PR.wearers[pid]
	local base, level = PR.baseVocation(player), player:getLevel()
	local worn, perks, armor = {}, {}, {}
	for _, slot in ipairs(PR.SLOTS) do
		local piece = pieceIn(player, slot, base, level)
		if piece then
			worn[slot] = piece
			perks[piece.perk] = piece
			if piece.kind == "armor" then
				armor[piece.set] = (armor[piece.set] or 0) + 1
			end
		end
	end
	if next(worn) == nil then
		if old then
			setAttuned(player, old, nil)
			if old.healthEvent then
				player:unregisterEvent("PhaseRegaliaHealth")
			end
			player:unregisterEvent("PhaseRegaliaDeath")
		end
		PR.wearers[pid] = nil
		return nil
	end
	local st = old or PR.newState(player)
	st.worn, st.perks = worn, perks
	local defensive = false
	for key in pairs(perks) do
		if PR.DEFENSIVE[key] then
			defensive = true
			break
		end
	end
	if defensive and not st.healthEvent then
		player:registerEvent("PhaseRegaliaHealth")
		st.healthEvent = true
	elseif not defensive and st.healthEvent then
		player:unregisterEvent("PhaseRegaliaHealth")
		st.healthEvent = false
	end
	if not old then
		player:registerEvent("PhaseRegaliaDeath")
	end
	-- ("PhaseRegaliaAdvance" is on every player: the login hook registers it)
	PR.wearers[pid] = st
	local attunedSet = nil
	for set, count in pairs(armor) do
		if count >= 3 then
			attunedSet = set
		end
	end
	setAttuned(player, st, attunedSet, quiet)
	return st
end

--- An equip or unequip of a piece: refresh on the next tick (the slots are final then).
function PR.onInventoryUpdate(player, item)
	if not item or not PR.PIECES[item:getId()] then
		return
	end
	local pid = player:getId()
	if PR.pendingRefresh[pid] then
		return
	end
	PR.pendingRefresh[pid] = true
	addEvent(function()
		local p = Player(pid)
		if p then
			PR.refresh(p)
		else
			PR.pendingRefresh[pid] = nil
		end
	end, 0)
end

function PR.onLogout(player)
	local pid = player:getId()
	PR.wearers[pid] = nil
	PR.pendingRefresh[pid] = nil
end

--- Every minute: the glow back on attuned players a light spell's end took it from (the attuned are few).
function PR.refreshGlows()
	for pid, st in pairs(PR.wearers) do
		if st.attuned then
			local player = Player(pid)
			if not player then
				PR.wearers[pid] = nil
			else
				local ok, err = pcall(PR.applyGlow, player, st)
				if not ok then
					logger.error("[PhaseRegalia] the glow of {} failed: {}", player:getName(), tostring(err))
				end
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------- offence and healing

--- Twin Moons' second hit: physical damage that armor and a shield block as they block a weapon's hit.
local function blockedCombat(amount, effect)
	local combat = Combat()
	combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
	combat:setParameter(COMBAT_PARAM_BLOCKARMOR, true)
	combat:setParameter(COMBAT_PARAM_BLOCKSHIELD, true)
	combat:setParameter(COMBAT_PARAM_EFFECT, effect)
	combat:setFormula(COMBAT_FORMULA_DAMAGE, -amount, 0, -amount, 0)
	return combat
end

--- The perk's own strike, one tick later (never chained: PR.busy). Moonfall's moonlight (holy damage, which armor does not
--- block, sized from the hit before armor: "40% of that hit") and Twin Moons' second hit (blocked: armor and shield).
function PR.strike(casterId, targetId, combatType, amount, effect, blocked)
	local caster, target = Player(casterId), Creature(targetId)
	if not caster or not target or target:getHealth() <= 0 or amount <= 0 then
		return false
	end
	PR.busy = true
	local ok, err
	if blocked then
		local combat = blockedCombat(amount, effect)
		ok, err = pcall(combat.execute, combat, caster, Variant(target:getId()))
	else
		ok, err = pcall(doTargetCombatHealth, caster, target, combatType, -amount, -amount, effect, ORIGIN_SPELL)
	end
	PR.busy = false
	if not ok then
		logger.error("[PhaseRegalia] strike failed: {}", tostring(err))
		return false
	end
	return true
end

--- Queues a perk's strike for the next tick (tests replace this to see the strike at once).
function PR.scheduleStrike(casterId, targetId, combatType, amount, effect, blocked)
	addEvent(PR.strike, 0, casterId, targetId, combatType, amount, effect, blocked)
end

--- A scripted arrow's shot (diamond, burst and poison arrows: their weapon scripts run a Combat, which gives every hit
--- the spell origin): the hits of this call count as shots for Long Light and Endless Quiver.
function PR.shoot(player, combat, variant)
	PR.shooting = player:getId()
	local ok, result = pcall(combat.execute, combat, player, variant)
	PR.shooting = nil
	if not ok then
		error(result)
	end
	return result
end

local ATTACK_ORIGINS = { [ORIGIN_SPELL] = true, [ORIGIN_MELEE] = true, [ORIGIN_RANGED] = true, [ORIGIN_FIST] = true }

-- the beginners' ammunition the engine never takes while removeBeginningWeaponAmmunition is off (weapons.cpp)
local BEGINNER_AMMO = { arrow = true, bolt = true, spear = true }

--- The ammunition this shot uses: the weapon the engine hands the hook is the quiver's ammunition for a bow or
--- crossbow (Player::getWeapon reads only the quiver); a spear, a star or a wand is no ammunition and gets nothing.
local function shotAmmo(item)
	if not item or item:getType():getWeaponType() ~= WEAPON_AMMO or not item:getType():isStackable() then
		return nil
	end
	if BEGINNER_AMMO[item:getName()] and not configManager.getBoolean(configKeys.REMOVE_BEGINNING_WEAPON_AMMO) then
		return nil
	end
	return item
end

--- Endless Quiver: the shot that hits gets its arrow back. The engine takes one from the stack right after this hit
--- (Weapon::onUsedWeapon), so one is put on it first; at most once a shot (an area arrow hits several creatures).
function PR.quiverRefund(player, st, item)
	local now = systemTime()
	if st.quiverAt == now then
		return false
	end
	st.quiverAt = now
	if PR.random(100) > PR.value("endlessQuiver", "chance") then
		return false
	end
	if not configManager.getBoolean(configKeys.REMOVE_WEAPON_AMMO) then
		return false
	end
	local ammo = shotAmmo(item)
	if not ammo then
		return false
	end
	local count, stack = ammo:getCount(), ammo:getType():getStackSize()
	if count < stack then
		ammo:transform(ammo:getId(), count + 1)
	else
		local parent = ammo:getParent()
		-- the ammo slot's parent is the player: only a quiver (a container) takes the extra arrow beside a full stack
		local container = parent and type(parent.isContainer) == "function" and parent:isContainer() and parent or nil
		if not container or not container:addItem(ammo:getId(), 1) then
			return false
		end
	end
	return true
end

--- Every hit and heal a wearer makes (playerOnCombat). Changes `damage` in place.
function PR.onPlayerCombat(player, st, target, item, damage)
	if not target then
		return
	end
	local perks = st.perks
	local now = systemTime()
	local primary, secondary = damage.primary, damage.secondary
	-- healing: Ebb Tide and Low Tide (healing spells on players, never in a PvP zone; a potion heals with the spell
	-- origin too, so potions.lua marks its heal: PR.potionAt)
	if primary.type == COMBAT_HEALING then
		if damage.origin ~= ORIGIN_SPELL or PR.potionAt == now or not target:isPlayer() or PR.inPvpZone(player) then
			return
		end
		local factor = 1
		if perks.ebbTide and target:getHealth() * 100 < target:getMaxHealth() * PR.value("ebbTide", "below") then
			factor = factor * (1 + PR.value("ebbTide", "bonus") / 100)
		end
		if perks.lowTide and st.lowTideUntil > now then
			st.lowTideUntil = 0
			factor = factor * PR.value("lowTide", "factor")
			PR.effect(st, target:getPosition(), CONST_ME_MAGIC_BLUE)
		end
		if factor ~= 1 then
			primary.value = scale(primary.value, factor)
		end
		return
	end
	-- damage: creatures only, attacks and attack spells only (a scripted arrow's hit is a shot: PR.shoot)
	local origin = damage.origin
	if origin == ORIGIN_SPELL and PR.shooting == player:getId() then
		origin = ORIGIN_RANGED
	end
	if not ATTACK_ORIGINS[origin] or not PR.isCreature(target) then
		return
	end
	local tid = target:getId()
	local attackTarget = player:getTarget()
	local onTarget = attackTarget ~= nil and attackTarget:getId() == tid
	local factor = 1
	if perks.risingFocus and onTarget then
		local f = st.focus
		if f.target == tid and now - f.at <= PR.PERKS.risingFocus.reset then
			f.stacks = math.min(PR.value("risingFocus", "max"), f.stacks + PR.value("risingFocus", "each"))
		else
			f.target, f.stacks = tid, PR.value("risingFocus", "each")
		end
		f.at = now
		factor = factor * (1 + f.stacks / 100)
	end
	if perks.finalDark and origin == ORIGIN_SPELL and target:getHealth() * 100 < target:getMaxHealth() * PR.value("finalDark", "below") then
		factor = factor * (1 + PR.value("finalDark", "bonus") / 100)
	end
	if perks.balanceOfLight and origin == ORIGIN_SPELL and player:getHarmony() >= PR.PERKS.balanceOfLight.harmony then
		factor = factor * (1 + PR.value("balanceOfLight", "bonus") / 100)
	end
	if perks.tidalStep then
		PR.countSquares(player, st) -- the last square walked before this attack
	end
	if perks.tidalStep and st.tidalCharged then
		st.tidalCharged = false
		factor = factor * (1 + PR.value("tidalStep", "bonus") / 100)
		PR.effect(st, target:getPosition(), CONST_ME_WATERSPLASH)
	end
	if perks.moonsRhythm and origin == ORIGIN_MELEE and onTarget then
		local r = st.rhythm
		if r.target ~= tid then
			r.target, r.count = tid, 0
		end
		r.count = r.count + 1
		if r.count % PR.PERKS.moonsRhythm.every == 0 then
			factor = factor * (1 + PR.value("moonsRhythm", "bonus") / 100)
			PR.effect(st, target:getPosition(), CONST_ME_HOLYDAMAGE)
		end
	end
	if perks.longLight and origin == ORIGIN_RANGED and player:getPosition():getDistance(target:getPosition()) >= PR.PERKS.longLight.range then
		factor = factor * (1 + PR.value("longLight", "bonus") / 100)
	end
	if perks.shadowmark then
		if origin == ORIGIN_MELEE and item and PR.PIECES[item:getId()] == perks.shadowmark then
			if prune(st.marks, now) < 32 then
				st.marks[tid] = now + PR.PERKS.shadowmark.duration
			end
		elseif origin == ORIGIN_SPELL and (st.marks[tid] or 0) > now then
			factor = factor * (1 + PR.value("shadowmark", "bonus") / 100)
		end
	end
	if perks.undertow and origin == ORIGIN_MELEE and item and PR.PIECES[item:getId()] == perks.undertow then
		if prune(st.undertow, now) < 32 then
			st.undertow[tid] = now + PR.PERKS.undertow.duration
		end
	end
	if perks.endlessQuiver and origin == ORIGIN_RANGED then
		PR.quiverRefund(player, st, item)
	end
	if factor ~= 1 then
		primary.value = scale(primary.value, factor)
		secondary.value = scale(secondary.value, factor)
	end
	local total = math.abs(primary.value) + math.abs(secondary.value)
	-- Moonfall: moonlight strikes the same creature again, as holy damage
	if perks.moonfall and total > 0 and PR.random(100) <= PR.value("moonfall", "chance") then
		local amount = math.floor(total * PR.PERKS.moonfall.share / 100 + 0.5)
		PR.scheduleStrike(player:getId(), tid, COMBAT_HOLYDAMAGE, amount, CONST_ME_HOLYDAMAGE)
	end
	-- Twin Moons: every fifth attack on the same creature strikes twice
	if perks.twinMoons and origin == ORIGIN_FIST and onTarget and total > 0 then
		local t = st.twin
		if t.target ~= tid then
			t.target, t.count = tid, 0
		end
		t.count = t.count + 1
		if t.count % PR.PERKS.twinMoons.every == 0 then
			local amount = math.floor(total * PR.value("twinMoons", "share") / 100 + 0.5)
			PR.scheduleStrike(player:getId(), tid, COMBAT_PHYSICALDAMAGE, amount, CONST_ME_HITAREA, true)
		end
	end
end

-- ------------------------------------------------------------------------------------------------- damage taken

--- Moonward's count: creatures next to the wearer (cached for 250 ms).
local function adjacentCreatures(player, st)
	local now = systemTime()
	if now - st.adjacentAt < 250 then
		return st.adjacent
	end
	local pos = player:getPosition()
	local n = 0
	for _, creature in ipairs(Game.getSpectators(pos, false, false, 1, 1, 1, 1)) do
		-- the spectator cache can hand back creatures further away: the distance is checked here
		if PR.isCreature(creature) and pos:getDistance(creature:getPosition()) <= 1 then
			n = n + 1
		end
	end
	st.adjacentAt, st.adjacent = now, n
	return n
end

--- The last stands, one tick after a hit that may have left the wearer low (the real health is read then).
function PR.afterLowHit(pid)
	local player, st = Player(pid), PR.wearers[pid]
	if not player or not st then
		return
	end
	st.lowPending = false
	local health, maxHealth = player:getHealth(), player:getMaxHealth()
	if health <= 0 or maxHealth <= 0 then
		return
	end
	local percent = health * 100 / maxHealth
	local perks = st.perks
	if perks.lastLight and percent < PR.value("lastLight", "below") and PR.cooldownReady(player, "lastLight") then
		PR.startCooldown(player, "lastLight")
		player:addHealth(math.floor(maxHealth * PR.value("lastLight", "heal") / 100))
		player:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
		st.effectAt = systemTime()
	end
	if perks.starlessVeil and percent < PR.value("starlessVeil", "below") and PR.cooldownReady(player, "starlessVeil") then
		PR.startCooldown(player, "starlessVeil")
		st.veilUntil = systemTime() + PR.PERKS.starlessVeil.duration
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		st.effectAt = systemTime()
	end
	if perks.lowTide and percent < PR.value("lowTide", "below") and PR.cooldownReady(player, "lowTide") then
		PR.startCooldown(player, "lowTide")
		st.lowTideUntil = systemTime() + PR.PERKS.lowTide.window
		player:getPosition():sendMagicEffect(CONST_ME_LOSEENERGY)
		st.effectAt = systemTime()
	end
end

--- Deep Reserve, one tick after a creature's hit on a shielded wearer: the shield gone (broken by the hit) while
--- the wearer still has mana and lives: a new shield of 10% of the maximum mana.
function PR.afterShieldHit(pid)
	local player, st = Player(pid), PR.wearers[pid]
	if not player or not st then
		return
	end
	st.shieldPending = false
	if not st.perks.deepReserve or player:getHealth() <= 0 or player:getMana() <= 0 then
		return
	end
	if player:getCondition(CONDITION_MANASHIELD) or not PR.cooldownReady(player, "deepReserve") then
		return
	end
	PR.startCooldown(player, "deepReserve")
	local shield = math.max(1, math.floor(player:getMaxMana() * PR.value("deepReserve", "refill") / 100))
	local condition = Condition(CONDITION_MANASHIELD)
	condition:setParameter(CONDITION_PARAM_TICKS, PR.PERKS.deepReserve.duration)
	condition:setParameter(CONDITION_PARAM_MANASHIELD, math.min(player:getMaxMana(), shield))
	player:addCondition(condition)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	st.effectAt = systemTime()
end

--- Damage a wearer takes (the "PhaseRegaliaHealth" event). Returns the four values the event returns.
function PR.onHealthChange(player, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	local st = PR.wearers[player:getId()]
	if not st or primaryType == COMBAT_HEALING then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	-- creatures only: a monster no player commands; damage over time whose source is gone counts outside PvP zones
	local fromCreature
	if attacker then
		fromCreature = PR.isCreature(attacker)
	else
		fromCreature = origin == ORIGIN_CONDITION and not PR.inPvpZone(player)
	end
	if not fromCreature then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local perks, now = st.perks, systemTime()
	local cut = 1
	if perks.moonward then
		local n = adjacentCreatures(player, st)
		if n > 0 then
			cut = cut * (1 - math.min(PR.value("moonward", "max"), n * PR.value("moonward", "each")) / 100)
		end
	end
	if origin ~= ORIGIN_CONDITION then
		-- Hunter's Calm: damage over time is no hit (it neither gets the cut nor starts the quiet time again)
		if perks.huntersCalm and now - st.lastTaken >= PR.PERKS.huntersCalm.quiet then
			cut = cut * (1 - PR.value("huntersCalm", "cut") / 100)
			PR.effect(st, player:getPosition(), CONST_ME_MAGIC_BLUE)
		end
		st.lastTaken = now
	end
	if perks.starlessVeil and st.veilUntil > now then
		cut = cut * (1 - PR.value("starlessVeil", "cut") / 100)
	end
	if perks.recedingWounds and origin == ORIGIN_CONDITION then
		cut = cut * (1 - PR.value("recedingWounds", "cut") / 100)
	end
	if perks.stillWater then
		-- moved since the last hit without a step (a push, a teleport): still only from now (a step sets movedAt itself)
		local pos = player:getPosition()
		if st.stillPos ~= nil and pos ~= st.stillPos and st.movedAt <= (st.stillCheckAt or 0) then
			st.movedAt = now
		end
		st.stillPos, st.stillCheckAt = pos, now
	end
	if perks.stillWater and now - st.movedAt >= PR.PERKS.stillWater.after then
		cut = cut * (1 - PR.value("stillWater", "cut") / 100)
	end
	if perks.undertow and attacker and (st.undertow[attacker:getId()] or 0) > now then
		cut = cut * (1 - PR.value("undertow", "cut") / 100)
	end
	if cut ~= 1 then
		primaryDamage = scale(primaryDamage, cut)
		secondaryDamage = scale(secondaryDamage, cut)
	end
	-- the last stands: a check on the next tick when this hit may leave the wearer low
	if (perks.lastLight or perks.starlessVeil or perks.lowTide) and not st.lowPending then
		local after = player:getHealth() - math.abs(primaryDamage) - math.abs(secondaryDamage)
		local threshold = player:getMaxHealth() * math.max(perks.lastLight and PR.value("lastLight", "below") or 0, perks.starlessVeil and PR.value("starlessVeil", "below") or 0, perks.lowTide and PR.value("lowTide", "below") or 0) / 100
		if after < threshold and (after > 0 or player:getCondition(CONDITION_MANASHIELD)) then
			st.lowPending = true
			addEvent(PR.afterLowHit, 0, st.pid)
		end
	end
	if perks.deepReserve and not st.shieldPending and player:getCondition(CONDITION_MANASHIELD) then
		st.shieldPending = true
		addEvent(PR.afterShieldHit, 0, st.pid)
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end

--- Tidal Step's count of squares really walked: playerOnWalk fires before the move (Creature::getNextStep), also for a
--- step a wall or a creature stops, so a square counts once the wearer stands somewhere new: at the next step or the
--- next attack.
function PR.countSquares(player, st)
	local pos = player:getPosition()
	if st.walkPos ~= nil and pos ~= st.walkPos then
		st.steps = st.steps + 1
		if st.steps >= PR.PERKS.tidalStep.squares then
			st.steps = 0
			st.tidalCharged = true
		end
	end
	st.walkPos = pos
end

--- A step (playerOnWalk): Still Water starts over (a step stopped by a wall too), Tidal Step counts squares.
function PR.onWalk(player, st)
	st.movedAt = systemTime()
	if st.perks.tidalStep then
		PR.countSquares(player, st)
	end
end

-- ------------------------------------------------------------------------------------------------- the drop

-- The ledger: one row per piece found, for the website and the Discord feed. A permanent record of a few rows a week
-- (no retention rule: every row is a piece that exists). Tests point PR.LEDGER at a copy of the table.
PR.LEDGER = "lunaris_regalia_ledger"
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_regalia_ledger` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`found_at` INT UNSIGNED NOT NULL,
	`player_id` INT NOT NULL,
	`player_name` VARCHAR(255) NOT NULL,
	`piece` VARCHAR(64) NOT NULL,
	`set_name` VARCHAR(16) NOT NULL,
	`item_id` INT UNSIGNED NOT NULL,
	`number` INT UNSIGNED NOT NULL,
	`team_size` TINYINT UNSIGNED NOT NULL DEFAULT 1,
	`full_moon` TINYINT(1) NOT NULL DEFAULT 0,
	`share_pct` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`chance_bp` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`fights_before` INT UNSIGNED NOT NULL DEFAULT 0,
	`beta` TINYINT(1) NOT NULL DEFAULT 0,
	PRIMARY KEY (`id`),
	UNIQUE KEY `piece_number` (`piece`, `number`, `beta`),
	KEY `player` (`player_id`),
	KEY `found` (`found_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- The switches of the art rounds and the client check (PR.SWITCHES_TABLE): one row per switch, replaced in place, so at
-- most 11 rows (no retention rule needed). Only /regalia writes it.
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_regalia_switches` (
	`name` VARCHAR(32) NOT NULL,
	`enabled` TINYINT(1) NOT NULL DEFAULT 0,
	`changed_at` INT UNSIGNED NOT NULL DEFAULT 0,
	`changed_by` VARCHAR(255) NOT NULL DEFAULT '',
	PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

--- Reads the switches from the table (at startup, and when this file is loaded again). A switch without a row, an
--- unknown name and a table that cannot be read all count as off: the safe side.
function PR.loadSwitches()
	local known, fresh = {}, {}
	for _, name in ipairs(PR.switchNames()) do
		known[name] = true
	end
	local resultId = db.storeQuery(string.format("SELECT `name`, `enabled`, `changed_at`, `changed_by` FROM `%s` LIMIT 64", PR.SWITCHES_TABLE))
	if resultId then
		-- (at most 11 rows; a bounded loop, so a stand-in database that never ends a result cannot hang a load: the
		-- quest audit's harness, 2026-10-07)
		for _ = 1, 64 do
			local name = Result.getString(resultId, "name")
			if known[name] then
				fresh[name] = { on = Result.getNumber(resultId, "enabled") == 1, at = Result.getNumber(resultId, "changed_at"), by = Result.getString(resultId, "changed_by") }
			end
			if not Result.next(resultId) then
				break
			end
		end
		Result.free(resultId)
	end
	PR.switches = fresh
	return fresh
end

--- Turns a switch on or off: the table first (one statement), then the memory, so a restart keeps it. Returns true,
--- or false and the reason ("unknown", "client-check": a round goes on only while the client check is on, "database").
--- (The owner's R12: the server's appearances carry no Market row for the pieces until the client check is live, and
--- S2 puts them back before it goes on; Lua cannot read a Market row, so /regalia says it and the GM handbook has it.)
function PR.setSwitch(name, on, byName)
	local known = false
	for _, n in ipairs(PR.switchNames()) do
		if n == name then
			known = true
			break
		end
	end
	if not known then
		return false, "unknown"
	end
	if on and name ~= PR.CLIENT_CHECK and not PR.switchOn(PR.CLIENT_CHECK) then
		return false, "client-check"
	end
	local now = os.time()
	local written = db.query(string.format("INSERT INTO `%s` (`name`, `enabled`, `changed_at`, `changed_by`) VALUES (%s, %d, %d, %s) ON DUPLICATE KEY UPDATE `enabled` = VALUES(`enabled`), `changed_at` = VALUES(`changed_at`), `changed_by` = VALUES(`changed_by`)",
		PR.SWITCHES_TABLE, db.escapeString(name), on and 1 or 0, now, db.escapeString(byName or "")))
	if not written then
		-- the write may have reached the table all the same: memory follows what the table says (a restart would)
		local resultId = db.storeQuery(string.format("SELECT `enabled`, `changed_at`, `changed_by` FROM `%s` WHERE `name` = %s", PR.SWITCHES_TABLE, db.escapeString(name)))
		if resultId then
			PR.switches[name] = { on = Result.getNumber(resultId, "enabled") == 1, at = Result.getNumber(resultId, "changed_at"), by = Result.getString(resultId, "changed_by") }
			Result.free(resultId)
		end
		logger.error("[PhaseRegalia] the switch {} could not be written: it is {}", name, PR.switchOn(name) and "on" or "off")
		return false, "database"
	end
	PR.switches[name] = { on = on and true or false, at = now, by = byName or "" }
	return true
end

--- The chance (in 1/10,000) after this many fights without a piece: 0.2% + 0.01% a fight, at most 3%.
function PR.chanceFor(fights)
	return math.min(PR.DROP.cap, PR.DROP.base + PR.DROP.step * math.max(0, math.floor(tonumber(fights) or 0)))
end

function PR.fightsWithout(player)
	return math.max(0, math.floor(tonumber(player:kv():scoped(PR.KV_SCOPE):get("fights")) or 0))
end

--- A chance in plain numbers: 20 -> "0.2%", 35 -> "0.35%", 300 -> "3%".
function PR.formatChance(bp)
	local text = string.format("%.2f", bp / 100):gsub("0+$", ""):gsub("%.$", "")
	return text .. "%"
end

--- Antirra's fight under the full moon (the fight keeps the moon it began with), else the moon now.
function PR.fightIsFullMoon()
	local fight = Almanac and Almanac.fight
	if fight and fight.full ~= nil then
		return fight.full and true or false
	end
	return PR.isFullMoon()
end

--- "a zenith plate", "an ascendant bow", "zenith greaves" (CipSoft gives plural names no article).
function PR.label(piece)
	local name = piece.name
	if name:find("greaves$") or name:find("leggings$") or name:find("claws$") then
		return name
	end
	return (name:find("^[aeiou]") and "an " or "a ") .. name
end

--- The finder's line on a piece's Look (it travels with the item: trades, depots, parcels; the Market, the Supply Stash
--- and the forge hand over a new item, so the line stays behind there and only the ledger keeps it: the owner, R9). A
--- piece a gamemaster gave with /regalia says so.
function PR.lookText(item)
	if not item or type(item.getCustomAttribute) ~= "function" then
		return nil
	end
	local finder = item:getCustomAttribute("regalia-finder")
	if not finder then
		if item:getCustomAttribute("regalia-gm") then
			return "Given by a gamemaster."
		end
		return nil
	end
	local found = tonumber(item:getCustomAttribute("regalia-found")) or 0
	local number = tonumber(item:getCustomAttribute("regalia-number")) or 0
	return string.format("Found by %s on %d %s (no. %d).", tostring(finder), tonumber(os.date("%d", found)), os.date("%b %Y", found), number)
end

local function isBeta(time)
	if HallOfFame and HallOfFame.isBeta then
		return HallOfFame.isBeta(time)
	end
	return false
end

--- The next number of this piece: counted per piece name, the beta's and the launch's apart (the wipe keeps no
--- character, so the first piece after the launch is no. 1 again; the ledger's unique key is piece, number and beta).
function PR.nextNumber(pieceName, beta)
	local resultId = db.storeQuery(string.format("SELECT COALESCE(MAX(`number`), 0) AS `n` FROM `%s` WHERE `piece` = %s AND `beta` = %d", PR.LEDGER, db.escapeString(pieceName), beta and 1 or 0))
	local n = 0
	if resultId then
		n = Result.getNumber(resultId, "n")
		Result.free(resultId)
	end
	return n + 1
end

--- A participant's share of the fight for the roll: the largest of their three parts (damage dealt to her, damage
--- taken from her, healing of others that landed), times the size of the team; damage taken and healing count only
--- once the team's total of that part reaches PR.DROP.partFloor of her health, and the team is everyone whose largest
--- part is at least PR.DROP.partFloor. So a helper who did almost nothing (a 1-point heal, heals on a full-health
--- friend, one hit taken) never reaches half of the expected share and does not make the team bigger, and a damage
--- dealer, a tank and a healer each can roll. `con` and `scores` are the reward chest's (damageOut, damageIn, healed;
--- the chest records damage taken as Canary hands it to the event, negative, so every part is taken as a size).
local function sharePart(value)
	return math.abs(tonumber(value) or 0)
end

function PR.shareOf(con, scores, bossHealth)
	local totals = { out = 0, inn = 0, healed = 0 }
	for _, c in ipairs(scores) do
		totals.out = totals.out + sharePart(c.damageOut)
		totals.inn = totals.inn + sharePart(c.damageIn)
		totals.healed = totals.healed + sharePart(c.healed)
	end
	local floor = math.max(1, (bossHealth or 0) * PR.DROP.partFloor)
	local function best(c)
		local b = 0
		if totals.out > 0 then
			b = math.max(b, sharePart(c.damageOut) / totals.out)
		end
		if totals.inn >= floor then
			b = math.max(b, sharePart(c.damageIn) / totals.inn)
		end
		if totals.healed >= floor then
			b = math.max(b, sharePart(c.healed) / totals.healed)
		end
		return b
	end
	local team = 0
	for _, c in ipairs(scores) do
		if best(c) >= PR.DROP.partFloor then
			team = team + 1
		end
	end
	return best(con) * team
end

--- The announcement: the finder's own line and effect, everyone else's line (the Discord feed reads the ledger).
function PR.announce(player, piece)
	local label = PR.label(piece)
	local everyone = string.format(PR.MSG.FOUND, player:getName(), label)
	for _, other in ipairs(Game.getPlayers()) do
		if other:getGuid() == player:getGuid() then
			other:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(PR.MSG.FOUND_SELF, label))
			other:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
		else
			other:sendTextMessage(MESSAGE_EVENT_ADVANCE, everyone)
		end
	end
	logger.info("[PhaseRegalia] {}", everyone)
end

--- The ledger's row of a piece about to be given, with its number (the next of this piece in this period): written
--- before the piece exists, so no piece is ever without its row or shares a number (the unique key refuses a second
--- row with the same number, and only this code writes the table, on the one Lua thread). Returns the number, or nil
--- when the row could not be written (logged; then no piece is given).
function PR.recordPiece(player, piece, info)
	local number = PR.nextNumber(piece.name, info.beta)
	local written = db.query(string.format("INSERT INTO `%s` (`found_at`, `player_id`, `player_name`, `piece`, `set_name`, `item_id`, `number`, `team_size`, `full_moon`, `share_pct`, `chance_bp`, `fights_before`, `beta`) VALUES (%d, %d, %s, %s, %s, %d, %d, %d, %d, %d, %d, %d, %d)",
		PR.LEDGER, os.time(), player:getGuid(), db.escapeString(player:getName()), db.escapeString(piece.name), db.escapeString(piece.set), piece.id, number,
		math.max(1, math.min(255, info.team or 1)), info.full and 1 or 0, math.min(65535, math.floor((info.share or 0) * 100 + 0.5)), info.chance or 0, info.fights or 0, info.beta and 1 or 0))
	if not written then
		logger.error("[PhaseRegalia] the ledger did not record {} no. {} for {}: no piece given", piece.name, number, player:getName())
		return nil
	end
	return number
end

--- Takes back the row of a piece that could not be given.
function PR.unrecordPiece(piece, number, beta)
	db.query(string.format("DELETE FROM `%s` WHERE `piece` = %s AND `number` = %d AND `beta` = %d", PR.LEDGER, db.escapeString(piece.name), number, beta and 1 or 0))
end

--- A piece with its finder's line (set before it is put anywhere) into the player's reward container. Returns the item,
--- or nil (logged) when it could not be made or put in.
function PR.givePiece(player, reward, piece, number)
	local item = Game.createItem(piece.id, 1)
	if not item then
		logger.error("[PhaseRegalia] {} (item {}) could not be made", piece.name, piece.id)
		return nil
	end
	item:setCustomAttribute("regalia-finder", player:getName())
	item:setCustomAttribute("regalia-found", os.time())
	item:setCustomAttribute("regalia-number", number)
	-- as the chest adds its own loot (Container:addRewardBossItems): a full reward container never refuses it
	local ret = reward:addItemEx(item, INDEX_WHEREEVER, FLAG_NOLIMIT)
	if ret ~= RETURNVALUE_NOERROR then
		logger.error("[PhaseRegalia] {} could not be put into {}'s reward container ({})", piece.name, player:getName(), tostring(ret))
		return nil
	end
	return item
end

--- After a piece: the announcement, the Hall of Fame's first piece, and an online finder's save on the next tick (the
--- piece and the counter's reset reach the database together; the chest saves an offline one). Each part on its own:
--- one failing stops none of the others.
function PR.afterPiece(player, piece)
	local ok, err = pcall(PR.announce, player, piece)
	if not ok then
		logger.error("[PhaseRegalia] the announcement failed: {}", tostring(err))
	end
	pcall(PR.hallOfFame, player, "regalia:first-piece", "find a piece of the Phase Regalia")
	local guid = player:getGuid()
	if Player(guid) then
		addEvent(function()
			local p = Player(guid)
			if p then
				p:save()
			end
		end, 0)
	end
end

--- Any of the pieces that exist, equally likely (as a Bag You Desire gives any Soul item).
function PR.pickPiece(pieces)
	return pieces[PR.random(#pieces)]
end

--- Staff never roll (a gamemaster in a fight: no piece, no announcement, no ledger row).
local function isStaff(player)
	return player:getGroup():getAccess() or player:getAccountType() >= ACCOUNT_TYPE_GAMEMASTER
end

--- The reward chest's hook (data/scripts/systems/reward_chest.lua, after the Almanac's): Antirra only, a participant
--- whose share of the fight (PR.shareOf) is at least half of the expected one rolls their personal chance; doubled
--- under the fight's full moon; no boosted boss, Bosstiary or event multiplier (this is not a loot line). `player` may
--- be an offline player (the chest saves it). Returns the item, false (rolled, no piece) or nil (no roll).
function PR.onBossReward(monsterType, player, reward, share, team)
	if not monsterType or not player or not reward or monsterType:raceId() ~= PR.BOSS_RACE then
		return nil
	end
	local pieces = PR.droppable()
	if #pieces == 0 then
		return nil -- nothing can drop yet: no round's art approved, or the client check off (R11); the counter waits
	end
	if (tonumber(share) or 0) < PR.DROP.minShare or isStaff(player) then
		return nil
	end
	local kv = player:kv():scoped(PR.KV_SCOPE)
	local fights = PR.fightsWithout(player)
	local full = PR.fightIsFullMoon()
	local chance = PR.chanceFor(fights) * (full and PR.DROP.fullMoon or 1)
	if PR.random(10000) > chance then
		kv:set("fights", fights + 1)
		return false
	end
	local piece = PR.pickPiece(pieces)
	local beta = isBeta(os.time())
	-- the ledger's row first, then the piece; a piece that cannot be given takes its row back. Either way the counter
	-- stays as it was until a piece really is in the container (both failures are logged)
	local number = PR.recordPiece(player, piece, { team = team, full = full, share = share, chance = chance, fights = fights, beta = beta })
	if not number then
		return false
	end
	local item = PR.givePiece(player, reward, piece, number)
	if not item then
		PR.unrecordPiece(piece, number, beta)
		return false
	end
	-- the counter goes back at once, before anything else can fail
	kv:set("fights", 0)
	kv:set("pieces", (tonumber(kv:get("pieces")) or 0) + 1)
	PR.afterPiece(player, piece)
	return item
end
--- Suhayla's answer to "regalia": the player's chance in plain numbers, or that nothing can drop yet (our lines; the
--- owner confirms them).
function PR.suhaylaText(player)
	if #PR.droppable() == 0 then
		return PR.MSG.SUHAYLA_NONE
	end
	local chance = PR.chanceFor(PR.fightsWithout(player))
	if chance >= PR.DROP.cap then
		return string.format(PR.MSG.SUHAYLA_CAP, PR.formatChance(chance), PR.formatChance(chance * PR.DROP.fullMoon))
	end
	return string.format(PR.MSG.SUHAYLA, PR.formatChance(chance), PR.formatChance(chance * PR.DROP.fullMoon), PR.formatChance(PR.DROP.cap))
end

--- The Hall of Fame's subjects (hall_of_fame.lua writes them for the website at startup): the first piece found and the
--- first character attuned to each phase.
function PR.hallOfFameSubjects()
	local list = { { subject = "regalia:first-piece", title = "Phase Regalia: First Piece Found" } }
	for _, set in ipairs({ "zenith", "ascendant", "moonless", "waning", "meridian" }) do
		list[#list + 1] = { subject = "regalia:attuned-" .. set, title = "Phase Regalia: Whole " .. set:sub(1, 1):upper() .. set:sub(2) .. " Set" }
	end
	return list
end

-- ------------------------------------------------------------------------------------------------- texts

-- Our lines (the owner confirms them: deploy/LAUNCH-PLAN.md, Owner to-do)
PR.MSG = {
	ATTUNED = "Moonlight gathers around you. You wear the whole regalia of the %s.",
	FOUND = "Moonlight gathers on the binding circle: %s has found %s.",
	FOUND_SELF = "Moonlight gathers on the binding circle. You have found %s!",
	SUHAYLA = "When Antirra falls, the moonlight sometimes lets go of a piece of the regalia her priests wore. If you do your part of the fight, your chance is %s each time she falls, and %s under the full moon. Every fight without a piece raises it a little, up to %s.",
	SUHAYLA_CAP = "When Antirra falls, the moonlight sometimes lets go of a piece of the regalia her priests wore. Your chance cannot rise any further: %s each time she falls, and %s under the full moon. Do your part of the fight and be patient.",
	-- while no round can drop (R11)
	SUHAYLA_NONE = "The moon still holds fast to the regalia Antirra's priests wore. No piece of it has come loose yet.",
}

PR.buildPieces()
PR.loadSwitches()

-- a reload of this file (pr_reload, a libs reload) made new piece tables: the wearers online read their slots again
for pid in pairs(PR.wearers) do
	local player = Player(pid)
	if player then
		pcall(PR.refresh, player)
	else
		PR.wearers[pid] = nil
	end
end
