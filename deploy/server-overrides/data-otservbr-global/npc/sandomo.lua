local internalNpcName = "Sandomo"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 289,
	lookHead = 38,
	lookBody = 113,
	lookLegs = 2,
	lookFeet = 20,
	lookAddons = 1,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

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

-- LunarisOT (P0-G): Sandomo's rewards for the Lower Roshamuul tasks (lib/quests/roshamuul.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md). CipSoft's lines from the transcript (deploy/n3/src/roshamuul/Sandomo.txt,
-- its typos kept); the lines no source has (the book's "yes", "record", a cluster trade's result and its refusals) are
-- ours, in OTServBR's wording where its script had one. His plain topics are the N3 block below
-- (deploy/n3/roshamuul_camp.json).
local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player or not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local playerId = player:getId()

	-- the two tallies answer at any time: the transcript asks "destroying" long after "gratitude", other topics between
	if MsgContains(message, "gratitude") then
		npcHandler:say("Oh, so you want a reward, hm? Well... let's see. What did you do for us - helping Mortis with his {repairs} and defended him? Or did you help in further {destroying} the mural amidst hordes of evil?", npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "repairs") then
		local mortar, frazzlemaws, silencers = Roshamuul.repairs(player)
		npcHandler:say({
			"Alright, so you mixed and delivered " .. mortar .. " mortar and ...",
			"You killed " .. frazzlemaws .. " frazzlemaws and ...",
			"You also hunted " .. silencers .. " silencers. That would equal " .. Roshamuul.repairsGold(player) .. " of inquisition gold - BUT we are currently short of this valuable metal so... do you want me to add this amount to my {books} for now or {trade} it for something else.",
		}, npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "destroying") then
		local horns, shrines, lured, sights = Roshamuul.destroying(player)
		npcHandler:say({
			"So, it seems you sounded " .. horns .. " horns at the great mural and ...",
			"You desecrated " .. shrines .. " shrines of the maws that roam these lands. And ...",
			"You also lured " .. lured .. " silencers away from the that cursed wall. Oh yes and ...",
			"You actually eradicated " .. sights .. " of the wretched eyeballs, Sight of Surrender. ...",
			"That would equal " .. Roshamuul.destroyingGold(player) .. " of inquisition gold - BUT we are currently short of this valuable metal so... do you want me to add this amount to my {books} for now or {trade} it for something else.",
		}, npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "books") or MsgContains(message, "book") then
		npcHandler:say("Of course, let's see. Hm, you have earned " .. player:getInquisitionGold() .. " of righteous inqusition gold. Do you want me to add this amount to my books? This will reset your current records, too, however - so?", npc, creature)
		npcHandler:setTopic(playerId, 2)
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 2 then
		local added = Roshamuul.bookGold(player)
		npcHandler:say({
			"Good. Registered as... " .. player:getName() .. "... with... about " .. added .. " of righteously earned inquisition gold added. There. Thanks for your help! ...",
			"Ask me any time in case you want to know your current {record}. If you have time, remember you can also {trade} your earnings into some of these... probably far more valuable, ahem... cluster... things, yes.",
		}, npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "record") then
		local record = Roshamuul.goldRecord(player)
		if record > 0 then
			npcHandler:say("You have " .. record .. " inquisition gold registered in my book.", npc, creature)
		else
			npcHandler:say("I do not see inquisition gold registered in my book from you.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "trade") then
		npcHandler:say("Ah yes, you currently have " .. Roshamuul.goldRecord(player) .. " of righteously earned inquisition gold in my book. 100 inquisition gold equals one cluster. How many clusters do you want in exchange?", npc, creature)
		npcHandler:setTopic(playerId, 3)
	elseif npcHandler:getTopic(playerId) == 3 then
		local count = tonumber(message:match("^%s*(%d+)%s*$"))
		if not count or count < 1 then
			npcHandler:say("You should tell me a real number.", npc, creature)
			return true
		end
		local done, why = Roshamuul.tradeClusters(player, count)
		if done then
			npcHandler:say("There you are. Now I register " .. Roshamuul.goldRecord(player) .. " inquisition gold of yours in my book.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		elseif why == "gold" then
			npcHandler:say("You do not have enough inquisition gold for that, so far you can ask for up to " .. math.floor(Roshamuul.goldRecord(player) / Roshamuul.GOLD_PER_CLUSTER) .. " clusters.", npc, creature)
		else
			npcHandler:say("You cannot carry that many clusters. Make some room first.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/roshamuul_camp.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Roshamuul/Lower_Roshamuul/Sandomo.txt; copy in deploy/n3/src/roshamuul) and TibiaWiki BR's "Roshamuul Quest" (2025-07-23: "mortar", "wall" after the breach; copy Sandomo_BR.txt): his plain topics (P0-G); gratitude, repairs, books, trade and record stay in his quest code
-- highlights of ours (D108, for the owner to confirm): bridge, bucket, command, critters, demon, demonic, gratitude, guzzlemaw, guzzlemaws, inquisition, maun, mission, monsters, mortar, overmaw, prospect, roshamuul, supplies, surroundings, traverse, wall
keywordHandler:addKeyword({ "sights of surrender", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Oh well, these huge eyeballs are not to be trifled with. They can pack a punch and may be the most sturdy living thing I have ever seen in my devoted life in the {inquisition}. ...", "Try not to attack them with blunt weapons, focus on their head gear and you may... well you may as well just flee before surrendering to them." } })
keywordHandler:addKeyword({ "sight of surrender", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Oh well, these huge eyeballs are not to be trifled with. They can pack a punch and may be the most sturdy living thing I have ever seen in my devoted life in the {inquisition}. ...", "Try not to attack them with blunt weapons, focus on their head gear and you may... well you may as well just flee before surrendering to them." } })
keywordHandler:addKeyword({ "surroundings", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We should really use whatever this wretched island offers us against it. There are many ways to confront an enemy - make something out of everything. Bones, stones, resource deposits..." })
keywordHandler:addKeyword({ "inquisition", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The inquisition is the cleansing fire of the gods. For only with their guidance we shall purge the land." })
keywordHandler:addKeyword({ "frazzlemaws", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "As with the {guzzlemaws} there seems to be an endless supply of these creatures. A frazzlemaw however, is far larger than the {guzzlemaw} and even more dangerous. ...", "Remember to keep your distance when fighting them, their bite can not only hurt - you may be swallowed whole. Based on what I found out so far, they seemed to have a false god, the {Overmaw}." } })
keywordHandler:addKeyword({ "shock heads", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I do not know a lot about these creatures. If we could only muster enough men, we could probably tame them and use them to transport {supplies} deeper into the island." })
keywordHandler:addKeyword({ "frazzlemaw", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "As with the {guzzlemaws} there seems to be an endless supply of these creatures. A frazzlemaw however, is far larger than the {guzzlemaw} and even more dangerous. ...", "Remember to keep your distance when fighting them, their bite can not only hurt - you may be swallowed whole. Based on what I found out so far, they seemed to have a false god, the {Overmaw}." } })
keywordHandler:addKeyword({ "guzzlemaws", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "There are a lot of these snappy creatures on this island. We cannot say how many but so far we already fought countless specimens while defending the {bridge}, yet they keep coming. ...", "If you happen to get bitten by one of them and the infected ichor starts spreading on your body... well, try to get rid of that part of your body. Good luck!" } })
keywordHandler:addKeyword({ "shock head", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I do not know a lot about these creatures. If we could only muster enough men, we could probably tame them and use them to transport {supplies} deeper into the island." })
keywordHandler:addKeyword({ "roshamuul", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A dreadful and accursed place we have to {prospect}. I thank the gods that I can see this place so that I can praise the mercy of the divine to spare us from such an abominable fate." })
keywordHandler:addKeyword({ "guzzlemaw", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "There are a lot of these snappy creatures on this island. We cannot say how many but so far we already fought countless specimens while defending the {bridge}, yet they keep coming. ...", "If you happen to get bitten by one of them and the infected ichor starts spreading on your body... well, try to get rid of that part of your body. Good luck!" } })
keywordHandler:addKeyword({ "silencers", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "They seem to be very focussed on sounds. They have a distinct siren call and seem to actually 'communicate' with each other. Maybe there is a way to distract them from attacking us when using this against them. ...", "From what I have seen and heard from up here, they are annoyed by extremely loud noises. When I say 'annoyed', I mean they get angry. And when I say 'angry', well those vicious beasts are as fast as lightning and as a {demon} itself." } })
keywordHandler:addKeyword({ "traverse", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Our brother Mortis is constantly working on keeping the bridge intact. We tried some simple wood planks first but it didn't work out that... well. ...", "What we need is enough {mortar} to actually build a durable traverse. And we will need even more mortar to maintain it as it constantly gets attacked by vile {critters}." } })
keywordHandler:addKeyword({ "supplies", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Head to brother {Maun} if you are in need of basic supplies. He will help you - for a small fee." })
keywordHandler:addKeyword({ "monsters", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Several of the evil critters of this land will simply not cease to attack us and every project we undertook on this island. ...", "They seem to keep us from fixing the giant {traverse} separating us from the rest of the island and you can see numerous guards in front of the {wall} even from down here. ...", "There must be ways to draw them away from us - your {mission} is to find them. Now get to it and keep us these monsters at bay." } })
keywordHandler:addKeyword({ "critters", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Several of the evil critters of this land will simply not cease to attack us and every project we undertook on this island. ...", "They seem to keep us from fixing the giant {traverse} separating us from the rest of the island and you can see numerous guards in front of the {wall} even from down here. ...", "There must be ways to draw them away from us - your {mission} is to find them. Now get to it and keep us these monsters at bay." } })
keywordHandler:addKeyword({ "henricus", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is an inspiration to us all." })
keywordHandler:addKeyword({ "prospect", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We are here to explore and prospect this desecrated shard of the gods creation. ...", "This island is currently in a state of {demonic} stranglehold. Yet, the {Inquisition} WILL win this land back from the grasp of evil. ...", "In my position as of the righteous Inquisition, I hereby declare you adjutant of the Inquisition - basically that means you are under MY {command} now." } })
keywordHandler:addKeyword({ "silencer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "They seem to be very focussed on sounds. They have a distinct siren call and seem to actually 'communicate' with each other. Maybe there is a way to distract them from attacking us when using this against them. ...", "From what I have seen and heard from up here, they are annoyed by extremely loud noises. When I say 'annoyed', I mean they get angry. And when I say 'angry', well those vicious beasts are as fast as lightning and as a {demon} itself." } })
keywordHandler:addKeyword({ "mission", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "First, you will help us rebuilding this wretched {bridge} we cannot cross. We need {mortar} and there are several types of {monsters} who try to keep us away from it. ...", "Then there is this enormous {wall} in the distance. Once we crossed the bridge, we will have to breach this monument. As I see it, you are working for the {Inquisition} now, I will hear no objection. You may even earn our {gratitude}." } })
keywordHandler:addKeyword({ "command", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "First, you will help us rebuilding this wretched {bridge} we cannot cross. We need {mortar} and there are several types of {monsters} who try to keep us away from it. ...", "Then there is this enormous {wall} in the distance. Once we crossed the bridge, we will have to breach this monument. As I see it, you are working for the {Inquisition} now, I will hear no objection. You may even earn our {gratitude}." } })
keywordHandler:addKeyword({ "monster", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Several of the evil critters of this land will simply not cease to attack us and every project we undertook on this island. ...", "They seem to keep us from fixing the giant {traverse} separating us from the rest of the island and you can see numerous guards in front of the {wall} even from down here. ...", "There must be ways to draw them away from us - your {mission} is to find them. Now get to it and keep us these monsters at bay." } })
keywordHandler:addKeyword({ "demonic", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The servants of evil are powerful. Yet armed with faith and side to side with our brothers and sisters, we shall prevail. ...", "This island however, is a different story altogether." } })
keywordHandler:addKeyword({ "cluster", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Strange things, aren't they? We gathered quite a lot of them when we came here. We actually stockpiled them because we didn't know what... heh, I mean, well. They are of course of much value. ...", "To someone like you, that is. I am perfectly serious about that. Then again, I always am." } })
keywordHandler:addKeyword({ "overmaw", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "As far as I could venture, I did some meager studies on the maw creatures. Seem to have some kind of false god. They call it the 'Overmaw' and bow to its will. They erect shrines to its honors all over the island. ...", "If you take one down, they will just create another one on top of it. Maybe keeping these shrines intact but desecrating them in some way, would draw their attention." } })
keywordHandler:addKeyword({ "bridge", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Our brother Mortis is constantly working on keeping the bridge intact. We tried some simple wood planks first but it didn't work out that... well. ...", "What we need is enough {mortar} to actually build a durable traverse. And we will need even more mortar to maintain it as it constantly gets attacked by vile {critters}." } })
keywordHandler:addKeyword({ "bucket", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Head to brother {Maun} if you are in need of basic supplies. He will help you - for a small fee." })
keywordHandler:addKeyword({ "demons", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The servants of evil are powerful. Yet armed with faith and side to side with our brothers and sisters, we shall prevail. ...", "This island however, is a different story altogether." } })
keywordHandler:addKeyword({ "mortar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We scouted some caves beneath the island which hold plenty of chalk to mix some good mortar. The entrances are not very far from here in fact. ...", "However, the entrances are somewhat... twisted. The entrance we had mapped to a certain cave one day, would lead to a completely different cave on the next. ...", "And even when emerging from one of the caves you never know where you are since its exits are just as deceptive. I will try to mark the general area on your map. ...", "Once you gathered some chalk, you should also find gravel on the island. If you have a pick or similar tool and a {bucket}, you should be able to collect enough fine gravel to mix some mortar by just combining the gravel and chalk and adding water. ...", "Do not forget to bring some buckets, you can pick up gravel or chalk as long as you have one of those in your inventory. If you are in short supply, brother {Maun} will hand some out to you - for a fee of course." } })
keywordHandler:addKeyword({ "demon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The servants of evil are powerful. Yet armed with faith and side to side with our brothers and sisters, we shall prevail. ...", "This island however, is a different story altogether." } })
keywordHandler:addKeyword({ "morax", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Well, That is another story. As an archivist of the {inquisition} he should have known better than to venture out on his own. I assume he got pretty far. ...", "You know, he is not exactly one to be trifled with, yet he is more of a solitary scholar. Help from his brothers? No way. ...", "He would rather sit in his tent on his own for days, drinking tea and studying whatever artifact he could find on this wretched island. ...", "He would also spend days, arguing with me about my ways - even doubting my {command}. I did what I could to keep him back but that's what he wanted. ...", "This island however... this is something different, I would not wish the evil of this place on anybody. If you can find him... ah better don't tell him anything of what I said." } })
keywordHandler:addKeyword({ "maun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Brother Maun is a valuable member of the {Inquisition}. He will help you out with {supplies}. Provided you can actually compensate of course." })
keywordHandler:addKeyword({ "gold", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Gold? Gold! Yes, well. Gold. Quite the predicament we're currently in here, right? Heh... well, there is not much I can do. ...", "The ways of the {inquisition} to show {gratitude} are manyfold. Yes. Well, I hope you have some other important questions, I currently don't have a lot of time on my hands." } })
keywordHandler:addKeyword({ "wall", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The wall has been breached. Yet, I still lack the men I need to bring the fight to the cursed inhabitants of this sordid place. ...", "I will bring every trained man, woman and every volunteer I can muster to this battlefield. We will! Prevail. We will! Throw them back into the abyss they spawned from. ...", "As I did not get that far into the island yet, I cannot give you much advice. Try to use your {surroundings}. Find something that works and make this wall tumble down. Maybe you can even make use of those mouthpieces someone brought. ...", "It would also still help the warriors down there if we could draw some of the creatures there away from it, as they are surely connected to this thing. I presume it is similar to the creatures guarding the {bridge}. ...", "We saw an elevated plateau somewhere after the bridge, maybe some creatures can be lured to that spot somehow to draw their attention off the wall. ...", "Maybe you can also make some creatures angry somehow to make them focus on something else? We saw a few really strange constructions, something like shrines. ...", "Maybe they worship something there, wouldn't it be a pity if those would be... desecrated by something? ...", "Well, whatever you do, put your utmost effort into it. I will also mark some of the spots I mentioned on your map." } })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am Sandomo, lightbringer of the {inquisition} and commander of the {Roshamuul} mission. Well, at least of what is now left of that mission." })
npcHandler:setMessage(MESSAGE_GREET, "Hm. Greetings.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Praise the gods, I bid you farewell.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, false)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
