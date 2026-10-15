local internalNpcName = "Lurik"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 38/94/96/116, addons 3)
npcConfig.outfit = {
	lookType = 133,
	lookHead = 19,
	lookBody = 96,
	lookLegs = 78,
	lookFeet = 39,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "sailor",
}
npcConfig.speechBubble = SPEECHBUBBLE_SAILOR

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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- The Ice Islands Quest's missions of Lurik ("The Contact") come first
	local iceIslands = player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline)
	if MsgContains(message, "mission") and iceIslands >= 32 and iceIslands <= 34 then
		if player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline) == 32 then
			npcHandler:say({
				"You are the one who became an honorary barbarian! The one who made friends with the grim local musher and helped the shamans of Nibelor! The one they call old bearhugg ... erm ... I mean indeed I might have a mission for someone like you ...",
				"We are trying to find out what is happening in the raider camps. Through our connection to the shamans we could get a covered contact in their majorcamp far to the south. We equipped our contact with a memory crystal so he could report all he knew ...",
				"We need you to recover this crystal. Travel to the southern camp of the raiders and find our contact man there. Get the memory crystal and bring ithere. The society and the shamans will then decide our next steps. Do you think you can do this?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline) == 33 then
			npcHandler:say("Have you retrieved the memory crystal?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline) == 34 and player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.MemoryCrystal) > os.time() then
			npcHandler:say("Give me some more time!", npc, creature)
			npcHandler:setTopic(playerId, 0)
		elseif player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline) == 34 and player:getStorageValue(Storage.Quest.U8_0.TheIceIslands.MemoryCrystal) < os.time() then
			npcHandler:say({
				"The information was quite useful. What worries me most are not the raiders but those that have driven them from the old mines...",
				"We need to investigate the mines. Most entrances collapsed due to the lack of maintenance but there should be some possibilities to get in ...",
				"In case you find a door, Ill tell you the old trick of the Carlin mining company to open it <whisper> <whisper>. Find some hint or someone who is willing to talk about what is going on there.",
			}, npc, creature)
			npcHandler:setTopic(playerId, 0)
			player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 35)
			player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Mission09, 1) -- Questlog The Ice Islands Quest, Formorgar Mines 1: The Mission
			player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.FormorgarMinesDoor, 1)
		end
		return true
	elseif MsgContains(message, "yes") and (npcHandler:getTopic(playerId) == 2 or npcHandler:getTopic(playerId) == 3) then
		if npcHandler:getTopic(playerId) == 2 then
			npcHandler:say("Excellent. Just report about your mission when you got the memory crystal.", npc, creature)
			player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 33)
			player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Mission08, 2) -- Questlog The Ice Islands Quest, The Contact
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 3 then
			if player:removeItem(7281, 1) then
				npcHandler:say("Ah, great. Please give me some time to evaluate the information. Then talk to me again about your mission. ", npc, creature)
				player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 34)
				player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Mission08, 4) -- Questlog The Ice Islands Quest, The Contact
				player:setStorageValue(Storage.Quest.U8_0.TheIceIslands.MemoryCrystal, os.time() + 5 * 60)
				npcHandler:setTopic(playerId, 0)
			end
		end
		return true
	end

	-- LunarisOT (P0-D): The Explorer Society's side missions (The Frozen Trench, The Island of Dragons, The Ice Music),
	-- "join", "rank" and "badge": lib/quests/the_explorer_society.lua
	ExplorerSociety.lurikMessage(npcHandler, npc, creature, message)
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Welcome to the {explorer society} headquarter of Svargrond, |PLAYERNAME|!")
-- LunarisOT (P0-D): his goodbye (TibiaWiki and CipSoft transcripts)
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye. Come back soon with exciting stories about your travels.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/explorer_society.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Svargrond/Lurik.txt; copy in deploy/n3/src/explorer_society): his plain topics (P0-D); the missions, "join", "rank", "badge" and the pearls stay in his quest code (lib/quests/the_explorer_society.lua, The Ice Islands Quest)
-- highlights of ours (D108, for the owner to confirm): barbarian, barbarian test, carlin, chakoyas, chyll, city, druids, dwarf, everspring, explorer's society, god, gods, honourary, jarl, nibelor, port hope, raiders, remote, shaman, shamans, years of the serpents
keywordHandler:addKeyword({ "years of the serpents", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "It was an astonishing phenomenon. For decades, sea serpents made it impossible to reach these northern isles by ship ...", "The most puzzling part of this event is probably the fact that sea serpents usually prefer a southern climate ...", "However, almost over night the sea serpents seemed to be gone and the contact between {Carlin} and the isles here could finally be reestablished." } })
keywordHandler:addKeyword({ "explorer's society", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Our noble society is dedicated to explore the unknown. No location is too {remote} for our members to travel there ...", "No beast is too wild to be hunted. No treasure buried too deep to be unearthed ...", "Only the most dedicated and fearless adventurers may join our ranks." } })
keywordHandler:addKeyword({ "years of serpents", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "It was an astonishing phenomenon. For decades, sea serpents made it impossible to reach these northern isles by ship ...", "The most puzzling part of this event is probably the fact that sea serpents usually prefer a southern climate ...", "However, almost over night the sea serpents seemed to be gone and the contact between {Carlin} and the isles here could finally be reestablished." } })
keywordHandler:addKeyword({ "explorer society", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Our noble society is dedicated to explore the unknown. No location is too {remote} for our members to travel there ...", "No beast is too wild to be hunted. No treasure buried too deep to be unearthed ...", "Only the most dedicated and fearless adventurers may join our ranks." } })
keywordHandler:addKeyword({ "barbarian test", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "All of our juveniles have to take the barbarian test to become a true member of our community. Foreigners who manage to master the test might become {honourary} barbarians and gain the respect of our people." })
keywordHandler:addKeyword({ "how are you", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am fine. Thank you. There is a bit less work here than I had expected but I am sure we will have some intriguing discoveries just waiting for us." })
keywordHandler:addKeyword({ "santa claus", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We heard that this mythical {dwarf} lives somewhere on the southern Ice Islands." })
keywordHandler:addKeyword({ "ice dragons", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The dragons on our isles have adapted to the climate as every creature here. Instead of being aligned to fire, they became creatures of the cold ...", "They are fierce and dangerous but, luckily, they only prey on beasts of the sea or those that wander the ice near their lairs." } })
keywordHandler:addKeyword({ "ice dragon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The dragons on our isles have adapted to the climate as every creature here. Instead of being aligned to fire, they became creatures of the cold ...", "They are fierce and dangerous but, luckily, they only prey on beasts of the sea or those that wander the ice near their lairs." } })
keywordHandler:addKeyword({ "everspring", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Everspring is the realm of the dead. It is a place of peace and harmony where those who boldly braved the challenges of life dwell for eternity and share stories at the campfires after a hunt ...", "Every true {barbarian} that is properly brought into afterlife will join the great hunt in Everspring where the animals are fat and have the thickest furs." } })
keywordHandler:addKeyword({ "honourary", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "An honourary {barbarian} earns the right to become a citizen here. But to prove yourself worthy, you have to pass the {barbarian test}." })
keywordHandler:addKeyword({ "barbarian", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A true barbarian is something special among our people. Everyone who wants to become a barbarian will have to pass the {barbarian test}." })
keywordHandler:addKeyword({ "port hope", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We have heard only little about this far away place." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Even here we heard about this powerful man. Travellers from the south only dare to whisper his name." })
keywordHandler:addKeyword({ "excalibug", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "On the campfire, there are numerous tales about this weapon. It's told that it has been missing since ages ...", "In my opinion, the power and fame of a weapon shouldn't exceed the power and fame of it's wielder. And I have not heard of any hero whose fame would surpass that of excalibug." } })
keywordHandler:addKeyword({ "honorary", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "An honourary {barbarian} earns the right to become a citizen here. But to prove yourself worthy, you have to pass the {barbarian test}." })
keywordHandler:addKeyword({ "chakoyas", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "It's a shame I still have not seen a living chakoya. I could examine some dead specimen though and I have seen some of their victims ...", "It's hard to believe that such a small creature is such a terrible threat but for all I can tell they are indeed quite dangerous." } })
keywordHandler:addKeyword({ "monsters", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "There are many dangerous creatures that roam our isles. But having seen what men can do to each other, I wouldn't call any of them a monster." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It's some dark side of mythical powers. Such things should only be dealt with by {druids} or {shamans}." })
keywordHandler:addKeyword({ "rumours", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Maybe you already heard that we send our dead with a boat on their last journey. A rumour came to my ear that many of the corpses stranded on the small island of Helheim where they walk around as UNDEADS. I wonder if this is true." })
keywordHandler:addKeyword({ "chakoya", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "It's a shame I still have not seen a living chakoya. I could examine some dead specimen though and I have seen some of their victims ...", "It's hard to believe that such a small creature is such a terrible threat but for all I can tell they are indeed quite dangerous." } })
keywordHandler:addKeyword({ "dwarves", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I met some of those little people in the past. Considering our experience with the {chakoyas}, we don't underestimate someone just for its look. And those dwarfs proved indeed to be powerful, courageous and enduring." })
keywordHandler:addKeyword({ "monster", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "There are many dangerous creatures that roam our isles. But having seen what men can do to each other, I wouldn't call any of them a monster." })
keywordHandler:addKeyword({ "enemies", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This is a dangerous, unforgiving land. If you leave the {city}, you will have to deal with creatures that survive in this harsh environment. They are for sure a challenge for the unwary." })
keywordHandler:addKeyword({ "nibelor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Nibelor has always been a sacred place for our people. The {druids} and {shamans} live there." })
keywordHandler:addKeyword({ "shamans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Most shaman and druids of our people live on the sacred isle {Nibelor}. There, they divine the future, calm the wrath of father {Chyll} and prepare the dead for their last travel to the lands of {Everspring}." })
keywordHandler:addKeyword({ "raiders", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Those {barbarian} who did oppose the building of this settlements call themselves raiders. They consist of some major and minor clans. ...", "It's said that they are lead by a {shaman} woman, who has celebrated her 100th birthday a long time ago, but I am not sure how believable such records are." } })
keywordHandler:addKeyword({ "rumors", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Maybe you already heard that we send our dead with a boat on their last journey. A rumour came to my ear that many of the corpses stranded on the small island of Helheim where they walk around as UNDEADS. I wonder if this is true." })
keywordHandler:addKeyword({ "remote", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Currently we maintain public bases in {Port Hope} and Northport. We have also established this humble outpost here." })
keywordHandler:addKeyword({ "dwarfs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I met some of those little people in the past. Considering our experience with the {chakoyas}, we don't underestimate someone just for its look. And those dwarfs proved indeed to be powerful, courageous and enduring." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We are friends of the Carliners. Still we don't allow their politics to influence our way to handle things here." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We did not allow them to stay here. This had nothing to do with our friendship with {Carlin} but for the way they handled things and their harmful approach to go hunting." })
keywordHandler:addKeyword({ "people", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The people here seem to be a bit uncivilised on the first glance. Rest rest assured that they are hospitable and generous if you earn their respect in some way." })
keywordHandler:addKeyword({ "leader", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The jarl is a kind of chieftain of the local people here. If you haven't done yet, talk to him. If you want to be accepted by the people here, you will have to ask the jarl for the {barbarian test}." })
keywordHandler:addKeyword({ "druids", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Most shaman and druids of our people live on the sacred isle {Nibelor}. There, they divine the future, calm the wrath of father {Chyll} and prepare the dead for their last travel to the lands of {Everspring}." })
keywordHandler:addKeyword({ "shaman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Most shaman and druids of our people live on the sacred isle {Nibelor}. There, they divine the future, calm the wrath of father {Chyll} and prepare the dead for their last travel to the lands of {Everspring}." })
keywordHandler:addKeyword({ "raider", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Those {barbarian} who did oppose the building of this settlements call themselves raiders. They consist of some major and minor clans. ...", "It's said that they are lead by a {shaman} woman, who has celebrated her 100th birthday a long time ago, but I am not sure how believable such records are." } })
keywordHandler:addKeyword({ "yetis", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The yetis are mythical beasts. Only few that encountered those creatures lived to tell the tale. The {chakoyas} worship them as divine beings, although they have no real relations to them, as far as we can tell." })
keywordHandler:addKeyword({ "elves", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some time ago, a few elves came here but they could not stand the cold and so they left pretty soon. Most likely it was {Nibelor} in which they have been interested." })
keywordHandler:addKeyword({ "dwarf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I met some of those little people in the past. Considering our experience with the {chakoyas}, we don't underestimate someone just for its look. And those dwarfs proved indeed to be powerful, courageous and enduring." })
keywordHandler:addKeyword({ "enemy", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This is a dangerous, unforgiving land. If you leave the {city}, you will have to deal with creatures that survive in this harsh environment. They are for sure a challenge for the unwary." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We understand that our friends from {Carlin} are wary with the realm ruled by Thais but this is not of our concern." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We have heard only little about this far away place." })
keywordHandler:addKeyword({ "camps", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The raiders' camps are mainly located in the south-western part of the isle. The camps are named after the major clans of the {raiders}: Ragnir, Bittermor and Grimhorn." })
keywordHandler:addKeyword({ "queen", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "No kings or queens rule these {remote} lands." })
keywordHandler:addKeyword({ "druid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Most shaman and druids of our people live on the sacred isle {Nibelor}. There, they divine the future, calm the wrath of father {Chyll} and prepare the dead for their last travel to the lands of {Everspring}." })
keywordHandler:addKeyword({ "mines", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "A long time ago when the trade with {Carlin} was flourishing, people actually worked in the mines. During the {years of the serpents}, the mines had been abandoned. ...", "Later, the {raiders} took shelter there, although they blame us for living in a fortified {city} ...", "Now, the traders of Carlin are back but some other foreigners seem to have claimed the mines from the raiders ...", "It's neither our business nor would we have the manpower to help them to recapture the mines. Also, if they do not have the strength to get the mines back on their own, they don't deserve them anyway." } })
keywordHandler:addKeyword({ "chyll", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Father north wind is called Chyll by our people. He is an unforgiving hunter. He knows no mercy with the weak ...", "Chyll is a harsh {god} and the best you can do is to avoid his attention. Only the {shamans} and {druids} deal with him." } })
keywordHandler:addKeyword({ "banor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He's a warrior {god} as far as I understood it. Well, in the end you have to fight your battles by yourself and not some mystic entity." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My name is Lurik. Odd enough you ask though. People hardly do that nowadays. I feel as if my name was painted above my head or something." })
keywordHandler:addKeyword({ "news", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "At this {remote} spot, news are old news. Did you hear that quara attacked Liberty Bay?" })
keywordHandler:addKeyword({ "city", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "This city has seen much in the few days of its existence. At first it was a little trading spot where ships form {Carlin} landed. Later it became a deposit for ore that has been mined in the mountains ...", "Then local people joined the traders from Carlin and supplied them with fish, furs and meat ...", "Soon it became a small settlement and the locals, fascinated with the abundance of wood the traders brought with them, begun to build houses ...", "It became a centre of conflict when some barbarians decided it was wrong to settle in a town and later on struggled to survive when the contact to Carlin was lost for decades ...", "Today, the city got a little boost by the presence of foreigners here. But only the future will tell what the fate of this city will be." } })
keywordHandler:addKeyword({ "yeti", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The yetis are mythical beasts. Only few that encountered those creatures lived to tell the tale. The {chakoyas} worship them as divine beings, although they have no real relations to them, as far as we can tell." })
keywordHandler:addKeyword({ "camp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The raiders' camps are mainly located in the south-western part of the isle. The camps are named after the major clans of the {raiders}: Ragnir, Bittermor and Grimhorn." })
keywordHandler:addKeyword({ "jarl", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The jarl is a kind of chieftain of the local people here. If you haven't done yet, talk to him. If you want to be accepted by the people here, you will have to ask the jarl for the {barbarian test}." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "No kings or queens rule these {remote} lands." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't care what people who come here believe in. If they provoke father {Chyll}, he will take care of them on his own. If their {gods} prove to be more powerful than Chyll, they might deserve to live." })
keywordHandler:addKeyword({ "gods", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We know of father {Chyll} and his freezing breath. We care little for other gods. It is foolish to meddle with beings that are so powerful ...", "We leave it to the {druids} and {shamans} to handle such affairs." } })
keywordHandler:addKeyword({ "uman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It's some light side of mythical powers. Such things should only be dealt with by {druids} or {shamans}." })
keywordHandler:addKeyword({ "sell", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "There are several tradesmen here in the {city}. However, with the exception of the traders of the {Carlin} consortium, they are unlikely to trade with you until you have proven yourself as worthy. Best you asked the {jarl} about the {barbarian test}." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the local contact of the {explorer's society}. I just love it to be at the frontier of all known lands." })
keywordHandler:addKeyword({ "elf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some time ago, a few elves came here but they could not stand the cold and so they left pretty soon. Most likely it was {Nibelor} in which they have been interested." })
keywordHandler:addKeyword({ "god", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We know of father {Chyll} and his freezing breath. We care little for other gods. It is foolish to meddle with beings that are so powerful ...", "We leave it to the {druids} and {shamans} to handle such affairs." } })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	-- LunarisOT (P0-D): the pearls only after The Astral Portals (TibiaWiki "Orichalcum Pearl")
	{ itemName = "orichalcum pearl", clientId = 5021, buy = 80, storageKey = Storage.Quest.U7_6.ExplorerSociety.TheAstralPortals, storageValue = 56 },
}
-- On buy npc shop message
npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end
-- On sell npc shop message
npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end
-- On check npc shop message (look item)
npcType.onCheckItem = function(npc, player, clientId, subType) end

npcType:register(npcConfig)
