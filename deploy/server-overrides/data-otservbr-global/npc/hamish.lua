local internalNpcName = "Hamish"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 19/95/87/128, addons 1)
npcConfig.outfit = {
	lookType = 133,
	lookHead = 19,
	lookBody = 95,
	lookLegs = 107,
	lookFeet = 128,
	lookAddons = 1,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "That's the spirit!" },
	{ text = "Potions! Wands! Runes! Get them here!" },
	{ text = "You levelled up but your wand is old? Come and buy a new one here!" },
	{ text = "Ran out of mana or a little kablooie? Come to me to resupply!" },
	{ text = "Low on magic and need a little extra? Get yourself a rune!" },
	{ text = "Pack of monsters give you trouble? Throw an area rune at them!" },
	{ text = "Health potions to refill your health in combat!" },
	{ text = "Taking back empty potion flasks! Get your deposit back here!" },
	{ text = "Careful with that! That's a highly reactive potion you have there!" },
	{ text = "Mana potions to refill your magic power!" },
}

local itemsTable = {
	["potions"] = {
		{ itemName = "health potion", clientId = 266, buy = 50 },
		{ itemName = "mana potion", clientId = 268, buy = 56 },
		{ itemName = "small health potion", clientId = 7876, buy = 20 },
	},
	["runes"] = {
		{ itemName = "blank rune", clientId = 3147, buy = 10 },
		{ itemName = "destroy field rune", clientId = 3148, buy = 15 },
		{ itemName = "intense healing rune", clientId = 3152, buy = 95 },
		{ itemName = "cure poison rune", clientId = 3153, buy = 65 },
		{ itemName = "energy field rune", clientId = 3164, buy = 38 },
		{ itemName = "poison field rune", clientId = 3172, buy = 21 },
		{ itemName = "fire field rune", clientId = 3188, buy = 28 },
		{ itemName = "light stone shower rune", clientId = 21351, buy = 25 },
		{ itemName = "lightest missile rune", clientId = 21352, buy = 20 },
	},
	["wands"] = {
		{ itemName = "moonlight rod", clientId = 3070, buy = 1000 },
		{ itemName = "necrotic rod", clientId = 3069, buy = 5000 },
		{ itemName = "snakebite rod", clientId = 3066, buy = 500 },
		{ itemName = "wand of decay", clientId = 3072, buy = 5000 },
		{ itemName = "wand of dragonbreath", clientId = 3075, buy = 1000 },
		{ itemName = "wand of vortex", clientId = 3074, buy = 500 },
	},
}

npcConfig.shop = {}
for _, categoryTable in pairs(itemsTable) do
	for _, itemTable in ipairs(categoryTable) do
		table.insert(npcConfig.shop, itemTable)
	end
