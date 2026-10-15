-- The Helper's engine (D33, D43, D46, D47). Every action is one a player could do with a hotkey: say a spell, use an
-- item on yourself or on a monster, put on a ring, use a stack of coins in an open backpack, attack a monster. It
-- never walks (the server walks a character to anything out of reach, so tools and weapons are only used on things
-- next to the player), never aims at players, NPCs or summons, and never says anything but a listed spell.
-- Rules (D46): in an arena (a PvP zone, told by the server) the whole Helper waits; in a protection zone there is no
-- attacking and no haste; 5 minutes away from keyboard and mouse stop attacking, haste, gold and skinning, 15 minutes
-- stop everything but training (and eating while training); a GM team check pauses attacking until the player is
-- back. Timing (D47): each kind of action waits for its own server cooldown (a healing spell and a potion may go in
-- the same second, as with hotkeys); after a refusal that action waits 2 seconds.

local TICK = 100
local REFUSAL_WAIT = 2000
-- until the server's cooldown arrives, an action of the same kind waits this long (never faster than the game)
local FALLBACK = { heal = 1100, potion = 1100, attack = 2100, support = 2100, use = 1000, target = 600, ring = 2000, amulet = 2000 }
local GROUP_CHANNEL = { [1] = "attack", [2] = "heal", [3] = "support" }
local ZONE_OPCODE = 101 -- the server's note (data/scripts/eventcallbacks/player/tibiaot_helper_zone.lua)

-- test hooks: run.ps1 suites shorten these (setAwayLimits); players always have 5 and 15 minutes
awayAttackMillis, awayAllMillis = 5 * 60 * 1000, 15 * 60 * 1000
debugLog = false -- tests: log every action as "[helpers] ..."

local tickEvent
paused = false
inPvpZone = false
local teamCheckAt
local idleWarnedAt
local channelUntil = {}
local spellUntil, groupUntil, slotWait = {}, {}, {}
local lastSent
local pending = {} -- spells and runes sent that the server has not answered yet, oldest first (see onTextMessage)
local ourTarget, targetLostAt, cancelledAt
local serverLostAt -- (B2) the server's "Target lost." (the attacked monster left its view): no pause after it
local attackedIds = {} -- monsters the player attacked (by hand or by the Helper)
local watchedTarget, watchedPos -- the monster being attacked, for its corpse
local killSpots = {} -- "x,y,z" -> until when its corpse may be skinned (monsters the player was attacking)
local foodWait, goldWait = 0, 0
local enteredAt -- when the character entered the game
training = { active = false, want = false, weapon = 0, retryAt = 0, tries = 0, status = "" }

local function now()
	return g_clock.millis()
end

local function note(text)
	if debugLog then
		g_logger.warning("[helpers] " .. text)
	end
end

local function posKey(pos)
	return pos.x .. "," .. pos.y .. "," .. pos.z
end

local function free(channel, at)
	return (channelUntil[channel] or 0) <= at
end

