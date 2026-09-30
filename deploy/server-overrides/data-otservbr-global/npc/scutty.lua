local internalNpcName = "Scutty"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 160,
	lookHead = 76,
	lookBody = 0,
	lookLegs = 19,
	lookFeet = 114,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Stupid tool. Where are you? Why do you interrupt me in doing my job." },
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
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Scutty is the name. I'll spare you the part that only dwarfs can pronounce." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = { "As you can see, I'm the tooth fairy. I collect children's teeth and wear a tutu and fly. ...", "Ask a stupid question, get a stupid answer! What do you think all these machines are for? Why are my hands black with machine oil and why am I wearing a tool belt? No, I am not an unhygenic tooth fairy. ...", "I am a technomancer! Master of machines and mechanics!" } })
keywordHandler:addKeyword({ "technoman" }, StdModule.say, { npcHandler = npcHandler, text = { "Regardless of what those narrowminded spellcasters claim, technomancy is a science in its own right. It is much more precise than dabbling in magic and incomprehensible forces. ...", "And, what's more, it's based on logical thinking - not some freaky talent you have to be born with. ...", "Of course I understand why you humans prefer to rely on chance and childrens' rhymes without having any true understanding of what you are doing. ...", "As a technomancer, you can at least work out your mistakes because they are based on logic, even if the mistake you have made is likely to have blown someone up. ...", "That does not make our interaction with dwarven society an easy one, but we get along well enough." } })
keywordHandler:addKeyword({ "dwarf" }, StdModule.say, { npcHandler = npcHandler, text = { "Dwarfs are a race apart - a unique race. ...", "I can fully understand the fact that other races such as humans and .. uhm .. elves and orcs and .. uhm .. cyclopes and .. hm .. flies and so on are in awe of us. But for us, our genius is an everyday fact of life. ...", "Nevermind, human. Your inferiority is not your fault. Not every race can be as gifted as we are. Not that I mean to be rude or anything." } })
keywordHandler:addKeyword({ "human" }, StdModule.say, { npcHandler = npcHandler, text = "Human society has been polluted by the taint of magic like many of Tibia's civilisations." })
keywordHandler:addKeyword({ "elves" }, StdModule.say, { npcHandler = npcHandler, text = { "Hah! Elves! So blinded by their attachment to magic. If you were to ask them how a bow and arrow worked they would probably tell you the spirits of the air carry their arrows to the hearts of their enemies! ...", "They don't have the slightest idea of mechanics or physics." } })
keywordHandler:addKeyword({ "mechanic" }, StdModule.say, { npcHandler = npcHandler, text = { "Oh please. If you don't know what mechanics are about, go and find another dwarf who has a century spare to explain it all to you. ...", "I have more important things to do than show a human what a spanner is for." } })
keywordHandler:addKeyword({ "machine" }, StdModule.say, { npcHandler = npcHandler, text = "What kind of a silly question is that? But fine: a machine is something that can do everything you can but twice as efficiently. And no, despite these qualities it doesn't have a tail, fur and above all, it doesn't eat bananas!" })
keywordHandler:addKeyword({ "society" }, StdModule.say, { npcHandler = npcHandler, text = { "Sadly, even my own people distrust us and our technology to some extent. They think we are 'different' and some of the ancients condemn us because we don't align ourselves with the elemental forces. ...", "It's not that we don't honour the elements, we do. But we have a different approach to honouring the elements. ...", "This difference is the source of the distrust, but despite this, our inventions have become an integral part of dwarven society and we are acknowledged for our accomplishments." } })
keywordHandler:addKeyword({ "magic" }, StdModule.say, { npcHandler = npcHandler, text = { "Magic is unreliable, restrictive and hampers progress. ...", "I know, you're thinking that 'he's just jealous and wants technomancy to get more attention' but it's not only technology that is held back by the quick fixes magic provides - society suffers as well. ...", "Consider this. There is a spell for everything so nobody tries to find alternative solutions for their problems - the need for creative thinking disappears and people become lazy. ...", "People become trapped by their superstions because they know someone only needs to mutter a few words to turn them into a frog and suddenly, the whole world is full of people putting the evil eye on you. ...", "they blame fate for their problems rather than taking responsibility for their own lives. ...", "Of course some of these arguments could be used against technology, but at least there is skill and thought behind technology not just some hocus pocus gobbledygook!" } })
keywordHandler:addKeyword({ "invention" }, StdModule.say, { npcHandler = npcHandler, text = { "My greatest invention was the improved lift system that we used on the farms. It was by far more efficient and fast than the old ones. And what did those technophobic dwarfs go and do? ...", "They made me a lift boy out of gratitude! They insisted that I had to operate it to guarantee its safety. What a joy I tell you! 'Lift me up Scutty' the whole stupid day! ...", "Great! It took years for them to get used to the lift and let me move on to my other projects." } })

npcHandler:setMessage(MESSAGE_GREET, "Hi there.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Yeah, bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Yeah, bye.")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
