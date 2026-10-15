local internalNpcName = "Milos"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 19/3/3/2, addons 0)
npcConfig.outfit = {
	lookType = 130,
	lookHead = 19,
	lookBody = 3,
	lookLegs = 2,
	lookFeet = 14,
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
	{ text = "What a fascinating idea!" },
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

npcHandler:setMessage(MESSAGE_GREET, "Oh hello. I hardly noticed you. I'm afraid I am a bit {distracted} at the moment.")

-- Dialogue from TibiaWiki's transcript (TibiaOT, NPC plan N2)
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = { "I'm a magician and a theoretical scientist. That is, I am of course a real scientist, not a scientist in theory, but I concentrate more on theories than on practice. ...", "What I mean is, I do more reading and corresponding with other scientists - not exactly the fast lane to fame and fortune, granted, but it satisfies my humble desires." } })
keywordHandler:addKeyword({ "distracted" }, StdModule.say, { npcHandler = npcHandler, text = { "I'm a magician and a theoretical scientist. That is, I am of course a real scientist, not a scientist in theory, but I concentrate more on theories than on practice. ...", "What I mean is, I do more reading and corresponding with other scientists - not exactly the fast lane to fame and fortune, granted, but it satisfies my humble desires." } })
keywordHandler:addKeyword({ "stone of insight" }, StdModule.say, { npcHandler = npcHandler, text = { "Ah well. This matter was taken out of our hands for now. The inquisition insisted to control the collection of these stones and by royal decree they were granted the exclusive right to do so. ...", "As a simple scientist I'm not in a position to question such decision, as hard as it might hit my researches. For now I can not trade any of the stones. You will have to wait for another opportunity." } })
keywordHandler:addKeyword({ "theor" }, StdModule.say, { npcHandler = npcHandler, text = { "Theories are my lifeblood, so to speak. Practice doesn't interest me in the same way. To be honest, I am easily frightened and I lose heart quickly. Theories are more forgiving. ...", "I feel more comfortable with numbers and formulas and such. I like the safety of a laboratory and taking my time to develop my ideas. And of course I like the company of books more than the company of men. Sorry, no offence meant." } })
keywordHandler:addKeyword({ "academy" }, StdModule.say, { npcHandler = npcHandler, text = { "The academy is a place of learning. We could do with a bigger library, of course. If the White Raven Monastery weren't so far away I would consider going there for the privilege of seeing all those magnificent books. ...", "But the cream of Tibian academics, professors and researchers are all based here, so we do have the greatest living knowledge base in the world." } })
keywordHandler:addKeyword({ "white raven" }, StdModule.say, { npcHandler = npcHandler, text = { "The monastery contains the greatest collection of books in the known world. They own books from every field of knowledge, philosophy and art ...", "As far as I am aware, there is not much order in the collection though. The monks are ony collectors of books. They unfortunately lack the skills to catalogue them. Even if they read them I doubt they would understand them. ...", "This makes researching there somewhat tedious and time consuming, but if you ever have to research a topic I would suggest starting there." } })
keywordHandler:addKeyword({ "knowledge" }, StdModule.say, { npcHandler = npcHandler, text = { "Knowledge is essential to everything. How can anyone make a decision without knowledge? The more you know, the better you can decide. Our Academy is one of the world's greatest hoards of knowledge. ...", "Another, especially in the fields of books is the White Raven Monastery. The single most knowledgeable person in Tibia is, in my opinion, the sage Edowir in the Whiteflower Temple." } })
keywordHandler:addKeyword({ "edowir" }, StdModule.say, { npcHandler = npcHandler, text = { "He is a very enigmatic person. His wisdom is unrivaled and his intentions are good. Although some people occasionally complain that he only imparts the bare minimum of information that they need. ...", "He always leaves you with the feeling that he knows much more than he is willing to tell. Some even claim he is a chosen of Uman." } })
keywordHandler:addKeyword({ "%f[%a]uman%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "Uman is the God of Knowledge who furthers society and stands for the greater good. He is the patron of research and progress." })
keywordHandler:addKeyword({ "golem" }, StdModule.say, { npcHandler = npcHandler, text = { "I am more into theories then into practice but I have come up with several very solid theories that may be invaluable to Telas, if they work in practice ...", "I would not go as far as to say that I have reinvented how golems can be constructed but I think some of my approaches are quite unique. Even by disproving some of my ideas Telas stands to gain some significant insights into his chosen field of study. ...", "I am only too pleased that my theories are being applied in such a useful way!" } })
keywordHandler:addKeyword({ "telas" }, StdModule.say, { npcHandler = npcHandler, text = "He is a great and generous man. I owe him so much. I will never be able to even remotely make it up to him." })
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "My name is Milos. Milos of the Edron Academy. Nice to meet you." })

npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye.")

-- LunarisOT (2026-10-04): The Curse Spreads ("curse"/"moon"/"werewolf" and "notes"; lib/quests/curse_spreads.lua)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, function(npc, creature, type, message)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	return CurseSpreads.onMilos(npcHandler, npc, creature, message)
end)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/curse_spreads.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia Edron/Milos.txt); his older topics stay as written in the file
-- highlights of ours (D108, for the owner to confirm): academy, crimson, distracted, gold, knowledge, powder, silver
keywordHandler:addKeyword({ "ingredients", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Just have a look at my notes. The required components are listed there." })
keywordHandler:addKeyword({ "enhanced", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Just have a look at my notes. The required components are listed there." })
keywordHandler:addKeyword({ "yalahari", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have read some reports about the Yalahari and they sound extremely interesting. Sadly, information about the Yalahari is rather rare due to the fact that they are so elusive." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Zathroth is represents the quest for {knowledge} in order to gain power. He stands for those who seek to gain knowledge regardless of its cost, and for progress for the sake of progress alone." })
keywordHandler:addKeyword({ "crimson", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "This is a very rare subspecies of the purple nightshade. It grows exclusively on the small island Grimvale, and even there it is anything but common. In fact, it is so rare, it didn't even have a scientific name as of yet. ...", "So, with becoming modesty, I called it 'solanum coccinea'." } })
keywordHandler:addKeyword({ "yalahar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am still waiting for a good book about Yalahar. Preferably with some drawings. That would be so interesting." })
keywordHandler:addKeyword({ "powder", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "If you have some {gold} or {silver} nuggets, grind them into dust. We have a gem grinder here in the {Academy} which you can use." })
keywordHandler:addKeyword({ "silver", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The metal has to be in an unprocessed state. Coins or jewellery won't do it. The best bet is to go to a mine and dig up some of the required metal. ...", "Deep underneath the Venorean swamps are tunnels where you might find what you are searching for. But beware of the Corym there and be sure to take a pick with you!" } })
keywordHandler:addKeyword({ "potion", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Just have a look at my notes. The required components are listed there." })
keywordHandler:addKeyword({ "dust", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "If you have some {gold} or {silver} nuggets, grind them into dust. We have a gem grinder here in the {Academy} which you can use." })
keywordHandler:addKeyword({ "gold", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The metal has to be in an unprocessed state. Coins or jewellery won't do it. The best bet is to go to a mine and dig up some of the required metal. ...", "Deep underneath the Venorean swamps are tunnels where you might find what you are searching for. But beware of the Corym there and be sure to take a pick with you!" } })
keywordHandler:addKeyword({ "brew", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You have to distil the {crimson} nightshade first. You can use the alchemical devices in Sinclair's laboratory, here in the {Academy}. Then you have to add the {silver} and gold {powder}, in this order! At last you add the Shadow Bite Berries." })
keywordHandler:addKeyword({ "ley", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Most Tibian cultures have some {knowledge} about those straight lines that run across the landscape, connecting both, natural and sacred sites. Some also call them 'fairy paths' or 'spirit lines'. ...", "As far as I know, in Zao they are called 'dragon lines'. Markers connecting the ley lines can be mounds, cairns, standing stones, stone circles, ponds, wells, shrines, temples or cross-roads." } })
npcHandler:setMessage(MESSAGE_GREET, "Oh hello. I hardly noticed you. I'm afraid I am a bit {distracted} at the moment.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