local function send(channel, slotKey, label, fn)
	fn()
	local at = now()
	channelUntil[channel] = at + (FALLBACK[channel] or 1000)
	lastSent = { channel = channel, slot = slotKey, at = at, spell = channel == "heal" or channel == "attack" or channel == "support" }
	if lastSent.spell then
		pending[#pending + 1] = lastSent
	end
	note(label)
end

-- ------------------------------------------------------------------------------------------- who can use what
local function vocationFits(list, player)
	return not list or #list == 0 or table.contains(list, player:getVocation())
end

-- a listed spell the character may cast now (level, vocation, mana, its own and its group's cooldown)
local function castable(words, kind, player, at)
	local spell = HelperData.spells[words]
	if not spell or spell.kind ~= kind then
		return nil
	end
	if spell.level > player:getLevel() or spell.mana > player:getMana() or not vocationFits(spell.vocations, player) then
		return nil
	end
	if spell.learn and not (knownSpells and knownSpells[spell.id]) then
		return nil
	end
	if spell.id and (spellUntil[spell.id] or 0) > at then
		return nil
	end
	return spell
end

local function potionReady(id, list, player)
	local potion = list[id]
	return potion and player:getLevel() >= potion.level and vocationFits(potion.vocations, player) and player:getInventoryCount(id, 0) > 0
end

-- a healing or cure rune the character can use on itself now (level, magic level, vocation, one carried)
local function runeReady(id, player)
	local rune = HelperData.healRunes[id] or HelperData.cureRunes[id]
	return rune and player:getLevel() >= rune.level and player:getMagicLevel() >= rune.magicLevel and vocationFits(rune.vocations, player) and player:getInventoryCount(id, 0) > 0
end

local function useOnSelf(id, player)
	g_game.useInventoryItemWith(id, player, -1)
end

local function percentOf(value, max)
	return max > 0 and value * 100 / max or 100
end

-- ------------------------------------------------------------------------------------------- healing and supplies
local function healing(player, at)
	local health = percentOf(player:getHealth(), player:getMaxHealth())
	local spellDone, potionDone = false, false
	for i, slot in ipairs(settings.heal) do
		local key = "heal" .. i
		if slot.on and health < slot.percent and (slotWait[key] or 0) <= at then
			if slot.kind == "spell" and not spellDone and free("heal", at) then
				if castable(slot.value, "heal", player, at) then
					send("heal", key, slot.value, function()
						g_game.talk(slot.value)
					end)
					spellDone = true
				end
			elseif slot.kind == "item" and HelperData.healRunes[slot.value] then
				-- a healing rune: the healing spells' cooldown, like a spell
				if not spellDone and free("heal", at) and runeReady(slot.value, player) then
					send("heal", key, tostring(slot.value), function()
						useOnSelf(slot.value, player)
					end)
					spellDone = true
				end
			elseif slot.kind == "item" and not potionDone and free("potion", at) then
				if potionReady(slot.value, HelperData.healthPotions, player) then
					send("potion", key, tostring(slot.value), function()
						g_game.useInventoryItemWith(slot.value, player, -1)
					end)
					potionDone = true
				end
			end
		end
	end
	return potionDone
end

local function manaPotions(player, at)
	if not free("potion", at) then
		return
	end
	local mana = percentOf(player:getMana(), player:getMaxMana())
	for i, slot in ipairs(settings.mana) do
		local key = "mana" .. i
		if slot.on and mana < slot.percent and (slotWait[key] or 0) <= at and potionReady(slot.value, HelperData.manaPotions, player) then
			send("potion", key, tostring(slot.value), function()
				g_game.useInventoryItemWith(slot.value, player, -1)
			end)
			return
		end
	end
end

local function haste(player, at)
	local h = settings.haste
	if h.on and not player:hasState(PlayerStates.Haste) and free("support", at) and (slotWait.haste or 0) <= at and castable(h.words, "haste", player, at) then
		send("support", "haste", h.words, function()
			g_game.talk(h.words)
		end)
	end
end

local function ring(player, at)
	local r = settings.ring
	if r.on and free("ring", at) and not player:getInventoryItem(InventorySlotFinger) and player:getInventoryCount(r.itemId, 0) > 0 then
		send("ring", "ring", "ring " .. r.itemId, function()
			g_game.equipItemId(r.itemId, 0)
		end)
	end
end

-- an amulet put back on when the neck slot is empty (D48; like the ring, the id carried in a backpack)
local function amulet(player, at)
	local a = settings.amulet
	if a.on and free("amulet", at) and not player:getInventoryItem(InventorySlotNeck) and player:getInventoryCount(a.itemId, 0) > 0 then
		send("amulet", "amulet", "amulet " .. a.itemId, function()
			g_game.equipItemId(a.itemId, 0)
		end)
	end
end

-- cures (D48): a condition the client shows is taken away by the chosen spell; healing goes first (a healing spell
-- takes paralysis away too)
local CURE_STATE = { paralysis = "Paralyze", poison = "Poison", fire = "Burn", energy = "Energy", bleeding = "Bleeding", curse = "Cursed" }
local function cures(player, at)
	if not free("heal", at) then
		return
	end
	for _, key in ipairs(CURE_KEYS) do
		local c = settings.cures[key]
		local slotKey = "cure" .. key
		if c.on and player:hasState(PlayerStates[CURE_STATE[key]]) and (slotWait[slotKey] or 0) <= at then
			if c.kind == "spell" then
				local spell = castable(c.value, key == "paralysis" and "heal" or "cure", player, at)
				if spell and spell.cures == key then
					send("heal", slotKey, c.value, function()
						g_game.talk(c.value)
					end)
					return
				end
			elseif c.kind == "item" and runeReady(c.value, player) then
				-- (a cure or healing rune on the character itself: the healing spells' cooldown)
				send("heal", slotKey, tostring(c.value), function()
					useOnSelf(c.value, player)
				end)
				return
			end
		end
	end
end

-- magic shield kept up (D48), like haste: outside protection zones, while the player is at the keyboard
local function shield(player, at)
	local s = settings.shield
	local shielded = player:hasState(PlayerStates.ManaShield) or player:hasState(PlayerStates.NewManaShield)
	if s.on and not shielded and free("support", at) and (slotWait.shield or 0) <= at and castable(s.words, "shield", player, at) then
		send("support", "shield", s.words, function()
			g_game.talk(s.words)
		end)
	end
end

-- mana training (D48): a light or healing spell while mana is above the set percent, to train magic level. Only out
-- of fights, so a healing spell used for it never holds back a heal; nothing is made (no runes)
local function manaTraining(player, at)
	local m = settings.manaTraining
	if not m.on or player:hasState(PlayerStates.Swords) or player:hasState(PlayerStates.RedSwords) then
		return
	end
	local spell = HelperData.spells[m.words]
	local channel = spell and (spell.kind == "heal" and "heal" or "support")
	if not channel or not free(channel, at) or (slotWait.manaTraining or 0) > at then
		return
	end
	if percentOf(player:getMana(), player:getMaxMana()) < m.percent or not castable(m.words, spell.kind, player, at) then
		return
	end
	send(channel, "manaTraining", m.words, function()
		g_game.talk(m.words)
	end)
end

-- ------------------------------------------------------------------------------------------- alerts (D48 round 4)
-- they only tell, they never act: the window shows them (onLowSupplies, onPlayerAlarm, alertTeamCheck)
local SUPPLY_EVERY, ALARM_EVERY = 2000, 500
local nextSupplyCheck, nextAlarmCheck, lastSupplyText = 0, 0, nil
local seenPlayers = {}

local function supplyName(id)
	local entry = HelperData.healthPotions[id] or HelperData.manaPotions[id] or HelperData.runes[id] or HelperData.healRunes[id] or HelperData.cureRunes[id] or HelperData.rings[id] or HelperData.amulets[id]
	return entry and entry.name or HelperData.foodNames[id] or tostring(id)
end

-- what runs low: potions and runes the Helper uses below the set number, a ring or amulet with none left to put on
-- next, no food it eats
function lowSupplyList(player)
	local alerts = settings.alerts
	local list = {}
	if not alerts.lowSupply then
		return list
	end
	local seen = {}
	local function watch(id, below)
		if id and id > 0 and not seen[id] then
			seen[id] = true
			local count = player:getInventoryCount(id, 0)
			if count < below then
				table.insert(list, { id = id, name = supplyName(id), count = count })
			end
		end
	end
	for _, slot in ipairs(settings.heal) do
		if slot.on and slot.kind == "item" then
			watch(slot.value, alerts.lowCount)
		end
	end
	for _, slot in ipairs(settings.mana) do
		if slot.on then
			watch(slot.value, alerts.lowCount)
		end
	end
	if settings.caster.on then
		for _, slot in ipairs(settings.caster.slots) do
			if slot.on and slot.kind == "item" then
				watch(slot.value, alerts.lowCount)
			end
		end
	end
	for _, key in ipairs(CURE_KEYS) do
		local cure = settings.cures[key]
		if cure.on and cure.kind == "item" then
			watch(cure.value, alerts.lowCount)
		end
	end
	if settings.ring.on then
		watch(settings.ring.itemId, 1)
	end
	if settings.amulet.on then
		watch(settings.amulet.itemId, 1)
	end
	if settings.food.on and not nextFood(player) then
		table.insert(list, { id = 0, name = "Food", count = 0 })
	end
	return list
end

local function supplyCheck(player, at)
	if at < nextSupplyCheck then
		return
	end
	nextSupplyCheck = at + SUPPLY_EVERY
	local list = lowSupplyList(player)
	local parts = {}
	for _, entry in ipairs(list) do
		table.insert(parts, entry.name .. " " .. entry.count)
	end
	local text = table.concat(parts, ", ")
	if text ~= lastSupplyText then
		lastSupplyText = text
		if onLowSupplies then
			onLowSupplies(list)
		end
	end
end

-- a player who comes on screen (not the character, not its party, not its guild)
local PARTY_SHIELDS = { [ShieldBlue] = true, [ShieldYellow] = true, [ShieldBlueSharedExp] = true, [ShieldYellowSharedExp] = true, [ShieldBlueNoSharedExpBlink] = true, [ShieldYellowNoSharedExpBlink] = true, [ShieldBlueNoSharedExp] = true, [ShieldYellowNoSharedExp] = true }
local alarmWatching = false
local function playerAlarm(player, at)
	if not settings.alerts.playerAlarm then
		seenPlayers, alarmWatching = {}, false
		return
	end
	if at < nextAlarmCheck then
		return
	end
	nextAlarmCheck = at + ALARM_EVERY
	local now = {}
	for _, creature in ipairs(g_map.getSpectators(player:getPosition(), false)) do
		if creature:isPlayer() and not creature:isLocalPlayer() and not PARTY_SHIELDS[creature:getShield()] and creature:getEmblem() ~= EmblemGreen and creature:getEmblem() ~= EmblemMember then
			now[creature:getId()] = creature:getName()
			-- (players already on screen when the alarm is turned on do not ring it)
			if alarmWatching and not seenPlayers[creature:getId()] and onPlayerAlarm then
				onPlayerAlarm(creature:getName())
			end
		end
	end
	seenPlayers, alarmWatching = now, true
end

-- the food the Helper eats next: the one the player chose while it is carried, else the first carried in the server's
-- order (nil when the character carries none of them)
function nextFood(player)
	local chosen = settings and settings.food.itemId or 0
	if chosen > 0 and player:getInventoryCount(chosen, 0) > 0 then
		return chosen
	end
	for _, id in ipairs(HelperData.foods) do
		if player:getInventoryCount(id, 0) > 0 then
			return id
		end
	end
	return nil
end

-- hungry = no food time left (the client's Hungry icon; PlayerStates.Hungry is an old alias of Lesser Hex)
local function food(player, at)
	if not settings.food.on or at < foodWait or (slotWait.food or 0) > at or not free("use", at) or player:getRegenerationTime() ~= 0 then
		return
	end
	local id = nextFood(player)
	if id then
		send("use", "food", "eat " .. id, function()
			g_game.useInventoryItem(id)
		end)
		foodWait = at + 3000 -- the server's new food time arrives meanwhile
	end
end

-- where each open container came from: OTClient does not say, so the item the player opened (or used) is noted when
-- the server opens a container right after. Coins are changed only in containers opened from the character's
-- equipment or from another such container: never in a corpse, a depot, the Store inbox or anything on the floor.
-- The answer is kept on the container itself: a bag opened in the same window takes the old container's number, and
-- OTClient closes the old one only after the bag opened.
local pendingOpen
local realOpen, realUse, realUseById, realToggleById

-- decided when the player opens it, while the container it is in is still open
local function fromCarried(pos)
	if not pos or pos.x ~= 65535 then
		return false
	end
	if pos.y < 64 then
		return pos.y >= InventorySlotFirst and pos.y <= InventorySlotLast
	end
	local container = g_game.getContainer(pos.y - 64)
	return container ~= nil and container.lunarisCarried == true
end

local function noteOpen(thing)
	if thing and thing.isItem and thing:isItem() then
		pendingOpen = { carried = fromCarried(thing:getPosition()), at = g_clock.millis() }
	end
end

-- a hotkey or the action bar opens a backpack by its item id: the server looks for it on the character only
local function noteOpenById(id)
	id = tonumber(id)
	local item = id and id > 0 and Item.create(id)
	if item and item:isContainer() then
		pendingOpen = { carried = true, at = g_clock.millis() }
	end
end

-- (at login the server opens again the containers the character had open when it left: only its own carried ones)
local function onContainerOpen(container)
	local at = g_clock.millis()
	if pendingOpen and at - pendingOpen.at < 3000 then
		container.lunarisCarried = pendingOpen.carried
	else
		container.lunarisCarried = not g_game.isOnline() or (enteredAt ~= nil and at - enteredAt < 5000)
	end
	pendingOpen = nil
end

local function carried(container)
	return container.lunarisCarried == true
end

-- only a stack of exactly 100 is used: change_gold.lua changes any smaller platinum stack (and every crystal coin)
-- back down into 100 smaller coins
local function gold(player, at)
	if not settings.gold.on or at < goldWait or (slotWait.gold or 0) > at or not free("use", at) then
		return
	end
	local coins = HelperData.gold
	for _, container in pairs(g_game.getContainers()) do
		if carried(container) then
			for _, item in ipairs(container:getItems()) do
				local id = item:getId()
				if (id == coins.gold or id == coins.platinum) and item:getCount() == 100 then
					send("use", "gold", "change " .. id, function()
						-- coins are "use with" items in 15.11 (a plain use is refused): the stack is used on itself, as a
						-- player does with "Use with" and a click on the coins
						if item:isMultiUse() then
							g_game.useWith(item, item)
						else
							g_game.use(item)
						end
					end)
					goldWait = at + 1200
					return
				end
			end
		end
	end
end

-- the corpse of a monster the player was attacking, next to the player and on top of its square
local TOOLS = { { key = "skin", id = 5908 }, { key = "stake", id = 5942 } }
local function skinning(player, at)
	if not free("use", at) then
		return
	end
	local pos = player:getPosition()
	for _, tool in ipairs(TOOLS) do
		local corpses = HelperData.skinning[tool.id]
		if settings[tool.key].on and corpses and player:getInventoryCount(tool.id, 0) > 0 then
			for dx = -1, 1 do
				for dy = -1, 1 do
					local spot = { x = pos.x + dx, y = pos.y + dy, z = pos.z }
					local key = posKey(spot)
					if (killSpots[key] or 0) > at then
						local tile = g_map.getTile(spot)
						local top = tile and tile:getTopUseThing()
						if top and top:isItem() and corpses[top:getId()] then
							killSpots[key] = nil -- one try for each corpse (a skinned corpse is no longer in the list)
							send("use", tool.key, tool.key .. " " .. top:getId(), function()
								g_game.useInventoryItemWith(tool.id, top, -1)
							end)
							return
						end
					end
				end
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------- exercise training
local function weaponFor(player)
	local chosen = settings.training.weapon
	if chosen > 0 and player:getInventoryCount(chosen, 0) > 0 then
		return chosen
	end
	-- after a weapon ran out: the next one of the same kind (skill)
	local kind = HelperData.exerciseWeapons[training.weapon > 0 and training.weapon or chosen]
	if kind then
		for id, weapon in pairs(HelperData.exerciseWeapons) do
			if weapon.skill == kind.skill and player:getInventoryCount(id, 0) > 0 then
				return id
			end
		end
	end
	return nil
end

-- a dummy the weapon can be used on without walking: next to the player (melee) or in sight (distance and magic)
local function dummyFor(player, far)
	local pos = player:getPosition()
	local range = far and 7 or 1
	for dx = -range, range do
		for dy = -(far and 5 or 1), (far and 5 or 1) do
			local spot = { x = pos.x + dx, y = pos.y + dy, z = pos.z }
			local tile = g_map.getTile(spot)
			local top = tile and tile:getTopUseThing()
			if top and top:isItem() and HelperData.dummies[top:getId()] and (not far or g_map.isSightClear(pos, spot)) then
				return top
			end
		end
	end
	return nil
end

local function exercise(player, at, inPz)
	if not settings.training.on or training.active or not training.want or at < training.retryAt or not inPz or not free("use", at) then
		return
	end
	local weapon = weaponFor(player)
	if not weapon then
		training.status = "noWeapon"
		return
	end
	local dummy = dummyFor(player, HelperData.exerciseWeapons[weapon].far)
	if not dummy then
		training.status = "noDummy"
		return
	end
	training.weapon = weapon
	training.tries = training.tries + 1
	training.retryAt = at + 3000
	if training.tries > 3 then
		training.want = false
		training.status = "noAnswer"
		return
	end
	send("use", "training", "train " .. weapon, function()
		g_game.useInventoryItemWith(weapon, dummy, -1)
	end)
end

function startTraining()
	training.want = settings and settings.training.on or false
	training.tries = 0
	training.retryAt = 0
end

-- ------------------------------------------------------------------------------------------- monsters
local function distance(a, b)
	return math.max(math.abs(a.x - b.x), math.abs(a.y - b.y))
end

local function isMonster(creature)
	return creature and creature:isMonster() and (creature:getMasterId() or 0) == 0 and creature:getType() ~= CreatureTypeSummonOwn and creature:getType() ~= CreatureTypeSummonOther
end

local function ignored(creature)
	return table.contains(settings.target.ignore, creature:getName():lower())
end

local function reachable(player, creature)
	local from, to = player:getPosition(), creature:getPosition()
	if distance(from, to) <= 1 then
		return true
	end
	if g_map.isSightClear(from, to) then
		return true
	end
	local _, result = g_map.findPath(from, to, 60, PathFindFlags.AllowCreatures)
	return result == PathFindResults.Ok
end

-- a hurt monster with another player next to it that the player never attacked: someone else's fight
local function othersFight(player, creature)
	if creature:getHealthPercent() >= 100 or attackedIds[creature:getId()] then
		return false
	end
	local pos = creature:getPosition()
	for _, other in ipairs(g_map.getSpectatorsInRange(pos, false, 1, 1)) do
		if other:isPlayer() and not other:isLocalPlayer() then
			return true
		end
	end
	return false
end

-- (B2, the owner 2026-10-14: "switch to nearest target again when a monster moves off screen") on the game window as the
-- player sees it: the map widget's own range (OTClient's MapView::isInRange: 15 x 11 squares around the character),
-- never the 18 x 14 squares the client knows. A creature that left the client's view has no position (OTClient wipes it)
local function onScreen(creature)
	local pos = creature and creature:getPosition()
	local map = modules.game_interface and modules.game_interface.getMapPanel()
	return pos ~= nil and map ~= nil and map:isInRange(pos)
end

local function candidate(player, creature)
	local pos = creature:getPosition()
	return isMonster(creature) and not creature:isDead() and creature:getHealthPercent() > 0 and creature:canBeSeen() and pos and pos.z == player:getPosition().z and onScreen(creature) and not ignored(creature) and not othersFight(player, creature) and reachable(player, creature)
end

-- the battle list's own order (top first), when its window is open
local function battleOrder()
	local panel = modules.game_interface and modules.game_interface.getRootPanel()
	local window = panel and panel:recursiveGetChildById("battleWindow")
	local list = window and window:isVisible() and window:recursiveGetChildById("battlePanel")
	if not list then
		return nil
	end
	local order = {}
	for i, button in ipairs(list:getChildren()) do
		if button.creature and button:isVisible() then
			order[button.creature:getId()] = i
		end
	end
	return order
end

local function pickMonster(player)
	local pos = player:getPosition()
	local list = {}
	for _, creature in ipairs(g_map.getSpectators(pos, false)) do
		if candidate(player, creature) then
			table.insert(list, creature)
		end
	end
	if #list == 0 then
		return nil
	end
	local order = settings.target.order
	local rank = order == "battle" and battleOrder() or nil
	table.sort(list, function(a, b)
		local da, db = distance(pos, a:getPosition()), distance(pos, b:getPosition())
		if rank then
			local ra, rb = rank[a:getId()] or 999, rank[b:getId()] or 999
			if ra ~= rb then
				return ra < rb
			end
		elseif order == "health" and a:getHealthPercent() ~= b:getHealthPercent() then
			return a:getHealthPercent() < b:getHealthPercent()
		end
		if da ~= db then
			return da < db
		end
		if a:getHealthPercent() ~= b:getHealthPercent() then
			return a:getHealthPercent() < b:getHealthPercent()
		end
		return a:getId() < b:getId()
	end)
	return list[1]
end

-- notes the monster being attacked and where it died (its corpse may be skinned)
local function watchKills(at)
	local attacking = g_game.getAttackingCreature()
	if attacking and isMonster(attacking) then
		attackedIds[attacking:getId()] = at
		watchedTarget, watchedPos = attacking, attacking:getPosition()
	end
	if watchedTarget then
		if watchedTarget:isDead() or watchedTarget:getHealthPercent() <= 0 then
			if watchedPos then
				killSpots[posKey(watchedPos)] = at + 30000
			end
			watchedTarget, watchedPos = nil, nil
		elseif watchedTarget ~= attacking then
			if watchedTarget:getPosition() then
				watchedPos = watchedTarget:getPosition()
			end
			if not g_map.getCreatureById(watchedTarget:getId()) then
				watchedTarget, watchedPos = nil, nil
			end
		end
	end
	for key, untilAt in pairs(killSpots) do
		if untilAt <= at then
			killSpots[key] = nil
		end
	end
	for id, seenAt in pairs(attackedIds) do
		if at - seenAt > 120000 then
			attackedIds[id] = nil
		end
	end
end

-- our own attack stops as soon as attacking may not go on (away, a team check, paused, an arena, auto-target off);
-- an attack the player started by hand stays the player's
local function releaseTarget(allowed)
	if ourTarget and not allowed then
		local attacking = g_game.getAttackingCreature()
		if attacking and attacking:getId() == ourTarget then
			g_game.cancelAttack()
			note("stop attacking")
		end
		ourTarget, targetLostAt = nil, nil
	end
end

local function autoTarget(player, at)
	if not settings.target.on then
		ourTarget = nil
		return
	end
	local attacking = g_game.getAttackingCreature()
	local offScreen = false
	if attacking then
		if attacking:getId() ~= ourTarget then
			ourTarget = nil -- the player picked this one: it stays
			return
		end
		if not onScreen(attacking) then
			-- (B2) our monster walked off the game window, hurt or not: dropped, and the nearest one on the window attacked
			-- in this same think
			offScreen = true
		elseif candidate(player, attacking) or attacking:getHealthPercent() < 100 then
			targetLostAt = nil
			return
		else
			targetLostAt = targetLostAt or at
			if at - targetLostAt < 3000 then
				return
			end
			g_game.cancelAttack()
			ourTarget, targetLostAt = nil, nil
			return
		end
	elseif ourTarget then
		-- our monster is gone. Dead, off the game window, or lost by the server ("Target lost."): the next one at once. The
		-- player cancelled the attack on it (Escape, a click; it is still on the window): wait 3 seconds
		local creature = g_map.getCreatureById(ourTarget)
		if creature and not creature:isDead() and creature:getHealthPercent() > 0 and onScreen(creature) and not (serverLostAt and at - serverLostAt < 1000) then
			cancelledAt = at
		end
		ourTarget = nil
	end
	if offScreen then
		note("target off screen")
		ourTarget, targetLostAt = nil, nil
	end
	if (cancelledAt and at - cancelledAt < 3000) or not free("target", at) then
		if offScreen then
			g_game.cancelAttack()
		end
		return
	end
	local monster = pickMonster(player)
	if monster then
		send("target", "target", "attack " .. monster:getName(), function()
			g_game.attack(monster)
		end)
		ourTarget = monster:getId()
	elseif offScreen then
		g_game.cancelAttack()
	end
end

-- ------------------------------------------------------------------------------------------- the Caster
local DIRECTION_ROTATE = {
	[North] = function(dx, dy) return dx, dy end,
	[East] = function(dx, dy) return -dy, dx end,
	[South] = function(dx, dy) return -dx, -dy end,
	[West] = function(dx, dy) return dy, -dx end,
}

-- the squares an area covers around a centre, turned to a direction (areas are drawn facing north)
local function areaSquares(areaName, center, direction)
	local area = HelperData.areas[areaName]
	if not area then
		return nil
	end
	local cx, cy
	for y, row in ipairs(area) do
		for x, value in ipairs(row) do
			if value == 2 or value == 3 then
				cx, cy = x, y
			end
		end
	end
	if not cx then
		cy = math.ceil(#area / 2)
		cx = math.ceil(#area[cy] / 2)
	end
	local rotate = DIRECTION_ROTATE[direction or North]
	local squares = {}
	for y, row in ipairs(area) do
		for x, value in ipairs(row) do
			if value == 1 or value == 3 then
				local dx, dy = rotate(x - cx, y - cy)
				table.insert(squares, { x = center.x + dx, y = center.y + dy, z = center.z })
			end
		end
	end
	return squares
end

-- how many monsters the squares hold, and whether another player stands on one of them
local function areaCount(squares)
	local monsters, players = 0, false
	for _, spot in ipairs(squares) do
		local tile = g_map.getTile(spot)
		if tile then
			for _, creature in ipairs(tile:getCreatures()) do
				if creature:isPlayer() and not creature:isLocalPlayer() then
					players = true
				elseif isMonster(creature) and not creature:isDead() and creature:getHealthPercent() > 0 then
					monsters = monsters + 1
				end
			end
		end
	end
	return monsters, players
end

local function directionTo(from, to)
	if from.x == to.x then
		return to.y < from.y and North or South
	elseif from.y == to.y then
		return to.x > from.x and East or West
	end
	return nil
end

-- checks one Caster slot against the monster being attacked: returns how to fire it, or nil
local function aim(player, target, entry, slot)
	local pos, tpos = player:getPosition(), target:getPosition()
	if not tpos or tpos.z ~= pos.z then
		return nil
	end
	if entry.aim == "target" then
		local range = entry.range or 7
		if distance(pos, tpos) > range or not g_map.isSightClear(pos, tpos) then
			return nil
		end
		return {}
	end
	if entry.aim == "direction" then
		local dir = directionTo(pos, tpos)
		if not dir or (dir ~= player:getDirection() and not settings.caster.turn) then
			return nil
		end
		local squares = areaSquares(entry.area, pos, dir)
		local monsters, players = areaCount(squares or {})
		if players or monsters < slot.monsters then
			return nil
		end
		return { turn = dir ~= player:getDirection() and dir or nil }
	end
	local center = (entry.aim == "self") and pos or tpos
	if center ~= pos and (distance(pos, tpos) > 7 or not g_map.isSightClear(pos, tpos)) then
		return nil
	end
	local monsters, players = areaCount(areaSquares(entry.area, center) or {})
	if players or monsters < slot.monsters then
		return nil
	end
	return {}
end

local function runeReady(id, entry, player)
	return player:getInventoryCount(id, 0) > 0 and player:getLevel() >= entry.level and player:getMagicLevel() >= entry.magicLevel and vocationFits(entry.vocations, player)
end

local function caster(player, at)
	local c = settings.caster
	if not c.on or not free("attack", at) then
		return
	end
	local target = g_game.getAttackingCreature()
	if not target or not isMonster(target) or target:isDead() then
		return
	end
	if percentOf(player:getMana(), player:getMaxMana()) < c.keepMana then
		return
	end
	for i, slot in ipairs(c.slots) do
		local key = "caster" .. i
		if slot.on and (slotWait[key] or 0) <= at then
			if slot.kind == "spell" then
				local spell = castable(slot.value, "attack", player, at)
				local how = spell and aim(player, target, spell, slot)
				if how then
					send("attack", key, slot.value, function()
						if how.turn then
							g_game.turn(how.turn)
						end
						g_game.talk(slot.value)
					end)
					return
				end
			elseif slot.kind == "item" then
				local rune = HelperData.runes[slot.value]
				local how = rune and runeReady(slot.value, rune, player) and aim(player, target, rune, slot)
				if how then
					send("attack", key, "rune " .. slot.value, function()
						g_game.useInventoryItemWith(slot.value, target, -1)
					end)
					return
				end
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------- the loop and its state
function teamCheckPending()
	return teamCheckAt ~= nil and lastInputAfter(teamCheckAt) == false
end

function lastInputAfter(at)
	return presenceAwayMillis() < now() - at
end

-- what the status shows: "on", "paused", "arena", "away" (attacking stopped) or "asleep" (all but training stopped)
function helperState()
	if paused then
		return "paused"
	elseif inPvpZone then
		return "arena"
	end
	local away = presenceAwayMillis()
	if away >= awayAllMillis then
		return "asleep"
	elseif away >= awayAttackMillis or teamCheckPending() then
		return "away"
	end
	return "on"
end

function tick()
	tickEvent = scheduleEvent(tick, TICK)
	local player = g_game.getLocalPlayer()
	if not settings or not g_game.isOnline() or not player or player:isDead() then
		return
	end
	local at = now()
	watchKills(at)
	if onHelperTick then
		onHelperTick()
	end
	local away = presenceAwayMillis()
	local present = away < awayAttackMillis
	local awake = away < awayAllMillis
	local inPz = player:hasState(PlayerStates.Pz)
	local attacking = not settings.attackOff -- (the attack key, D48)
	releaseTarget(settings.target.on and attacking and present and not inPz and not paused and not inPvpZone and not teamCheckPending())
	-- alerts tell even while the Helper is paused or in an arena
	supplyCheck(player, at)
	playerAlarm(player, at)
	if paused or inPvpZone then
		return
	end
	if awake then
		local potionUsed = healing(player, at)
		cures(player, at)
		if not potionUsed then
			manaPotions(player, at)
		end
		ring(player, at)
		amulet(player, at)
		manaTraining(player, at)
	end
	if awake or training.active then
		food(player, at)
	end
	if present then
		if not inPz then
			haste(player, at)
			shield(player, at)
		end
		gold(player, at)
		skinning(player, at)
	end
	exercise(player, at, inPz)
	if present and not inPz and not teamCheckPending() and attacking then
		autoTarget(player, at)
		caster(player, at)
	end
end

-- ------------------------------------------------------------------------------------------- what the server says
local function wait(slotKey, millis)
	if slotKey then
		slotWait[slotKey] = now() + millis
	end
end

-- The server answers in the order things reach it: a spell or rune it takes with its cooldown, one it refuses with a
-- message. So a refusal belongs to the oldest spell not answered yet, even when a heal went out after it (a player's
-- ping is often longer than the Helper's tick).
local function oldestPending(at)
	while pending[1] and at - pending[1].at >= 1500 do
		table.remove(pending, 1)
	end
	return pending[1]
end

local function answered(sent)
	for i, entry in ipairs(pending) do
		if entry == sent then
			table.remove(pending, i)
			return
		end
	end
end

local REFUSALS = {
	"You are exhausted.", "You cannot use this object.", "You do not have enough mana.", "You do not have enough soul.",
	"You need to equip a weapon to use this spell.", "This action is not permitted in a protection zone.",
	"You cannot throw there.", "There is no way.", "Too far away.", "You can only use this rune on creatures.",
	"You have to wait a while.", "You are not allowed to shoot directly on players.",
}
-- conveniences that can wait: after a refusal they try again only after half a minute (never the same message every
-- second)
local LONG_REFUSAL_WAIT = { food = 30000, gold = 30000 }

local function onTextMessage(mode, text)
	if type(text) ~= "string" then
		return
	end
	local at = now()
	local recent = lastSent and at - lastSent.at < 1500
	if text == "Sorry, not possible." then
		-- on a shared square the server refuses attack spells and area runes and lets healing and support through (the
		-- engine's i08, as Tibia; finding A1, D35): only the refused spell's kind waits, so the heals keep their pace
		local refused = oldestPending(at)
		if refused then
			answered(refused)
			channelUntil[refused.channel] = math.max(channelUntil[refused.channel] or 0, at + REFUSAL_WAIT)
			wait(refused.slot, REFUSAL_WAIT)
		end
	elseif recent and table.contains(REFUSALS, text) then
		local refused = lastSent.spell and oldestPending(at) or lastSent
		answered(refused)
		wait(refused.slot, LONG_REFUSAL_WAIT[refused.slot] or REFUSAL_WAIT)
	elseif text == "Target lost." then
		serverLostAt = at
	elseif text == "You are full." then
		foodWait = at + 60000
	elseif text:find("say !here", 1, true) then
		teamCheckAt = at -- a GM team check: attacking waits for the player
		if alertTeamCheck then
			alertTeamCheck()
		end
	elseif text:find("no variation in your behaviour", 1, true) then
		idleWarnedAt = at
	elseif text == "You have started training on an exercise dummy." or text == "You are already training!" then
		training.active, training.want, training.status = true, false, "training"
	elseif text == "Your training weapon has disappeared." then
		training.active, training.status = false, "next"
		startTraining() -- the next weapon of the same kind
	elseif text:find("the training has stopped", 1, true) or text == "You have stopped training." then
		training.active, training.want, training.status = false, false, "stopped"
	elseif text:find("exercise dummy can only be used after", 1, true) then
		training.retryAt = at + 11000
		training.tries = 0
	elseif text == "Get closer to the dummy." or text == "You need to be in a protection zone." or text == "That exercise dummy is busy." or text == "You must be inside the house to use this dummy." then
		training.want, training.status = false, "refused"
	end
end

local function onSpellCooldown(spellId, delay)
	spellUntil[spellId] = now() + delay
end

local function onSpellGroupCooldown(groupId, delay)
	local at = now()
	groupUntil[groupId] = at + delay
	local channel = GROUP_CHANNEL[groupId]
	if channel then
		channelUntil[channel] = at + delay + 50
		-- the server took the oldest spell of this kind
		for _, sent in ipairs(pending) do
			if sent.channel == channel then
				answered(sent)
				break
			end
		end
	end
end

local function onMultiUseCooldown(delay)
	delay = tonumber(delay) or 0
	if delay > 0 then
		channelUntil.potion = math.max(channelUntil.potion or 0, now() + delay + 50)
	end
end

knownSpells = {}
local function onSpellsChange(player, list)
	knownSpells = {}
	for _, id in ipairs(list or {}) do
		knownSpells[id] = true
	end
end

-- the server's note (opcode 101): "zone:pvp" / "zone:other"
local function onZoneNote(protocol, opcode, buffer)
	if buffer == "zone:pvp" then
		inPvpZone = true
	elseif buffer == "zone:other" then
		inPvpZone = false
	end
	note("zone " .. tostring(buffer))
end

-- OTClient's reconnect (characterlist.lua) asks this before logging in again (deploy/ltc/fixes/helper-reconnect.diff):
-- never after the server's idle logout, never for a character away 15 minutes or more that was not training
function blockReconnect()
	if idleWarnedAt and not lastInputAfter(idleWarnedAt) then
		return true
	end
	return presenceAwayMillis() >= awayAllMillis and not training.active
end

function engineStart()
	paused, inPvpZone, teamCheckAt, idleWarnedAt = false, false, nil, nil
	channelUntil, spellUntil, groupUntil, slotWait, killSpots, attackedIds = {}, {}, {}, {}, {}, {}
	ourTarget, targetLostAt, cancelledAt, serverLostAt, watchedTarget, watchedPos, lastSent = nil, nil, nil, nil, nil, nil, nil
	pending = {}
	foodWait, goldWait = 0, 0
	nextSupplyCheck, nextAlarmCheck, lastSupplyText, seenPlayers, alarmWatching = 0, 0, nil, {}, false
	enteredAt = g_clock.millis()
	training = { active = false, want = false, weapon = 0, retryAt = 0, tries = 0, status = "" }
	startTraining()
	if not tickEvent then
		tick()
	end
end

function engineStop()
	if tickEvent then
		removeEvent(tickEvent)
		tickEvent = nil
	end
end

function engineInit()
	connect(g_game, {
		onTextMessage = onTextMessage,
		onSpellCooldown = onSpellCooldown,
		onSpellGroupCooldown = onSpellGroupCooldown,
		onMultiUseCooldown = onMultiUseCooldown,
	})
	connect(LocalPlayer, { onSpellsChange = onSpellsChange })
	connect(Container, { onOpen = onContainerOpen })
	ProtocolGame.registerExtendedOpcode(ZONE_OPCODE, onZoneNote)
	-- (the player's own opening of a container, by any window, hotkey or the action bar, goes through these four)
	realOpen, realUse = g_game.open, g_game.use
	realUseById, realToggleById = g_game.useInventoryItem, g_game.closeContainerByItemId
	g_game.open = function(item, ...)
		noteOpen(item)
		return realOpen(item, ...)
	end
	g_game.use = function(thing, ...)
		noteOpen(thing)
		return realUse(thing, ...)
	end
	g_game.useInventoryItem = function(id, ...)
		noteOpenById(id)
		return realUseById(id, ...)
	end
	if realToggleById then
		g_game.closeContainerByItemId = function(id, ...)
			noteOpenById(id)
			return realToggleById(id, ...)
		end
	end
end

function engineTerminate()
	engineStop()
	disconnect(g_game, {
		onTextMessage = onTextMessage,
		onSpellCooldown = onSpellCooldown,
		onSpellGroupCooldown = onSpellGroupCooldown,
		onMultiUseCooldown = onMultiUseCooldown,
	})
	disconnect(LocalPlayer, { onSpellsChange = onSpellsChange })
	disconnect(Container, { onOpen = onContainerOpen })
	ProtocolGame.unregisterExtendedOpcode(ZONE_OPCODE)
	if realOpen then
		g_game.open, g_game.use = realOpen, realUse
		g_game.useInventoryItem, g_game.closeContainerByItemId = realUseById, realToggleById
	end
end
