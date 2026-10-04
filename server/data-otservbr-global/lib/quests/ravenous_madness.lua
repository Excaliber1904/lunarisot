-- LunarisOT (2026-10): Ravenous Madness, Hector the Mentor's quest in the Thais Wolf Den (patch 13.32; TibiaWiki
-- "Ravenous Madness Quest"; design, sources and the choices to confirm: deploy/quests/ravenous-madness.md, D-RM1..20).
-- Shared by Hector and Benjamin (npc/), the quest's scripts (scripts/quests/ravenous_madness/), the three creatures'
-- death event and the Quest Log (Tibia Tales mission [17], lib/core/quests/catalog/031_tibia_tales.lua).
RavenousMadness = {}
local RM = RavenousMadness

RM.STORAGE = Storage.Quest.U13_32.RavenousMadness
RM.TIBIA_TALES = Storage.Quest.U8_1.TibiaTales.DefaultStart

-- the step (RavenousMadness.Questline)
RM.STEP = {
	TAKEN = 1, -- Hector's mission taken: slay twenty rabid wolves
	REPORT = 2, -- twenty slain: report to Hector
	CAUSE = 3, -- find the cause (Trollwut's door opens)
	TROLLWUT = 4, -- Trollwut killed: the den gate opens, search the remains
	MUSHROOM = 5, -- the maddening mushroom found: show it to Hector
	BENJAMIN = 6, -- bring it to Benjamin
	DONE = 7, -- Benjamin sent it to Edron
}

RM.LEVEL = 8 -- TibiaWiki: level 8 (D-RM14)
RM.KILLS_NEEDED = 20
RM.TOPIC_OFFER = 200 -- Hector's question; his bank uses topics 1-22 and 122-128
RM.TOPIC_BENJAMIN = 1 -- Benjamin's question (his file only ever sets 0)
RM.CHEST_REST = 24 * 60 * 60 -- a brass-shod chest gives again 24 hours after it was opened (TibiaWiki, D-RM12)

RM.ITEM = {
	MUSHROOM = 44180,
	REMAINS = 44350, -- the remains of Scholar Thimos
	BONES = 4285, -- a pile of bones (the scholar's equipment)
	CHEST_UPPER = 28828, -- brass-shod chest, floor -1
	CHEST_LOWER = 28827, -- brass-shod chest, floor -2
	GATE_H = 36547, -- horizontal bar gate
	GATE_V = 42313, -- vertical bar gate
	HEALTH_POTION = 266,
	LAIR_LOCKED = 5732, -- KeyDoorTable { 5732, 5733, 5734 }: locked, no key exists
	LAIR_DOOR = 5733, -- the same door, closed and unlocked
}

RM.POS = {
	remains = Position(32529, 32158, 9),
	chestUpper = Position(32542, 32236, 8),
	chestLower = Position(32567, 32157, 9),
	lairDoors = { Position(32559, 32195, 9), Position(32536, 32214, 9) },
	-- Trollwut's room and den: his death counts only for players inside (TibiaWiki: not from the doorway 32531,32176)
	bossFrom = Position(32513, 32150, 9),
	bossTo = Position(32536, 32175, 9),
}

-- the four vocation gates of the den (TibiaWiki's picture: blue knight, purple paladin, orange sorcerer, green druid;
-- monks use the blue one, D-RM10): the gate square, its item, the alcove squares, where the player stands inside and
-- outside, and the base vocations it lets in (1 sorcerer, 2 druid, 3 paladin, 4 knight, 9 monk)
RM.GATES = {
	{ name = "knight", pos = Position(32523, 32156, 9), itemId = 42313, alcove = { Position(32521, 32156, 9), Position(32522, 32156, 9) }, inside = Position(32522, 32156, 9), outside = Position(32524, 32156, 9), vocations = { 4, 9 } },
	{ name = "paladin", pos = Position(32527, 32154, 9), itemId = 36547, alcove = { Position(32527, 32152, 9), Position(32527, 32153, 9) }, inside = Position(32527, 32153, 9), outside = Position(32527, 32155, 9), vocations = { 3 } },
	{ name = "sorcerer", pos = Position(32533, 32154, 9), itemId = 36547, alcove = { Position(32533, 32152, 9), Position(32533, 32153, 9) }, inside = Position(32533, 32153, 9), outside = Position(32533, 32155, 9), vocations = { 1 } },
	{ name = "druid", pos = Position(32534, 32157, 9), itemId = 42313, alcove = { Position(32535, 32157, 9), Position(32536, 32157, 9) }, inside = Position(32535, 32157, 9), outside = Position(32533, 32157, 9), vocations = { 2 } },
}

-- the piles of bones in the alcoves: who may take from each. They are walkable squares, so they are found by an action
-- id set at startup, not by position (a position action would also catch every item a player standing there uses,
-- potions included, and the engine refuses those: Actions::getAction)
RM.AID = { BONES = 47978 } -- free: the U13_32 range's unused numbers (no map item has it)
RM.BONES = {
	{ pos = Position(32521, 32156, 9), vocations = { 4, 9 } },
	{ pos = Position(32527, 32152, 9), vocations = { 3 } },
	{ pos = Position(32533, 32152, 9), vocations = { 1 } },
	{ pos = Position(32536, 32157, 9), vocations = { 2 } },
}

-- Scholar Thimos' equipment by base vocation (TibiaWiki), once per character (D-RM11)
RM.REWARDS = {
	[4] = { { 3084, 1 } }, -- protection amulet
	[9] = { { 3050, 1 } }, -- power ring
	[3] = { { 3448, 25 }, { 3449, 25 } }, -- poison arrows, burst arrows
	[1] = { { 3188, 10 }, { 3164, 10 }, { 3172, 10 } }, -- fire field, energy field, poison field runes
	[2] = { { 3152, 10 }, { 3153, 10 }, { 3148, 10 } }, -- intense healing, cure poison, destroy field runes
}
RM.CHEST_REWARD = { { 266, 2 } } -- 2 health potions (TibiaWiki "Brass-Shod Chest")

-- Every line of the quest, copied by script from deploy/quests/ravenous-madness.md: Hector's greeting and "started" are
-- TibiaWiki's (the transcript; "Be careful out there!" is his TibiaWiki sound), every mission line, Benjamin's four
-- lines, the remains' and the chest's lines and the Quest Log texts are ours (no source has them, D-RM1, D-RM3).
RM.LINES = {
	GREETING = "Hail, traveller and welcome! I can help you getting {started}, offer various {services} or you can assist me on my {mission}, what shall it be.",
	STARTED = "Besides all of the {services} I can provide, I am also on a {mission} I could need some help with. The cave near here could be just what an aspiring adventurer needs. There are also many fellow adventurers in Tibia, don't hesitate to ask them for help or even join forces with others to overcome the many perils of this world!",
	LOW_LEVEL = "That cave is too dangerous for you yet. Come back when you have reached level 8.",
	OFFER = {
		"Some of my students from the Edron Academy were studying the rocks deep in the cave east of here, when rabid wolves fell upon them. ...",
		"The others ran for the exit, but only I made it out. I was the slowest of us all and had not gone far into the hole. ...",
		"Those wolves are not natural, traveller. Something has driven them mad. Will you go down and slay twenty of these rabid wolves?",
	},
	ACCEPT = "Thank you, traveller! The entrance is just east of here. Be careful out there!",
	DECLINE = "I understand. Come back if you change your mind.",
	STEP1 = "You have slain %d of twenty rabid wolves so far. The entrance is just east of here.",
	STEP2 = {
		"Twenty rabid wolves! Well done, traveller. But wolves do not go mad on their own. Something deeper in that cave must be the cause. ...",
		"Please go back down and find it. The door deep in the cave will open for you now.",
	},
	STEP3 = "Something deep in that cave drives the wolves mad. Find it and put an end to it.",
	STEP4 = "A troll set the wolves on my students? There must be more to it. Search the place where that brute lived.",
	STEP5 = {
		"A mushroom? Let me see... it is infested! This must be what drove the poor beasts mad. ...",
		"The academy in Edron must study it. Please take it to Benjamin at the post office in Thais. He will send it to Edron.",
	},
	STEP5_NONE = "You found the cause, you say? Then bring it to me. Search the place where that brute lived again.",
	STEP6 = "Please take the maddening mushroom to Benjamin at the post office in Thais. He will send it to the academy in Edron.",
	STEP7 = "Thanks to you, the academy can study that mushroom now. My students can rest in peace.",
	BENJAMIN_ASK = "A parcel from Hector for the academy in Edron? Oh yes, he told me about it... I think. Shall I send that mushroom for you?",
	BENJAMIN_SENT = "There, it is on its way to Edron. Hector will be pleased.",
	BENJAMIN_NONE = "Hmm, I don't see any mushroom. Did you forget it?",
	BENJAMIN_NO = "As you wish.",
	REMAINS_NOTHING = "You find nothing else of use.",
	CHEST_EMPTY = "The chest is empty.",
}

RM.LOG = {
	[1] = "Rabid wolves attacked Hector the Mentor's students in the cave east of his camp, south-east of Thais. He asked you to slay twenty of them.\n\nRabid wolves slain: %d of 20",
	[2] = "You slew twenty rabid wolves. Tell Hector the Mentor.",
	[3] = "Hector the Mentor thinks something deep in the wolf cave drives the wolves mad. Find the cause and put an end to it. The door deep in the cave is open to you now.",
	[4] = "You defeated Trollwut, the troll who set the mad wolves on the students. North of his room lie the remains of a scholar: search them.",
	[5] = "You found a maddening mushroom on the scholar's remains. Show it to Hector the Mentor.",
	[6] = "Hector the Mentor asked you to bring the maddening mushroom to Benjamin at the post office in Thais. He will send it to the academy in Edron.",
	[7] = "Benjamin sent the maddening mushroom to the academy in Edron. Hector the Mentor thanks you for your help.",
	EQUIPMENT_OPEN = "The scholar's equipment waits behind the barred gates. Take what fits your vocation.",
	EQUIPMENT_TAKEN = "You took the scholar's equipment.",
}

function RM.step(player)
	return math.max(player:getStorageValue(RM.STORAGE.Questline), 0)
end

function RM.setStep(player, step)
	player:setStorageValue(RM.STORAGE.Questline, step)
end

function RM.kills(player)
	return math.max(player:getStorageValue(RM.STORAGE.WolfKills), 0)
end

--- The Quest Log reads the kills and the equipment: setting the step again (the same value) refreshes the quest
--- tracker without a "questlog updated" message.
function RM.refresh(player)
	local step = RM.step(player)
	if step > 0 then
		player:setStorageValue(RM.STORAGE.Questline, step)
	end
end

local function hasBase(player, vocations)
	return table.contains(vocations, player:getVocation():getBaseId())
end

function RM.inBossArea(pos)
	return pos.z == RM.POS.bossFrom.z and pos.x >= RM.POS.bossFrom.x and pos.x <= RM.POS.bossTo.x and pos.y >= RM.POS.bossFrom.y and pos.y <= RM.POS.bossTo.y
end

local function samePos(a, b)
	return a.x == b.x and a.y == b.y and a.z == b.z
end

--- "You have found a protection amulet." / "You have found 25 poison arrows and 25 burst arrows." (the form of Canary's
--- quest chests, quest_reward_common.lua), and the items' weight in oz.
local function describe(items)
	local parts, weight = {}, 0
	for _, entry in ipairs(items) do
		local itemType = ItemType(entry[1])
		if entry[2] > 1 then
			parts[#parts + 1] = string.format("%d %s", entry[2], itemType:getPluralName())
		else
			parts[#parts + 1] = string.format("%s %s", itemType:getArticle(), itemType:getName())
		end
		weight = weight + itemType:getWeight(itemType:isStackable() and entry[2] or 1) * (itemType:isStackable() and 1 or entry[2])
	end
	local text = parts[1]
	if #parts > 1 then
		text = table.concat(parts, ", ", 1, #parts - 1) .. " and " .. parts[#parts]
	end
	return "You have found " .. text, weight / 100
end

--- Gives the items (stackable ones as one stack, charged ones with their items.xml charges). Room for every stack and
--- Canary's own weight check first, with Canary's words: false when nothing was given.
local function give(player, items)
	local message, weight = describe(items)
	local slots = 0
	for _, entry in ipairs(items) do
		slots = slots + (ItemType(entry[1]):isStackable() and math.ceil(entry[2] / 100) or entry[2])
	end
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack or backpack:getEmptySlots(true) < slots then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message .. ", but you have no room to take it.")
		return false
	end
	if not checkWeightAndBackpackRoom(player, weight, message) then
		return false
	end
	for _, entry in ipairs(items) do
		local itemType = ItemType(entry[1])
		if itemType:isStackable() then
			player:addItem(entry[1], entry[2])
		else
			for _ = 1, entry[2] do
				player:addItem(entry[1], itemType:getCharges() > 0 and itemType:getCharges() or 1)
			end
		end
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message .. ".")
	return true
end

-- ---------------------------------------------------------------------------------------------------------- kills

--- A rabid wolf or Trollwut died (their monster files name the "RavenousMadnessDeath" event). Credit by the Moon Hunts
--- rule (the damage map, a summon's damage for its master, a party that really shares experience; staff never; D-RM5):
--- a rabid wolf counts for players at step 1, up to twenty; Trollwut moves players at step 3 on, but only those
--- standing in his room or den when he dies.
function RM.onDeath(monster)
	if monster:getMaster() or (monster.soulPit and monster:soulPit()) then
		return
	end
	if not MoonHunts or not MoonHunts.creditedPlayers then
		return
	end
	local name = monster:getName():lower()
	if name == "rabid wolf" then
		for _, player in ipairs(MoonHunts.creditedPlayers(monster)) do
			if RM.step(player) == RM.STEP.TAKEN then
				local kills = RM.kills(player) + 1
				if kills <= RM.KILLS_NEEDED then
					player:setStorageValue(RM.STORAGE.WolfKills, kills)
					if kills >= RM.KILLS_NEEDED then
						RM.setStep(player, RM.STEP.REPORT) -- the engine says "Your questlog has been updated."
					else
						RM.refresh(player)
					end
				end
			end
		end
	elseif name == "trollwut" then
		for _, player in ipairs(MoonHunts.creditedPlayers(monster)) do
			if RM.step(player) == RM.STEP.CAUSE and RM.inBossArea(player:getPosition()) then
				player:setStorageValue(RM.STORAGE.DenGate, 1)
				RM.setStep(player, RM.STEP.TROLLWUT)
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------------------- NPCs

--- A question of Hector's or Benjamin's must be answered right away, as CipSoft's NPCs do: their CALLBACK_ON_SAY
--- calls this for every message, and anything but "yes" or "no" (also a word one of their keywords answers) drops it.
function RM.dropQuestion(npcHandler, creature, message, topic)
	local playerId = creature:getId()
	if npcHandler:getTopic(playerId) == topic and not (MsgContains(message, "yes") or MsgContains(message, "no")) then
		npcHandler:setTopic(playerId, 0)
	end
end

--- Hector's quest talk (his default callback, before the bank): "mission"/"quest" at every step, "yes"/"no" to his
--- question. Returns true when he answered. While the bank waits for an answer (topics below the quest's) and for any
--- "transfer", the message is the bank's (a recipient may be called "Quest Master").
function RM.onHector(npc, creature, message, npcHandler)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId) or 0
	if MsgContains(message, "transfer") or (topic > 0 and topic < RM.TOPIC_OFFER) then
		return false
	end
	local L = RM.LINES
	if topic == RM.TOPIC_OFFER then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") then
			if player:getStorageValue(RM.TIBIA_TALES) < 1 then
				player:setStorageValue(RM.TIBIA_TALES, 1)
			end
			player:setStorageValue(RM.STORAGE.WolfKills, 0)
			RM.setStep(player, RM.STEP.TAKEN)
			npcHandler:say(L.ACCEPT, npc, creature)
			return true
		elseif MsgContains(message, "no") then
			npcHandler:say(L.DECLINE, npc, creature)
			return true
		end
	end
	if not (MsgContains(message, "mission") or MsgContains(message, "quest")) then
		return false
	end
	local step = RM.step(player)
	if step == 0 then
		if player:getLevel() < RM.LEVEL then
			npcHandler:say(L.LOW_LEVEL, npc, creature)
		else
			npcHandler:say(L.OFFER, npc, creature)
			npcHandler:setTopic(playerId, RM.TOPIC_OFFER)
		end
	elseif step == RM.STEP.TAKEN then
		npcHandler:say(string.format(L.STEP1, math.min(RM.kills(player), RM.KILLS_NEEDED)), npc, creature)
	elseif step == RM.STEP.REPORT then
		player:setStorageValue(RM.STORAGE.TrollwutDoor, 1)
		RM.setStep(player, RM.STEP.CAUSE)
		npcHandler:say(L.STEP2, npc, creature)
	elseif step == RM.STEP.CAUSE then
		npcHandler:say(L.STEP3, npc, creature)
	elseif step == RM.STEP.TROLLWUT then
		npcHandler:say(L.STEP4, npc, creature)
	elseif step == RM.STEP.MUSHROOM then
		if player:getItemCount(RM.ITEM.MUSHROOM) > 0 then
			RM.setStep(player, RM.STEP.BENJAMIN)
			npcHandler:say(L.STEP5, npc, creature)
		else
			npcHandler:say(L.STEP5_NONE, npc, creature)
		end
	elseif step == RM.STEP.BENJAMIN then
		npcHandler:say(L.STEP6, npc, creature)
	else
		npcHandler:say(L.STEP7, npc, creature)
	end
	return true
end

--- Benjamin (his default callback, first): "mushroom"/"hector" at step 6, then "yes"/"no". Returns true when he
--- answered.
function RM.onBenjamin(npc, creature, message, npcHandler)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	local L = RM.LINES
	if npcHandler:getTopic(playerId) == RM.TOPIC_BENJAMIN then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") then
			if RM.step(player) == RM.STEP.BENJAMIN and player:getItemCount(RM.ITEM.MUSHROOM) > 0 then
				player:removeItem(RM.ITEM.MUSHROOM, 1)
				RM.setStep(player, RM.STEP.DONE)
				npcHandler:say(L.BENJAMIN_SENT, npc, creature)
			else
				npcHandler:say(L.BENJAMIN_NONE, npc, creature)
			end
			return true
		elseif MsgContains(message, "no") then
			npcHandler:say(L.BENJAMIN_NO, npc, creature)
			return true
		end
	end
	if RM.step(player) == RM.STEP.BENJAMIN and (MsgContains(message, "mushroom") or MsgContains(message, "hector")) then
		npcHandler:say(L.BENJAMIN_ASK, npc, creature)
		npcHandler:setTopic(playerId, RM.TOPIC_BENJAMIN)
		return true
	end
	return false
end

-- ----------------------------------------------------------------------------------------------------- the den

--- The remains of Scholar Thimos: the maddening mushroom at step 4 (step 5 on), another one at steps 5-6 to a player
--- who carries none (D-RM15).
function RM.onRemains(player)
	local step = RM.step(player)
	local lost = (step == RM.STEP.MUSHROOM or step == RM.STEP.BENJAMIN) and player:getItemCount(RM.ITEM.MUSHROOM) == 0
	if step ~= RM.STEP.TROLLWUT and not lost then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, RM.LINES.REMAINS_NOTHING)
		return true
	end
	if not give(player, { { RM.ITEM.MUSHROOM, 1 } }) then
		return true
	end
	if step == RM.STEP.TROLLWUT then
		RM.setStep(player, RM.STEP.MUSHROOM)
	end
	return true
end

--- A vocation gate: from the den, from step 4 on, the gate of the player's base vocation moves the player in; from
--- inside the alcove it always moves the player out; otherwise Canary's quest door text.
function RM.onGate(player, gate)
	local pos = player:getPosition()
	for _, square in ipairs(gate.alcove) do
		if samePos(pos, square) then
			player:teleportTo(gate.outside, true)
			return true
		end
	end
	if RM.step(player) >= RM.STEP.TROLLWUT and hasBase(player, gate.vocations) then
		player:teleportTo(gate.inside, true)
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The door seems to be sealed against unwanted intruders.")
	return true
end

--- A pile of bones in an alcove: the scholar's equipment for the player's vocation, once per character.
function RM.onBones(player, bones)
	local items = RM.REWARDS[player:getVocation():getBaseId()]
	if RM.step(player) < RM.STEP.TROLLWUT or player:getStorageValue(RM.STORAGE.Reward) == 1 or not items or not hasBase(player, bones.vocations) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The pile of bones is empty.")
		return true
	end
	if give(player, items) then
		player:setStorageValue(RM.STORAGE.Reward, 1)
		RM.refresh(player)
	end
	return true
end

--- A brass-shod chest: 2 health potions, again 24 hours after the player last took them (D-RM12).
function RM.onChest(player, key)
	local last = player:getStorageValue(key)
	if last > 0 and os.time() - last < RM.CHEST_REST then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, RM.LINES.CHEST_EMPTY)
		return true
	end
	if give(player, RM.CHEST_REWARD) then
		player:setStorageValue(key, os.time())
	end
	return true
end

--- The pile of bones a used item is (by its square), or nil.
function RM.bonesAt(pos)
	for _, bones in ipairs(RM.BONES) do
		if samePos(pos, bones.pos) then
			return bones
		end
	end
	return nil
end

--- At startup: the two locked lair doors (no key exists) become the plain closed door of the same key door entry, so
--- anyone opens them (D-RM9); the four piles of bones get the action id the places script listens to.
function RM.startup()
	for _, bones in ipairs(RM.BONES) do
		local tile = Tile(bones.pos)
		local item = tile and tile:getItemById(RM.ITEM.BONES)
		if item then
			item:setActionId(RM.AID.BONES)
		else
			logger.warn("[RavenousMadness] pile of bones not found at {}", bones.pos:toString())
		end
	end
	for _, pos in ipairs(RM.POS.lairDoors) do
		local tile = Tile(pos)
		local door = tile and tile:getItemById(RM.ITEM.LAIR_LOCKED)
		if door then
			door:transform(RM.ITEM.LAIR_DOOR)
			logger.info("[RavenousMadness] lair door at {} unlocked", pos:toString())
		elseif not (tile and tile:getItemById(RM.ITEM.LAIR_DOOR)) then
			logger.warn("[RavenousMadness] lair door not found at {}", pos:toString())
		end
	end
end

-- ---------------------------------------------------------------------------------------------------- Quest Log

--- "Ravenous Madness" in the Quest Log (Tibia Tales): our own words (D-RM3).
function RM.questLog(player)
	local step = RM.step(player)
	local text = RM.LOG[math.min(step, RM.STEP.DONE)]
	if not text then
		return ""
	end
	if step == RM.STEP.TAKEN then
		text = string.format(text, math.min(RM.kills(player), RM.KILLS_NEEDED))
	elseif step >= RM.STEP.TROLLWUT and step <= RM.STEP.BENJAMIN then
		text = text .. "\n\n" .. (player:getStorageValue(RM.STORAGE.Reward) == 1 and RM.LOG.EQUIPMENT_TAKEN or RM.LOG.EQUIPMENT_OPEN)
	end
	return text
end
