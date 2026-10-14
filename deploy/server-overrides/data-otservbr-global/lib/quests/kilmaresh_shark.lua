-- LunarisOT (P0-F, quest lane 2, 2026-10-08): A Shark in Need, Ninev's mission of the Kilmaresh Quest (TibiaWiki
-- "Kilmaresh Quest/Spoiler", TibiaWiki BR "Kilmaresh Quest" and "Ninev"; truth sheet deploy/quests/truth/kilmaresh-quest.md).
-- Optional and open to anyone (TibiaWiki BR: it "não afeta o andamento da quest"). Ninev, priestess of Bastesh in the
-- temple of Issavi, looks after a shark a sea serpent wounded and asks for a healing salve that resists salt water: a box
-- with balm from the ashes in the cemetery north of the city, greasy wool from a live sheep (the Ritual Scissors; it may
-- fail and the sheep run off, TibiaWiki BR), the wool worked into the balm (a recipe in a book in a tomb tells how). She
-- gives the Golden Sea Horse Figurine. It had no code at all: Ninev spoke a Thais priest's template.
local S = {}
Kilmaresh.Shark = S
local LINES = KilmareshLines

-- the mission's key, by its full path (the quest audit follows it)
S.S = {
	Mission = Storage.Quest.U12_20.KilmareshQuest.Shark.Mission, -- 1 the salve asked for, 2 done (the figurine given)
}
S.ITEM = {
	RECIPE = 31720, -- Recipe
	WOOL = 31725, -- Greasy Wool
	BALM = 31726, -- Box with Balm
	WATERPROOF = 31634, -- Box with Waterproof Balm
	FIGURINE = 31911, -- Golden Sea Horse Figurine
}
-- the places (our map): the book in the tomb (TibiaWiki BR 33853,31431,9; the book stands one square south) and the
-- ashes on a campfire in the cemetery north of the city (TibiaWiki 33878,31439,7; TibiaWiki BR 33878,31440,7). The book's
-- square can be walked on: its Action goes by the unique id startup/tables/item.lua gives the book (which also keeps it
-- from being carried off), never by the square: Canary finds no Action at all for an item a player carries while they
-- stand on a square that has one (Actions::getAction), so their potions, runes and food would do nothing there. The
-- ashes cannot be walked on.
S.BOOK = Position(33853, 31432, 9)
S.BOOK_UID = 57549
S.ASHES = Position(33878, 31439, 7)
S.SCISSORS = 31327 -- Ritual Scissors (the sarcophagus below the library, actions_scissors.lua)
S.SHEAR_CHANCE = 50 -- percent (ours: no source gives the chance)
S.TOPIC_SHARK, S.TOPIC_CURE = 1, 2

local function part(line, pattern)
	return line:match(pattern) or line
end

function S.step(player)
	return math.max(0, player:getStorageValue(S.S.Mission))
end

local function running(player)
	return S.step(player) == 1
end

-- ours: her request again, from her own line
local function request()
	return part(LINES.ninev.accepted[1], "(What I need is.-%.)")
end

-- the report: the figurine into the bags first, then the balm goes (or the figurine back), the mission done
function S.reward(player)
	if not running(player) or player:getItemCount(S.ITEM.WATERPROOF) < 1 then
		return false
	end
	if not Kilmaresh.give(player, S.ITEM.FIGURINE, 1) then
		return false
	end
	if not player:removeItem(S.ITEM.WATERPROOF, 1) then
		player:removeItem(S.ITEM.FIGURINE, 1)
		return false
	end
	player:setStorageValue(S.S.Mission, 2)
	if Kilmaresh.Regalia then
		Kilmaresh.Regalia.sunAndSea(player) -- (one of the first five missions: lib/quests/kilmaresh_regalia.lua)
	end
	return true
end

