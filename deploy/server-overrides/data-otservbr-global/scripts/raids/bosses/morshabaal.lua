-- TibiaOT: Morshabaal's Revenge - the Morshabaal fight and world raid (client 12.85.11485).
--
-- Sources: TibiaWiki (tibia.fandom.com: Morshabaal, Enraged/Furious Morshabaal, Symbol of Pain, Edron Raids,
-- Updates/12.85.11511; tibiawiki.com.br: Morshabaal, Nexus of Pain), tibia.com news "On Slaying Morshabaal"
-- (13 Jan 2022), TibiaQA (strategy from the first kill on Gentebra, raid duration, entrance) and a 2026 video guide.
--
-- Documented and implemented:
-- * Raid: announced at server save ("up to 2 times a year"); a teleport appears in the centre of Edron's stone
--   circle and leads to the Nexus of Pain (below Edron, floor 15). Level 150+. Lasts until Morshabaal is killed
--   or the next server save. Leaving the room means waiting 3 minutes before entering again.
-- * A counter next to its name: 25 seconds green, then 5 seconds red. Damage during the red phase turns it into
--   its next stronger form: Morshabaal -> Enraged Morshabaal -> Furious Morshabaal. The monster changes type in
--   place (Monster:setType): new name on screen, same health, damage done and loot participation.
-- * Damage taken: Morshabaal 95% fire/energy, 100% the rest; Enraged and Furious 50% of everything. The stronger
--   forms reflect more damage. The lower its health, the less damage it takes; on low health it mitigates all
--   physical damage. It retreats at 0-4% health (monster file).
-- * Not hit for 15 seconds: heals completely. No damage for 40 seconds with players in the room: everyone is
--   teleported out and the participation is reset. Not killed 30-35 minutes after players enter: full heal.
-- * Blockers (its target) build a counter up to 20: at 20 they take more damage and its lifesteal heals more.
--   Letting another blocker be the target lowers it.
-- * Symbols of Pain: immortal pillars that reflect damage. Everyone in the room takes about 800 death damage
--   every 2 seconds (TibiaQA). No familiars (staff can still summon for testing); magic walls and rush wood
--   break at once.
-- Values no source publishes are marked "estimate" and kept in CONFIG below.

MorshabaalFight = MorshabaalFight or {}
local F = MorshabaalFight

local CONFIG = {
	arena = { from = Position(33064, 31656, 15), to = Position(33085, 31673, 15) }, -- the Nexus of Pain island
	spawn = Position(33074, 31665, 15),
	arrival = Position(33075, 31671, 15), -- next to the room's own exit teleport (33075,31672 -> 33118,31699,7)
	exit = Position(33118, 31699, 7), -- where that exit teleport leads
	entrance = Position(33118, 31701, 7), -- centre of the stone circle northwest of Edron
	entranceItemId = 1949, -- magic forcefield, like the exit
	entranceActionId = 57910,
	pillarLookItemId = 11427, -- the map marks each Symbol of Pain spot with this crystal spike
	islandGrounds = { 21484, 21485, 21486, 21487 },
	minLevel = 150,
	reentrySeconds = 3 * 60,
	announcement = "Beware mortals! Orshabaal's brother, the infamous Morshabaal is out for revenge and will spread fear for his family once again!",
	raidChancePerServerSave = 2 / 365, -- "up to 2 times a year"
	raidDelayAfterStartup = 5 * 60 * 1000, -- announce after players had time to log in after the save

	greenSeconds = 25,
	redSeconds = 5,
	healWhenNotHitFor = 15,
	kickWhenNoDamageFor = 40,
	attemptMinSeconds = 30 * 60,
	attemptMaxSeconds = 35 * 60,
	roomDamageMin = 700, -- "800 death damage approx. every 2 seconds"
	roomDamageMax = 900,
	roomDamageEvery = 2,

	blockerMax = 20,
	blockerSecondsPerStep = 3, -- estimate ("slowly build up"): 20 after one minute as the target
	blockerFullDamage = 1.3, -- estimate: damage taken from it at 20
	lifesteal = 0.10, -- estimate: share of its melee damage it heals
	lifestealFull = 0.30, -- estimate: the same against a blocker at 20
	symbolReflect = 100, -- estimate (%): "reflect any damage received"
}

