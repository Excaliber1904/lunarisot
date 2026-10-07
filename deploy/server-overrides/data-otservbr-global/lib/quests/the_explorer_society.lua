-- LunarisOT (P0-D, quest lane 1): The Explorer Society (truth sheet deploy/quests/truth/the-explorer-society.md).
-- Angus (Port Hope) and Mortimer (Northport) share one dialogue: the joining, the missions of the four ranks, the
-- spectral stone between the two bases and the society's buy-back topics. As in real Tibia at 15.11:
--   - the missions of the first three ranks can be taken and handed in in any order, several at once (TibiaWiki "The
--     Explorer Society Quest/Spoiler": "You can complete them in any order"; TibiaWiki BR: "as missões podem ser
--     iniciadas e entregues de uma vez só"); the explorer's four missions come one after another;
--   - a rank is reached when the three missions of the rank below are done.
-- QuestLine (other quests read it) keeps its meaning: >= 5 a member (Wyrdin), >= 35 a relic hunter (Berenice, the
-- atlas), >= 44 an explorer (Habdel and Ishina), >= 56 The Astral Portals done (the portals, the pearls). Inside ranks I
-- to III it stays at the rank's floor; the explorer's missions raise it step by step, as before.
ExplorerSociety = ExplorerSociety or {}
local ES = ExplorerSociety
ES.ST = Storage.Quest.U7_6.ExplorerSociety

ES.RANK_NAMES = { "novice", "journeyman", "relic hunter", "explorer" }
ES.RANK_FLOOR = { 5, 26, 35, 44 }

-- topics of this dialogue (the NPC files keep their own, The New Frontier's, below 100)
ES.TOPIC = {
	JOIN = 101, JOIN_TASK = 102, PICKAXE = 103,
	ICE_OFFER = 104, ICE_ASK = 105, ICE_MELTED = 106,
	BUTTERFLY_OFFER = 107, BUTTERFLY_ASK = 108,
	PLANT_OFFER = 109, PLANT_ASK = 110,
	ECTO_HELP = 113, ECTO_READY = 114, ECTO_ASK = 115,
	DRESS_OFFER = 116, DRESS_ASK = 117,
	STONE_OFFER = 118,
	RATHA = 119, HAMMER = 120, BROOCH = 121,
	-- the missions of ES.SIMPLE: this base + the mission's index (the topic names the mission, no table per player)
	SIMPLE_OFFER = 150, SIMPLE_ASK = 170,
}

local ITEM = {
	PICKAXE = 4845, ICE_PICK = 4872, ICICLE = 4837,
	BUTTERFLY_KIT = 4863, BOTANIST = 4867,
	ECTO_EMPTY = 4852, ECTO_FULL = 4853, SPECTRAL_DRESS = 4836, SPECTRAL_STONE = 4840,
	PEARL = 5021, CROWN_BACKPACK = 9605, PLATINUM = 3035,
	SKULL_OF_RATHA = 3207, GIANT_SMITHHAMMER = 3208, EXPLORER_BROOCH = 4871,
}

-- The missions of ranks I to III with one item to bring (TibiaWiki's transcripts; item ids from TibiaWiki's item pages:
-- wrinkled parchment 4846, strange powder 4838; OTServBR had 173 "parchment" and 13974, another quest's powder).
ES.SIMPLE = {
	{
		words = { "lizard urn" }, rank = 2, key = "TheLizardUrn", start = 27, found = 28, done = 29, door = "ChorurnDoor", item = 4847,
		offer = "The explorer society would like to acquire an ancient urn which is some sort of relic to the lizard people of Tiquanda. Would you like to accept this mission?",
		accept = {
			"You have indeed the spirit of an adventurer! In the south-east of Tiquanda is a small settlement of the lizard people ...",
			"Beneath the newly constructed temple there, the lizards hide the said urn. Our attempts to acquire this item were without success ...",
			"Perhaps you are more successful.",
		},
		ask = "Did you manage to get the ancient urn?",
		thanks = "Yes, that is the prized relic we have been looking for so long. You did a great job, thank you.",
	},
	{
		words = { "bonelord" }, rank = 2, key = "TheBonelordSecret", start = 30, found = 31, done = 32, door = "BonelordsDoor", item = 4846,
		offer = {
			"We want to learn more about the ancient race of bonelords. We believe the black pyramid north east of Darashia was originally built by them ...",
			"We ask you to explore the ruins of the black pyramid and look for any signs that prove our theory. You might probably find some document with the numeric bonelord language ...",
			"That would be sufficient proof. Would you like to accept this mission?",
		},
		accept = {
			"Excellent! So travel to the city of Darashia and then head north-east for the pyramid ...",
			"If any documents are left, you probably find them in the catacombs beneath. Good luck!",
		},
		ask = "Have you found any proof that the pyramid was built by bonelords?",
		thanks = "You did it! Excellent! The scientific world will be shaken by this discovery!",
	},
	{
		words = { "orc powder" }, rank = 2, key = "TheOrcPowder", start = 33, found = 34, done = 35, door = "OrcDoor", item = 4838,
		offer = {
			"It is commonly known that orcs of Uldereks Rock use some sort of powder to increase the fierceness of their war wolves and berserkers ...",
			"What we do not know are the ingredients of this powder and its effect on humans ...",
			"So we would like you to get a sample of the aforesaid powder. Do you want to accept this mission?",
		},
		accept = {
			"You are a brave soul. As far as we can tell, the orcs maintain some sort of training facility in some hill in the north-east of their city ...",
			"There you should find lots of their war wolves and hopefully also some of the orcish powder. Good luck!",
		},
		ask = "Did you acquire some of the orcish powder?",
		thanks = "You really got it? Amazing! Thank you for your efforts.",
	},
	{
		words = { "elven poetry" }, rank = 3, key = "TheElvenPoetry", start = 36, found = 37, done = 38, door = "ElvenDoor", item = 4844,
		offer = {
			"Some high ranking members would like to study elven poetry. They want the rare book 'Songs of the Forest' ...",
			"For sure someone in Ab'Dendriel will own a copy. So you would just have to ask around there. Are you willing to accept this mission?",
		},
		accept = "Excellent. This mission is easy but nonetheless vital. Travel to Ab'Dendriel and get the book.",
		ask = "Did you acquire a copy of 'Songs of the Forest' for us?",
		thanks = "Let me have a look! Yes, that's what we wanted. A copy of 'Songs of the Forest'. I won't ask any questions about those bloodstains.",
	},
	{
		words = { "memory stone" }, rank = 3, key = "TheMemoryStone", start = 39, found = 40, done = 41, door = "MemoryStoneDoor", item = 4841,
		offer = {
			"We acquired some knowledge about special magic stones. Some lost civilisations used it to store knowledge and lore, just like we use books ...",
			"The wisdom in such stones must be immense, but so are the dangers faced by every person who tries to obtain one...",
			"As far as we know the ruins found in the north-west of Edron were once inhabited by beings who used such stones. Do you have the heart to go there and to get us such a stone?",
		},
		accept = "In the ruins of north-western Edron you should be able to find a memory stone. Good luck.",
		ask = "Were you able to acquire a memory stone for our society?",
		thanks = "A flawless memory stone! Incredible! It will take years even to figure out how it works but what an opportunity for science, thank you!",
	},
	{
		words = { "rune writings" }, rank = 3, key = "TheRuneWritings", start = 42, found = 43, done = 44, give = 4842, item = 4843,
		offer = {
			"We would like to study some ancient runes that were used by the lizard race. We suspect some relation of the lizards to the founders of Ankrahmun ...",
			"Somewhere under the ape infested city of Banuta, one can find dungeons that were once inhabited by lizards...",
			"Look there for an atypical structure that would rather fit to Ankrahmun and its Ankrahmun Tombs. Copy the runes you will find on this structure...",
			"Are you up to that challenge?",
		},
		accept = "Excellent! Here, take this tracing paper and use it on the object you will find there to create a copy of the ancient runes.",
		ask = "Did you create a copy of the ancient runes as requested?",
		thanks = "It's a bit wrinkled but it will do. Thanks again.",
	},
}

-- The two missions of rank I with three samples each: stage = { kit given, sample taken, sample handed in }. The filled
ES.BUTTERFLY = {
	{ start = 9, found = 10, done = 11, sample = 4865, colour = "purple", thanks = "A little bit battered but it will do. Thank you! If you think you are ready, ask for another butterfly hunt." },
	{ start = 12, found = 13, done = 14, sample = 4866, colour = "blue", thanks = "Again I think it will do. Thank you! If you think you are ready, ask for another butterfly hunt." },
	{ start = 15, found = 16, done = 17, sample = 4864, colour = "red", thanks = "That is an extraordinary species you have brought. Thank you! That was the last butterfly we needed." },
}
ES.PLANTS = {
	{ start = 18, found = 19, done = 20, sample = 4868, name = "jungle bells plant", thanks = "I see. It seems you've got some quite useful sample by sheer luck. Thank you! Just tell me when you are ready to continue with the plant collection." },
	{ start = 21, found = 22, done = 23, sample = 4870, name = "witches cauldron", thanks = "Ah, finally. I started to wonder what took you so long. But thank you! Another fine sample, indeed. Just tell me when you are ready to continue with the plant collection.", give = "Use this botanist's container on a witches cauldron to collect a sample for us. Bring it here and report about your plant collection." },
	{ start = 24, found = 25, done = 26, sample = 4869, name = "giant jungle rose", thanks = "What a lovely sample! With that you have finished your plant collection missions.", give = "Use this botanist's container on a giant jungle rose to obtain a sample for us. Bring it here and report about your plant collection." },
}

local function value(player, key)
	return player:getStorageValue(ES.ST[key] or key)
end

function ES.isMember(player)
	return player:getStorageValue(ES.ST.JoiningTheExplorers) >= 5
end

-- 0 = no member yet; 1 novice, 2 journeyman, 3 relic hunter, 4 explorer
function ES.rank(player)
	if not ES.isMember(player) then
		return 0
	end
	if value(player, "TheIceDelivery") < 8 or value(player, "TheButterflyHunt") < 17 or value(player, "ThePlantCollection") < 26 then
		return 1
	end
	if value(player, "TheLizardUrn") < 29 or value(player, "TheBonelordSecret") < 32 or value(player, "TheOrcPowder") < 35 then
		return 2
	end
	if value(player, "TheElvenPoetry") < 38 or value(player, "TheMemoryStone") < 41 or value(player, "TheRuneWritings") < 44 then
		return 3
	end
	return 4
end

function ES.rankName(player)
	return ES.RANK_NAMES[ES.rank(player)]
end

-- QuestLine never goes down: the joining step while joining, the rank's floor in ranks I to III, the explorer's
-- missions' own values in rank IV
function ES.syncQuestLine(player)
	local line = player:getStorageValue(ES.ST.QuestLine)
	local rank = ES.rank(player)
	local target = line
	if rank == 0 then
		target = math.max(target, value(player, "JoiningTheExplorers"))
	else
		target = math.max(target, ES.RANK_FLOOR[rank])
	end
	if rank == 4 then
		for _, key in ipairs({ "TheEctoplasm", "TheSpectralDress", "TheSpectralStone", "TheAstralPortals" }) do
			target = math.max(target, value(player, key))
		end
	end
	if target ~= line then
		player:setStorageValue(ES.ST.QuestLine, target)
	end
end

-- a mission step: the mission's own storage, then the questline
function ES.advance(player, key, newValue)
	player:setStorageValue(ES.ST[key] or key, newValue)
	ES.syncQuestLine(player)
end

-- Just in Time: The Ice Delivery and the Wednesday mission of The Travelling Trader Quest, in either order
-- (TibiaWiki "Just in Time"). Here when the ice is handed in; Rashid calls it too when he takes the cheese
-- (npc/rashid.lua, quest lane 2's P0-C2, 2026-10-07).
function ES.checkJustInTime(player)
	if value(player, "TheIceDelivery") >= 8 and player:getStorageValue(Storage.Quest.U8_1.TheTravellingTrader.Mission03) >= 3 then
		player:addAchievement("Just in Time")
	end
end

-- the mission list line for ranks I to III (TibiaWiki transcripts)
local RANK_MISSIONS = {
	"The missions available for your rank are the {butterfly hunt}, {plant collection} and {ice delivery}.",
	"The missions available for your rank are {lizard urn}, {bonelord secrets} and {orc powder}.",
	"The missions available for your rank are {elven poetry}, {memory stone} and {rune writings}.",
}

local function anyWord(message, words)
	for _, word in ipairs(words) do
		if MsgContains(message, word) then
			return true
		end
	end
	return false
end

-- money a dialogue pays, at once: the coins that fit into the bags, the rest to the bank, as Canary's own NPC sale does
-- (npc.cpp applyGoldSaleProceeds). player:addMoney alone adds only what fits (no drop, no bank): the skull was taken
-- and the gold lost with a full backpack (P0-D's adversarial review)
local function pay(player, amount)
	local ok, added = player:addMoney(amount)
	if type(added) ~= "number" then
		added = ok and amount or 0
	end
	local rest = amount - added
	if rest > 0 then
		Bank.credit(player, rest)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%d gold coins transferred to your bank.", rest))
	end
end

-- Angus and Mortimer: returns true when the message was the society's (an answer to its question, or one of its words,
-- even when there is nothing to say); false leaves it to the NPC's own code
--   base = { stoneBase = 1 (Angus) / 2 (Mortimer), otherCity = "Northport" / "Port Hope" }
function ES.npcMessage(npcHandler, npc, creature, message, base)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId) or 0
	local T = ES.TOPIC
	local function say(text)
		npcHandler:say(text, npc, creature)
	end
	local function setTopic(t)
		npcHandler:setTopic(playerId, t)
	end
	local rank = ES.rank(player)

	-- the answers to this dialogue's questions
	if topic >= 100 and MsgContains(message, "yes") then
		setTopic(0)
		if topic == T.JOIN then
			say({
				"Fine, though it takes more then a mere lip service to join our ranks. To prove your dedication to the cause you will have to acquire an item for us ...",
				"The mission should be simple to fulfil. For our excavations we have ordered a sturdy pickaxe in Kazordoon. You would have to seek out this trader Uzgod and get the pickaxe for us ...",
				"Simple enough? Are you interested in this task?",
			})
			setTopic(T.JOIN_TASK)
		elseif topic == T.JOIN_TASK then
			if value(player, "JoiningTheExplorers") < 1 then
				say("We will see if you can handle this simple task. Get the pickaxe from Uzgod in Kazordoon and bring it to one of our bases. Report there about the pickaxe.")
				ES.advance(player, "JoiningTheExplorers", 1)
			end
		elseif topic == T.PICKAXE then
			local joining = value(player, "JoiningTheExplorers")
			if joining >= 1 and joining < 5 and player:removeItem(ITEM.PICKAXE, 1) then
				ES.advance(player, "JoiningTheExplorers", 5)
				say({ "Excellent, you brought just the tool we need! Of course it was only a simple task. However ...", "I officially welcome you to the explorer society. From now on you can ask for {missions} to improve your rank." })
			end
		elseif topic == T.ICE_OFFER then
			if rank == 1 and value(player, "TheIceDelivery") < 6 then
				ES.advance(player, "TheIceDelivery", 6)
				player:addItem(ITEM.ICE_PICK, 1)
				say({ "So listen please: Take this ice pick and use it on a block of ice in the caves beneath Folda. Get some ice and bring it here as fast as you can ...", "Should the ice melt away, report on your ice delivery mission anyway. I will then tell you if the time is right to start another mission." })
			end
		elseif topic == T.ICE_ASK then
			if value(player, "TheIceDelivery") == 7 and player:removeItem(ITEM.ICICLE, 1) then
				ES.advance(player, "TheIceDelivery", 8)
				say("Just in time. Sadly not much ice is left over but it will do. Thank you again.")
				ES.checkJustInTime(player)
			end
		elseif topic == T.ICE_MELTED then
			local ice = value(player, "TheIceDelivery")
			if ice == 6 or ice == 7 then
				ES.advance(player, "TheIceDelivery", 6)
				say("*Sigh* I think the time is right to grant you another chance to get that ice. Hurry up this time.")
			end
		elseif topic == T.BUTTERFLY_OFFER then
			if rank == 1 and value(player, "TheButterflyHunt") < 9 then
				ES.advance(player, "TheButterflyHunt", 9)
				player:addItem(ITEM.BUTTERFLY_KIT, 1)
				say({ "This preparation kit will allow you to collect a purple butterfly you have killed ...", "Just use it on the fresh corpse of a purple butterfly, return the prepared butterfly to me and give me a report of your butterfly hunt." })
			end
		elseif topic == T.BUTTERFLY_ASK then
			local hunt = value(player, "TheButterflyHunt")
			for _, stage in ipairs(ES.BUTTERFLY) do
				if hunt == stage.found and player:removeItem(stage.sample, 1) then
					ES.advance(player, "TheButterflyHunt", stage.done)
					say(stage.thanks)
					break
				end
			end
		elseif topic == T.PLANT_OFFER then
			if rank == 1 and value(player, "ThePlantCollection") < 18 then
				ES.advance(player, "ThePlantCollection", 18)
				player:addItem(ITEM.BOTANIST, 1)
				say("Fine! Here take this botanist's container. Use it on a jungle bells plant to collect a sample for us. Report about your plant collection when you have been successful.")
			end
		elseif topic == T.PLANT_ASK then
			local plants = value(player, "ThePlantCollection")
			for _, stage in ipairs(ES.PLANTS) do
				if plants == stage.found and player:removeItem(stage.sample, 1) then
					ES.advance(player, "ThePlantCollection", stage.done)
					say(stage.thanks)
					break
				end
			end
		elseif topic > T.SIMPLE_OFFER and topic <= T.SIMPLE_ASK + #ES.SIMPLE then
			local offer = topic <= T.SIMPLE_OFFER + #ES.SIMPLE
			local mission = ES.SIMPLE[topic - (offer and T.SIMPLE_OFFER or T.SIMPLE_ASK)]
			if mission then
				local current = value(player, mission.key)
				if offer and rank == mission.rank and current < mission.start then
					ES.advance(player, mission.key, mission.start)
					if mission.door then
						player:setStorageValue(ES.ST[mission.door], 1)
					end
					if mission.give then
						player:addItem(mission.give, 1)
					end
					say(mission.accept)
				elseif not offer and current == mission.found and player:removeItem(mission.item, 1) then
					ES.advance(player, mission.key, mission.done)
					say(mission.thanks)
				end
			end
		elseif topic == T.ECTO_HELP then
			say({
				"Fine. The society is looking for new means to travel. Some of our most brilliant minds have some theories about astral travel that they want to research further ...",
				"Therefore we need you to collect some ectoplasm from the corpse of a ghost. We will supply you with a collector that you can use on the body of a slain ghost ...",
				"Do you think you are ready for that mission?",
			})
			setTopic(T.ECTO_READY)
		elseif topic == T.ECTO_READY then
			if rank == 4 and value(player, "TheEctoplasm") < 45 then
				ES.advance(player, "TheEctoplasm", 45)
				player:addItem(ITEM.ECTO_EMPTY, 1)
				say({ "Good! Take this container and use it on a ghost that was recently slain. Return with the collected ectoplasm and hand me that container ...", "Don't lose the container. They are expensive!" })
			end
		elseif topic == T.ECTO_ASK then
			if value(player, "TheEctoplasm") == 46 and player:removeItem(ITEM.ECTO_FULL, 1) then
				ES.advance(player, "TheEctoplasm", 47)
				say("Phew, I had no idea that ectoplasm would smell that ... oh, it's you, well, sorry. Thank you for the ectoplasm.")
			end
		elseif topic == T.DRESS_OFFER then
			if value(player, "TheEctoplasm") == 47 and value(player, "TheSpectralDress") < 48 then
				ES.advance(player, "TheSpectralDress", 48)
				say({
					"That is quite courageous. We know, it's much we are asking for. The queen of the banshees lives in the so called Ghostlands, south west of Carlin. It is rumoured that her lair is located in the deepest dungeons beneath that cursed place ...",
					"Any violence will probably be futile, you will have to negotiate with her. Try to get a spectral dress from her. Good luck.",
				})
			end
		elseif topic == T.DRESS_ASK then
			if value(player, "TheSpectralDress") == 49 and player:removeItem(ITEM.SPECTRAL_DRESS, 1) then
				ES.advance(player, "TheSpectralDress", 50)
				say("Just in time! With this spectral article we can start the final phase of our research.")
				-- TibiaWiki "Explorer" (achievement): "completing the second explorer's mission, The Spectral Dress"
				player:addAchievement("Explorer")
			end
		elseif topic == T.STONE_OFFER then
			if value(player, "TheSpectralStone") == 52 and value(player, "SpectralStone") == base.stoneBase then
				ES.advance(player, "TheSpectralStone", 53)
				player:setStorageValue(ES.ST.SpectralStoneDoor, 1)
				player:addItem(ITEM.SPECTRAL_STONE, 1)
				say({
					"Good, just take this spectral essence and use it on the strange carving in this building as well as on the corresponding tile in our base at " .. base.otherCity .. " ...",
					"As soon as you have charged the portal tiles that way, report about the spectral portals.",
				})
			end
		elseif topic == T.RATHA then
			-- TibiaWiki "Skull of Ratha": 250 gold, once per character
			if value(player, "RathaReturned") < 1 and player:removeItem(ITEM.SKULL_OF_RATHA, 1) then
				player:setStorageValue(ES.ST.RathaReturned, 1)
				pay(player, 250)
				say("Poor Ratha. Thank you for returning this skull to the society. We will see to a honourable burial of Ratha.")
			end
		elseif topic == T.HAMMER then
			-- TibiaWiki "Giant Smithhammer": 250 gold, once per character
			if value(player, "HammerReturned") < 1 and player:removeItem(ITEM.GIANT_SMITHHAMMER, 1) then
				player:setStorageValue(ES.ST.HammerReturned, 1)
				pay(player, 250)
				say("Marvellous! You brought a giant smith hammer for the explorer society!")
			end
		elseif topic == T.BROOCH then
			-- TibiaWiki "Explorer Brooch": 50 gold each
			if player:removeItem(ITEM.EXPLORER_BROOCH, 1) then
				pay(player, 50)
				say("It's always a sad day when we learn about the death of a member. But at least we learnt about his fate. Thank you, here is your reward.")
			end
		end
		return true
	elseif topic >= 100 and MsgContains(message, "no") then
		setTopic(0)
		if topic == T.ICE_ASK then
			say("Did it melt away?")
			setTopic(T.ICE_MELTED)
		end
		return true
	end

	-- the topics: a society word is the society's even when there is nothing to say (silence, as before), so it never
	-- reaches the NPC's other code (Angus' The New Frontier took any other word as a "Wrong Word.")
	if MsgContains(message, "join") then
		if value(player, "JoiningTheExplorers") < 1 then
			say("Do you want to join the explorer society?")
			setTopic(T.JOIN)
		elseif ES.isMember(player) then
			say("But you are already a member, |PLAYERNAME|.")
			setTopic(0)
		end
		return true
	elseif MsgContains(message, "pickaxe") then
		local joining = value(player, "JoiningTheExplorers")
		if joining >= 1 and joining < 5 then
			say("Did you get the requested pickaxe from Uzgod in Kazordoon?")
			setTopic(T.PICKAXE)
		end
		return true
	elseif MsgContains(message, "ice delivery") then
		local ice = value(player, "TheIceDelivery")
		if rank == 1 and ice < 6 then
			say({
				"Our finest minds came up with the theory that deep beneath the ice island of Folda ice can be found that is ancient. To prove this theory we would need a sample of the aforesaid ice ...",
				"Of course the ice melts away quickly so you would need to hurry to bring it here ...",
				"Would you like to accept this mission?",
			})
			setTopic(T.ICE_OFFER)
			return true
		elseif ice == 6 or ice == 7 then
			say("Did you get the ice we are looking for?")
			setTopic(T.ICE_ASK)
		end
		return true
	elseif MsgContains(message, "butterfly hunt") then
		local hunt = value(player, "TheButterflyHunt")
		if rank == 1 and hunt < 9 then
			say("The mission asks you to collect some species of butterflies, are you interested?")
			setTopic(T.BUTTERFLY_OFFER)
			return true
		end
		for i, stage in ipairs(ES.BUTTERFLY) do
			if hunt == stage.found then
				say("Did you acquire the " .. stage.colour .. " butterfly we are looking for?")
				setTopic(T.BUTTERFLY_ASK)
				return true
			end
			local nextStage = ES.BUTTERFLY[i + 1]
			if nextStage and hunt == stage.done then
				ES.advance(player, "TheButterflyHunt", nextStage.start)
				player:addItem(ITEM.BUTTERFLY_KIT, 1)
				say({
					"This preparation kit will allow you to collect a " .. nextStage.colour .. " butterfly you have killed ...",
					"Just use it on the fresh corpse of a " .. nextStage.colour .. " butterfly, return the prepared butterfly to me and give me a report of your butterfly hunt.",
				})
				setTopic(0)
				return true
			end
		end
	elseif MsgContains(message, "plant collection") then
		local plants = value(player, "ThePlantCollection")
		if rank == 1 and plants < 18 then
			say("In this mission we require you to get us some plant samples from Tiquandan plants. Would you like to fulfil this mission?")
			setTopic(T.PLANT_OFFER)
			return true
		end
		for i, stage in ipairs(ES.PLANTS) do
			if plants == stage.found then
				say("Did you acquire the sample of the " .. stage.name .. " we are looking for?")
				setTopic(T.PLANT_ASK)
				return true
			end
			local nextStage = ES.PLANTS[i + 1]
			if nextStage and plants == stage.done then
				ES.advance(player, "ThePlantCollection", nextStage.start)
				player:addItem(ITEM.BOTANIST, 1)
				say(nextStage.give)
				setTopic(0)
				return true
			end
		end
	elseif MsgContains(message, "spectral portals") or MsgContains(message, "mission") or MsgContains(message, "missions") then
		ES.missionTopic(npcHandler, npc, creature, player, base, rank, MsgContains(message, "spectral portals"))
	elseif MsgContains(message, "portals") then
		if value(player, "TheAstralPortals") >= 56 then
			say("The portals should be ready to be used now. If you have an orichalcum pearl with you, enter the portal.")
			setTopic(0)
			return true
		end
	elseif MsgContains(message, "ratha") then
		if value(player, "RathaReturned") >= 1 then
			say("Ratha was a great explorer and even greater ladies' man. Thank you for returning his remains.")
			setTopic(0)
			return true
		elseif player:getItemCount(ITEM.SKULL_OF_RATHA) > 0 then
			say({
				"Ratha was a great explorer and even greater ladies' man. Sadly he never returned from a visit to the amazons. Probably he is dead ...",
				"The society offers a substantial reward for the retrieval of Ratha or his remains. Do you have any news about Ratha?",
			})
			setTopic(T.RATHA)
			return true
		end
	elseif MsgContains(message, "giant smith hammer") or MsgContains(message, "giant smithhammer") then
		if value(player, "HammerReturned") >= 1 then
			say("The explorer society was looking for a genuine giant smith hammer until you brought us one. Thank you again.")
			setTopic(0)
			return true
		elseif player:getItemCount(ITEM.GIANT_SMITHHAMMER) > 0 then
			say("The explorer society is looking for a genuine giant smith hammer for our collection. It is rumoured the cyclopses of the Plains of Havoc might be using one. Did you by chance obtain such a hammer?")
			setTopic(T.HAMMER)
			return true
		end
	elseif MsgContains(message, "brooch") then
		if player:getItemCount(ITEM.EXPLORER_BROOCH) > 0 then
			say({
				"Our members travel to far away places and cross dangerous areas, many fall prey to enemies or the land ...",
				"Sometimes the personal explorer brooches can be recovered. That way we learn about the fate of our members ...",
				"We offer a reward for each brooch returned to us. Have you found an explorer brooch?",
			})
			setTopic(T.BROOCH)
			return true
		end
	else
		for index, mission in ipairs(ES.SIMPLE) do
			if anyWord(message, mission.words) then
				local current = value(player, mission.key)
				if rank == mission.rank and current < mission.start then
					say(mission.offer)
					setTopic(T.SIMPLE_OFFER + index)
					return true
				elseif current == mission.found then
					say(mission.ask)
					setTopic(T.SIMPLE_ASK + index)
				end
				return true
			end
		end
		return false
	end
	return true
end

-- "mission" at Angus and Mortimer: the rank's missions, or the explorer's next step
function ES.missionTopic(npcHandler, npc, creature, player, base, rank, portalsReport)
	local playerId = player:getId()
	local T = ES.TOPIC
	local function say(text)
		npcHandler:say(text, npc, creature)
	end
	npcHandler:setTopic(playerId, 0)
	if rank >= 1 and rank <= 3 and not portalsReport then
		say(RANK_MISSIONS[rank])
		return true
	elseif rank ~= 4 then
		return false
	end
	local ecto, dress, stone, astral = value(player, "TheEctoplasm"), value(player, "TheSpectralDress"), value(player, "TheSpectralStone"), value(player, "TheAstralPortals")
	if stone == 55 and astral < 56 then
		say({
			"Both carvings are now charged and harmonised. In theory you should be able to travel in zero time from one base to the other ...",
			"However, you will need to have an orichalcum pearl in your possession to use it as power source. It will be destroyed during the process. I will give you 6 of such pearls and you can buy new ones in our bases ...",
			"In addition, you need to be a premium explorer to use the astral travel. ...",
			"And remember: it's a small teleport for you, but a big teleport for all Tibians! Here is a small present for your efforts!",
		})
		ES.advance(player, "TheAstralPortals", 56)
		player:addItem(ITEM.PEARL, 6)
		player:addItem(ITEM.CROWN_BACKPACK, 1)
		-- TibiaWiki BR lists 50 platinum coins with the pearls and the backpack (TibiaWiki EN names none: Open Questions)
		player:addItem(ITEM.PLATINUM, 50)
		return true
	elseif portalsReport then
		return false
	elseif ecto < 45 then
		say("The explorer society needs a great deal of help in the research of astral travel. Are you willing to help?")
		npcHandler:setTopic(playerId, T.ECTO_HELP)
	elseif ecto == 46 then
		say("Do you have some collected ectoplasm with you?")
		npcHandler:setTopic(playerId, T.ECTO_ASK)
	elseif ecto == 47 and dress < 48 then
		say({
			"The research on ectoplasm makes good progress. Now we need some spectral article. Our scientists think a spectral dress would be a perfect object for their studies ...",
			"The bad news is that the only source to got such a dress is the queen of the banshees. Do you dare to seek her out?",
		})
		npcHandler:setTopic(playerId, T.DRESS_OFFER)
	elseif dress == 49 then
		say("Have you acquired the spectral dress we need?")
		npcHandler:setTopic(playerId, T.DRESS_ASK)
	elseif dress == 50 and stone < 51 then
		say({
			"With the objects you've provided our researchers will make steady progress. Still we are missing some test results from fellow explorers ...",
			"Please travel to our base in " .. base.otherCity .. " and ask them to mail us their latest research reports. Then return here and ask about new missions.",
		})
		ES.advance(player, "TheSpectralStone", 51)
		player:setStorageValue(ES.ST.SpectralStone, base.stoneBase)
	elseif stone == 51 and value(player, "SpectralStone") ~= base.stoneBase then
		say("Oh, yes! Tell our fellow explorer that the papers are in the mail already.")
		ES.advance(player, "TheSpectralStone", 52)
	elseif stone == 52 and value(player, "SpectralStone") == base.stoneBase then
		say("The reports from " .. base.otherCity .. " have already arrived here and our progress is astonishing. We think it is possible to create an astral bridge between our bases. Are you interested to assist us with this?")
		npcHandler:setTopic(playerId, T.STONE_OFFER)
	elseif astral >= 56 then
		say("There are no new missions available right now.")
	else
		return false
	end
	return true
end

-- Lurik (Svargrond): the side missions The Frozen Trench, The Island of Dragons and The Ice Music (TibiaWiki's spoiler
-- and transcripts). They need The Ice Islands Quest up to "Formorgar Mines 3" (TibiaWiki: "until the final mission";
-- "Frozen Trench": "A prerequisite of the Frozen Trench is Formorgar Mines 3"; Hjaern sets its questline to 39 there)
-- and a member of the society (ours: the sources give no rank; Lurik asks for "an experienced explorer"). The Frozen
-- Trench comes first once The Undersea Kingdom is done (TibiaWiki's spoiler, 2009: "If you've done Calassa right Lurik
-- will give you The Frozen Trench. Then you will be able to ask for this one"), The Ice Music after The Island of
-- Dragons ("I might have another mission for you later"). These missions never set the society's questline.
ES.TOPIC.TRENCH_OFFER = 130
ES.TOPIC.DRAGONS_OFFER = 131
ES.ICE_ISLANDS_READY = 39
ES.LURIK_NO_MISSION = "Sorry, I have no mission available."

function ES.lurikReady(player)
	return ES.isMember(player) and player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline) >= ES.ICE_ISLANDS_READY
end

-- returns true when the message was the society's
function ES.lurikMessage(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId) or 0
	local T = ES.TOPIC
	local function say(text)
		npcHandler:say(text, npc, creature)
	end

	if (topic == T.TRENCH_OFFER or topic == T.DRAGONS_OFFER) and (MsgContains(message, "yes") or MsgContains(message, "no")) then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "no") or not ES.lurikReady(player) then
			return true
		end
		if topic == T.TRENCH_OFFER and value(player, "TheFrozenTrench") < 1 then
			player:setStorageValue(ES.ST.TheFrozenTrench, 1)
			say({
				"Wonderful. I knew that I could count on you. Get old Buddel to bring you to Tyrsung and secretly sneak to the southern coast. ...",
				"The ship of the Venorean hunters should anchor there. They have no idea that they stopped right over the Frozen Trench. ...",
				"This ice cave is said to bear many secrets. We sent one of our best explorers to investigate what's going on down there. ...",
				"However, he has not returned yet and we fear the worst. Please investigate the underwater cave and find out what has happened to him!",
			})
		elseif topic == T.DRAGONS_OFFER and value(player, "TheIslandofDragons") < 57 then
			player:setStorageValue(ES.ST.TheIslandofDragons, 57)
			say({
				"Now we're talking! Maybe you've already heard of the island Okolnir south of Hrodmir. ...",
				"Okolnir is the home of a new and fierce dragon race, the so-called frost dragons. However, we have no idea where they originate from. ...",
				"Rumours say that dragon lords, that roamed on this isle, were somehow turned into frost dragons when the great frost covered Okolnir. ...",
				"Travel to Okolnir and try to find a proof for the existence of dragon lords there in the old times. I think old Buddel might be able to bring you there.",
			})
		end
		return true
	end

	if MsgContains(message, "join") then
		if ES.isMember(player) then
			say("But you are already a member, |PLAYERNAME|.")
			return true
		end
	elseif MsgContains(message, "rank") then
		local name = ES.rankName(player)
		if name then
			say("You are " .. (name == "explorer" and "an " or "a ") .. name .. " of the explorer's society.")
			return true
		end
	elseif MsgContains(message, "badge") then
		if value(player, "TheFrozenTrench") >= 3 then
			say("You have been awarded the sea scout badge.")
			return true
		elseif ES.isMember(player) then
			say("You have no special badge earned yet.")
			return true
		end
	elseif MsgContains(message, "mission") or MsgContains(message, "quest") then
		return ES.lurikMission(npcHandler, npc, creature, player)
	end
	return false
end

function ES.lurikMission(npcHandler, npc, creature, player)
	local playerId = player:getId()
	local T = ES.TOPIC
	local function say(text)
		npcHandler:say(text, npc, creature)
	end
	npcHandler:setTopic(playerId, 0)
	local trench, dragons, music = value(player, "TheFrozenTrench"), value(player, "TheIslandofDragons"), value(player, "TheIceMusic")
	if not ES.lurikReady(player) then
		say(ES.LURIK_NO_MISSION)
	elseif trench == 2 then
		player:setStorageValue(ES.ST.TheFrozenTrench, 3)
		say({
			"These are horrible news. I wonder if there was a malfunction of the diving helmet ...",
			"In any case, a horrible death for that poor explorer. ...",
			"We will try to retrieve the frozen corpse to give him a proper burial. ...",
			"Thank you very much for your help! You have completed two very difficult undersea missions for us and deserve a reward. ...",
			"As token of our appreciation and with respect to your achievement, you are hereby granted the sea scout badge. ...",
			"I will put the according stamp in your explorer log. Thank you again!",
		})
		player:addAchievement("Sea Scout")
	elseif dragons == 58 then
		player:setStorageValue(ES.ST.TheIslandofDragons, 59)
		if player:removeItem(7314, 1) then
			say({
				"A frozen dragon lord? This is just the information we needed! And you even brought a scale from it! Take these 5000 gold pieces as a reward. ...",
				"As you did such a great job, I might have another mission for you later.",
			})
			player:addItem(ITEM.PLATINUM, 50)
		else
			say({
				"A frozen dragon lord? This is just the information we needed! I just wish there was any proof ...",
				"I guess this will have to suffice for now though. Thank you for your efforts. ...",
				"As you did such a great job, I might have another mission for you later.",
			})
		end
	elseif music == 61 and player:removeItem(7315, 1) then
		player:setStorageValue(ES.ST.TheIceMusic, 62)
		player:setStorageValue(ES.ST.IceMusicDoor, 1)
		say({
			"Ah! You did it! I can't wait to hear the sound... but I will do that in a silent moment. ...",
			"You helped as much in our research here. As a reward, you may use our astral portal in the upper room from now on. ...",
			"For just one orichalcum pearl, you can travel between Liberty Bay and Svargrond. Thank you again!",
		})
	elseif trench == 1 or dragons == 57 or music == 60 or music == 61 then
		-- a mission under way: no line in any source
		return true
	elseif trench < 1 and value(player, "CalassaQuest") >= 3 then
		say({
			"Ah, you've just come in time. An experienced explorer is just what we need here! ...",
			"And as I heard from Berenice, you have also experience in undersea exploration. ...",
			"Would you be willing to go on a special mission in an underwater ice cave? It's pretty risky, I know. ...",
			"However, I think you have just what it takes! Do you agree?",
		})
		npcHandler:setTopic(playerId, T.TRENCH_OFFER)
	elseif dragons < 57 then
		say("Ah, you've just come in time. An experienced explorer is just what we need here! Would you like to go on a mission for us?")
		npcHandler:setTopic(playerId, T.DRAGONS_OFFER)
	elseif dragons >= 59 and music < 60 then
		player:setStorageValue(ES.ST.TheIceMusic, 60)
		player:addItem(7242, 1)
		say({
			"Ah, yes, the mission. Let me tell you about something called ice music. ...",
			"There is a cave on Hrodmir, north of the southernmost barbarian camp Krimhorn. ...",
			"In this cave, there are a waterfall and a lot of stalagmites. ...",
			"When the wind blows into this cave and hits the stalagmites, it is supposed to create a sound similar to a soft song. ...",
			"Please take this resonance crystal and use it on the stalagmites in the cave to record the sound of the wind.",
		})
	elseif music >= 62 then
		say({
			"I currently have no further missions for you, my friend. But you may use the astral portal in the upper room from now on. ...",
			"For just one orichalcum pearl, you can travel between Liberty Bay and Svargrond.",
		})
	else
		say(ES.LURIK_NO_MISSION)
	end
	return true
end

-- the frozen human in the Frozen Trench: standing in front of him, on Lurik's mission
function ES.frozenHumanFound(player)
	if value(player, "TheFrozenTrench") ~= 1 then
		return false
	end
	-- ours (TibiaWiki only says "a message should appear saying that you found a frozen human and should report back to
	-- Lurik"; the owner confirms the words); before the storage, so it comes before "Your questlog has been updated."
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a frozen human. You should report back to Lurik.")
	player:setStorageValue(ES.ST.TheFrozenTrench, 2)
	return true
end