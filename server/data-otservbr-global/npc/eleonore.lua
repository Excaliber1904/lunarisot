local internalNpcName = "Eleonore"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 114/66/34/53, addons 0)
npcConfig.outfit = {
	lookType = 140,
	lookHead = 95,
	lookBody = 10,
	lookLegs = 13,
	lookFeet = 15,
	lookAddons = 1,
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

-- LunarisOT (P0-D): her gold through ShatteredIsles.pay: the coins that fit, the rest to the bank (player:addMoney alone
-- adds only what fits; lib/quests/the_shattered_isles.lua)
local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "ring") or MsgContains(message, "mission") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheGovernorDaughter) < 1 then
			npcHandler:say({
				"My ring was stolen by a parrot, directly from my dressing table near the window. It flew to the nearby mountains and I fear my ring will be lost forever. Whoever returns it to me will be rewarded generously. ...",
				"I guess that evil parrot hid the ring somewhere on a high tree or a rock so that you might need a rake to get it.",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.DefaultStart, 1)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheGovernorDaughter, 1)
			npcHandler:setTopic(playerId, 0)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheGovernorDaughter) == 2 then
			npcHandler:say("Oh, my beloved ring! Have you found it and want to return it to me?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheGovernorDaughter) == 3 and player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand) < 1 then
			npcHandler:say("I would need some help in another matter. It is only a small errand. Are you interested?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheGovernorDaughter) == 3 and MsgContains(message, "ring") then
			-- LunarisOT (P0-D): her answers once a step is done (CipSoft's transcript, s2ward)
			npcHandler:say("Thank you again for returning my ring.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "errand") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand) == 2 then
			npcHandler:say("Great, thank you! As promised, here are your 5 gold pieces. Is there ... anything left that you might want to discuss with me?", npc, creature)
			ShatteredIsles.pay(player, 5)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand, 3)
			npcHandler:setTopic(playerId, 0)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand) >= 3 then
			npcHandler:say("I knew I could trust you.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "peg leg") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand) == 3 then
			npcHandler:say("You have returned my ring and proven yourself as trustworthy. There is something I have to discuss with you. Are you willing to listen?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand) >= 4 then
			npcHandler:say("Psht! Don't say the secret word that loud.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "striker") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.AccessToLagunaIsland) == 1 then
			npcHandler:say("<blushes> Oh, he is so wonderful. A very special man with a special place in my heart.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "mermaid") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.AccessToLagunaIsland) == 1 then
			npcHandler:say("I can't thank you enough for freeing my beloved Ray from that evil spell. I am still shocked that a mermaid could steal his love that easily.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			if player:removeItem(6093, 1) then
				ShatteredIsles.pay(player, 150)
				npcHandler:say("Oh, thank you so much! Take this gold as a reward. ... which reminds me, I would need some help in another matter. It is only a small errand. Are you interested?", npc, creature)
				player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheGovernorDaughter, 3)
				npcHandler:setTopic(playerId, 2)
			else
				ShatteredIsles.pay(player, 150)
				npcHandler:say({
					"Ahh, now I understand... One of my suitors - a real chicken-heart - just brought back my ring. I was really surprised. Suddenly he shows brave attitude. But... It seems you lost it and he tries to take advantage. ...",
					"Thanks a lot anyways and take this gold as a reward. By the way, I would need some help in another matter. It is only a small errand. Are you interested?",
				}, npc, creature)
				player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheGovernorDaughter, 3)
				npcHandler:setTopic(playerId, 2)
			end
		elseif npcHandler:getTopic(playerId) == 2 then
			npcHandler:say("Thank you! It is not a difficult matter but a rather urgent one. I need to send some money to a person in town. Would you be willing to run this small errand for me?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif npcHandler:getTopic(playerId) == 3 then
			ShatteredIsles.pay(player, 200)
			npcHandler:say("I was hoping that you'd agree. Please deliver these 200 gold pieces to the herbalist Charlotta in the south-western part of the town. If you return from this errand, I will grant you 5 gold pieces as reward for your efforts.", npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand, 1)
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 4 then
			npcHandler:say({
				"I am glad to hear that. So please listen: Due to circumstances too complicated to explain now, I met Captain Ray Striker. He is ... a freedom fighter and would not find my father's acceptance, but we fell in love ...",
				"Even though he had to hide for a while, we have stayed in contact for a long time now. And our love grew even further against all odds ...",
				"However, recently we lost contact. I don't know what has happened to him and fear the worst ...",
				"We always have been aware that something terrible might happen to him due to his lifestyle. But perhaps there is a harmless explanation for the absence of messages <holds her tears back>. I have arranged a passage for you to Ray's hiding place ...",
				"Contact Captain Waverider, the old fisherman, and tell him the secret word 'peg leg'. He will make sure that you arrive safely ...",
				"Please look for Ray and find out what happened to him and why he was not able to answer. Return to me as soon as you have found something out. I wish you a good journey.",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheErrand, 4)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.AccessToMeriana, 1)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "no") then
		if npcHandler:getTopic(playerId) >= 1 then
			npcHandler:say("Then no.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Be greeted. What brings you {here}?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Oh well.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/shattered_isles.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/.../Eleonore.txt; copy in deploy/n3/src/shattered_isles): the plain topics (P0-D); the quest's words stay in the NPC's quest code (lib/quests/the_shattered_isles.lua)
-- highlights of ours (D108, for the owner to confirm): cult, daughter, fashion, governor, here, isolde, loveless, myth, natives, pirate, suitors, thais, trade barons, tradesmen, tristan, venore
keywordHandler:addKeyword({ "trade barons", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "<sigh> Actually they are just ordinary {tradesmen}, but considering their behaviour they truly act as if they were some kind of barons or some other nobility. I can see why people call them trade barons." })
keywordHandler:addKeyword({ "liberty bay", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This is the town I call home. It might not be the most beautiful town I have seen but the only one where we lived long enough to become accustomed to. We arrived {here} when I was still a child." })
keywordHandler:addKeyword({ "plantations", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Sometimes I wonder what it is like to work on the plantations all day from morning until evening. I hardly can imagine that these workers ever have joy." })
keywordHandler:addKeyword({ "charlotta", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My father calls her an old hag who gives people strange ideas. But she did nothing to undermine his authority and is well liked all over town." })
keywordHandler:addKeyword({ "tradesmen", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Being a tradesman can be a good and honourable profession ... unless you succumb to greed and forget to care about your fellow men." })
keywordHandler:addKeyword({ "daughter", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My father is the local {governor}. There is little to do for me, other than attending festivities and handling all my {suitors}." })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My father is the representative of the Thaian king for this whole area." })
keywordHandler:addKeyword({ "loveless", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hmpf, this man is so self-centred and arrogant. I wish my father would see the bad influence this snake of a man has on other people." })
keywordHandler:addKeyword({ "theodore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hmpf, this man is so self-centred and arrogant. I wish my father would see the bad influence this snake of a man has on other people." })
keywordHandler:addKeyword({ "chondur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "<whispers> That man is a living {myth} for the native people. Whenever they are looking for aid and guidance in mystical matters, they turn to him. He is rarely seen in town and no one knows where he lives." })
keywordHandler:addKeyword({ "fashion", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I wonder what the latest fashion in {Thais} might be." })
keywordHandler:addKeyword({ "natives", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "These people have a strong desire for freedom and independence... I wish there would be a way for them to achieve their needs without causing any conflicts with {Thais}." })
keywordHandler:addKeyword({ "suitors", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I guess I have one or two admirers <wink>. They can become quite annoying sometimes." })
keywordHandler:addKeyword({ "tristan", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is a fine young knight. I think he and {Isolde} did fall in love but I am not sure if they both even noticed <smiles>." })
keywordHandler:addKeyword({ "isolde", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "She is so strong and confident. She simply does not care about the rumours people spread about her. I hope she will find some support in {Tristan}." })
keywordHandler:addKeyword({ "nargor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They suspect a {pirate} base there. On the other hand, they also suspect one on dozens of small other islands. The reefs and treacherous waters discourage everyone from further investigations." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Not all pirates are alike. Of course some are just common bandits, but others were forced to live the life of a pirate in order to survive. Again others might have chosen this life to fight for ideals they hold dear." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well the city itself might be pretty but the {trade barons} give me shivers sometimes." })
keywordHandler:addKeyword({ "voodoo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I think it is not fair to condemn the magic used by the poor citizens. It is all they have at their disposal and after all, we use magic too." })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Those beasts killed so many innocents. If there only was a way to stop them once and for all..." })
keywordHandler:addKeyword({ "sugar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Sugar makes our town prosper. Perhaps we should share some of our wealth with the poor. I had an idea about a free soup kitchen but sadly my father and especially Mr. {Loveless} disliked it." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hardly remember Thais. We used to travel a lot before my father decided to settle {here}. So the memories of the town I was born in are vague at best." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "There are rumours ... but rumours are common {here}. I think my father is convinced that is only some {myth} among the {natives}." })
keywordHandler:addKeyword({ "here", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My father is the local {governor}. There is little to do for me, other than attending festivities and handling all my {suitors}." })
keywordHandler:addKeyword({ "hugo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that this wonderful {fashion} designer that resides in {Venore}?" })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have seen him as a child when we lived in {Thais}." })
keywordHandler:addKeyword({ "myth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Those rumours about some {cult} give me shivers. My fathers says that there is no cult or something to worry about. Still sometimes I wonder if there is a grain of truth in those stories that the people in town are whispering to each other." })
keywordHandler:addKeyword({ "time", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "<sighs> It seems that in some areas we can't keep pace with the rest of the world. Just look at our latest {fashion}." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, <giggles> I am a professional spoiled {daughter}." })
keywordHandler:addKeyword({ "rum", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I prefer wine to this horrible brew. I have seen what it can turn a man into and I can't say that I liked it." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
