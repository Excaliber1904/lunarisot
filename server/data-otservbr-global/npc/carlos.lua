local internalNpcName = "Carlos"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 114/94/86/114, addons 3)
npcConfig.outfit = {
	lookType = 132,
	lookHead = 114,
	lookBody = 113,
	lookLegs = 86,
	lookFeet = 114,
	lookAddons = 3,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Hmm, we should do something about your outfit." },
	{ text = "Ah, another adventurer. Let's talk a little." },
	{ text = "Psst! Come over here for a little trade." },
	{ text = "Hello, hello! Don't be shy, I don't bite." },
	{ text = "By the way, if you want to look at old hints again, find the 'Help' button near your inventory and select 'Tutorial Hints'." },
}

-- Npc shop
npcConfig.shop = {
	{ itemName = "ham", clientId = 3582, sell = 2, count = 1 },
	{ itemName = "meat", clientId = 3577, sell = 2, count = 1 },
}
-- On buy npc shop message
npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end
-- On sell npc shop message
npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end
-- On check npc shop message (look item)
npcType.onCheckItem = function(npc, player, clientId, subType) end

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onMove = function(npc, creature, fromPosition, toPosition)
	npcHandler:onMove(npc, creature, fromPosition, toPosition)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

local storeTalkCid = {}

local function greetCallback(npc, creature)
	local player = Player(creature)
	local playerId = player:getId()

	if player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) < 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Be greeted, |PLAYERNAME|! As a tailor and merchant I have to say - we need to do something about your {outfit}, shall we?")
		player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 1)
		player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 1)
		storeTalkCid[playerId] = 1
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Hey, I thought you were going to run away, but luckily you came back. I'll show you how to change your {outfit}, okay?")
		storeTalkCid[playerId] = 1
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 2 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back! You know, after providing my little outfit service, I like to ask a little favour of you. Can you {help} me?")
		storeTalkCid[playerId] = 2
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 3 then
		npcHandler:setMessage(MESSAGE_GREET, "Oh hey |PLAYERNAME|, you didn't answer my question yet - could you help me get some {food}? I'll even give you some gold for it.")
		storeTalkCid[playerId] = 3
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 4 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back |PLAYERNAME|, I hope you changed your mind and will bring me some {meat}? I'll even give you some gold for it.")
		storeTalkCid[playerId] = 4
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 5 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back, |PLAYERNAME|! Did you have a successful hunt and carry a piece of {meat} or ham with you?")
		storeTalkCid[playerId] = 5
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 6 then
		if player:getItemCount(3577) > 0 or player:getItemCount(3582) > 0 then
			-- LunarisOT (playtest chat A, A5): the player's name (OTServBR had a character's name written in)
			npcHandler:setMessage(MESSAGE_GREET, "Welcome back, |PLAYERNAME|! Do you still have that piece of meat or ham? If so, please ask me for a {trade} and I'll give you some gold for it.")
			storeTalkCid[playerId] = 6
		else
			-- LunarisOT (A5, here and in the two branches below): his line, and no talk (he sends the player on): the library
			-- started one when the callback returned true, whatever it removed before (N1's trap 1)
			npcHandler:say("Welcome back, |PLAYERNAME|! Where did you put that delicious piece of food? Did you eat it yourself? Well, if you find another one, please come back.", npc, creature)
			return false
		end
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 7 then
		npcHandler:say("Hey there, |PLAYERNAME|! Well, that's how trading with NPCs like me works. I think you are ready now to cross the bridge to Rookgaard! Take care!", npc, creature)
		player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 7)
		player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 8)
		return false
	elseif player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage) == 8 then
		npcHandler:say("Hello again, |PLAYERNAME|! What are you still doing here? You should head over the bridge to Rookgaard village now!", npc, creature)
		return false
	end
	return true
end

-- his last words in the tutorial (three branches say them)
local READY_LINES = {
	"Well, that's how trading with NPCs like me works. I think you are ready now to cross the bridge to Rookgaard, just follow the path to the northwest. Good luck, |PLAYERNAME|! ...",
	"And by the way: if you thought all of this was boring and you'd rather skip the tutorial with your next character, just say 'skip tutorial' to Santiago. ...",
	"Then you'll miss out on those nice items and experience though. Hehehe! It's your choice. Well, take care for now!",
}

-- LunarisOT (playtest chat A, A1): the talk ends once Carlos' last part is said (ending it cancels the parts not yet
-- said, NpcHandler:removeInteraction): the first part 1 s after the player's line, then the library's pause after each
-- part (NpcHandler:talkGap, NpcTalkPace), and half a second to read. By ids (no object kept across addEvent), and with a
-- token, so that an older release never ends a newer talk (L54).
local releaseTokens = {}

