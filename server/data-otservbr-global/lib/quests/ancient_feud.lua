-- LunarisOT (2026-10-02): An Ancient Feud, the Grimvale Quest mission that opens the Lion Sanctum (TibiaWiki "Grimvale
-- Quest/Spoiler", CipSoft's Domizian transcript, TibiaWiki BR; design, sources and the owner's choices to confirm:
-- deploy/LION-SANCTUM-DESIGN.md). Shared by the NPCs (Daniel Steelsoul, Domizian, Rhargu, Heliodor, a Skull), the
-- quest's scripts (scripts/quests/grimvale/ancient_feud_*.lua), the knives (onUseKitchenKnife, skinning.lua), the
-- reward chest (the bosses' items) and the Quest Log (lib/core/quests/catalog/054_grimvale_quest.lua).
AncientFeud = {}
local AF = AncientFeud
local GRIMVALE = Storage.Quest.U10_80.GrimvaleQuest

AF.STORAGE = GRIMVALE.AncientFeud
AF.DOOR = GRIMVALE.AncientFeudDoors -- the sanctum's door, opened by the phrase
AF.SHORTCUT = GRIMVALE.AncientFeudShortcut -- the quest is done: the Lairs door, the top statue, the column without the ring

-- the stage (AncientFeud.Questline)
AF.STAGE = {
	SENT = 1, -- Daniel Steelsoul sent the player to Domizian
	INVESTIGATE = 2, -- Domizian: investigate the Hyaena Lairs
	REPORTED = 3, -- the pact is real: find a way to stop it (Rhargu)
	TORCH = 4, -- Rhargu gave the torch
	TORCH_FAILED = 5, -- the torch did not burn the bone shrine
	RITUAL = 6, -- Domizian told the ritual and the phrase
	SHRINE_BURNT = 7, -- the blessed torch burnt the shrine
	KILLS = 8, -- Domizian: kill three hundred werehyaenas
	RING = 9, -- the Lion Ring: find Heliodor
	STATUE = 10, -- the statue: defeat the four beasts
	AUDIENCE = 11, -- the four items given: the mosaic leads to Heliodor
	HELIODOR = 12, -- Heliodor heard the story
	DONE = 13, -- Domizian's reward
}

AF.ITEM = {
	EMPTY_CASK = 33917,
	FULL_CASK = 33942,
	CAVE_RAT = 33946, -- a caught cave rat
	SALT = 33930,
	SALTED_RAT = 33916,
	NET = 31489,
	HYDRA_EGG = 4839,
	BOILED_EGG = 33947,
	HAUNCH = 12310,
	LIONS_MANE = 9691,
	TORCH = 34017,
	SPARKLING_TORCH = 34016,
	GOBLIN_CASK = 33948,
	GOBLIN_CASK_ACTIVE = 34078,
	FLOWER = 21389,
	PETALS = 34077,
	RING = 34080,
	MOSAIC_MANE = 34217,
	MOSAIC_HEAD = 34218,
	PAGODA = 34227,
	POT_CAMPFIRE = 2003,
	STUMP = 7958, -- a tree stump (owner's pick)
}
-- the cask from empty to full: each salted cave rat moves it one step
AF.CASK = { 33917, 33931, 33939, 33940, 33941, 33942 }

-- the four beasts behind the boss door and the item each one drops (TibiaWiki)
AF.BOSS_ITEMS = {
	["katex blood tongue"] = 34100,
	["utua stone sting"] = 34101,
	["yirkas blue scales"] = 34102,
	["srezz yellow eyes"] = 34103,
}
AF.BOSS_ITEM_LIST = { 34100, 34103, 34101, 34102 } -- Katex' blood, Srezz' eye, Utua's poison, Yirkas' egg

AF.KILLS_NEEDED = 300
AF.KILL_CREATURES = { "werehyaena", "werehyaena shaman" }
AF.NET_CHANCE = 20 -- percent: TibiaWiki "There's a 20% chance that you'll get a Cave Rat (Item)"

AF.POS = {
	pagoda = Position(33204, 32431, 10), -- missing on our map: created at startup (D-AF1)
	phraseDoor = Position(33124, 32261, 10),
	altar = Position(33097, 32267, 11), -- the north-east mosaic square in front of the book altar
	statue = Position(33116, 32307, 12),
	columnDown = Position(33092, 32314, 11),
	columnUp = Position(33090, 32279, 12),
	lowerSanctum = Position(33090, 32280, 12), -- where the column puts you down
	upperSanctum = Position(33092, 32315, 11), -- and up again
	topStatue = Position(33137, 32352, 5),
	anteRoomStatue = Position(33116, 32252, 10),
	anteRoom = Position(33117, 32252, 10),
	lionsRockTop = Position(33138, 32353, 5),
	heliodorRoom = Position(33131, 32322, 12), -- arrival next to Heliodor's mosaic
	statueRoom = Position(33122, 32309, 12), -- arrival next to the statue's mosaic
	stump = Position(33136, 32353, 5), -- on top of the Lion's Rock, west of the arrival square (created at startup)
}
-- the three places to investigate (TibiaWiki: walk near them; BR's places, our map's rooms)
AF.PLACES = {
	{ key = "PoolOfBlood", name = "the pool of blood", from = Position(33144, 32428, 11), to = Position(33156, 32438, 11) },
	{ key = "Stonepile", name = "the skulls on a stonepile", from = Position(33194, 32437, 11), to = Position(33207, 32446, 11) },
	{ key = "Pagoda", name = "the blood-stained pagoda", from = Position(33199, 32426, 10), to = Position(33211, 32437, 10) },
}
-- the bone shrine: the stones with the skull at the dragon skeleton
AF.SHRINE = { from = Position(33200, 32440, 11), to = Position(33201, 32441, 11), items = { 1783, 1784, 1785, 1786, 10876 } }

-- what players see. CipSoft's are word for word (TibiaWiki screenshots); "ours" = written for LunarisOT, no source has
-- them (deploy/LION-SANCTUM-DESIGN.md, D-AF2)
AF.MSG = {
	PLACE = "You found %s.", -- ours
	BOIL = "You boil the hydra egg.", -- ours
	CAUGHT = "You have caught a cave rat.",
	ESCAPED = "The rat slips through the net's holes and escapes.",
	SHRINE_FAILS = "You try to burn down the bone shrine but it doesn't catch fire. Maybe holy fire is needed here.",
	SHRINE_BURNS = "The bone shrine catches fire and you burn it down.", -- CipSoft: "und" (D-AF8)
	CHOP = "You chop the lion mane flower into small pieces.",
	SPRINKLE = "You sprinkle the chopped petals into the flame. The torch begins to sparkle.",
	WRONG_PLACE = "This is not the right place. The petals are lost.", -- ours
	STATUE_PROVE = "You have to prove that you are worthy of an audience with Heliodor.", -- ours (BR describes it)
	STATUE_ITEMS = "The items vanish. Walk over the mosaic to meet Heliodor.", -- ours
	NOT_WORTHY = "You are not worthy to travel by the lion's roar.", -- already in the datapack (the column)
	STUMP_MANES = "You find five lion's manes.", -- ours (the stump, D-AF15)
	STUMP_EMPTY = "The stump is empty.", -- ours
}

function AF.stage(player)
	return math.max(player:getStorageValue(AF.STORAGE.Questline), 0)
end

function AF.setStage(player, stage)
	player:setStorageValue(AF.STORAGE.Questline, stage)
	-- the Grimvale Quest's Quest Log start for either mission (The Curse Spreads, D-CS4)
	if stage >= 1 and player:getStorageValue(GRIMVALE.Started) ~= 1 then
		player:setStorageValue(GRIMVALE.Started, 1)
	end
end

function AF.flag(player, key)
	return player:getStorageValue(AF.STORAGE[key]) == 1
end

function AF.kills(player)
	return math.max(player:getStorageValue(AF.STORAGE.Kills), 0)
end

--- The Quest Log text reads flags and counters that are no quest keys: setting the stage again (the same value)
--- refreshes the quest tracker without a "questlog updated" message.
function AF.refresh(player)
	local stage = AF.stage(player)
	if stage > 0 then
		player:setStorageValue(AF.STORAGE.Questline, stage)
	end
end

--- Sets one of the investigation flags (PoolOfBlood, Stonepile, Pagoda, Skull).
function AF.setFlag(player, key)
	player:setStorageValue(AF.STORAGE[key], 1)
	AF.refresh(player)
end

--- Tibian night, 18:00 to 06:00 (real time xx:45 to xx:15): the only time a Skull talks (TibiaWiki).
function AF.isNight()
	local minutes = getWorldTime()
	return minutes < 6 * 60 or minutes > 18 * 60
end

--- The three places and the talking skull, all found.
function AF.investigated(player)
	for _, place in ipairs(AF.PLACES) do
		if not AF.flag(player, place.key) then
			return false
		end
	end
	return AF.flag(player, "Skull")
end

--- Rhargu's food (TibiaWiki): a haunch of boar, a hard-boiled hydra egg, five lion's manes and the full cask.
AF.FOOD = {
	{ id = 12310, count = 1 }, -- haunch of boar
	{ id = 33947, count = 1 }, -- hard-boiled hydra egg
	{ id = 9691, count = 5 }, -- lion's mane
	{ id = 33942, count = 1 }, -- the cask with five salted cave rats
}

function AF.hasFood(player)
	for _, food in ipairs(AF.FOOD) do
		if player:getItemCount(food.id) < food.count then
			return false
		end
	end
	return true
end

function AF.hasCask(player)
	for _, id in ipairs(AF.CASK) do
		if player:getItemCount(id) > 0 then
			return true
		end
	end
	return false
end

--- The stump on top of the Lion's Rock (TibiaWiki EN's spoiler: "you can get 5 lion's manes from the stump"; no source
--- says more, so our rule, owner 2026-10-02, D-AF15): five lion's manes once per character, only while Rhargu's
--- demand is open. Returns true when it gave them.
function AF.onStump(player)
	if player:getStorageValue(AF.STORAGE.RhargusDemand) ~= 1 or player:getStorageValue(AF.STORAGE.Stump) == 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.STUMP_EMPTY)
		return false
	end
	if player:getFreeCapacity() < ItemType(AF.ITEM.LIONS_MANE):getWeight(5) then
		player:sendCancelMessage(RETURNVALUE_NOTENOUGHCAPACITY)
		return false
	end
	player:addItem(AF.ITEM.LIONS_MANE, 5)
	player:setStorageValue(AF.STORAGE.Stump, 1)
	AF.refresh(player) -- "Rhargu's Demand" counts the manes
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.STUMP_MANES)
	return true