-- taken: share of the damage it takes (Tibia's damage modifiers); reflect: estimate (%), rising with each form.
local STAGES = {
	{ name = "Morshabaal", reflect = 20, taken = { default = 1.0, [COMBAT_FIREDAMAGE] = 0.95, [COMBAT_ENERGYDAMAGE] = 0.95 } },
	{ name = "Enraged Morshabaal", reflect = 50, taken = { default = 0.5 } },
	{ name = "Furious Morshabaal", reflect = 150, taken = { default = 0.5 } },
}
local STAGE_OF_TYPE = { ["morshabaal"] = 1, ["enraged morshabaal"] = 2, ["furious morshabaal"] = 3 }

-- "The lower Morshabaal's health is, the less damage it takes"; health bar colours (estimate factors).
local function healthFactor(monster, element)
	local ratio = monster:getHealth() / math.max(1, monster:getMaxHealth())
	if ratio <= 0.08 then -- dark red: also "mitigates all physical damage"
		return element == COMBAT_PHYSICALDAMAGE and 0 or 0.35
	elseif ratio <= 0.30 then -- red: "turns very resistant"
		return 0.5
	elseif ratio <= 0.60 then -- yellow
		return 0.75
	end
	return 1
end

local WALLS = {
	[ITEM_MAGICWALL] = true,
	[ITEM_MAGICWALL_SAFE] = true,
	[ITEM_WILDGROWTH] = true,
	[ITEM_WILDGROWTH_SAFE] = true,
	[10181] = true, -- magic wall
	[10182] = true, -- rush wood
}

F.CONFIG = CONFIG
F.STAGES = STAGES
F.bosses = F.bosses or {} -- [monster id] = fight state
F.leftAt = F.leftAt or {} -- [player guid] = time the player left the room
F.symbolSpots = F.symbolSpots or {}

local zone = Zone("tibiaot.nexus-of-pain")
zone:addArea(CONFIG.arena.from, CONFIG.arena.to)
F.zone = zone -- no familiars: see arenaEvents.beforeEnter
-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4)): a familiar's clock stands while its master is in here
-- (not staff's, whose familiars may come in)
FamiliarTimer.watchRoom(zone, true)

local ICON_COUNTER = "morshabaal-counter"
local ICON_BLOCKER = "morshabaal-blocker"

-- ---------------------------------------------------------------- stage state

local elementCache = {}
local function typeTaken(monster, element)
	local typeName = monster:getType():name()
	local list = elementCache[typeName]
	if not list then
		list = monster:getType():getElementList() or {}
		elementCache[typeName] = list
	end
	return math.max(0.01, (100 - (list[element] or 0)) / 100)
end

local function updateCounterIcon(monster, state)
	local icon = state.phase == "red" and CreatureIconQuests_RedShield or CreatureIconQuests_GreenShield
	monster:setIcon(ICON_COUNTER, CreatureIconCategory_Quests, icon, math.max(0, state.counter))
end

function F.state(monster)
	local id = monster:getId()
	local state = F.bosses[id]
	if not state then
		local now = os.time()
		state = {
			stage = STAGE_OF_TYPE[monster:getType():name():lower()] or 1,
			phase = "green",
			counter = CONFIG.greenSeconds,
			pendingMs = -1000, -- think time not yet counted down (the first second shows the full 25)
			lastDamage = now,
			damagedSinceHeal = false,
			blockers = {}, -- [player id] = { stacks, progress }
			shownTo = {}, -- [player id] = stage the player's client last received
		}
		F.bosses[id] = state
		updateCounterIcon(monster, state)
	end
	return state
end

-- Whether `position` is on the player's screen (the client shows 8 squares left, 9 right, 6 up, 7 down).
local function onScreen(player, position)
	local from = player:getPosition()
	return from.z == position.z and position.x >= from.x - 8 and position.x <= from.x + 9 and position.y >= from.y - 6 and position.y <= from.y + 7
end

-- A client learns a creature's name only when the creature is first sent to it (Monster:setName() changes it
-- on the server alone). Monster:setType() switches to the form's monster type - name, elements, attacks and
-- voices - and re-sends the creature to everyone who can see it. The monster id stays the same, so health,
-- damage done (experience), loot participation and this state carry over.
local function showForm(monster, state)
	monster:setType(STAGES[state.stage].name)
	local position = monster:getPosition()
	for _, spectator in ipairs(Game.getSpectators(position, false, true)) do
		if onScreen(spectator, position) then
			state.shownTo[spectator:getId()] = state.stage
		end
	end
	updateCounterIcon(monster, state)
