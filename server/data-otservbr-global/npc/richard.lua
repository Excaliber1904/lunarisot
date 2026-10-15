local internalNpcName = "Richard"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 97/38/41/0, addons 0)
npcConfig.outfit = {
	lookType = 472,
	lookHead = 97,
	lookBody = 19,
	lookLegs = 98,
	lookFeet = 0,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
-- LunarisOT (P0-A2, 2026-10-05): he sells food and tools (it was a banker's bubble)
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Don't forget to always have a rope with you! Buy one here, only the best quality!" },
	{ text = "Don't complain to ME when you fell down a hole without a rope to get you out! You can buy one here now!" },
	{ text = "Everything an adventurer needs!" },
	{ text = "A rope is the adventurer's best friend!" },
	{ text = "Fresh meat! Durable provisions! Ropes and shovels!" },
	{ text = "Feeling like a bit of treasure-seeking? Buy a shovel or a pick and investigate likely-looking stone piles and cracks!" },
}

local itemsTable = {
	["containers"] = {
		{ itemName = "backpack", clientId = 2854, buy = 10, count = 1 },
		{ itemName = "bag", clientId = 2853, buy = 4, count = 1 },
	},
	["food"] = {
		{ itemName = "bread", clientId = 3600, buy = 3, count = 1 },
		{ itemName = "carrot", clientId = 3595, buy = 1, count = 1 },
		{ itemName = "cheese", clientId = 3607, buy = 5, sell = 2, count = 1 },
		{ itemName = "cherry", clientId = 3590, buy = 1, count = 1 },
		{ itemName = "egg", clientId = 3606, buy = 1, count = 1 },
		{ itemName = "ham", clientId = 3582, buy = 8, count = 1 },
		{ itemName = "meat", clientId = 3577, buy = 5, sell = 2, count = 1 },
		{ itemName = "salmon", clientId = 3579, buy = 2, count = 1 },
	},
	["equipment"] = {
		{ itemName = "fishing rod", clientId = 3483, buy = 150, sell = 30, count = 1 },
		{ itemName = "machete", clientId = 3308, buy = 6, count = 1 },
		{ itemName = "pick", clientId = 3456, buy = 15, count = 1 },
		{ itemName = "rope", clientId = 3003, buy = 50, sell = 8, count = 1 },
		{ itemName = "shovel", clientId = 3457, buy = 10, sell = 2, count = 1 },
		{ itemName = "torch", clientId = 2920, buy = 2, count = 1 },
	},
	["others"] = {
		{ itemName = "scroll", clientId = 2815, buy = 5, count = 1 },
		{ itemName = "worm", clientId = 3492, buy = 1, count = 1 },
	},
}

npcConfig.shop = {}
for _, category in pairs(itemsTable) do
	for _, item in ipairs(category) do
		table.insert(npcConfig.shop, item)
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

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "Richard. Just Richard. Lost my surname with my past in that storm. <winks>" })
keywordHandler:addKeyword({ "dawnport" }, StdModule.say, { npcHandler = npcHandler, text = { "This island here's not too bad. Once I didn't have to live off squirrels, it became quite enjoyable. Nasty things live underground though, so take care where you tread and ALWAYS have a rope with you! ...", "Some of the others have been down there, didn't come out without several deep wounds each time. Mr Morris however is quite keen to find out more about the strange magical energies and the monsters deep down." } })
keywordHandler:addKeyword({ "rookgaard" }, StdModule.say, { npcHandler = npcHandler, text = "<shrugs> Never been, mate. Heard it's kinda cute, though." })
keywordHandler:addKeyword({ "coltrayne" }, StdModule.say, { npcHandler = npcHandler, text = "You know, I really don't want to poke into someone else's private life. Suffice it to say that everyone has chapters of his life he doesn't want to mention. Judging by Coltrayne's looks, we're looking at a trilogy here." })
keywordHandler:addKeyword({ "inigo" }, StdModule.say, { npcHandler = npcHandler, text = "Old Inigo was the one who found me, actually, and brought me to the outpost. I was half starved by then. He taught me how to make better traps and how to fish... I owe much to Inigo." })
keywordHandler:addKeyword({ "garamond" }, StdModule.say, { npcHandler = npcHandler, text = "Can you believe how old he is? He won't say it, but I wouldn't be surprised if he had been around for loooooong time." })
keywordHandler:addKeyword({ "squirrel" }, StdModule.say, { npcHandler = npcHandler, text = { "Don't talk to ME about squirrels! <shudders> Had to live off them the first days, when they were the only thing to go into my self-made acorn traps. Nasty. ...", "Can't get rid of horrible dreams of giant squirrels hunting me, now." } })
keywordHandler:addKeyword({ "mr morris" }, StdModule.say, { npcHandler = npcHandler, text = "Don't know what to make of him. Great researcher in all {Dawnport} matters, though. Always has a {quest} or two where he needs help, if you're looking for adventuring work." })
keywordHandler:addKeyword({ "oressa" }, StdModule.say, { npcHandler = npcHandler, text = "Quiet little lady, her. Knows her way around the isle, looking for herbs and stuff but mostly spends her time in the temple, helping younglings like you choose a vocation." })
keywordHandler:addKeyword({ "plunderpurse" }, StdModule.say, { npcHandler = npcHandler, text = "You know, on the day that ol' pirate decides to make off with all that gold in the bank, I'm gonna come with him. Should be much more fun landing on a strange island with some gold to spend on booze and babes! <winks>" })
keywordHandler:addKeyword({ "hamish" }, StdModule.say, { npcHandler = npcHandler, text = "Tries to act tough, but he's quite a witty and decent bloke who wouldn't hurt a fly. We enjoy a good laugh together in the evenings." })
keywordHandler:addKeyword({ "key" }, StdModule.say, { npcHandler = npcHandler, text = "I wouldn't be too surprised if the key had been stolen. As often as everybody left it lying around unattended, something like that was bound to happen sooner or later." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I was a carpenter, back on Main. Wanted my own little shop. Didn't sit with the old man. So I shipped to somewhere else. Terrible storm. Woke up on this island. Had to eat squirrels before the adventurers found me and took me in. End of story." })
keywordHandler:addKeyword({ "rope" }, StdModule.say, { npcHandler = npcHandler, text = "Only the best quality, I assure you. A rope in need is a friend indeed! Imagine you stumble into a rat hole without a rope - heh, your bones will be gnawed clean before someone finds ya! Now, about that rope - ask me for {equipment} to see my wares. <winks>" })

keywordHandler:addKeyword({ "trade" }, StdModule.say, { npcHandler = npcHandler, text = "Of course, just browse through my wares. Or do you want to look only at {containers}, {food}, {equipment}, or {others}?" })

npcHandler:setMessage(MESSAGE_GREET, "Hello there, mate. Here for a {trade}? My stock's just been refilled.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Have fun!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "And godspeed, too.")

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local categoryTable = itemsTable[message:lower()]
	if categoryTable then
		local remainingCategories = npc:getRemainingShopCategories(message:lower(), itemsTable)
		npcHandler:say("Of course, just browse through my wares. You can also look at " .. remainingCategories .. ".", npc, player)
		npc:openShopWindowTable(player, categoryTable)
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/dawnport.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Richard.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his trade words stay with his shop
-- highlights of ours (D108, for the owner to confirm): dawnport, quest, trade
keywordHandler:addKeyword({ "ser tybald", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Always acts his part, that one. Trustworthy in any plight. If it wasn't for his prowess in paladin and knight spells, we'd have had a tough time when the minotaurs once decided to attack - ah long story." })
keywordHandler:addKeyword({ "squirrels", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Don't talk to ME about squirrels! <shudders> Had to live off them the first days, when they were the only thing to go into my self-made acorn traps. Nasty. ...", "Can't get rid of horrible dreams of giant squirrels hunting me, now." } })
keywordHandler:addKeyword({ "mission", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A quest, huh? That's Mr Morris' department, mate. He's the one who's always planning quests. You'll find him upstairs." })
keywordHandler:addKeyword({ "cheese", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Don't talk to ME about squirrels! <shudders> Had to live off them the first days, when they were the only thing to go into my self-made acorn traps. Nasty. ...", "Can't get rid of horrible dreams of giant squirrels hunting me, now." } })
keywordHandler:addKeyword({ "shovel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, just the thing find the spot where you buried all that gold, eh? <winks> Just ask me for equipment." })
keywordHandler:addKeyword({ "morris", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Don't know what to make of him. Great researcher in all {Dawnport} matters, though. Always has a {quest} or two where he needs help, if you're looking for adventuring work." })
keywordHandler:addKeyword({ "tybald", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Always acts his part, that one. Trustworthy in any plight. If it wasn't for his prowess in paladin and knight spells, we'd have had a tough time when the minotaurs once decided to attack - ah long story." })
keywordHandler:addKeyword({ "quest", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A quest, huh? That's Mr Morris' department, mate. He's the one who's always planning quests. You'll find him upstairs." })
keywordHandler:addKeyword({ "meat", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Food is very important for your health! I have some keeping provisions here that will serve you nicely when you're in a fight. Ask me for food to dig into my stock." })
keywordHandler:addKeyword({ "eat", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Don't talk to ME about squirrels! <shudders> Had to live off them the first days, when they were the only thing to go into my self-made acorn traps. Nasty. ...", "Can't get rid of horrible dreams of giant squirrels hunting me, now." } })
keywordHandler:addKeyword({ "ham", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Don't talk to ME about squirrels! <shudders> Had to live off them the first days, when they were the only thing to go into my self-made acorn traps. Nasty. ...", "Can't get rid of horrible dreams of giant squirrels hunting me, now." } })
npcHandler:setMessage(MESSAGE_GREET, "Hello there, mate. Here for a {trade}? My stock's just been refilled.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Have fun!")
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