end

--- A place walked into (the zones in ancient_feud_places.lua): counts once, during the investigation.
function AF.onPlace(player, place)
	if AF.stage(player) ~= AF.STAGE.INVESTIGATE or AF.flag(player, place.key) then
		return false
	end
	AF.setFlag(player, place.key)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(AF.MSG.PLACE, place.name))
	return true
end

--- A lion's mane flower chopped into petals (kitchen knife, cleaver, small axe, obsidian knife, secret agent tools).
function AF.chopFlower(player, flower, toPosition)
	if not flower or not flower.itemid or flower.itemid ~= AF.ITEM.FLOWER then
		return false
	end
	flower:transform(AF.ITEM.PETALS, 1)
	local where = toPosition
	if not where or where.x == CONTAINER_POSITION then
		where = player:getPosition()
	end
	where:sendMagicEffect(CONST_ME_HITAREA)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.CHOP)
	return true
end

-- the phrase that opens the sanctum's door (Domizian: 'The sun guides our hearts. The moon guards our dreams')
local PHRASE = "the sun guides our hearts the moon guards our dreams"

function AF.normalize(text)
	local s = text:lower():gsub("[^%a]+", " ")
	s = s:gsub("^ +", ""):gsub(" +$", "")
	return s
end

--- Something a player said in normal chat (the listener in ancient_feud_events.lua): the phrase next to the door, after
--- Domizian told it, opens the door for good (D-AF10). Returns true when it opened (or was open).
function AF.onPhrase(player, text, talkType)
	if talkType ~= TALKTYPE_SAY and talkType ~= TALKTYPE_WHISPER and talkType ~= TALKTYPE_YELL then
		return false
	end
	if AF.normalize(text) ~= PHRASE then
		return false
	end
	local pos, door = player:getPosition(), AF.POS.phraseDoor
	if pos.z ~= door.z or math.max(math.abs(pos.x - door.x), math.abs(pos.y - door.y)) > 2 then
		return false
	end
	if AF.stage(player) < AF.STAGE.RITUAL then
		return false
	end
	if player:getStorageValue(AF.DOOR) < 1 then
		player:setStorageValue(AF.DOOR, 1)
	end
	door:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	return true
