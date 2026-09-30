local internalNpcName = "Cerebrir"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 1067,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "This is a disaster!" },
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
keywordHandler:addKeyword({ "attack" }, StdModule.say, { npcHandler = npcHandler, text = { "They have overtaken the protective {seals} - something that should be impossible. ...", "However the forces of {Variphor} are swarming the inner wards and even worse, their attack is aided by {traitorous} demons. Should the inner sanctum fail, the {knowledge} they are after, would end up in their hands." } })
keywordHandler:addKeyword({ "seal" }, StdModule.say, { npcHandler = npcHandler, text = "They somehow captured our own seals that protected this inner sanctum and the hoards most prized secrets. This is only possible with {inside} knowledge." })
keywordHandler:addKeyword({ "variphor" }, StdModule.say, { npcHandler = npcHandler, text = { "Don't use this name casually. Unlike me you are not trained to ward its taint and even I use that name only if necessary. ...", "It is the negation of everything. The ultimate foe of all that exists." } })
keywordHandler:addKeyword({ "traitor" }, StdModule.say, { npcHandler = npcHandler, text = { "The protection of the inner sanctum is fueled by Zathroth's power and was woven with secret knowledge by some of the most powerful demons that existed. ...", "There is no way, someone just figured out how to not only break but even corrupt such powerful enchantments. The invaders must have knowledge only an insider could possess. ...", "And obviously the invaders from beyond are joined in their attack by demonic forces. Some of them seem to have even embraced the powers from beyond and changed. ...", "Most of the traitors are low ranking, half-sentient rank and file demons, that just do what their superiors order them to do. ...", "It couldn't be more obvious that there's a betrayer in our ranks and considering the circumstances and insight this traitor has, it's someone high-ranking. However, that's something to deal with on another day." } })
keywordHandler:addKeyword({ "inside" }, StdModule.say, { npcHandler = npcHandler, text = { "The protection of the inner sanctum is fueled by Zathroth's power and was woven with secret knowledge by some of the most powerful demons that existed. ...", "There is no way, someone just figured out how to not only break but even corrupt such powerful enchantments. The invaders must have knowledge only an insider could possess. ...", "And obviously the invaders from beyond are joined in their attack by demonic forces. Some of them seem to have even embraced the powers from beyond and changed. ...", "Most of the traitors are low ranking, half-sentient rank and file demons, that just do what their superiors order them to do. ...", "It couldn't be more obvious that there's a betrayer in our ranks and considering the circumstances and insight this traitor has, it's someone high-ranking. However, that's something to deal with on another day." } })
keywordHandler:addKeyword({ "godbreaker" }, StdModule.say, { npcHandler = npcHandler, text = { "A weapon that could slay a god. A weapon that Zathroth, its creator, deemed too dangerous to exist. So he disassembled it and hid away its pieces. ...", "Due to trickery, the forces of {Variphor} managed to get hold of the godbreakers parts but its enchantments are complicated beyond comprehension of any but Zathroth himself. ...", "So now his minions are looking for the knowledge how to use it. And they seem to know, its hidden here in the veiled hoard." } })
keywordHandler:addKeyword({ "knowledge" }, StdModule.say, { npcHandler = npcHandler, text = "They probably come for the secrets of the {godbreaker}. One of many powerful secrets locked away here, out of reach of the mortal realms." })

npcHandler:setMessage(MESSAGE_GREET, "Hurry, you fools. Time is short. We are under {attack}!")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
