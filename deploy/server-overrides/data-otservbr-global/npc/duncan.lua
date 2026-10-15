local internalNpcName = "Duncan"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 38/23/0/116, addons 1)
npcConfig.outfit = {
	lookType = 151,
	lookHead = 38,
	lookBody = 4,
	lookLegs = 1,
	lookFeet = 39,
	lookAddons = 1,
}

npcConfig.flags = {
	floorchange = false,
	profession = "sailor",
}
npcConfig.speechBubble = SPEECHBUBBLE_SAILOR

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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local storage = Storage.Quest.U7_8.PirateOutfits.PirateSabreAddon

	if table.contains({ "outfit", "addon" }, message) and player:getStorageValue(Storage.Quest.U7_8.PirateOutfits.PirateBaseOutfit) == 1 then
		npcHandler:say("You're talking about my sabre? Well, even though you earned our trust, you'd have to fulfill a task first before you are granted to wear such a sabre.", npc, creature)
	elseif MsgContains(message, "mission") then
		-- LunarisOT (P0-D): the atlas on his own storage, in any order with the other town missions
		-- (lib/quests/the_shattered_isles.lua); the tortoise egg once Ray's second mission is accepted, as before
		local SI = ShatteredIsles
		SI.migrate(player)
		local step = player:getStorageValue(SI.ST.SabrehavenDuncan)
		npcHandler:setTopic(playerId, 0)
		if SI.askingAround(player) and step < SI.DUNCAN.ASKED then
			npcHandler:say("I need a new quality atlas for our captains. Only one of the best will do it. I heard the explorers society sells the best, but only to members of a certain rank. You will have to get this rank or ask a high ranking member to buy it for you.", npc, creature)
			player:setStorageValue(SI.ST.SabrehavenDuncan, SI.DUNCAN.ASKED)
		elseif step == SI.DUNCAN.ASKED then
			npcHandler:say("Did you get an atlas of the explorers society as I requested?", npc, creature)
			npcHandler:setTopic(playerId, 6)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.RaysMission2) > 0 and player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TortoiseEggNargorDoor) < 0 then
			npcHandler:say("You did some impressive things. I think people here start considering you as one of us. But these are dire times and everyone of us is expected to give his best and even exceed himself. Do you think you can handle that?", npc, creature)
			npcHandler:setTopic(playerId, 7)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TortoiseEggNargorDoor) == 1 then
			npcHandler:say("Did you rescue one of those poor soon-to-be baby tortoises from Nargor?", npc, creature)
			npcHandler:setTopic(playerId, 8)
		elseif step >= SI.DUNCAN.DONE then
			-- CipSoft's transcript (s2ward, Duncan)
			npcHandler:say("People here tell the tales of your daring deeds. I don't need your help anymore, but you should ask Captain Striker if he has some important mission for you.", npc, creature)
		end
	elseif MsgContains(message, "task") then
		if player:getStorageValue(storage) < 1 then
			npcHandler:say("Are you up to the task which I'm going to give you and willing to prove you're worthy of wearing such a sabre?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		end
	elseif MsgContains(message, "eye patches") then
		if player:getStorageValue(storage) == 1 then
			npcHandler:say("Have you gathered 100 eye patches?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		end
	elseif MsgContains(message, "peg legs") then
		if player:getStorageValue(storage) == 2 then
			npcHandler:say("Have you gathered 100 peg legs?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		end
	elseif MsgContains(message, "hooks") then
		if player:getStorageValue(storage) == 3 then
			npcHandler:say("Have you gathered 100 hooks?", npc, creature)
			npcHandler:setTopic(playerId, 5)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			npcHandler:say({
				"Listen, the task is not that hard. Simply prove that you are with us and not with the pirates from Nargor by bringingme some of their belongings. ...",
				"Bring me 100 of their eye patches, 100 of their peg legs and 100 of their hooks, in that order. ...",
				"Have you understood everything I told you and are willing to handle this task?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif npcHandler:getTopic(playerId) == 2 then
			player:setStorageValue(storage, 1)
			player:setStorageValue(Storage.OutfitQuest.DefaultStart, 1) --this for default start of Outfit and Addon Quests
			npcHandler:say("Good! Come back to me once you have gathered 100 eye patches.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 3 then
			if player:removeItem(6098, 100) then
				player:setStorageValue(storage, 2)
				npcHandler:say("Good job. Alright, now bring me 100 peg legs.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			else
				npcHandler:say("You don't have it...", npc, creature)
			end
		elseif npcHandler:getTopic(playerId) == 4 then
			if player:removeItem(6126, 100) then
				player:setStorageValue(storage, 3)
				npcHandler:say("Nice. Lastly, bring me 100 pirate hooks. That should be enough to earn your sabre.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			else
				npcHandler:say("You don't have it...", npc, creature)
			end
		elseif npcHandler:getTopic(playerId) == 5 then
			if player:removeItem(6097, 100) then
				player:setStorageValue(storage, 4)
				npcHandler:say("I see, I see. Well done. Go to Morgan and tell him this codeword: 'firebird'. He'll know what to do.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			else
				npcHandler:say("You don't have it...", npc, creature)
			end
		elseif npcHandler:getTopic(playerId) == 6 then
			npcHandler:setTopic(playerId, 0)
			local SI = ShatteredIsles
			if player:getStorageValue(SI.ST.SabrehavenDuncan) == SI.DUNCAN.ASKED then
				if player:removeItem(6108, 1) then
					npcHandler:say("Indeed, what a fine work... the book I mean. Your work was acceptable all in all.", npc, creature)
					player:setStorageValue(SI.ST.SabrehavenDuncan, SI.DUNCAN.DONE)
					SI.townMissionFinished(player)
				else
					npcHandler:say("You don't have it...", npc, creature)
				end
			end
		elseif npcHandler:getTopic(playerId) == 7 then
			if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TortoiseEggNargorDoor) < 0 then
				npcHandler:say({
					"I am glad to hear this. Please listen. The pirates on Nargor are breeding tortoises. They think eating tortoises makes a hard man even harder. ...",
					"However I am quite fond of tortoises and can't stand the thought of them being eaten. So I convinced Captain Striker that I can train them to help us. As a substitute for rafts and such ...",
					"All I need is one tortoise egg from Nargor. This is the opportunity to save a tortoise from a gruesome fate! ...",
					"I will ask Sebastian to bring you there. Travel to Nargor, find their tortoise eggs and bring me at least one of them.",
				}, npc, creature)
				player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TortoiseEggNargorDoor, 1)
				npcHandler:setTopic(playerId, 0)
			end
		elseif npcHandler:getTopic(playerId) == 8 then
			if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TortoiseEggNargorDoor) == 1 then
				if player:removeItem(6125, 1) then
					npcHandler:say("A real tortoise egg ... I guess you are more accustomed to rescue some noblewoman in distress but you did something goodtoday.", npc, creature)
					player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TortoiseEggNargorDoor, 2)
					-- LunarisOT (P0-D): no reputation (TibiaWiki: "You will get no direct reward for this side mission"):
					-- it set 16, the catapult then refused Ray's sabotage, or a late egg set Cordial back to Friendly
					if player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline) >= 9 then
						player:addAchievement("Animal Activist")
					end
					npcHandler:setTopic(playerId, 0)
				else
					npcHandler:say("You don't have it...", npc, creature)
					npcHandler:setTopic(playerId, 0)
				end
			end
		end
	elseif MsgContains(message, "no") then
		if npcHandler:getTopic(playerId) >= 1 then
			npcHandler:say("Then no.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	end
	return true
end

-- LunarisOT (P0-D): CipSoft's greeting (s2ward transcript, Duncan)
npcHandler:setMessage(MESSAGE_GREET, "Hi |PLAYERNAME|, come closer. Have a look at my {wares} and such.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/shattered_isles.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/.../Duncan.txt; copy in deploy/n3/src/shattered_isles): the plain topics (P0-D); the quest's words stay in the NPC's quest code (lib/quests/the_shattered_isles.lua)
-- highlights of ours (D108, for the owner to confirm): liberty bay, thais
keywordHandler:addKeyword({ "liberty bay", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I consider home as the place where I can make a good deal. Right now that is here and not Liberty Bay." })
keywordHandler:addKeyword({ "plantation", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The plantations are sometimes raided by the pirates from Nargor." })
keywordHandler:addKeyword({ "wyrmslicer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He has ruined me a few deals and gives the captains a headache now and then." })
keywordHandler:addKeyword({ "charlotta", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That old hag has a sharp tongue, I tell you." })
keywordHandler:addKeyword({ "excalibug", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "If you ever stumble upon that weapon, I know some persons that are interested in buying it for a decent price." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I heard that he is buried here on the isles or something like that. Speaking of that, I should sell some 'original Ferumbras bones' to some necromancers." })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some say it does not matter who is in charge, but to the people, who came here to live their lives in freedom, it matters a lot." })
keywordHandler:addKeyword({ "loveless", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I wonder if he was born with a silver spoon in his mouth or if he earned all his wealth by himself. Be it as it may, nowadays he does not only run his business but the whole town." })
keywordHandler:addKeyword({ "theodore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I wonder if he was born with a silver spoon in his mouth or if he earned all his wealth by himself. Be it as it may, nowadays he does not only run his business but the whole town." })
keywordHandler:addKeyword({ "chondur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That Chondur knows how to exploit people's superstition. Not that I would blame him. He actually has certain powers at his command." })
keywordHandler:addKeyword({ "natives", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ha, that's what they call us. Who cares." })
keywordHandler:addKeyword({ "striker", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Striker is a fine man. A bit too picky with his targets for my taste, but still the best leader around here." })
keywordHandler:addKeyword({ "tristan", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "One of the Thaians in that bastion east of {Liberty Bay}." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Carlin should seize the opportunity to trade with us much more often than they do now, but I guess they fear to get into trouble with {Thais}." })
keywordHandler:addKeyword({ "isolde", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "One of the Thaians in that bastion east of {Liberty Bay}." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Pirate is an ugly word for somebody that is just fighting for things that belong to him anyway." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For all you may say, the Venoreans know how to earn some profit. At least for that I must respect them." })
keywordHandler:addKeyword({ "voodoo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some sort of magic as far as I know." })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The quara are bad for business Even if they attack our enemies it is our loss in the long run." })
keywordHandler:addKeyword({ "sugar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We plunder a lot of sugar from the ships. It is hard to sell though." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I think there is too much competition in such huge cities to run a decent business." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, I heard some superstitious folk in {Liberty Bay} formed some sort of cult. What a waste of time." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It must be fun to be the king." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am Duncan." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am responsible for all kind of equipment here." })
keywordHandler:addKeyword({ "rum", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Rum is the liquid gold of the isles." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "pirate tapestry", clientId = 5615, buy = 40 },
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

npcType:register(npcConfig)