end

--- A werehyaena or werehyaena shaman died: one kill for each player the Moon Hunts rule credits (the damage map, a
--- summon's damage for its master, a party that really shares experience; staff never), from Daniel's "yes" until
--- Domizian's ring, up to three hundred.
function AF.onKill(monster)
	if monster:getMaster() or (monster.soulPit and monster:soulPit()) then
		return
	end
	if not MoonHunts or not MoonHunts.creditedPlayers then
		return
	end
	for _, player in ipairs(MoonHunts.creditedPlayers(monster)) do
		local stage = AF.stage(player)
		if stage >= AF.STAGE.SENT and stage <= AF.STAGE.KILLS then
			local kills = AF.kills(player)
			if kills < AF.KILLS_NEEDED then
				player:setStorageValue(AF.STORAGE.Kills, kills + 1)
				AF.refresh(player) -- the Quest Log counts the kills
			end
		end
	end
end

--- The reward chest (data/scripts/systems/reward_chest.lua): a participant who is on the boss step gets the boss's
--- item when the roll did not give it (TibiaWiki: each boss drops it; D-AF5). `loot` is the reward roll's table.
function AF.addBossItem(monsterType, player, loot)
	local itemId = monsterType and AF.BOSS_ITEMS[monsterType:name():lower()]
	if not itemId or not player or not loot or AF.stage(player) ~= AF.STAGE.STATUE then
		return loot
	end
	if (loot[itemId] and (loot[itemId].count or 0) > 0) or player:getItemCount(itemId) > 0 then
		return loot
	end
	loot[itemId] = { count = 1, gut = false }
	return loot
end

-- ---------------------------------------------------------------------------------------------------- Quest Log

local function found(player, key)
	return AF.flag(player, key) and "found" or "not yet"
end

local function have(player, itemId, count)
	return player:getItemCount(itemId) >= (count or 1) and "yes" or "no"
end

--- "An Ancient Feud" in the Quest Log: our own words (CipSoft's are not known, D-AF9).
function AF.questLog(player)
	local stage = AF.stage(player)
	local S = AF.STAGE
	if stage == S.SENT then
		return "Daniel Steelsoul heard that the curse has spread to the Darama Desert.\n\nFind his friend Domizian. He lives in a house at the harbour of Darashia."
	elseif stage == S.INVESTIGATE then
		return "Domizian fears that the werehyaenas made a pact with the undead of Drefia.\n\nInvestigate their lairs north of Darashia, at a large standing stone. A talking skull there speaks only at night.\n\n"
			.. string.format("Pool of blood: %s\nSkulls on a stonepile: %s\nBlood-stained pagoda: %s\nTalking skull: %s", found(player, "PoolOfBlood"), found(player, "Stonepile"), found(player, "Pagoda"), AF.flag(player, "Skull") and "heard" or "not yet")
			.. (AF.investigated(player) and "\n\nTell Domizian what you found." or "")
	elseif stage == S.REPORTED then
		return "The werehyaenas work together with the undead. Domizian asks you to find a way to stop this.\n\nTheir leader Rhargu lives in her own cave deep down in the lairs."
	elseif stage == S.TORCH then
		return "Rhargu gave you a torch made of sandalwood.\n\nBurn down the bone shrine at the dragon skeleton in the lairs with it."
	elseif stage == S.TORCH_FAILED then
		return "The bone shrine did not catch fire. Maybe holy fire is needed.\n\nAsk Domizian how to destroy it."
	elseif stage == S.RITUAL then
		return "Bless the torch's fire in the werelions' sanctum below the Lion's Rock. Its door opens with the phrase:\n'The sun guides our hearts. The moon guards our dreams.'\n\nChop a lion's mane flower into petals and sprinkle them into the flame, standing at the altar in the room with the mosaic of a sun and a moon.\n\nThen burn down the bone shrine."
	elseif stage == S.SHRINE_BURNT then
		return "You burnt down the bone shrine. The pact with the undead is broken.\n\nTell Domizian."
	elseif stage == S.KILLS then
		local kills = math.min(AF.kills(player), AF.KILLS_NEEDED)
		return string.format("Domizian asks you to kill three hundred werehyaenas and werehyaena shamans.\n\nKilled: %d of %d.", kills, AF.KILLS_NEEDED)
			.. (kills >= AF.KILLS_NEEDED and "\n\nTell Domizian." or "")
	elseif stage == S.RING then
		return "Domizian is a werelion. Heliodor, the werelions' king, exiled him. Find Heliodor in the lower part of the sanctum and tell him about the werehyaenas' pact with the undead.\n\nWear the Lion Ring and use the lion column in the south-west of the sanctum's upper floor. Down there, use the lion statue in the south-east."
	elseif stage == S.STATUE then
		return "Prove that you are worthy of an audience with Heliodor: defeat the four beasts behind the door in the north of the lower sanctum and bring their items to the statue.\n\n"
			.. string.format("Katex' blood: %s\nSrezz' eye: %s\nUtua's poison: %s\nYirkas' egg: %s", have(player, 34100), have(player, 34103), have(player, 34101), have(player, 34102))
	elseif stage == S.AUDIENCE then
		return "The statue took the four items.\n\nWalk over the mosaic next to it to meet Heliodor and tell him about the pact."
	elseif stage == S.HELIODOR then
		return "Heliodor will consider pardoning Domizian.\n\nTell Domizian in Darashia."
	elseif stage >= S.DONE then
		return "Heliodor will consider pardoning Domizian.\n\nDomizian trades with you now. The statue on top of the Lion's Rock and the door from the Hyaena Lairs lead to the sanctum."
	end
	return ""
end

--- "Rhargu's Demand" in the Quest Log (a mission of its own, TibiaWiki BR).
function AF.demandLog(player)
	if player:getStorageValue(AF.STORAGE.RhargusDemand) >= 2 then
		return "You brought Rhargu her food."
	end
	return "Rhargu wants food:\n\n"
		.. string.format("A haunch of boar: %s\nA hard-boiled hydra egg: %s\nFive lion's manes: %s\nThe cask with five salted cave rats: %s", have(player, AF.ITEM.HAUNCH), have(player, AF.ITEM.BOILED_EGG), have(player, AF.ITEM.LIONS_MANE, 5), have(player, AF.ITEM.FULL_CASK))
		.. "\n\nBoil a hydra egg on a campfire or an oven. Catch cave rats with a net, salt them and put them into the cask. Halif sells nets and Mugluf salt, both in Darashia."
end
