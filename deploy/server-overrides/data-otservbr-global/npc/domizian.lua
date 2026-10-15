-- LunarisOT (2026-10-02): Domizian in Darashia, An Ancient Feud (Grimvale Quest). Canary's datapack never had him.
-- Place: the 15.11 client's NPC data (first floor of the house west of the boat). Talk: CipSoft's transcript
-- (github.com/s2ward/tibia Darashia/Domizian.txt), keyword by step; TibiaWiki's keywords too ("lion", "undead",
-- "destroyed"). Between two steps he repeats the current step's line (D-AF4). Trade: he buys 18 items, the client's
-- data and prices, only after the quest (TibiaWiki, D-AF14). The quest: data-otservbr-global/lib/quests/ancient_feud.lua,
-- deploy/LION-SANCTUM-DESIGN.md. His plain topics are the N3 block (deploy/n3/ancient_feud.json).
local internalNpcName = "Domizian"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- TibiaWiki's sprite (BR "Arquivo:Domizian.gif", EN "File:Domizian.gif") is the Sun Priest with its first addon (the
-- striped mantle): drawn from the 15.11 client, these colours match it almost pixel for pixel (owner's pick, 2026-10-02;
-- D-AF7 had a Citizen while no outfit seemed to match)
-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up, owner's pick 2026-10-05: TibiaWiki's legs and feet on the Sun Priest pick, exact on the client's own sprites; was 95/94/0/40, addons 1)
npcConfig.outfit = {
	lookType = 1023,
	lookHead = 95,
	lookBody = 94,
	lookLegs = 3,
	lookFeet = 3,
	lookAddons = 1,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

-- what he buys (the client's data: "Darashia City", the price he pays)
npcConfig.shop = {
	{ itemName = "badger boots", clientId = 22086, sell = 7500 },
	{ itemName = "fox paw", clientId = 27462, sell = 100 },
	{ itemName = "fur armor", clientId = 22085, sell = 5000 },
	{ itemName = "ivory carving", clientId = 33945, sell = 300 },
	{ itemName = "lion's mane", clientId = 9691, sell = 60 },
	{ itemName = "werebadger claws", clientId = 22051, sell = 160 },
	{ itemName = "werebadger skull", clientId = 22055, sell = 185 },
	{ itemName = "werebear fur", clientId = 22057, sell = 185 },
	{ itemName = "werebear skull", clientId = 22056, sell = 195 },
	{ itemName = "wereboar hooves", clientId = 22053, sell = 175 },
	{ itemName = "wereboar loincloth", clientId = 22087, sell = 1500 },
	{ itemName = "wereboar tusks", clientId = 22054, sell = 165 },
	{ itemName = "werefox tail", clientId = 27463, sell = 200 },
	{ itemName = "werehyaena nose", clientId = 33943, sell = 220 },
	{ itemName = "werehyaena talisman", clientId = 33944, sell = 350 },
	{ itemName = "werewolf amulet", clientId = 22060, sell = 3000 },
	{ itemName = "werewolf fangs", clientId = 22052, sell = 180 },
	{ itemName = "werewolf fur", clientId = 10317, sell = 380 },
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

local AF = AncientFeud
local STAGE = AF.STAGE

local INVESTIGATE = {
	"So, Daniel Steelsoul sent you? He is a most respectable man and I'm honoured to know him. It is of advantage that you have already dealt with the were-sickness so you won't hurl yourself into this adventure unprepared. ...",
	"Listen, the curse has indeed spread to the Darama Desert - but not recently. It exists here since a long time but only few know about it. Here, it's not werewolves or werebears. The danger that plagues this region are the werehyaenas. ...",
	"Until now they were savage and smelly beasts who hunted down a travelling merchant now and then. But mostly they stayed in their subterranean lairs and lived off carrion. ...",
	"But a few weeks ago something changed. Suddenly they had shamans, something I never saw before. Those shamans are using bone talismans and paint their fur with runes. Runes I saw just once before ... on an artefact from Drefia. ...",
	"I'm afraid the werehyaenas have a kind of pact with the undead of Drefia but I don't have proof. Please go to their lairs and investigate. You will find the entrance north of the town, at a large standing stone. ...",
	"Be careful down there, though! Werehyaenas might not be the only danger you will have to face. I heard strange stories about blood pools, a talking skull and even liches.",
}
local REPORT = "So, the werehyaenas are indeed working together with Drefia's undead. That's very dangerous, to say the least. Please, if you can, find a way to stop this."
local RITUAL = {
	"I guess you need something holy or at least blessed to destroy this evil site. The werelions know a ritual that allows you to bless fire in general. It should work with this torch, too. ...",
	"But you can do that only at a special altar in our sanctum. Go to the Lion's Rock in the north-west of Darashia. Descend to the area where the most noble lions are guarding a secret entrance. ...",
	"There is a door, you can only open if you know the right phrase. It is: 'The sun guides our hearts. The moon guards our dreams'. Down there you will find a room with a mosaic, showing a sun and a moon. ...",
	"There is an altar where you can bless the torch. You have to find a lion mane flower and chop the petals up small. Then sprinkle the chopped petals into the flame while standing at the altar. ...",
	"Thus, the fire will be blessed and should be able to burn down the evil bone shrine.",
}
local KILLS = {
	"You destroyed the pact between the werehyaenas and the undead! You did Darashia a great favour, that's for sure. But there are still so many of them, they could be a real threat to the caravans that try to reach the city. ...",
	"Please, kill three hundred of those ferocious werehyaenas and their shamans.",
}
local RING = {
	"Yes, there are less of them now! What a relief for Darashia. Well, I guess, now I can trust you enough to tell you a little secret about myself. I'm actually a werelion. Don't be scared, though. ...",
	"There's something special to the werelions: We can control the curse and don't attack people like mindless beasts. This is the reason why I can live here in the city and talk to you in such a civilized way. ...",
	"Well, the werehyaenas were a danger to Darashia but they also caused a very personal problem for me. Look, I assumed that they are up to something and that this something could be the undead in Drefia. ...",
	"I warned our king, Heliodor, about it but he didn't believe me. I insisted and got short-tempered - which is never a good idea in the presence of your king. He exiled me as punishment for my impudence. ...",
	"This is the reason why I live here in Darashia. This city has its conveniences but I would like to return to my pride. Please find Heliodor and tell him about the werehyaenas' pact with the undead. ...",
	"Take this ring, it will allow you to enter the lower part of the sanctum. Wear it while you touch one of the lion columns in the centre of the sanctum's upper floor. Then you will reach the lower part.",
}
-- until Heliodor heard it: one message of the ring speech (D-AF4); a new ring: its last message (D-AF3)
local FIND_HELIODOR = "This is the reason why I live here in Darashia. This city has its conveniences but I would like to return to my pride. Please find Heliodor and tell him about the werehyaenas' pact with the undead."
local NEW_RING = RING[6]
local REWARD = "You found Heliodor and told him about the werehyaenas? He will consider to pardon me? I don't know how I could thank you! Take this as a small compensation for your efforts!"
local THANKS = "My king will consider to pardon me! Thank you again!"

local function saysAny(message, words)
	for _, word in ipairs(words) do
		if MsgContains(message, word) then
			return true
		end
	end
	return false
end

-- the words that move the quest on, by step (CipSoft's first, then TibiaWiki's)
local QUEST_WORDS = { "mission", "curse", "were", "lion", "undead" }
local KILL_WORDS = { "kill", "mission", "curse", "were", "lion" }
local DONE_WORDS = { "curse", "king", "sanctum", "mission", "lion", "were" }

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local stage = AF.stage(player)

	-- (a reward the player cannot carry lands at the player's feet: Player:addItem)
	if MsgContains(message, "lost lion ring") then
		if stage >= STAGE.RING and player:getItemCount(AF.ITEM.RING) == 0 then
			player:addItem(AF.ITEM.RING, 1)
			npcHandler:say(NEW_RING, npc, creature)
		end
		return true
	end

	-- LunarisOT (2026-10-05): The Almanac of the Dark Orders takes over "mission" once An Ancient Feud is done (and
	-- "king" from its stage 11), and "suhayla" any time (lib/quests/almanac.lua)
	if Almanac and Almanac.onDomizian(npcHandler, npc, creature, message) then
		return true
	end

	-- the ritual, once the torch failed (at the other steps these words go on below: "shrine destroyed" once it burnt)
	if (MsgContains(message, "destroy") or MsgContains(message, "shrine")) and (stage == STAGE.TORCH_FAILED or stage == STAGE.RITUAL) then
		if stage == STAGE.TORCH_FAILED then
			AF.setStage(player, STAGE.RITUAL)
		end
		npcHandler:say(RITUAL, npc, creature)
		return true
	end

	if stage == STAGE.SENT and saysAny(message, QUEST_WORDS) then
		AF.setStage(player, STAGE.INVESTIGATE)
		npcHandler:say(INVESTIGATE, npc, creature)
	elseif stage == STAGE.INVESTIGATE and saysAny(message, QUEST_WORDS) then
		if AF.investigated(player) then
			AF.setStage(player, STAGE.REPORTED)
			npcHandler:say(REPORT, npc, creature)
		else
			npcHandler:say(INVESTIGATE, npc, creature)
		end
	elseif stage >= STAGE.REPORTED and stage <= STAGE.TORCH_FAILED and saysAny(message, QUEST_WORDS) then
		npcHandler:say(REPORT, npc, creature)
	elseif stage == STAGE.RITUAL and saysAny(message, QUEST_WORDS) then
		npcHandler:say(RITUAL, npc, creature)
	elseif stage == STAGE.SHRINE_BURNT and (saysAny(message, QUEST_WORDS) or MsgContains(message, "destroyed")) then
		AF.setStage(player, STAGE.KILLS)
		npcHandler:say(KILLS, npc, creature)
	elseif stage == STAGE.KILLS and saysAny(message, KILL_WORDS) then
		if AF.kills(player) >= AF.KILLS_NEEDED then
			player:addItem(AF.ITEM.RING, 1)
			AF.setStage(player, STAGE.RING)
			npcHandler:say(RING, npc, creature)
		else
			npcHandler:say(KILLS, npc, creature)
		end
	elseif stage >= STAGE.RING and stage <= STAGE.AUDIENCE and saysAny(message, KILL_WORDS) then
		npcHandler:say(FIND_HELIODOR, npc, creature)
	elseif stage == STAGE.HELIODOR and saysAny(message, QUEST_WORDS) then
		player:addItem(AF.ITEM.MOSAIC_MANE, 1)
		player:addItem(AF.ITEM.MOSAIC_HEAD, 1)
		player:setStorageValue(AF.SHORTCUT, 1)
		AF.setStage(player, STAGE.DONE)
		npcHandler:say(REWARD, npc, creature)
	elseif stage >= STAGE.DONE and saysAny(message, DONE_WORDS) then
		npcHandler:say(THANKS, npc, creature)
	end
	return true
end

-- trades only after the quest; before, "trade" gets no answer (D-AF14)
npcHandler:setCallback(CALLBACK_ON_TRADE_REQUEST, function(npc, creature)
	local player = Player(creature)
	return player ~= nil and AF.stage(player) >= STAGE.DONE
end)
npcHandler:setMessage(MESSAGE_SENDTRADE, "Of course, let me see what you have.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/ancient_feud.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia Darashia/Domizian.txt)
-- highlights of ours (D108, for the owner to confirm): leader, rhargu, therianthropes
keywordHandler:addKeyword({ "therianthropes", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Therianthropy is the ability of human beings to metamorphose into other animals. The most well known form of therianthropy is found in stories concerning werewolves. ...", "But there are many others, too, like bears, hyaenas or lions." } })
keywordHandler:addKeyword({ "special", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The werelions are special among the {therianthropes}. We are not weak-willed victims of the curse. We control it. That means we can change form at will and are not feral beasts as soon as the full moon rises." })
keywordHandler:addKeyword({ "daniel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is the governor of Edron and grandmaster of the Knights of Banor's Blood. I made his acquaintance some years ago, when he was visiting Darashia." })
keywordHandler:addKeyword({ "leader", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "In case you talk about the werehyaena alpha leader: Her name is {Rhargu}. She lives deep down in the werehyaena lairs together with her pack." })
keywordHandler:addKeyword({ "rhargu", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "She's a werehyaena. The {leader} of the pack that causes so much trouble around Darashia." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am Domizian." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You might deem me a sage and a scholar." })
npcHandler:setMessage(MESSAGE_GREET, "Greetings, traveller!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
