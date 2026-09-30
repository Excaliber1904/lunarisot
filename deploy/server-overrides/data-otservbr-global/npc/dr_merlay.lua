local internalNpcName = "Dr Merlay"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 285,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "So close! So close now!" },
	{ text = "Alone... always alone..." },
	{ text = "ROAAAARRRRR!" },
	{ text = "To hold my dearest in my own arms again!" },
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

-- Dialogue from TibiaWiki's transcript (TibiaOT, NPC plan N2)
keywordHandler:addKeyword({ "hideous" }, StdModule.say, { npcHandler = npcHandler, text = "What do you think? Look at me! Do you think I was born this way? I was a respected glooth {scientist} and tradesman!" })
keywordHandler:addKeyword({ "scientist" }, StdModule.say, { npcHandler = npcHandler, text = "The {glooth} has been my nemesis! It caused this strange transformation and now I dare not even walk the street at nights anymore." })
keywordHandler:addKeyword({ "glooth" }, StdModule.say, { npcHandler = npcHandler, text = "Ah, that strange enticing stuff! It is incredibly versatile, so fascinatingly useful! And yet, and yet..." })
keywordHandler:addKeyword({ "merlay" }, StdModule.say, { npcHandler = npcHandler, text = "Yes, yes, the one who disappeared years ago in that tragic glooth {factory} incident." })
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I used to be Dr Henry {Merlay}, but now...." })
keywordHandler:addKeyword({ "factory" }, StdModule.say, { npcHandler = npcHandler, text = "Ah, it was the pride of my days! An experimental glooth and working units production factory - nobody could construct metal golems like I did! All in the past, now... all in the past." })
keywordHandler:addKeyword({ "time" }, StdModule.say, { npcHandler = npcHandler, text = "The time? Which year is it? How long have I been here underground?" })
keywordHandler:addKeyword({ "wife" }, StdModule.say, { npcHandler = npcHandler, text = "My beautiful, lovely Emily. Is she still alive? Did she forget me? ... I can't bear to think of it!" })
keywordHandler:addKeyword({ "emily" }, StdModule.say, { npcHandler = npcHandler, text = "Oh, my beloved wife. I don't know what became of her. So many years ... The horror of not knowing!" })
keywordHandler:addKeyword({ "graham" }, StdModule.say, { npcHandler = npcHandler, text = "Who? And he looks like me? Are you sure?" })
keywordHandler:addKeyword({ "maro" }, StdModule.say, { npcHandler = npcHandler, text = { "He was my only friend, the only one who did not turn away in horror when he chanced to see me one night, when I went above ground. ...", "No one else listened! They all screamed and ran in horror! And I can hardly blame them. Who would believe me to be Henry Merlay? ...", "But now Maro runs that tool shop he cannot come any longer. I understand. But I need someone to fetch and deliver my {letters}." } })
keywordHandler:addKeyword({ "letter" }, StdModule.say, { npcHandler = npcHandler, text = "Yes, I hope my mode of expressing myself is still recognisable, as my writing has changed so much since the accident.... At least my sigil hasn't changed. But will that suffice to let everyone see it's really me?" })
keywordHandler:addKeyword({ "alaistar" }, StdModule.say, { npcHandler = npcHandler, text = "My best friend in younger days. I charged him to look after Emily. But I don't know what happened since then. Is he alive and still my friend?" })
keywordHandler:addKeyword({ "mordecai" }, StdModule.say, { npcHandler = npcHandler, text = "We appreciated each other, though we never became quite as good friends as Alaistar and I." })
keywordHandler:addKeyword({ "carefew" }, StdModule.say, { npcHandler = npcHandler, text = "The nemesis of my family. He has always been against all modern concepts, and has looked upon my revolutionary findings with an unfriendly eye. I fear he has influenced everyone in this town against me." })

npcHandler:setMessage(MESSAGE_GREET, "Don't look at me! I'm {hideous}!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye. I envy you.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye. I envy you.")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