end

-- Players who saw an earlier form while off screen during the change still have the old name: re-send it.
local function refreshViewers(monster, state)
	local position = monster:getPosition()
	local stale = false
	for _, spectator in ipairs(Game.getSpectators(position, false, true)) do
		if onScreen(spectator, position) then
			local id = spectator:getId()
			local shown = state.shownTo[id]
			if not shown then
				state.shownTo[id] = state.stage -- first sight: the client received the current name with it
			elseif shown ~= state.stage then
				stale = true
			end
		end
	end
	if stale then
		showForm(monster, state)
	end
end

function F.setStage(monster, state, stage)
	state.stage = stage
	state.phase = "green"
	state.counter = CONFIG.greenSeconds
	local monsterId = monster:getId()
	-- next dispatcher cycle: after the hit that caused it has been applied
	addEvent(function()
		local boss = Monster(monsterId)
		if boss and not boss:isRemoved() and boss:getHealth() > 0 and F.bosses[monsterId] == state then
			showForm(boss, state)
			boss:getPosition():sendMagicEffect(CONST_ME_MORTAREA)
		end
	end, 0)
end

function F.forgetBoss(id)
	local state = F.bosses[id]
	if not state then
		return
	end
	for playerId in pairs(state.blockers) do
		local player = Player(playerId)
		if player then
			player:removeIcon(ICON_BLOCKER)
		end
	end
	F.bosses[id] = nil
end

local function damageTakenFactor(monster, state, element)
	if element == COMBAT_NONE or element == COMBAT_HEALING then
		return 1
	end
	local taken = STAGES[state.stage].taken
	local wanted = taken[element] or taken.default
	return wanted / typeTaken(monster, element) * healthFactor(monster, element)
end

local function reflectLater(sourceId, targetId, element, amount)
	if amount <= 0 then
		return
	end
	if element == COMBAT_NONE or element == COMBAT_HEALING then
		element = COMBAT_PHYSICALDAMAGE
	end
	-- next dispatcher cycle, outside the hit being processed
	addEvent(function()
		local source, target = Creature(sourceId), Creature(targetId)
		if source and target and not target:isRemoved() then
			doTargetCombatHealth(source, target, element, -amount, -amount, CONST_ME_NONE, ORIGIN_NONE)
		end
	end, 0)
end

local function tickBlockers(monster, state)
	local target = monster:getTarget()
	local targetId = target and target:isPlayer() and target:getId() or nil
	if targetId and not state.blockers[targetId] then
		state.blockers[targetId] = { stacks = 0, progress = 0 }
	end
	for playerId, blocker in pairs(state.blockers) do
		local player = Player(playerId)
		if not player then
			state.blockers[playerId] = nil
		else
			blocker.progress = blocker.progress + 1
			if blocker.progress >= CONFIG.blockerSecondsPerStep then
				blocker.progress = 0
				if playerId == targetId then
					blocker.stacks = math.min(CONFIG.blockerMax, blocker.stacks + 1)
				else
					blocker.stacks = math.max(0, blocker.stacks - 1)
				end
			end
			if blocker.stacks > 0 then
				player:setIcon(ICON_BLOCKER, CreatureIconCategory_Modifications, CreatureIconModifications_HigherDamageReceived, blocker.stacks)
			else
				player:removeIcon(ICON_BLOCKER)
				if playerId ~= targetId then
					state.blockers[playerId] = nil
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- boss events

