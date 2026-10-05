local internalNpcName = "Guide Kunibert"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 38/46/68/29, addons 3)
npcConfig.outfit = {
	lookType = 132,
	lookHead = 98,
	lookBody = 25,
	lookLegs = 68,
	lookFeet = 28,
	lookAddons = 3,
}

npcConfig.flags = {
	floorchange = false,
	profession = "banker",
}
npcConfig.speechBubble = SPEECHBUBBLE_BANKER

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Talk to me if you need directions." },
	{ text = "Hello, is this your first visit to Rathleton? I can show you around a little." },
	{ text = "Need some help finding your way through Rathleton? Let me assist you." },
	{ text = "Free escort to the depot for newcomers!" },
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

local configMarks = {
	{ mark = "depot", position = Position(33625, 31894, 6), markId = MAPMARK_LOCK, description = "Depot" },
	{ mark = "temple", position = Position(33594, 31899, 6), markId = MAPMARK_TEMPLE, description = "Temple" },
}

-- Dialogue from TibiaWiki's transcript (TibiaOT, NPC plan N2). Left out on purpose: the world change keywords
-- ("world status": those world changes do not run here) and the Eclesius portal mission for new players.
local escortPosition = Position(33625, 31894, 6) -- inside the Rathleton depot

local function addMarks(player)
	for i = 1, #configMarks do
		local mark = configMarks[i]
		player:addMapMark(mark.position, mark.markId, mark.description)
	end
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local topic = npcHandler:getTopic(playerId) or 0
	if MsgContains(message, "map") or MsgContains(message, "mark") then
		npcHandler:say("Would you like me to mark locations like the warehouses, temple and depot on your map?", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "escort") then
		if player:getLevel() >= 10 then
			npcHandler:say("This service is only for newcomers below level 10. I think you can manage the way on your own! If you need marks on your map, let me know.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		else
			npcHandler:say("Yes, I escort newcomers to the depot. Do you want me to bring you there?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		end
	elseif topic == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say("Here you go.", npc, creature)
			addMarks(player)
		else
			npcHandler:say("Well, nothing wrong about exploring the town on your own. Let me know if you need something!", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif topic == 2 then
		if MsgContains(message, "yes") and player:getLevel() < 10 then
			npcHandler:say("And here we go!", npc, creature)
			npcHandler:removeInteraction(npc, creature)
			npcHandler:resetNpc(npc, creature)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			player:teleportTo(escortPosition)
			escortPosition:sendMagicEffect(CONST_ME_TELEPORT)
		else
			npcHandler:say("Well, you seem to know your way around. Take care!", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	else
		npcHandler:say("Sorry, I don't have anything to tell you about this topic.", npc, creature)
	end
	return true
end

keywordHandler:addKeyword({ "traveller" }, StdModule.say, { npcHandler = npcHandler, text = "Perhaps you want to learn a bit more about the city of {Rathleton} or you are looking for a fast {transport} to the city? Feel free to ask whatever comes to your mind." })
keywordHandler:addKeyword({ "rathleton" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"For a long time, our city was shut off from the rest of the world by a thick {mist} that made it impossible to pass through the storm-plagued reefs which surround the isle. ...",
		"We established contact to the outside world only recently and were surprised how {different} things are handled out there.",
	},
})
keywordHandler:addKeyword({ "mist" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"The mist is a strange phenomenon that seems to have ebbed and waned ever since people can remember. When the first foreigners arrived here they did not mention the mist at all, so it might have not been around in that time. ...",
		"But later tries to leave the isle met with disaster; and eventually no one bothered to try. When the mist arises it usually lasts for decades, if not centuries. If it vanishes, it is gone for about the same time. ...",
		"Since the mists only recently retreated, we hope to have at least a few decades of contact with the rest of the world.",
	},
})
keywordHandler:addKeyword({ "different" }, StdModule.say, { npcHandler = npcHandler, text = "The economy of our {city} is based on a rare substance called {glooth}. It's produced by the gloothworms and can change its structure under the influence of {lightning}." })
keywordHandler:addKeyword({ "layout" }, StdModule.say, { npcHandler = npcHandler, text = "In downtown you'll find the factories, living quarters and the like, whereas the magistrate, the shops and some of the more expensive houses are found in uptown on the hill. I've marked a few points of interest on your map." }, nil, function(player)
	addMarks(player)
end)
keywordHandler:addKeyword({ "government" }, StdModule.say, { npcHandler = npcHandler, text = "We have no kings or the like. The {magistrate} runs the city according to the {will} of the people." })
keywordHandler:addKeyword({ "magistrate" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"The magistrate oversees the ruling of the city. Of course only following the {will} of the people.",
		"The magistrate is only responsible for execution of decisions that were made by the votings. If you get accustomed to Rathleton you'll soon enough learn about the amazing voting system that we have here.",
	},
})
keywordHandler:addKeyword({ "%f[%a]will%f[%A]" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"All citizens may vote on what should be done. The number of votes a person may spend is determined by the contribution of that person to the city's prosperity. ...",
		"There are several issues to vote upon and even outsiders like you can earn voting rights with some {contribution}.",
	},
})
keywordHandler:addKeyword({ "contribution" }, StdModule.say, { npcHandler = npcHandler, text = "There are several things that can be done to enhance the welfare of the city. Just walk around and have a look. You should find plenty of opportunities to improve your standing with the city and earn votes." })
keywordHandler:addKeyword({ "economy" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"Natural resources are quite rare and precious here, but we have one thing that distinguishes us from everywhere else, and that's the gloothworms. ...",
		"They are tiny creatures that constantly produce a slimy substance that we call {glooth}. Glooth is the raw material which many of our crafts depend upon.",
	},
})
keywordHandler:addKeyword({ "glooth" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"The glooth is an extremely useful discovery that changed everything for us. ...",
		"All the possibilities to shape and use the glooth made it possible to free resources for other projects and provided us with a constant and stable supply of material and energy. ...",
		"When treated with {lightning}, the glooth changes its properties drastically and permanently. ...",
		"The glooth is a marvel to behold! You can't imagine how versatile it actually is. I could tell you for hours about the advantages of glooth, but why not go to Rathleton and see it first-hand!",
	},
})
keywordHandler:addKeyword({ "lightning" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"Somehow, lightning influences the way the glooth can be used. If you apply a certain degree of lightning energy to the glooth, it turns into an entirely different substance than before. ...",
		"It can be turned into an elastic substance that can be given a variety of shapes in its creation process. ...",
		"It can become hard like metal or even achieve various states of liquidity, where it behaves in a completely different way and can be used as fuel for fires, grease for machine parts or even as nutrition for people. ...",
		"We found many uses for the glooth, and yet, ingenious inventors still come up with new shapes and new uses every now and then.",
	},
})
keywordHandler:addKeyword({ "transport" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"The best and actually the only way to reach the city is the slooth over there. It connects this isle with a {glooth} powered slide system with the city. ...",
		"There are several side tunnels and it's hard to catch the right one on that speed. It might take a while until you get the knack of steering your slide right to the middle of the city, but the other tunnels should bring you close enough.",
	},
})
keywordHandler:addKeyword({ "information" }, StdModule.say, { npcHandler = npcHandler, text = "Currently, I can tell you all about the {town}, its {temple}, the {bank}, {shops}, {spell trainers} and the {depot}, as well as about the {adventurer's guild}, {hunting grounds} and {quests}." })
keywordHandler:addKeyword({ "spell trainer" }, StdModule.say, { npcHandler = npcHandler, text = "The first address for learning spells of your vocation is The Barbican. I can {mark} it on your map." })
keywordHandler:addKeyword({ "adventurer" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"The adventurer's guild provides help and information for young adventurers such as you. You should really visit their base as soon as possible to get known to them. Just use your adventurer's stone in the local temple to visit their base. ...",
		"If you have lost your adventurer's stone due to stup... umm, some freak accident you can get a new one by talking to the local priest about it.",
	},
})
keywordHandler:addKeyword({ "hunting" }, StdModule.say, { npcHandler = npcHandler, text = "Rathleton is a fairly dangerous place. I really don't recommend newcomers to travel there alone. Even in the lower city, you are probably dead as soon as you set a foot in there." })
keywordHandler:addKeyword({ "quest" }, StdModule.say, { npcHandler = npcHandler, text = "Well, you will find quests and tasks in abundance in Rathleton. But I advise utmost caution here." })
keywordHandler:addKeyword({ "town" }, StdModule.say, { npcHandler = npcHandler, text = "This city is a modern marvel of progress. The city's wealth and industry is based on the famous {glooth}. The {magistrate} runs the city according to the wishes of its inhabitants." })
keywordHandler:addKeyword({ "city" }, StdModule.say, { npcHandler = npcHandler, text = "Would you like to learn more about the city's {layout}, our {government} or our {economy}?" })
keywordHandler:addKeyword({ "temple" }, StdModule.say, { npcHandler = npcHandler, text = "The temple can be found in one of the uptown districts. Look for stairs up from the lower city, you'll find the temple in the northwest of the upper city." })
keywordHandler:addKeyword({ "bank" }, StdModule.say, { npcHandler = npcHandler, text = "The First Oramond Bank is an important part of Rathleton, and is situated in the centre of the upper city. I can {mark} it on your map if you want." })
keywordHandler:addKeyword({ "shop" }, StdModule.say, { npcHandler = npcHandler, text = "You can buy almost everything here! Visit one of our shops for {weapons}, {armors}, {magical} equipment, {spells}, {gems}, {tools}, {furniture} and everything else you can imagine." })
keywordHandler:addKeyword({ "weapon" }, StdModule.say, { npcHandler = npcHandler, text = "You can buy weapons and armor in Flint's Finest, and ammunition in The Archer's Grounds. I can {mark} them on your map if you want." })
keywordHandler:addKeyword({ "armor" }, StdModule.say, { npcHandler = npcHandler, text = "You can buy weapons and armor in Flint's Finest, and ammunition in The Archer's Grounds. I can {mark} them on your map if you want." })
keywordHandler:addKeyword({ "magic" }, StdModule.say, { npcHandler = npcHandler, text = "Magical equipment like runes and potions can be bought in The Magic Emporium, or let me {mark} it on your map." })
keywordHandler:addKeyword({ "spell" }, StdModule.say, { npcHandler = npcHandler, text = "The first address for learning spells of your vocation is The Barbican. I can {mark} it on your map." })
keywordHandler:addKeyword({ "gem" }, StdModule.say, { npcHandler = npcHandler, text = "Edmund Orlond runs a select shop in the Bank building, on the second floor. I can {mark} it on your map if you like." })
keywordHandler:addKeyword({ "tool" }, StdModule.say, { npcHandler = npcHandler, text = "General goods like ropes and shovels can be bought in Maro's Tool shop. I can {mark} it on your map if you want." })
keywordHandler:addKeyword({ "furniture" }, StdModule.say, { npcHandler = npcHandler, text = "You can buy furniture in Nicholas' shop, Interior Design. There you can buy some of Rathleton's finest glooth-made furniture as well as the latest Venorean imports. I can {mark} it on your map." })
keywordHandler:addKeyword({ "depot" }, StdModule.say, { npcHandler = npcHandler, text = "The depot is a place where you can safely store your belongings. You are also protected against attacks there. I {escort} newcomers there." })
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I'm Kunibert, of course." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I will help you find your way in the marvellous city of {Rathleton}. I can {mark} important locations on your {map} and give you some {information} about the town." })
keywordHandler:addKeyword({ "time" }, StdModule.say, { npcHandler = npcHandler, text = "It's |TIME| right now. Which other {information} do you require?" })

npcHandler:setMessage(MESSAGE_GREET, "Welcome to {Rathleton}, |PLAYERNAME|! Looking for a {transport} to the main isle of Oramond or would you like some {information} and a {map} guide?")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye and enjoy your stay in Rathleton, |PLAYERNAME|.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
