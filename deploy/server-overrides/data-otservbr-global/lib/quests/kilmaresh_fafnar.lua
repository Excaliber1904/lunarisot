-- LunarisOT (P0-F, quest lane 2, 2026-10-08): Fafnar's Wrath and Gifts for Moe, Eshaya's mission of the Kilmaresh Quest
-- (TibiaWiki "Kilmaresh Quest/Spoiler", TibiaWiki BR "Kilmaresh Quest"; truth sheet deploy/quests/truth/kilmaresh-quest.md).
-- Eshaya, leader of the Sapphire Blade, suspects the Ambassador of Rathleton of treason:
--   1. the Ambassador's house holds no proof (three clues, then the roof);
--   2. Urmahlullu's Ring of Secret Thoughts (every participant on this step gets one at the kill), given to the Ambassador
--      as a present, stores his memories; Moe steals it back for ten sphinx feathers and an hour ("Gifts for Moe");
--   3. the Librarian and Faloriel's hallucinogen lead into the Ambassador's Mind (drunk in the Temple of Bastesh with the
--      charged ring worn): three memory shards from earworms, each used once on the Memory Enlightener;
--   4. Eshaya grants the audience; the Empress takes the shards, gives the Sceptre of Sun and Sea and asks for five statues
--      of Fafnar in the catacombs to be blessed (four masks open the catacombs' doors); then the Sun Medal.
-- Whoever talks to the Empress without an audience is sent out of the palace (TibiaWiki "The Empress").
local F = {}
Kilmaresh.Fafnar = F
local LINES = KilmareshLines

-- the mission's keys, by their full paths (the quest audit follows them)
F.S = {
	Title = Storage.Quest.U12_20.KilmareshQuest.First.Title, -- 1 accepted, 2 done (the Sun Medal given)
	Investigating = Storage.Quest.U12_20.KilmareshQuest.Second.Investigating, -- 1 sent to the house, 5 nothing found, 6 the ring's legend told
	Clues = Storage.Quest.U12_20.KilmareshQuest.Second.Clues, -- the house's three clues, one bit each (F.CLUES)
	Recovering = Storage.Quest.U12_20.KilmareshQuest.Third.Recovering, -- 2 the ring shown to Eshaya, 3 given to the Ambassador
	Moe = Storage.Quest.U12_20.KilmareshQuest.Fourth.Moe, -- 1 hire a thief, 2 Moe's price, 3 feathers given, 4 the charged ring, 5 Eshaya sent to the librarian, 6 the librarian told
	MoeTimer = Storage.Quest.U12_20.KilmareshQuest.Fourth.MoeTimer, -- when Moe has stolen the ring (os.time)
	Memories = Storage.Quest.U12_20.KilmareshQuest.Fifth.Memories, -- 1 the librarian told, 2-4 memories seen, 5 the audience, 6 the Empress's favour
	Shards = Storage.Quest.U12_20.KilmareshQuest.Fifth.MemoriesShards, -- the shards used on the enlightener, one bit each
	Favor = Storage.Quest.U12_20.KilmareshQuest.Sixth.Favor, -- 1 the favour open, 11 done (2-10 were OTServBR's count of masks and statues: still open)
	Masks = Storage.Quest.U12_20.KilmareshQuest.Sixth.FourMasks, -- the masks ever found, one bit each (F.MASKS)
	Statues = Storage.Quest.U12_20.KilmareshQuest.Sixth.BlessedStatues, -- the statues blessed, one bit each (F.STATUES)
}

F.ITEM = {
	RING = 31263, -- Ring of Secret Thoughts (Urmahlullu the Weakened)
	CHARGED_RING = 31306, -- Ring of Secret Thoughts (Charged), from Moe
	FEATHER = 31437, -- Sphinx Feather
	FLASK = 31350, -- Flask of Hallucinogen (Faloriel)
	SHARDS = { 31354, 31355, 31356 }, -- blue, violet, green memory shard (earworms)
	SCEPTRE = 31414, -- Sceptre of Sun and Sea
	SUN_MEDAL = 31573,
	SMALL_EMERALD = 3032,
}
F.FEATHERS = 10 -- Moe's price (TibiaWiki BR)
F.MOE_WAIT = 60 * 60 -- "you must then wait 1 hour" (TibiaWiki)
F.FLASK_PRICE = 1000 -- Faloriel: "I'll give it to you for 1000 gold"
F.PALACE_DOOR = Position(33887, 31502, 7) -- where the Empress sends visitors without an audience (the palace's entrance, TibiaMaps "Palace and Library"; ours)

-- done: the Sun Medal given (Title 2), or OTServBR's own end (Favor 11; Kallimae's old code set 12) on characters it
-- finished before this rework (it never set Title 2)
function F.done(player)
	return player:getStorageValue(F.S.Title) >= 2 or player:getStorageValue(F.S.Favor) >= 11
end

-- a step changed keys the Quest Log reads through its text (the mission's own storage is Title): the engine's message
-- for a quest storage and the tracked missions refreshed, as Player.updateStorage does for quest keys. A character
-- OTServBR's code started has no Kilmaresh entry (it never set the Questline key): the entry appears now, and the
-- engine sends the message for it. (LunarisOT, playtest chat A, A3: through Player.sendQuestLogUpdate, so in an NPC's
-- answer it comes after the answer's last part, as the engine's own does now.)
function F.logUpdated(player)
	if Kilmaresh.startQuestLog(player) then
		return
	end
	player:sendQuestLogUpdate()
	player:refreshTrackedMissions()
end

-- ---------------------------------------------------------------- the Ambassador's house (33955-33959, 31501-31504, floors 4-2)
-- The pile of scrolls (floor 4), the half burnt scroll and the torn paper (floor 3): each tells its server message
-- (TibiaWiki) whenever it is used on the step and counts once; the roof (floor 2, startup/tables/tile.lua) ends the
-- search once all three were found. OTServBR demanded this order and said "You already investigated this." to any
-- other; no source gives an order (ours: any order).
F.CLUES = {
	[40029] = { bit = 1, message = "ambassadorScrolls" },
	[40030] = { bit = 2, message = "ambassadorBurntScroll" },
	[40031] = { bit = 4, message = "ambassadorTornPaper" },
}
F.ALL_CLUES = 7
F.ROOF_AID = 50307

function F.onClue(player, item)
	local clue = F.CLUES[item:getUniqueId()]
	local investigating = player:getStorageValue(F.S.Investigating)
	if not clue or investigating < 1 then
		return false
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.messages[clue.message][1])
	if investigating < 5 then
		player:setStorageValue(F.S.Clues, bit.bor(math.max(0, player:getStorageValue(F.S.Clues)), clue.bit))
	end
	return true
end

function F.onRoof(player)
	local investigating = player:getStorageValue(F.S.Investigating)
	if investigating >= 1 and investigating < 5 and player:getStorageValue(F.S.Clues) == F.ALL_CLUES then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.messages.ambassadorRoof[1])
		player:setStorageValue(F.S.Investigating, 5)
		F.logUpdated(player)
	end
	return true
end

-- ---------------------------------------------------------------- the Ring of Secret Thoughts
-- "All participating players will get a Ring of Secret Thoughts every time they defeat the boss until they complete this
-- mission" (TibiaWiki); the boss's loot gives it to 3.85% only. The reward chest (data/scripts/systems/reward_chest.lua)
-- calls Kilmaresh.addBossItem for every participant: a ring when the roll gave none, from Eshaya's word about the ring
-- until the ring is the Ambassador's.
F.RING_BOSS = "urmahlullu the weakened"

function F.addBossItem(monsterType, player, loot)
	if not monsterType or not player or not loot or monsterType:name():lower() ~= F.RING_BOSS then
		return loot
	end
	if player:getStorageValue(F.S.Investigating) < 6 or player:getStorageValue(F.S.Recovering) >= 3 then
		return loot
	end
	if not loot[F.ITEM.RING] or (loot[F.ITEM.RING].count or 0) < 1 then
		loot[F.ITEM.RING] = { count = 1, gut = false }
	end
	return loot
end

function Kilmaresh.addBossItem(monsterType, player, loot)
	return F.addBossItem(monsterType, player, loot)
end

-- ---------------------------------------------------------------- the four masks
-- Each opens its kind of the catacombs' doors (quest doors keyed to the mask's storage, startup/tables/door_quest.lua).
-- A mask can be found again whenever the player carries none of it (Wanted needs the ivory mask: "recover your Ivory
-- Mask from the previous missions, or get a new one", TibiaWiki), and at any time: the secret instructions that tell
-- where they are drop from cultists (TibiaWiki BR). OTServBR gave each mask once, only during the Empress's favour.
-- The texts are OTServBR's (no source records them).
F.MASKS = {
	gryphon = { bit = 1, item = 31369, door = Storage.Quest.U12_20.KilmareshQuest.Sixth.GryphonMask, found = "You have found a gryphon mask.", empty = "The gryphon nest is empty." },
	silver = { bit = 2, item = 31370, door = Storage.Quest.U12_20.KilmareshQuest.Sixth.SilverMask, found = "You have found a silver mask.", empty = "This palm is empty." },
	ivory = { bit = 4, item = 31371, door = Storage.Quest.U12_20.KilmareshQuest.Sixth.IvoryMask, found = "You hear a *click*. You can now lift the floor tile and discover a secret compartment. A mask made of ivory lies in it." },
	mirror = { bit = 8, item = 31372, door = Storage.Quest.U12_20.KilmareshQuest.Sixth.MirrorMask, found = "You have found a mirror mask.", empty = "The sarcophagus is empty." },
}
-- the places (startup/tables/item.lua ItemUnique): the gryphon nest (33841,31682,3), the palm on the island
-- (33780,31664,7), the sarcophagus under the sepulchre (33793,31553,8); the ankh mosaic in the library (33879,31490,6)
F.MASK_PLACES = { [40033] = "gryphon", [40034] = "silver", [40035] = "mirror" }
F.ANKH_MOSAIC = { [40032] = "ivory" }

local function giveMask(player, mask)
	if not Kilmaresh.give(player, mask.item, 1) then
		return false
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, mask.found)
	local found = math.max(0, player:getStorageValue(F.S.Masks))
	player:setStorageValue(F.S.Masks, bit.bor(found, mask.bit))
	player:setStorageValue(mask.door, 1)
	-- (the favour's text counts the masks)
	if bit.band(found, mask.bit) == 0 and F.favorOpen(player) then
		F.logUpdated(player)
	end
	return true
end

-- the nest, the palm, the sarcophagus
function F.onMaskPlace(player, item)
	local mask = F.MASKS[F.MASK_PLACES[item:getUniqueId()]]
	if not mask then
		return false
	end
	if player:getItemCount(mask.item) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, mask.empty)
		return true
	end
	giveMask(player, mask)
	return true
