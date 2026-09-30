local internalNpcName = "Boveas"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 25,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcHandler:setMessage(MESSAGE_GREET, "Hi! I hope you're not going to kill me!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye, |PLAYERNAME|.")

-- Dialogue from TibiaWiki's transcript (TibiaOT, NPC plan N2)
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Oh, I'm sorry. I forgot to introduce myself. Tends to happen when I'm scared that some bloodthirsty adventurer is going to kill me on account of my cunning {disguise}. My name is Boveas." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = { "I studied the art of magic for many years, but it's a bit abstract for a man with my hands on attitude to life. ...", "So I decided to find some kind of niche for my studies. It was then I came upon the idea of studying the magic of other races. ...", "Unfortunately, that proved to be far too much for one person. After careful consideration I decided to concentrate my efforts on the secrets of minotaur magic. ...", "It didn't take me long to become fascinated with the whole race and I wanted to learn more about them. ...", "I have invested a considerable amount of resources in setting up this ruse to infiltrate this city. ...", "During my time here I have not only learned a lot about the magic of the minotaurs, but I have also found out some intriguing facts about their {culture}. And there is still so much for me to discover! Thrilling." } })
keywordHandler:addKeyword({ "disguise" }, StdModule.say, { npcHandler = npcHandler, text = { "Believe me, it wasn't easy to create this disguise. I employed the finest leather workers of Tibia to sew it together while I was studying the behaviour of cows on some of the farms. ...", "Admittedly the research was a waste of time as minotaurs have very little in common with cows. And the cow suit does get a peculiar smell after a while. However, you live and learn, don't you?" } })
keywordHandler:addKeyword({ "markwin" }, StdModule.say, { npcHandler = npcHandler, text = "The King of the minotaurs is actually not all that different from other sovereigns. At least, he seems to be confronted with similar challenges and issues just like any leader of a nation." })
keywordHandler:addKeyword({ "minotaur" }, StdModule.say, { npcHandler = npcHandler, text = { "Minotaurs are absolutely fascinating! Their culture, their philosophy, their everyday life. All of it is full of surprises and there is so much to learn. ...", "Whenever I think I have learned all there is to be learnt they surprise me with something new, inspiring me to extend my field work to gain even deeper insights into their fascinating culture. ...", "I think I will have to continue my work here for years to come. My only regret is that lunch is limited to grass. What I wouldn't give for some good old Edron ham!" } })
keywordHandler:addKeyword({ "culture" }, StdModule.say, { npcHandler = npcHandler, text = { "There are some similarities between the minotaurean culture and our own but there are also huge differences. ...", "The most important difference is perhaps that much of their culture evolved to help them deal with their rage, their inner beast. But there are other differences of course, some subtle, some prominent. ...", "But I am not going to spill the beans! As soon as my field work has been completed I am going to write a book! ...", "If you are truly interested in minotaurean lore and secrets you should really look forward to that book. ...", "I have not decided on a title yet but I just know it will be a best seller - so you are bound to hear about it on the Tibian grapevine! Once it is released, of course." } })
keywordHandler:addKeyword({ "city" }, StdModule.say, { npcHandler = npcHandler, text = { "Sadly, Mintwalin is only a shadow of what it could have been. The {minotaurs} were hiding from numerous foes when they built this city. They had to use what was at their disposal. ...", "Given that, the city is something they can be proud of. They had so few resources and they were forced to adapt much of their magic. Their magic specialised in war spells and they had to refocus onto a kind of supply magic to make everyday life work ...", "The first time I came here I actually wondered whether the minotaurs might actually be more civilized then we are. The more time I spend here, the more this seems to me to be the case. ...", "The minotaurean civilisation rivals our own and it is tragic that we are bitter enemies." } })

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