local bossThink = CreatureEvent("MorshabaalThink")

function bossThink.onThink(creature, interval)
	local monster = creature and creature:getMonster()
	if not monster then
		return true
	end
	local state = F.state(monster)
	local now = os.time()

	-- Counted in think time (this event runs every second) rather than wall-clock seconds, so the counter
	-- shows every number; it pauses while no player is near, when the monster stops thinking.
	state.pendingMs = state.pendingMs + (interval or 1000)
	local steps = 0
	while state.pendingMs >= 1000 do
		state.pendingMs = state.pendingMs - 1000
		steps = steps + 1
		state.counter = state.counter - 1
		if state.counter <= 0 then
			if state.phase == "green" then
				state.phase, state.counter = "red", CONFIG.redSeconds
			else
				state.phase, state.counter = "green", CONFIG.greenSeconds
			end
		end
		tickBlockers(monster, state)
	end
	if steps > 0 then
		updateCounterIcon(monster, state)
	end
	refreshViewers(monster, state)

	for _, target in ipairs(monster:getTargetList()) do
		if target:isPlayer() then
			target:registerEvent("MorshabaalPlayerHealth") -- no-op when already registered
		end
	end

	if state.damagedSinceHeal and now - state.lastDamage >= CONFIG.healWhenNotHitFor then
		state.damagedSinceHeal = false
		local missing = monster:getMaxHealth() - monster:getHealth()
		if missing > 0 then
			monster:addHealth(missing)
			monster:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		end
	end
	return true
end

bossThink:register()

local bossHealth = CreatureEvent("MorshabaalHealthChange")

function bossHealth.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	local monster = creature and creature:getMonster()
	if not monster or primaryType == COMBAT_HEALING then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local primary, secondary = math.abs(primaryDamage), math.abs(secondaryDamage)
	if primary + secondary <= 0 then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end

	local state = F.state(monster)
	local now = os.time()
	state.lastDamage = now
	state.damagedSinceHeal = true
	if monster:getId() == F.raidBossId then
		F.lastArenaDamage = now
	end

	-- Damage Reflection (a boss's reflection is not capped like a player's)
	if attacker and attacker:getId() ~= monster:getId() then
		reflectLater(monster:getId(), attacker:getId(), primaryType, math.floor((primary + secondary) * STAGES[state.stage].reflect / 100))
	end

	local wasRed = state.phase == "red"
	primary = math.floor(primary * damageTakenFactor(monster, state, primaryType))
	secondary = math.floor(secondary * damageTakenFactor(monster, state, secondaryType))

	-- hit during the red counter: next stronger form
	if wasRed and state.stage < #STAGES then
		F.setStage(monster, state, state.stage + 1)
	end
	return primary, primaryType, secondary, secondaryType
end

bossHealth:register()

local bossDeath = CreatureEvent("MorshabaalDeath")

function bossDeath.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	local id = creature:getId()
	F.forgetBoss(id)
	if id == F.raidBossId then
		F.raidBossId = nil -- dying: finish() must not remove it or its reward (the loot is handed out after this)
		F.finish("killed")
	end
	return true
end

bossDeath:register()

-- Blockers at 20 take more damage; its melee heals it (more against a blocker at 20).
local playerHealth = CreatureEvent("MorshabaalPlayerHealth")