end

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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Hamish MacGuffin, at your disposal." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I craft highly efficient runes, wands and potions - always handy when you're in a fight against monsters! Ask me for a trade to browse through my stock." })
keywordHandler:addKeyword({ "rookgaard" }, StdModule.say, { npcHandler = npcHandler, text = "Nope. Doesn't sound familiar." })
keywordHandler:addKeyword({ "coltrayne" }, StdModule.say, { npcHandler = npcHandler, text = "Never asked about his past. Seems it's a pretty gloomy one. But he's an excellent blacksmith and seems content enough with his work here." })
keywordHandler:addKeyword({ "inigo" }, StdModule.say, { npcHandler = npcHandler, text = "Inigo taught me a trick or two since I joined Mr Morris' little crowd. Quite a nice old chap who's seen much of the world and knows his way around here. You should definitely ask him if you need help." })
keywordHandler:addKeyword({ "garamond" }, StdModule.say, { npcHandler = npcHandler, text = "Can be quite feisty if you doubt his seniorship. <snorts> Knows a thing or two about spells, though. Useful knowledge." })
keywordHandler:addKeyword({ "wentworth" }, StdModule.say, { npcHandler = npcHandler, text = "Keeran? He's a bit like Plunderpurse's shadow, isn't he? Loves numbers, but I believe underneath it all he always wanted to break out of his boring little job in the city." })
keywordHandler:addKeyword({ "richard" }, StdModule.say, { npcHandler = npcHandler, text = "Seems good-natured enough a guy. Nimble with his hands, be it cooking or carpentering. Seems to want to keep his mind off something, so he's always busy fixing stuff or cooking something up." })
keywordHandler:addKeyword({ "mr morris" }, StdModule.say, { npcHandler = npcHandler, text = "If it wasn't for Mr Morris, maybe none of us would be alive. Or at least, none of us would be here. He's been everywhere and gathered some adventurers around him to investigate the secrets of {Dawnport}." })
keywordHandler:addKeyword({ "oressa" }, StdModule.say, { npcHandler = npcHandler, text = "Our druid, down in the temple. Just appeared out of the blue one day. Keeps to herself. She must have some reason to stay with us rather than roam the bigger Mainland. Well, we all have our reasons." })
keywordHandler:addKeyword({ "plunderpurse" }, StdModule.say, { npcHandler = npcHandler, text = "Now there's someone who has lived life to the full! Don't know though whether I should really believe that he's a clerk now." })
keywordHandler:addKeyword({ "ser tybald" }, StdModule.say, { npcHandler = npcHandler, text = "I wish I had thought of changing my name to that of a hero. Would have smoothed my way no end! Anyway, whatever he was before he joined, Tybald now fits the bill of the legendary hero. He even has a crush on lady Oressa. Cute. <chuckles>" })
keywordHandler:addKeyword({ "menesto" }, StdModule.say, { npcHandler = npcHandler, text = "Hah, I told him he should take a potion or two! But nooo, he's always so sure of himself. Huh. Well, you'd better tell {Oressa} to patch him up, then." })
keywordHandler:addKeyword({ "potions" }, StdModule.say, { npcHandler = npcHandler, text = "Of course, just browse through my wares. You can also look at {wands} or {runes}." })
keywordHandler:addKeyword({ "wands" }, StdModule.say, { npcHandler = npcHandler, text = "Of course, just browse through my wares. You can also look at {potions} or {runes}." })
keywordHandler:addKeyword({ "runes" }, StdModule.say, { npcHandler = npcHandler, text = "Of course, just browse through my wares. You can also look at {potions} or {wands}." })
keywordHandler:addKeyword(
	{ "dawnport" },
	StdModule.say,
	{ npcHandler = npcHandler, text = { "Small and deceptively friendly-looking island. Strange magical flows underground which seem to creep into certain herbs, like the Dawnfire herb. Well, I used to study the plants and herbs here for my potions. ...", "Nowadays I leave that to Oressa, she has a better way with the horrible wildlife here. Garamond and Mr Morris may have something more to say about the strange magical currents if you're curious; personally, I don't care. ...", "I prefer to distil potions in the quiet of my lab. If you need some potions, runes or other magic equipment, ask for a trade." } }
)
keywordHandler:addKeyword({ "main" }, StdModule.say, {
	npcHandler = npcHandler,
	text = { "{Dawnport} is not far off from the coast of the Tibian mainland. Lots of cities, monsters, bandits, brigands, mean folk and people of low understanding with no sense of respect towards alchemical genius. <mutters to himself> ...", "Ahem. Once you're level 8, you should be experienced enough to choose your definite {vocation} and leave Dawnport for the mainland - and {Tibia} definitely needs more skilled adventurers to keep those monsters in check which roam our lands!" },
})
keywordHandler:addKeyword({ "key" }, StdModule.say, { npcHandler = npcHandler, text = "I've seen Mr Morris leaving the key here and there on several occasions. He really should have put it somewhere safe." })

