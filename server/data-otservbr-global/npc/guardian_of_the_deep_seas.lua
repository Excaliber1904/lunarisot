local internalNpcName = "Guardian of the Deep Seas"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 383,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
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
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I am the Guardian of the Deep Seas. Once, as a human, I was known as Captain Blight. But that is not who I am any longer, now." })
keywordHandler:addKeyword({ "brandon" }, StdModule.say, { npcHandler = npcHandler, text = "He was not a bad sort until the booze ruined him. A little greedy, trying to make a fortune on the quiet. That sealed his fate. So now he's sentenced to servitude for a long, long time." })
keywordHandler:addKeyword({ "powers" }, StdModule.say, { npcHandler = npcHandler, text = "They are secretive. Maybe they once guarded the ruins, the people who lived there. Or maybe it's the souls of these people that haunts this place. Anyway. It's all in the dark, now." })
keywordHandler:addKeyword({ "%f[%a]this%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = { "Hear then what happened. Years and years ago, I was captain of the fishing boat 'Beneficence', and we were out to fish in the cliffs. ...", "The mist grew thicker and thicker, and we thought we had best wait until it lifted a little, lest we should run aground on the cliffs of Oramond. ...", "Then the lookout yelled he'd seen a ship, right before us. Indeed, a black galleon rocked in the waves straight before our bow! ...", "We hailed her, but no-one answered - the ship was deserted and still as a tomb. ...", "When I boarded it with my men, we found no sign of any crew - only abandoned chests of eerily shimmering gold, and everything overgrown with seaweeds and corals, as if the ship had come up from great depths. ...", "I felt that we should best leave the ship as we found it, but my men disagreed. Brandon was one of the loudest to claim the gold for himself, and fights broke out as the men squabbled over the most valuable pieces. ...", "Only a few of my loyal men withstood the lure of the gold, and we tried to calm the others down, but in vain. ...", "The others turned on us and tied us to the main mast, taking all the gold off to the Beneficence, leaving us behind. As soon as the Beneficence was out of sight, a horrible storm broke loose. ...", "The water boiled and roiled, and giant maned sea serpents came up beside our ship, flogged the sea with their tails, roared and thrashed about and then pursued the Beneficence. ...", "We heard the terrified screams of the Beneficence' crew, the horrible roar of the seacrest serpents, and the splintering of wood. ...", "And then giant tentacles like tree trunks gripped the ghost ship and took her down, taking us down, down with it into the black, horrible cold of the sea. ...", "The water rang in my ears, and my heart ached. Lead seemed to fill my lungs, I could not breathe. ...", "Something, I don't know what, came up to me and asked me for my choice - eternal torment or many lifetimes of servitude until the Dark Powers would be appeased and let me die. ...", "I chose the latter, and am now the Guardian of the Deep Seas. Assist me, or leave." } })

npcHandler:setMessage(MESSAGE_GREET, "Who goes there? What do you disturb the quiet of the abyss for?")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