function playerHealth.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if not attacker or primaryType == COMBAT_HEALING then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local state = F.bosses[attacker:getId()]
	if not state then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local blocker = state.blockers[creature:getId()]
	local full = blocker and blocker.stacks >= CONFIG.blockerMax
	local primary, secondary = math.abs(primaryDamage), math.abs(secondaryDamage)
	if full then
		primary = math.floor(primary * CONFIG.blockerFullDamage)
		secondary = math.floor(secondary * CONFIG.blockerFullDamage)
	end
	if origin == ORIGIN_MELEE then
		local heal = math.floor((primary + secondary) * (full and CONFIG.lifestealFull or CONFIG.lifesteal))
		if heal > 0 then
			attacker:addHealth(heal)
		end
	end
	return primary, primaryType, secondary, secondaryType
end

playerHealth:register()

-- Symbol of Pain: takes no damage and reflects it.
local symbolHealth = CreatureEvent("SymbolOfPainHealthChange")

function symbolHealth.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if primaryType ~= COMBAT_HEALING and attacker and attacker:getId() ~= creature:getId() then
		local total = math.abs(primaryDamage) + math.abs(secondaryDamage)
		reflectLater(creature:getId(), attacker:getId(), primaryType, math.floor(total * CONFIG.symbolReflect / 100))
	end
	return 0, primaryType, 0, secondaryType
end

symbolHealth:register()

-- ---------------------------------------------------------------- arena

local function arenaPlayers()
	local players = {}
	for _, player in ipairs(zone:getPlayers()) do
		if not player:hasGroupFlag(IgnoredByMonsters) then
			table.insert(players, player)
		end
	end
	return players
end

function F.spawnSymbols()
	if #F.symbolSpots == 0 then
		for x = CONFIG.arena.from.x, CONFIG.arena.to.x do
			for y = CONFIG.arena.from.y, CONFIG.arena.to.y do
				local position = Position(x, y, CONFIG.arena.from.z)
				local tile = Tile(position)
				local marker = tile and tile:getItemById(CONFIG.pillarLookItemId)
				if marker then
					marker:remove()
					table.insert(F.symbolSpots, position)
				end
			end
		end
	end

	local created = 0
	for _, position in ipairs(F.symbolSpots) do
		local present = false
		local tile = Tile(position)
		for _, creature in ipairs(tile and tile:getCreatures() or {}) do
			if creature:getName() == "Symbol of Pain" then
				present = true
				break
			end
		end
		if not present and Game.createMonster("Symbol of Pain", position, false, true) then
			created = created + 1
		end
	end
	return created
end

local function removeEntrance()
	local tile = Tile(CONFIG.entrance)
	local teleport = tile and tile:getItemById(CONFIG.entranceItemId)
	if teleport and teleport:getActionId() == CONFIG.entranceActionId then
		teleport:remove()
	end
end

local function createEntrance()
	local tile = Tile(CONFIG.entrance)
	local teleport = tile and tile:getItemById(CONFIG.entranceItemId)
	if not teleport then
		teleport = Game.createItem(CONFIG.entranceItemId, 1, CONFIG.entrance)
	end
	if teleport then
		teleport:setAttribute(ITEM_ATTRIBUTE_ACTIONID, CONFIG.entranceActionId)
		CONFIG.entrance:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end
	return false
end

function F.isRunning()
	return F.raidBossId ~= nil and Monster(F.raidBossId) ~= nil
end

function F.start()
	if F.isRunning() then
		return false
	end
	F.spawnSymbols()
	local boss = Game.createMonster("Morshabaal", CONFIG.spawn, false, true)
	if not boss then
		logger.error("[Morshabaal] could not create Morshabaal at {}", CONFIG.spawn:toString())
		return false
	end
	F.raidBossId = boss:getId()
	F.attempt = nil
	if not createEntrance() then
		logger.error("[Morshabaal] could not create the entrance teleport at {}", CONFIG.entrance:toString())
	end
	Game.broadcastMessage(CONFIG.announcement, MESSAGE_EVENT_ADVANCE)

	-- ends at the next server save (the server normally shuts down then anyway)
	if F.endEvent then
		stopEvent(F.endEvent)
	end
	local untilSave = GetNextOccurrence(configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME)) - os.time()
	F.endEvent = addEvent(function()
		F.endEvent = nil
		F.finish("server save")
	end, math.max(60, untilSave) * 1000)
	logger.info("[Morshabaal] Morshabaal's Revenge started (ends in {} minutes unless killed)", math.floor(untilSave / 60))
	return true
