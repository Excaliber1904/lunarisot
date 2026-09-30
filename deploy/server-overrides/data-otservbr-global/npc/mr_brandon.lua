local internalNpcName = "Mr Brandon"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 311,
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

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Urgh... the... THINGS. I can't forget their horrible sight." },
	{ text = "What am I to do? I can't go back." },
	{ text = "Maybe I should rearrange some warm currents to get rid of this horrible fog." },
	{ text = "My ring! My wedding ring!" },
	{ text = "WHAT WAS THAT? ... Oh. It's only a shadow in the water. - A SHADOW IN THE WATER? HELP! HELP!! THEY'RE COMING AFTER ME!!" },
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
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I, er, am some kind of ferryman to the bottom of the sea. Warden of the sea currents. But I really don't like to go back down there. You can go on your own, you know." })
keywordHandler:addKeyword({ "roswitha" }, StdModule.say, { npcHandler = npcHandler, text = "Ah, my beloved wife. Quick temper and a warm smile. How I miss her cooking." })
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Technically, I am Wilbur Fortescue Brandon, but that doesn't mean much now." })
keywordHandler:addKeyword({ "%f[%a]now%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "After what I have seen, there is no going back. They'll haunt me and everyone here. I have to stand guard!" })
keywordHandler:addKeyword({ "guard" }, StdModule.say, { npcHandler = npcHandler, text = "I... I can't tell you." })
keywordHandler:addKeyword({ "%f[%a]tell%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "No, really! You would not believe me anyway." })
keywordHandler:addKeyword({ "believe" }, StdModule.say, { npcHandler = npcHandler, text = "That's what you say now, but I know you won't believe me. It is simply too monstrous." })
keywordHandler:addKeyword({ "monstrous" }, StdModule.say, { npcHandler = npcHandler, text = "I have been deep, deep down below. I have seen them." })
keywordHandler:addKeyword({ "%f[%a]them%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "I can't say their name or they'll come for me. And if they come for me, they will come for the city, too. I cannot let that happen." })
keywordHandler:addKeyword({ "%f[%a]come%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = { "I entered their lair and took some ... things. I should not have done that, but I did. And they awoke. They came after me.... I fled. ...", "The mist closed around me like a choking fist. I remember the high sea, rolling and roaring and then - pain. Blackness. When I woke up, I was here. Home." } })
keywordHandler:addKeyword({ "%f[%a]things%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "I couldn't help it! We are poor, you know! I thought they'd fetch a good price if I sold them to the jeweller. But I think they are cursed. They should be brought back where they came from." })
keywordHandler:addKeyword({ "%f[%a]back%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = { "On the bottom of the ocean, there are sunken treasures and strange sites between the reefs. Wrecked ships lie there ... lost cities, drowned temples. ...", "When I was there, I saw these things, gleaming like lost jewels upon ancient altars. I thought, what use are they to the drowned? So I took them. But then, They awoke and hunted me. I fled in panic. ...", "But I couldn't let go of the strange things I found. The gold, the nacre... it was so beautiful! Those others... They howled behind me. ...", "I went wild with fear and swam for my life, dropping the cursed gold. They grabbed me... They roared with anger, and pulled at me with a hundred cold and slimy tentacles, snatching at me. They tore off my wedding ring. Then I escaped. ...", "Now, I am doomed. Stranded between life and death for a bleak eternity." } })

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "assist") then
		npcHandler:say({
			"I have taken a few... things from down there, and now They are angry at me and haunt me. ...",
			"I dare not go back down there, but I lost my wedding ring! It means the world to me. ...",
			"I will grant you access to places deep under the sea, if you bring back my wedding ring - would you go looking for it at the bottom of the sea?",
		}, npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say({
			"Thank you. I ask much, I know. You will meet horrible creatures that never saw the light of day, and they will come at you. But I hope you will make it back alive. ...",
			"Swim into the maelstrom behind me, and you will reach the bottom of the ocean.",
		}, npc, creature)
		npcHandler:setTopic(playerId, 0)
	else
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Hello. Stranded here, like me? Maybe you could {assist} me in my tragic lot.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