-- ---------------------------------------------------------------- Ninev (npc/ninev.lua)
-- "shark" and its "yes"; "mission"/"help" (both "Did you find the cure?": TibiaWiki BR's quest page and her page) and
-- their "yes"/"no". True when the message was the mission's.
function S.ninevSay(npcHandler, npc, creature, player, message)
	local lines = LINES.ninev
	local playerId = player:getId()
	local step = S.step(player)

	if MsgContains(message, "shark") then
		npcHandler:setTopic(playerId, 0)
		if step < 1 then
			npcHandler:say(lines.shark, npc, creature)
			npcHandler:setTopic(playerId, S.TOPIC_SHARK)
			return true
		elseif step == 1 then
			npcHandler:say(request(), npc, creature)
			return true
		end
		return false
	end
	if MsgContains(message, "mission") or MsgContains(message, "help") then
		npcHandler:setTopic(playerId, 0)
		if step == 1 then
			npcHandler:say(lines.cureAsk, npc, creature)
			npcHandler:setTopic(playerId, S.TOPIC_CURE)
			return true
		end
		return false
	end

	local topic = npcHandler:getTopic(playerId)
	if topic ~= S.TOPIC_SHARK and topic ~= S.TOPIC_CURE then
		return false
	end
	npcHandler:setTopic(playerId, 0)
	if MsgContains(message, "yes") then
		if topic == S.TOPIC_SHARK and step < 1 then
			player:setStorageValue(S.S.Mission, 1)
			Kilmaresh.startQuestLog(player)
			npcHandler:say(lines.accepted, npc, creature)
		elseif topic == S.TOPIC_CURE and step == 1 then
			if player:getItemCount(S.ITEM.WATERPROOF) < 1 then
				npcHandler:say(request(), npc, creature)
			elseif S.reward(player) then
				npcHandler:say(lines.reward, npc, creature)
			end
		end
		return true
	end
	if MsgContains(message, "no") then
		if topic == S.TOPIC_CURE then
			npcHandler:say(lines.hurry, npc, creature)
		end
		return true
	end
	return false
end

-- ---------------------------------------------------------------- the salve's parts (while the mission runs)
-- The words are ours (no source records them), as Midnight Rituals' tools; outside the mission the book and the ashes
-- are what they were.

-- the book in the tomb: the recipe for whoever carries none
function S.onBook(player)
	if not running(player) or player:getItemCount(S.ITEM.RECIPE) > 0 then
		return false
	end
	if Kilmaresh.give(player, S.ITEM.RECIPE, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a recipe.")
	end
	return true
end

-- the ashes: a box with balm for whoever carries neither box
function S.onAshes(player)
	if not running(player) or player:getItemCount(S.ITEM.BALM) > 0 or player:getItemCount(S.ITEM.WATERPROOF) > 0 then
		return false
	end
	if Kilmaresh.give(player, S.ITEM.BALM, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a box with balm.")
	end
	return true
end

-- the sarcophagus below the library: the Ritual Scissors for whoever carries none during the mission (TibiaWiki BR's
-- walkthrough of A Shark in Need sends players there; Midnight Rituals' own use of it comes first, actions_scissors.lua)
function S.onSarcophagus(player)
	if not running(player) then
		return false
	end
	if player:getItemCount(S.SCISSORS) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "It is empty.")
		return true
	end
	if Kilmaresh.give(player, S.SCISSORS, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found " .. ItemType(S.SCISSORS):getArticle() .. " " .. ItemType(S.SCISSORS):getName() .. ".")
	end
	return true
end

-- the Ritual Scissors on a live sheep (a wild one, no summon): greasy wool, or the sheep runs off (ours: it leaves the
-- world, as an animal from the net)
function S.onSheep(player, item, target)
	if type(target) ~= "userdata" or not target.isCreature or not target:isCreature() or not target:isMonster() then
		return false
	end
	if target:getMaster() or target:getName():lower() ~= "sheep" or not running(player) then
		return false
	end
	if math.random(100) <= S.SHEAR_CHANCE then
		Kilmaresh.give(player, S.ITEM.WOOL, 1)
		return true
	end
	local pos = target:getPosition()
	target:remove()
	pos:sendMagicEffect(CONST_ME_POFF)
	return true
end

-- greasy wool used with the box with balm (the wool is "use with" in the client, the box is not): the box becomes the
-- waterproof balm, one wool goes (the box first, back again if the wool cannot go)
function S.onWool(player, item, target)
	if type(target) ~= "userdata" or not target.isItem or not target:isItem() or target:getId() ~= S.ITEM.BALM then
		return false
	end
	if not target:transform(S.ITEM.WATERPROOF) then
		return true
	end
	if not item:remove(1) then
		target:transform(S.ITEM.BALM)
		return true
	end
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	return true
end

-- ---------------------------------------------------------------- the Quest Log (catalog 059; texts ours)
function S.questLog(player)
	if S.step(player) >= 2 then
		return "You brought Ninev a box with waterproof balm for the wounded shark in the temple of Issavi. She gave you the Golden Sea Horse Figurine."
	end
	return "Ninev, priestess of Bastesh in the temple of Issavi, looks after a shark a sea serpent wounded. She needs a healing salve that resists salt water. A book in a tomb in the cemetery north of the city holds a recipe."
end