end

-- a small emerald on the ankh mosaic (data-otservbr-global/scripts/actions/other/gems.lua): the hidden compartment
function F.onAnkhMosaic(player, item, target)
	if type(target) ~= "userdata" or not target.getUniqueId or not F.ANKH_MOSAIC[target:getUniqueId()] then
		return false
	end
	local mask = F.MASKS.ivory
	if player:getItemCount(mask.item) > 0 then
		return false
	end
	if giveMask(player, mask) then
		item:remove(1)
	end
	return true
end

-- ---------------------------------------------------------------- the five statues of Fafnar (Kilmaresh Catacombs)
F.STATUES = { [40036] = 1, [40037] = 2, [40038] = 4, [40039] = 8, [40040] = 16 }
F.ALL_STATUES = 31
F.STATUE_IDS = { 31161, 31162 }

function F.favorOpen(player)
	local favor = player:getStorageValue(F.S.Favor)
	return favor >= 1 and favor <= 10
end

local function countBits(value)
	local n = 0
	for i = 0, 7 do
		if bit.band(math.max(0, value), bit.lshift(1, i)) ~= 0 then
			n = n + 1
		end
	end
	return n
end

-- the Sceptre of Sun and Sea used on a statue (the texts are OTServBR's: no source records them)
function F.onSceptre(player, item, target)
	-- a plain Use passes a table without methods (lesson L48)
	if type(target) ~= "userdata" or not target.isItem or not target:isItem() then
		return false
	end
	local bitValue = F.STATUES[target:getUniqueId()]
	if not bitValue or not table.contains(F.STATUE_IDS, target:getId()) then
		return false
	end
	local blessed = math.max(0, player:getStorageValue(F.S.Statues))
	if bit.band(blessed, bitValue) ~= 0 or F.done(player) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You already blessed this statue.")
		return true
	end
	if not F.favorOpen(player) then
		return false
	end
	player:setStorageValue(F.S.Statues, bit.bor(blessed, bitValue))
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You bless the statue.")
	target:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
	F.logUpdated(player)
	return true
end

function F.allStatues(player)
	return player:getStorageValue(F.S.Statues) == F.ALL_STATUES
end

-- ---------------------------------------------------------------- the Empress (npc/the_empress.lua)
-- The audience: the three shards taken, the sceptre given (or nothing, when it cannot be carried).
function F.grantFavor(player)
	if not Kilmaresh.hasAll(player, F.ITEM.SHARDS) or not Kilmaresh.give(player, F.ITEM.SCEPTRE, 1) then
		return false
	end
	for _, shard in ipairs(F.ITEM.SHARDS) do
		player:removeItem(shard, 1)
	end
	player:setStorageValue(F.S.Memories, 6)
	player:setStorageValue(F.S.Favor, 1)
	if player:getStorageValue(F.S.Statues) < 0 then
		player:setStorageValue(F.S.Statues, 0)
	end
	F.logUpdated(player)
	return true
end

-- the five statues blessed: the Sun Medal (or nothing, when it cannot be carried); the mission is done
function F.reward(player)
	if not Kilmaresh.give(player, F.ITEM.SUN_MEDAL, 1) then
		return false
	end
	player:setStorageValue(F.S.Favor, 11)
	player:setStorageValue(F.S.Title, 2)
	if Kilmaresh.Regalia then
		Kilmaresh.Regalia.sunAndSea(player) -- (one of the first five missions: lib/quests/kilmaresh_regalia.lua)
	end
	return true
end

-- ---------------------------------------------------------------- the Quest Log (catalog 059; texts ours)
function F.questLog(player)
	if F.done(player) then
		return "You exposed the Ambassador of Rathleton and saved Issavi from the cultists' earthquake. The Empress gave you the Sun Medal, one of the four parts of the Regalia of Suon."
	end
	if F.favorOpen(player) then
		return string.format("Bless the five statues of Fafnar in the catacombs beneath Issavi with the Sceptre of Sun and Sea, then return to the Empress. Four masks open the catacombs' doors.\n\nStatues blessed: %d/5\nMasks found: %d/4", countBits(player:getStorageValue(F.S.Statues)), countBits(player:getStorageValue(F.S.Masks)))
	end
	local memories = player:getStorageValue(F.S.Memories)
	if memories == 5 then
		return "Eshaya has granted you an audience with the Empress, four floors up in the palace. Bring the three memory shards."
	elseif memories == 4 then
		return "The memories prove that the Ambassador is a traitor. Report to Eshaya with the three memory shards."
	elseif memories >= 1 then
		return string.format("Buy a hallucinogen from Faloriel and drink it in the Temple of Bastesh while you wear the charged ring. In the Ambassador's mind, use a blue, a violet and a green memory shard on the Memory Enlightener.\n\nMemories seen: %d/3", memories - 1)
	end
	local moe = player:getStorageValue(F.S.Moe)
	if moe == 5 then
		return "Ask the librarian in the palace how to see the memories in the ring."
	elseif moe == 4 then
		return "Moe stole the ring back. Show it to Eshaya."
	elseif moe >= 1 then
		return "The Ambassador wears the ring. Find somebody in Issavi who can steal it back."
	end
	local recovering = player:getStorageValue(F.S.Recovering)
	if recovering == 3 then
		return "The Ambassador accepted the ring. Report to Eshaya."
	elseif recovering == 2 then
		return "Give the Ring of Secret Thoughts to the Ambassador as a present. He resides in the palace."
	end
	local investigating = player:getStorageValue(F.S.Investigating)
	if investigating >= 6 then
		return "Find a Ring of Secret Thoughts and show it to Eshaya. A monstrous being called Urmahlullu, in a tomb south of Issavi, is said to have one."
	elseif investigating == 5 then
		return "The Ambassador's house holds no evidence. Report to Eshaya."
	end
	return "Eshaya suspects the Ambassador of Rathleton of treason. Search his residence in the eastern part of Issavi for evidence."
end
-- (Gifts for Moe, a mission of its own in the Quest Log (TibiaWiki), reads Fourth.Moe: its texts are in the catalog.)