local function releasePlayer(npcId, playerId, token)
	if releaseTokens[playerId] ~= token then
		return
	end
	releaseTokens[playerId] = nil
	local npc, player = Npc(npcId), Player(playerId)
	if not npc or not player then
		return
	end

	npcHandler:removeInteraction(npc, player)
	npcHandler:resetNpc(npc, player)
end

local function releaseAfter(npc, player, lines)
	local wait = 1000
	for i = 2, #lines do
		wait = wait + npcHandler:talkGap(lines[i - 1])
	end
	local playerId = player:getId()
	releaseTokens[playerId] = (releaseTokens[playerId] or 0) + 1
	addEvent(releasePlayer, wait + 500, npc:getId(), playerId, releaseTokens[playerId])
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if table.contains({ "yes", "help", "ok" }, message) then
		if storeTalkCid[playerId] == 1 then
			npcHandler:say("Very well. Just choose an outfit and a colour combination that suits you. You can open this dialogue anytime by right-clicking on yourself and selecting 'Set Outfit'. Just try it and then talk to me again!", npc, creature)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 2)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 2)
			player:sendTutorial(12)
			npcHandler:removeInteraction(npc, creature)
			npcHandler:resetNpc(npc, creature)
		elseif storeTalkCid[playerId] == 2 then
			npcHandler:say("You see, I'm quite hungry from standing here all day. Could you get me some {food}?", npc, creature)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 3)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 3)
			storeTalkCid[playerId] = 3
		elseif storeTalkCid[playerId] == 3 then
			npcHandler:say("Thank you! I would do it myself, but I don't have a weapon. Just kill a few rabbits or deer, loot food from them and bring me one piece of {meat} or ham, will you?", npc, creature)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 4)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 4)
			storeTalkCid[playerId] = 4
		elseif storeTalkCid[playerId] == 4 then
			npcHandler:say("Splendid. I'll be awaiting your return eagerly. Don't forget that you can click on the 'Chase Opponent' button to run after those fast creatures. Good {bye} for now!", npc, creature)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 5)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 5)
			npcHandler:removeInteraction(npc, creature)
			npcHandler:resetNpc(npc, creature)
		elseif storeTalkCid[playerId] == 5 then
			if player:getItemCount(3577) > 0 or player:getItemCount(3582) > 0 then
				npcHandler:say("What's that delicious smell? That must be a piece of meat! Please hurry, simply ask me for a {trade} and I'll give you two gold pieces for it!", npc, creature)
				player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 6)
				player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 6)
				player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcTradeStorage, 1)
				storeTalkCid[playerId] = 6
			else
				npcHandler:say("Hmm. No, I don't think you have something with you that I'd like to eat. Please come back once you looted a piece of meat or a piece of ham from a rabbit or deer.", npc, creature)
				npcHandler:removeInteraction(npc, creature)
				npcHandler:resetNpc(npc, creature)
			end
		elseif storeTalkCid[playerId] == 7 then
			npcHandler:say(READY_LINES, npc, creature)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 7)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 8)
			releaseAfter(npc, player, READY_LINES) -- LunarisOT (A1): it ended the talk at once, and none of the three parts was said
		end
	elseif MsgContains(message, "outfit") then
		if storeTalkCid[playerId] == 1 then
			npcHandler:say(READY_LINES, npc, creature)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 7)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 8)
			releaseAfter(npc, player, READY_LINES) -- LunarisOT (A1): it ended the talk after 1 s, with only the first part said
		end
	elseif MsgContains(message, "ready") then
		if storeTalkCid[playerId] == 7 then
			npcHandler:say(READY_LINES, npc, creature)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosQuestLog, 7)
			player:setStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcGreetStorage, 8)
			releaseAfter(npc, player, READY_LINES) -- LunarisOT (A1): it ended the talk 5 s on, the moment the third part was due
		end
	end
	return true
end

local function onTradeRequest(npc, creature)
	local player = Player(creature)
	local playerId = player:getId()

	if player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.CarlosNpcTradeStorage) ~= 1 then
		return false
	end

	return true
end

local function onReleaseFocus(npc, creature)
	local playerId = creature:getId()
	storeTalkCid[playerId] = nil
end

npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
npcHandler:setCallback(CALLBACK_GREET, greetCallback)

npcHandler:setMessage(MESSAGE_SENDTRADE, "Very nice! Food for me! Sell it to me, fast! Once you sold your food to me, just say {ready} to let me know you are done.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye |PLAYERNAME|!.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye traveller and enjoy your stay on Rookgaard.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