end

function F.finish(reason)
	if F.endEvent then
		stopEvent(F.endEvent)
		F.endEvent = nil
	end
	local boss = F.raidBossId and Monster(F.raidBossId)
	F.raidBossId = nil
	F.attempt = nil
	if boss then
		F.forgetBoss(boss:getId())
		boss:setReward(false)
		boss:remove()
	end
	removeEntrance()
	local raid = Raid.registry["Morshabaal"]
	if raid then
		raid:reset()
	end
	logger.info("[Morshabaal] Morshabaal's Revenge ended ({})", reason or "stopped")
end

local function kickAndReset()
	for _, player in ipairs(zone:getPlayers()) do
		player:teleportTo(CONFIG.exit)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Morshabaal took no damage for 40 seconds. Everyone has been teleported out of the Nexus of Pain and the fight has been reset.")
	end
	CONFIG.exit:sendMagicEffect(CONST_ME_TELEPORT)

	-- a fresh Morshabaal: resets the loot participation, form and health
	local old = F.raidBossId and Monster(F.raidBossId)
	if old then
		F.forgetBoss(old:getId())
		old:setReward(false)
		old:remove()
	end
	local boss = Game.createMonster("Morshabaal", CONFIG.spawn, false, true)
	F.raidBossId = boss and boss:getId() or nil
	F.attempt = nil
	if not boss then
		logger.error("[Morshabaal] could not recreate Morshabaal after the 40-second reset")
		F.finish("reset failed")
	end
end

local arenaTick = GlobalEvent("MorshabaalArenaTick")

function arenaTick.onThink(interval)
	for id in pairs(F.bosses) do
		if not Monster(id) then
			F.forgetBoss(id) -- removed without dying (GM command, reset)
		end
	end

	local boss = F.raidBossId and Monster(F.raidBossId)
	if not boss then
		return true
	end
	local players = arenaPlayers()
	if #players == 0 then
		F.attempt = nil
		return true
	end

	local now = os.time()
	if not F.attempt then
		F.attempt = { deadline = now + math.random(CONFIG.attemptMinSeconds, CONFIG.attemptMaxSeconds), nextRoomDamage = now }
		F.lastArenaDamage = now
	end

	if now >= F.attempt.nextRoomDamage then
		F.attempt.nextRoomDamage = now + CONFIG.roomDamageEvery
		for _, player in ipairs(players) do
			doTargetCombatHealth(0, player, COMBAT_DEATHDAMAGE, -CONFIG.roomDamageMin, -CONFIG.roomDamageMax, CONST_ME_SMALLCLOUDS, ORIGIN_NONE)
		end
	end

	if now - (F.lastArenaDamage or now) >= CONFIG.kickWhenNoDamageFor then
		kickAndReset()
		return true
	end

	if now >= F.attempt.deadline then
		F.attempt.deadline = now + math.random(CONFIG.attemptMinSeconds, CONFIG.attemptMaxSeconds)
		local missing = boss:getMaxHealth() - boss:getHealth()
		if missing > 0 then
			boss:addHealth(missing)
			boss:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		end
	end
	return true
end

arenaTick:interval(1000)
arenaTick:register()

local arenaEvents = ZoneEvent(zone)