npcHandler:setMessage(MESSAGE_GREET, "Hi there, fellow adventurer. What's your need? Say {trade} and we'll soon get you fixed up. Or ask me about {potions}, {wands}, or {runes}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Use your runes wisely!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Use your runes wisely!")
npcHandler:setMessage(MESSAGE_SENDTRADE, "Take your pick! Or maybe you want to look only at {potions}, {wands} or {runes}?")

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/dawnport.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Hamish.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his trade words stay with his shop
-- highlights of ours (D108, for the owner to confirm): dawnport, garamond, mainland, mana, mr morris, oressa, potions, runes, spell, spells, tibia, tybald, vocation, wands
keywordHandler:addKeyword({ "vocations", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "A profession or destiny that every adventurer in {Tibia} has to choose for himself once they reached level 8. There are four vocations - knight, druid, paladin or sorcerer. ...", "Every vocation has specific skills and advantages to slay the evil monsters that roam the Tibian lands. Choosing your vocation will shape your skills and adventuring life forever. ...", "If you want to know more or when you have decided on your definite vocation, then you should talk to {Oressa}. She can send you on your way." } })
keywordHandler:addKeyword({ "mainland", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "{Dawnport} is not far off from the coast of the Tibian mainland. Lots of cities, monsters, bandits, brigands, mean folk and people of low understanding with no sense of respect towards alchemical genius. <mutters to himself> ...", "Ahem. Once you're level 8, you should be experienced enough to choose your definite {vocation} and leave Dawnport for the mainland - and {Tibia} definitely needs more skilled adventurers to keep those monsters in check which roam our lands!" } })
keywordHandler:addKeyword({ "vocation", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "A profession or destiny that every adventurer in {Tibia} has to choose for himself once they reached level 8. There are four vocations - knight, druid, paladin or sorcerer. ...", "Every vocation has specific skills and advantages to slay the evil monsters that roam the Tibian lands. Choosing your vocation will shape your skills and adventuring life forever. ...", "If you want to know more or when you have decided on your definite vocation, then you should talk to {Oressa}. She can send you on your way." } })
keywordHandler:addKeyword({ "mission", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Oh, you are looking for a quest or some such? Then you should talk to {Mr Morris} upstairs. He's planning quests and such and never has the time to do them all himself. He'll be glad to have help." })
keywordHandler:addKeyword({ "potion", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Great stuff. {Potions} will instantly refill something of your health or {mana}, which makes them very useful in a tight corner during a fight! ...", "But you should always leave some capacity to carry your loot - loot can be made into gold to buy even more potions and stuff! <grins> ...", "There are three kinds of potions in {Tibia}. Health and mana potions are the most frequently used, and can be used by everyone. ...", "Then there's the spirit potion, which only very experienced paladins can use, to refill their holy magic powers. But that's for much later! ...", "Here on {Dawnport}, I offer mana potions as well as small health potions and normal health potions. That's all you need right now, so don't worry. You will be able to purchase bigger mana and health potions in shops on the {mainland}, of course." } })
keywordHandler:addKeyword({ "fluids", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ahah, you're a seasoned expert I see! But I'm sorry to say that life and {mana} fluids nowadays are no longer traded. However, we offer health and mana {potions} up to two sizes, just ask me for a trade." })
keywordHandler:addKeyword({ "morris", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "If it wasn't for {Mr Morris}, maybe none of us would be alive. Or at least, none of us would be here. He's been everywhere and gathered some adventurers around him to investigate the secrets of {Dawnport}." })
keywordHandler:addKeyword({ "spells", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "To learn magic spells, you have to visit a spell trainer. There are spell trainers in every city on the {mainland}. Here on {Dawnport}, you can try out some spells for free at {Garamond} or {Tybald}." })
keywordHandler:addKeyword({ "tybald", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I wish I had thought of changing my name to that of a hero. Would have smoothed my way no end! ...", "Anyway, whatever he was before he joined, Tybald now fits the bill of the legendary hero. He even has a crush on lady {Oressa}. Cute. <chuckles>" } })
keywordHandler:addKeyword({ "fluid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ahah, you're a seasoned expert I see! But I'm sorry to say that life and {mana} fluids nowadays are no longer traded. However, we offer health and mana {potions} up to two sizes, just ask me for a trade." })
keywordHandler:addKeyword({ "quest", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Oh, you are looking for a quest or some such? Then you should talk to {Mr Morris} upstairs. He's planning quests and such and never has the time to do them all himself. He'll be glad to have help." })
keywordHandler:addKeyword({ "spell", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "To learn magic spells, you have to visit a spell trainer. There are spell trainers in every city on the {mainland}. Here on {Dawnport}, you can try out some spells for free at {Garamond} or {Tybald}." })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Did you spend your life in a cave? Tibia is the world we live in. Made by the gods, populated with all sorts of monsters, evildoers, demons, etc. ...", "It's a huge and ancient world, and there's still more to be discovered. Still we find new islands, news kinds of people and monsters every year - and we really need adventurers like you to venture out there and defend Tibia against evil." } })
keywordHandler:addKeyword({ "wand", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "{Wands} and rods are a magic user's weapon of choice! You can distinguish a specific weapon by its name: WANDS are used by SORCERERS, and DRUIDS use RODS. Simply equip one and aim at a monster to shoot. {Mana} will be consumed with each shot. ...", "A sorcerer can't use a rod, and a druid can't use a wand. Simple, really. When you advance some more levels, check back to see if you can buy a new wand or rod that would make more damage!...", "Each wand or rod makes a specific type of damage, which is useful to know if you're hunting monsters which may be immune or weak to a certain element! ...", "Traditionally, druid rods focus on ice or earth damage, whereas sorcerer wands deal death, fire or energy damage. Here on {Dawnport}, the druids deal ice damage with their chiller, while the sorcerers wield the fire-dealing scorcher. ..." } })
keywordHandler:addKeyword({ "rods", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "{Wands} and rods are a magic user's weapon of choice! You can distinguish a specific weapon by its name: WANDS are used by SORCERERS, and DRUIDS use RODS. Simply equip one and aim at a monster to shoot. {Mana} will be consumed with each shot. ...", "A sorcerer can't use a rod, and a druid can't use a wand. Simple, really. When you advance some more levels, check back to see if you can buy a new wand or rod that would make more damage!...", "Each wand or rod makes a specific type of damage, which is useful to know if you're hunting monsters which may be immune or weak to a certain element! ...", "Traditionally, druid rods focus on ice or earth damage, whereas sorcerer wands deal death, fire or energy damage. Here on {Dawnport}, the druids deal ice damage with their chiller, while the sorcerers wield the fire-dealing scorcher. ..." } })
keywordHandler:addKeyword({ "rune", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "{Runes} become very important for magic users later on. Knights are not really talented at using runes, and paladins are average at them - but they don't need to, the sturdy fellows! ...", "A rune is like a stone that stores a specific magic {spell}. Most runes require a certain magic level to be cast, so the more you train your magic level, the more runes you will eventually be able to use. ...", "There are different kinds of runes. Some are aggressive and deal area damage, some target a single victim, while others are healing runes, and some do other stuff as well - you will learn about them on the {mainland} as you grow more experienced. ...", "Here at my store, you can buy runes that store specific {spells}, which is all you need at the beginning. Later on, you can use a blank rune to store a spell in it that you have learned, and then cast it. ...", "When you go out hunting, try to cast a rune on a monster to see what it does! If you're short on runes, come and buy them here at my place. Just say trade and I'll show you my stock." } })
keywordHandler:addKeyword({ "mana", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's the magic energy. Each magic {spell} costs mana and will decrease your energy, but your mana storage slowly refills itself as long as you eat. You can also use {potions} to fill up your mana instantly." })
keywordHandler:addKeyword({ "rod", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "{Wands} and rods are a magic user's weapon of choice! You can distinguish a specific weapon by its name: WANDS are used by SORCERERS, and DRUIDS use RODS. Simply equip one and aim at a monster to shoot. {Mana} will be consumed with each shot. ...", "A sorcerer can't use a rod, and a druid can't use a wand. Simple, really. When you advance some more levels, check back to see if you can buy a new wand or rod that would make more damage!...", "Each wand or rod makes a specific type of damage, which is useful to know if you're hunting monsters which may be immune or weak to a certain element! ...", "Traditionally, druid rods focus on ice or earth damage, whereas sorcerer wands deal death, fire or energy damage. Here on {Dawnport}, the druids deal ice damage with their chiller, while the sorcerers wield the fire-dealing scorcher. ..." } })
npcHandler:setMessage(MESSAGE_GREET, "Hi there, fellow adventurer. What's your need? Say trade and we'll soon get you fixed up. Or ask me about {potions}, {wands}, or {runes}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Use your runes wisely!")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end

npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end

npcType.onCheckItem = function(npc, player, clientId, subType) end

npcType:register(npcConfig)
