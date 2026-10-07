local internalNpcName = "Shauna"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 139,
	lookHead = 78,
	lookBody = 95,
	lookLegs = 38,
	lookFeet = 58,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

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

-- LunarisOT (P0-C1): plain topics, as CipSoft's transcript has them (s2ward; TibiaWiki "Shauna/Transcripts"). They were
-- a step of The Djinn War's Mission 1 that CipSoft dropped in December 2014 (the thief is now found in Thais), and they
-- answered only on that step, setting the mission done: talked to after Partos, she took Baa'leal's reward away.
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What do you think? I am the sheriff of Carlin." })
keywordHandler:addKeyword({ "waterpipe", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Oh, there's a waterpipe in one of my cells? ...", "I guess my last prisoner forgot it there." } })
keywordHandler:addKeyword({ "pipe", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Oh, there's a waterpipe in one of my cells? ...", "I guess my last prisoner forgot it there." } })
keywordHandler:addKeyword({ "prisoner", callback = FocusModule.messageMatcherDefault }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"My last prisoner? Hmm. ...",
		"I think he was some guy from Darama. Can't remember his name. ...",
		"He was here just for one night, because he got drunk and annoyed our citizens. ...",
		"Obviously he wasn't pleased with this place, because he headed for Thais the next day. ...",
		"Something tells me that he won't stay out of trouble for too long.",
	},
})

keywordHandler:addKeyword({ "news" }, StdModule.say, { npcHandler = npcHandler, text = "No news are good news." })
keywordHandler:addKeyword({ "queen" }, StdModule.say, { npcHandler = npcHandler, text = "HAIL TO QUEEN ELOISE!" })
keywordHandler:addKeyword({ "leader" }, StdModule.say, { npcHandler = npcHandler, text = "HAIL TO QUEEN ELOISE!" })
keywordHandler:addKeyword({ "how", "are", "you" }, StdModule.say, { npcHandler = npcHandler, text = "Just fine." })
keywordHandler:addKeyword({ "sell" }, StdModule.say, { npcHandler = npcHandler, text = "Would you like to buy the general key to the town?" })
keywordHandler:addKeyword({ "yes" }, StdModule.say, { npcHandler = npcHandler, text = "Yeah, I bet you'd like to do that! HO, HO, HO!" })
keywordHandler:addKeyword({ "army" }, StdModule.say, { npcHandler = npcHandler, text = "If they make trouble, I'll put them behind bars like all others." })
keywordHandler:addKeyword({ "guard" }, StdModule.say, { npcHandler = npcHandler, text = "If they make trouble, I'll put them behind bars like all others." })
keywordHandler:addKeyword({ "general" }, StdModule.say, { npcHandler = npcHandler, text = "The Bonecrusher family is ideally suited for military jobs." })
keywordHandler:addKeyword({ "bonecrusher" }, StdModule.say, { npcHandler = npcHandler, text = "The Bonecrusher family is ideally suited for military jobs." })
keywordHandler:addKeyword({ "enemies" }, StdModule.say, { npcHandler = npcHandler, text = "If you have a crime to report and clues, then do it, but don't waste my time." })
keywordHandler:addKeyword({ "enemy" }, StdModule.say, { npcHandler = npcHandler, text = "If you have a crime to report and clues, then do it, but don't waste my time." })
keywordHandler:addKeyword({ "criminal" }, StdModule.say, { npcHandler = npcHandler, text = "If you have a crime to report and clues, then do it, but don't waste my time." })
keywordHandler:addKeyword({ "murderer" }, StdModule.say, { npcHandler = npcHandler, text = "If you have a crime to report and clues, then do it, but don't waste my time." })
keywordHandler:addKeyword({ "castle" }, StdModule.say, { npcHandler = npcHandler, text = "The castle is one of the safest places in Carlin." })
keywordHandler:addKeyword({ "subject" }, StdModule.say, { npcHandler = npcHandler, text = "Our people are fine and peaceful." })
keywordHandler:addKeyword({ "tbi" }, StdModule.say, { npcHandler = npcHandler, text = "I bet they spy on us... not my business, however." })
keywordHandler:addKeyword({ "todd" }, StdModule.say, { npcHandler = npcHandler, text = "I scared this bigmouth so much that he left the town by night. HO, HO, HO!" })
keywordHandler:addKeyword({ "city" }, StdModule.say, { npcHandler = npcHandler, text = "The city is is a peaceful place, and it's up to me to keep it this way." })
keywordHandler:addKeyword({ "hain" }, StdModule.say, { npcHandler = npcHandler, text = "He is the guy responsible to keep the sewers working. Someone has to do such kind of jobs. I can't handle all the garbage of the city myself." })
keywordHandler:addKeyword({ "rowenna" }, StdModule.say, { npcHandler = npcHandler, text = "Rowenna is one of our local smiths. When you look for weapons, look for Rowenna." })
keywordHandler:addKeyword({ "weapon" }, StdModule.say, { npcHandler = npcHandler, text = "Rowenna is one of our local smiths. When you look for weapons, look for Rowenna." })
keywordHandler:addKeyword({ "cornelia" }, StdModule.say, { npcHandler = npcHandler, text = "Cornelia is one of our local smiths. When you look for armor, look for Cornelia." })
keywordHandler:addKeyword({ "armor" }, StdModule.say, { npcHandler = npcHandler, text = "Cornelia is one of our local smiths. When you look for armor, look for Cornelia." })
keywordHandler:addKeyword({ "legola" }, StdModule.say, { npcHandler = npcHandler, text = "She has the sharpest eye in the region, I'd say." })
keywordHandler:addKeyword({ "padreia" }, StdModule.say, { npcHandler = npcHandler, text = "Her peacefulness is sometimes near stupidity." })
keywordHandler:addKeyword({ "god" }, StdModule.say, { npcHandler = npcHandler, text = "I worship Banor of course." })
keywordHandler:addKeyword({ "banor" }, StdModule.say, { npcHandler = npcHandler, text = "For me, he's the god of justice." })
keywordHandler:addKeyword({ "zathroth" }, StdModule.say, { npcHandler = npcHandler, text = "His cult is forbidden in our town." })
keywordHandler:addKeyword({ "brog" }, StdModule.say, { npcHandler = npcHandler, text = "Wouldn't wonder if some males worship him secretly. HO, HO, HO!" })
keywordHandler:addKeyword({ "monster" }, StdModule.say, { npcHandler = npcHandler, text = "I deal more with the human mosters, you know? HO, HO, HO!" })
keywordHandler:addKeyword({ "excalibug" }, StdModule.say, { npcHandler = npcHandler, text = "Would certainly make a good butterknife. HO, HO, HO!" })
keywordHandler:addKeyword({ "rebellion" }, StdModule.say, { npcHandler = npcHandler, text = "The only thing that rebels here now and then is the stomach of a male after trying to make illegal alcohol. HO, HO, HO!" })
keywordHandler:addKeyword({ "alcohol" }, StdModule.say, { npcHandler = npcHandler, text = "For obvious reasons it's forbidden in our city." })

npcHandler:setMessage(MESSAGE_GREET, "Howdy, |PLAYERNAME|!")
npcHandler:setMessage(MESSAGE_FAREWELL, "LONG LIVE THE QUEEN!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "LONG LIVE THE QUEEN!")
-- swearing in a conversation: "Take this!" (CipSoft transcript; no punishment recorded for this officer, so only
-- the line), then the talk goes on (TibiaOT A2)
TownGuard.listen(npcHandler, false)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