-- No familiars or other player summons in the room (Canary's Zone:blockFamiliars() would also refuse a god's
-- /s, which creates the monster as the god's summon). Staff may summon there for testing.
function arenaEvents.beforeEnter(_zone, creature)
	local monster = creature:getMonster()
	local master = monster and monster:getMaster()
	local owner = master and master:getPlayer()
	if owner then
		return owner:getGroup():getAccess()
	end
	return true
end

function arenaEvents.afterLeave(_zone, creature)
	local player = creature:getPlayer()
	if not player then
		return
	end
	F.leftAt[player:getGuid()] = os.time()
	player:removeIcon(ICON_BLOCKER)
	for _, state in pairs(F.bosses) do
		state.blockers[player:getId()] = nil
	end
end

arenaEvents:register()

-- Moves a player on the next dispatcher cycle: someone can also arrive on the entrance by teleport (GM
-- command, another teleport), and the engine refuses a teleport started while another is being processed.
local function movePlayer(player, destination)
	local playerId = player:getId()
	addEvent(function()
		local target = Player(playerId)
		if target and target:teleportTo(destination) then
			destination:sendMagicEffect(CONST_ME_TELEPORT)
		end
	end, 0)
end

-- Entrance teleport: level 150 and the 3-minute wait after leaving the room.
local entrance = MoveEvent()

function entrance.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	-- refused players step back where they came from, or next to the circle if they were teleported onto it
	local walkedIn = fromPosition and fromPosition.z == position.z and math.max(math.abs(fromPosition.x - position.x), math.abs(fromPosition.y - position.y)) == 1
	local back = walkedIn and fromPosition or CONFIG.exit
	local isStaff = player:getGroup():getAccess()

	if not F.isRunning() then
		movePlayer(player, back)
		return true
	end
	if player:getLevel() < CONFIG.minLevel and not isStaff then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You need at least level %d to enter the Nexus of Pain.", CONFIG.minLevel))
		movePlayer(player, back)
		return true
	end
	local left = F.leftAt[player:getGuid()]
	if left and os.time() - left < CONFIG.reentrySeconds and not isStaff then
		local wait = CONFIG.reentrySeconds - (os.time() - left)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You have to wait %d:%02d minutes before you can enter the Nexus of Pain again.", math.floor(wait / 60), wait % 60))
		movePlayer(player, back)
		return true
	end

	position:sendMagicEffect(CONST_ME_TELEPORT)
	movePlayer(player, CONFIG.arrival)
	return true
end

entrance:type("stepin")
entrance:aid(CONFIG.entranceActionId)
entrance:register()

-- Magic walls and rush wood break at once in the room.
local wallBreaker = MoveEvent()

function wallBreaker.onAddItem(moveitem, tileitem, position)
	if not moveitem or not WALLS[moveitem:getId()] or not zone:isInZone(position) then
		return true
	end
	addEvent(function(pos, itemId)
		local tile = Tile(pos)
		local wall = tile and tile:getItemById(itemId)
		if wall then
			wall:remove()
			pos:sendMagicEffect(CONST_ME_POFF)
		end
	end, 0, position, moveitem:getId())
	return true
end

wallBreaker:type("additem")
for _, groundId in ipairs(CONFIG.islandGrounds) do
	wallBreaker:id(groundId)
end
wallBreaker:register()

-- The raid: "/raid Morshabaal" starts it; otherwise rolled once per server save.
local raid = Raid("Morshabaal", {
	zone = zone,
	minActivePlayers = 0,
})
raid:addStage({
	start = function()
		if not F.start() then
			addEvent(function()
				raid:reset()
			end, 0)
		end
	end,
})
raid:register()

local startup = GlobalEvent("MorshabaalStartup")

function startup.onStartup()
	local pillars = F.spawnSymbols()
	logger.info("[Morshabaal] Nexus of Pain ready ({} Symbols of Pain)", pillars)

	local store = kv.scoped("tibiaot-morshabaal")
	local today = os.date("%Y%m%d")
	if store:get("last-roll") ~= today then
		store:set("last-roll", today)
		if math.random(1, 100000) <= math.floor(CONFIG.raidChancePerServerSave * 100000) then
			addEvent(function()
				raid:tryStart(true)
			end, CONFIG.raidDelayAfterStartup)
		end
	end
	return true
end

startup:register()
