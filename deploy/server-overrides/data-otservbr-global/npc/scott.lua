local internalNpcName = "Scott"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 75/38/77/116, addons 0)
npcConfig.outfit = {
	lookType = 131,
	lookHead = 75,
	lookBody = 38,
	lookLegs = 77,
	lookFeet = 96,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Hey there, adventurer! Need a little rest in my inn? Have some food!" },
}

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
-- Dialogue keywords the NPC answers on the official server
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "My name is Scott." })
keywordHandler:addKeyword({ "senja" }, StdModule.say, { npcHandler = npcHandler, text = "It's a peaceful island. Cold and lonesome but I like it." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I'm the keeper of the inn. You can buy food here." })
keywordHandler:addKeyword({ "tibia" }, StdModule.say, { npcHandler = npcHandler, text = "Oh, I'm happy to live in this world full of thrilling things." })
keywordHandler:addKeyword({ "castle" }, StdModule.say, { npcHandler = npcHandler, text = "It is said that there are some secrets to discover around the mage's castle." })
keywordHandler:addKeyword({ "carlin" }, StdModule.say, { npcHandler = npcHandler, text = "Sometimes I travel to Carlin and visit the market." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "It's a city in the south-west of Tibia." })
keywordHandler:addKeyword({ "queen" }, StdModule.say, { npcHandler = npcHandler, text = "She is a strong and wise leader. We owe her protection from evil monsters." })
-- LunarisOT (chat G, part G2; D113): Scott tells one rumour a time, in its parts, as CipSoft's Scott does (s2ward's
-- transcript, deploy/n3/src/scott/Scott.txt: 19 rumours, one for each "rumour"; copied by
-- deploy/n3/g2_scott_build.php); OTServBR said pieces of nine of them as one line. Which one CipSoft's Scott tells next is
-- not recorded: one at random.
local RUMOURS = {
	{ "A sailor from Carlin told me that the natives of the Ice Islands pray to different gods. I think 'Chyll' is one of them or was that the name of the northern winds?? Well, doesn't matter! Primitives!" },
	{ "I heard something about the fauna of the Ice Islands. The people tattle about birds that don't fly but swim!!! Isn't that ridiculous?!?!" },
	{ "I heard it through the grapevine that the people on the Ice Islands eat fish all the time. But not only usual fish, no. They eat red and green fishes! ...", "... The only green fish I know is the one you can buy at Permaret in Edron as a 'special offer' and that would be your last meal. Trust me!" },
	{ "I heard about one guy, that is living in the capital of the Ice Islands, who has become crazy after searching the mines there. He always mumbles things about ancient demons and the end of the world." },
	{ "A friend of mine, Captain Ogden Brewboiler, travelled to the forgotten northern sea. He is an ambitious sailor but still I have a bad feeling about it. I hope he's doing well." },
	{ "The people talk about a huge mountain of ice, several hundreds of metres thick located in the centre of the main Ice Island." },
	{ "Have you heard about the natives of the Ice Islands? It sounds very confusing to me. ...", "... I mean there are barbarians and barbarians, some are good, the others not. One call themselves 'Norsir' the others 'Raiders', but actually they are all the same." },
	{ "Some old people tell stories about the creation war and these islands in the North ruled by snow and ice. They say it once was a fertile region. Mighty magicians used a huge crystal of ice to store all the coldness inside." },
	{ "I heard about dozens of sea serpents terrorising the sea around the islands in the North. ...", "... It seems that this was the reason why nobody has discovered the Ice Islands before. Something must have happened because at a moment's notice they disappeared." },
	{ "A sailor told me a story about female raiders. He said they can talk to the beasts that live in the wilderness of the north. ...", "... The wolves and bears protect them and tear their foes into pieces if they order them to. If you ask me, this is just gossip." },
	{ "A week ago an old drunkard mumbled something about hairy elephants!! I wonder who's telling all that weird stuff. I never met someone who was in the North and returned to the main continent." },
	{ "I heard something about the barbarian tribes, who live on the newly discovered Ice Islands, that are called 'raiders'. The mightiest of them is headed by a shaman witch. There are rumours that she is immortal." },
	{ "I heard that the town is mostly built out of wood. The inhabitants nearly stubbed all their forests. ...", "... That must be the reason why the Carlin traders are so interested in getting there. They sense gold in selling wood." },
	{ "I heard something about a civil war going on in the North. It seems that there are different tribes of 'raiders' making the whole area an even rougher place than it is already." },
	{ "I received a letter from a friend who works on the Ice Islands. ...", "... He was writing strange things about suspicious inhabitants and something about a test to become one of them. It was very hard to read the letter, I think he was drunk as hell when he wrote it." },
	{ "A guy told me that the Carlin Trading Syndicate sent out an employee to the new market in the North to open up a new branch of their company." },
	{ "Some citizens from Venore settled on one of the islands in the North. I heard stories about exotic products they are gathering from their hunts." },
	{ "The Carlin Trading Syndicate is sending expedition after expedition to the new discovered islands in the north. ...", "... I heard that they dig for valuable ore which was found in an old mine. I wonder why nobody of them has returned yet." },
	{ "I heard about some strange creatures that appeared on one of the smaller ice islands. Reportedly they have a human torso but the lower body of a white-furred goat! Can you imagine that? ...", "Travellers told me that they recently moved into the caverns beneath the island. There, they are growing fresh grass and even flowers! How is that possible in a frozen cave? Some kind of magic has to be involved. ...", "I'm just not sure whether it is of the benevolent or the malicious kind." },
}
keywordHandler:addKeyword({ "rumour", callback = FocusModule.messageMatcherDefault }, function(npc, creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	npcHandler:say(RUMOURS[math.random(#RUMOURS)], npc, creature)
	return true
end)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "bread", clientId = 3600, buy = 4 },
	{ itemName = "cheese", clientId = 3607, buy = 6 },
	{ itemName = "ham", clientId = 3582, buy = 8 },
	{ itemName = "meat", clientId = 3577, buy = 5 },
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
