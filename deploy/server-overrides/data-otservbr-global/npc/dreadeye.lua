local internalNpcName = "Dreadeye"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 256,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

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

-- Dialogue from TibiaWiki's transcript (TibiaOT, NPC plan N2)
keywordHandler:addKeyword({ "intimidate" }, StdModule.say, { npcHandler = npcHandler, text = { "An amusing question in its own, naive way. Let me put it this way: I have become an outcast, and am no longer free to move about my own city. ...", "However, despite their limitations, my kind still regard me as useful. I can do .. things they can't or won't do. So I am of value to them. ...", "I have gained magnificent insights into things lesser bonelords could only dream of at the price of losing touch with concepts common amongst my kin. An insignificant price to pay for the riches I have gained! ...", "This makes me valuable .. for the moment. They come to me in secrecy to ask for my guidance in their petty schemes. ...", "They need my genius for help and that makes them less inclined to get rid of me. If the incompetent fools mess up and things go horribly wrong then they have a scapegoat to blame - me. ...", "However, I am just biding my time. One of these days, they will come for me .. and I'll be gone." } })
keywordHandler:addKeyword({ "city" }, StdModule.say, { npcHandler = npcHandler, text = { "This city was built by enslaved corpses and souls. It oozes pain and despair. Just how my people like it. Sadly, it is only a pale memory of the past. ...", "In ancient times our cities were symphonies of agony, choruses of lost souls. Ah, the marvels of long gone times. How pitiable, that we lack the resources to enslave your puny race to sculpt something as glorious as the cities of the past. ...", "But, our time will come again! We merely need to wait. When the time comes, we will be ready. ...", "All it needs is a well timed push in the right place, human, and we will retake our rightful place and the agonised screams of your kind will be music in our ears!" } })
keywordHandler:addKeyword({ "telas" }, StdModule.say, { npcHandler = npcHandler, text = { "He is a desperate fool, turning to me for guidance, for those who deal with us pay a high price - they serve us as undead slaves for eternity, muhaha! ...", "And a lucky fool for I have my reasons to oblige his request." } })
keywordHandler:addKeyword({ "bonelord" }, StdModule.say, { npcHandler = npcHandler, text = { "You only know my race from the remnants that are scattered through this world. These remnants are nothing when compared with those bonelords who grasped the world by its throat in the glorious days of our dominance! ...", "We were the rulers, the ultimate masters. Fate and the Gods betrayed us. Stole what was rightfully ours. But we have survived. We are still here. What once was ours will become ours again. ...", "We just have to wait. Patience is our power." } })
keywordHandler:addKeyword({ "yalahari" }, StdModule.say, { npcHandler = npcHandler, text = { "A vain and elusive race. Powerful enough to defy the Gods... so they thought. Now their power is gone, their race declined. They exist still, broken, bereft of any true power. ...", "They are as good as dead. With our expertise in necromancy, we recognize the signs of death when we see them. Unlike us bonelords they will never rise again." } })
keywordHandler:addKeyword({ "necromancy" }, StdModule.say, { npcHandler = npcHandler, text = { "What you understand under the term necromancy is only the tip of the iceberg compared to what we are doing, puny human. We are the masters of souls. ...", "Creators, shapers, masters. Ours is a complete realm beyond your understanding. Our knowledge borders the realms of apotheosis and it is only a matter of time until the final step is taken." } })
keywordHandler:addKeyword({ "apotheosis" }, StdModule.say, { npcHandler = npcHandler, text = "You could not hope to understand it anyway. But we were close. So close that the Gods struck down our empire and our race. But we survived. We are still here. And our time will come. You can't delay the inevitable." })
keywordHandler:addKeyword({ "language" }, StdModule.say, { npcHandler = npcHandler, text = { "Only true bonelords can understand our language. Even I in my... changed state have a hard time understanding even the simple parts of our writings and some parts of it are completely alien to me now. ...", "You, human, will never understand our language as you will never understand our ways." } })

npcHandler:setMessage(MESSAGE_GREET, "Ah, a visitor to {intimidate}. Splendid!")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
