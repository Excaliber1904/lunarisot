local internalNpcName = "Daniel Steelsoul"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 73,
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

local condition = Condition(CONDITION_FIRE)
condition:setParameter(CONDITION_PARAM_DELAYED, 1)
condition:addDamage(9, 1000, -10) -- TibiaWiki: "he will burn you (causing 10 x 9 damage total)"

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- LunarisOT (2026-10-04): The Curse Spreads ("curse"/"moon"/"were", "potion", his question; lib/quests/curse_spreads.lua)
	if CurseSpreads.onDaniel(npcHandler, npc, creature, message) then
		return true
	end

	if MsgContains(message, "sell") then
		-- TibiaOT A2: the bribe question (CipSoft and TibiaWiki transcripts)
		npcHandler:say("Are you suggesting I am corruptible?", npc, creature)
		npcHandler:setTopic(playerId, 20)
	elseif npcHandler:getTopic(playerId) == 20 and MsgContains(message, "yes") then
		npcHandler:say("Take this!", npc, creature)
		player:getPosition():sendMagicEffect(CONST_ME_EXPLOSIONAREA)
		player:addCondition(condition)
		npcHandler:setTopic(playerId, 0)
	elseif npcHandler:getTopic(playerId) == 20 and MsgContains(message, "no") then
		npcHandler:say("Be more careful with your words!", npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "lion") then
		-- LunarisOT: An Ancient Feud starts here (CipSoft transcript, data-otservbr-global/lib/quests/ancient_feud.lua)
		npcHandler:say("Lately I heard rumours about the curse. That it has spread to the Darama Desert and that the lions there could also be were-creatures. Do you want to get to the bottom of it?", npc, creature)
		npcHandler:setTopic(playerId, 30)
	elseif npcHandler:getTopic(playerId) == 30 and MsgContains(message, "yes") then
		npcHandler:say({
			"Then please travel to Darashia and search for a man called Domizian. He lives in a house at the harbour. I know him for many years, he's a trustworthy friend. ...",
			"I'm sure, he can tell you more about the curse in the Darama Desert.",
		}, npc, creature)
		if AncientFeud.stage(player) < AncientFeud.STAGE.SENT then
			AncientFeud.setStage(player, AncientFeud.STAGE.SENT)
		end
		npcHandler:setTopic(playerId, 0)
	elseif npcHandler:getTopic(playerId) == 30 and MsgContains(message, "no") then
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "mission") then
		if player:getStorageValue(Storage.Quest.U8_1.TibiaTales.AgainstTheSpiderCult) < 1 then
			npcHandler:setTopic(playerId, 1)
			npcHandler:say("Very good, we need heroes like you to go on a suici.....er....to earn respect of the authorities here AND in addition get a great reward for it. Are you interested in the job?", npc, creature)
		elseif player:getStorageValue(Storage.Quest.U8_1.TibiaTales.AgainstTheSpiderCult) == 5 then
			player:setStorageValue(Storage.Quest.U8_1.TibiaTales.AgainstTheSpiderCult, 6)
			npcHandler:setTopic(playerId, 0)
			player:addItem(814, 1)
			npcHandler:say("What? YOU DID IT?!?! That's...that's...er....<drops a piece of paper. You see the headline 'death certificate'> like I expected!! Here is your reward.", npc, creature)
		end
	elseif MsgContains(message, "task") then
		if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.TrollTask) == 0 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.TrollCount) >= 100 then
				npcHandler:say("Very nice, |PLAYERNAME|. That will push the trolls' forces back a little. Here is your reward!", npc, creature)
				player:addExperience(200, true)
				player:addMoney(200)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.TrollTask, 1)
				return true
			else
				npcHandler:say("Your current task is to kill 100 trolls. You have already killed " .. player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.TrollCount) .. " of them. Keep going!", npc, creature)
				return true
			end
		elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GoblinTask) == 0 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.GoblinCount) >= 150 then
				npcHandler:say("Congratulations, you've fought well against the goblin plague. Thank you! Here is your reward!", npc, creature)
				player:addExperience(300, true)
				player:addMoney(250)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GoblinTask, 1)
				return true
			else
				npcHandler:say("Your current task is to kill 150 goblins. You have already killed " .. player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.GoblinCount) .. " of them. Keep going!", npc, creature)
				return true
			end
		elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.RotwormTask) == 0 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.RotwormCount) >= 300 then
				npcHandler:say("Well done! Thanks to you the city is a bit safer. Here's your reward!", npc, creature)
				player:addExperience(1000, true)
				player:addMoney(400)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.RotwormTask, 1)
				return true
			else
				npcHandler:say("Your current task is to kill 300 rotworms. You have already killed " .. player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.RotwormCount) .. " of them. Keep going!", npc, creature)
				return true
			end
		elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.CyclopsTask) == 0 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.CyclopsCount) >= 500 then
				npcHandler:say("Very good job, |PLAYERNAME|. You've been a great help. Here's your reward!", npc, creature)
				player:addExperience(3000, true)
				player:addMoney(800)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.CyclopsTask, 1)
				return true
			else
				npcHandler:say("Your current task is to kill 500 cyclops. You have already killed " .. player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.CyclopsCount) .. " of them. Keep going!", npc, creature)
				return true
			end
		end
		if player:getLevel() < 20 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.TrollTask) < 0 then
				npcHandler:say({
					"The trolls living west of our city have become quite a nuisance lately. Not that they are really dangerous to us, but still, we must show them that there's a line they shouldn't cross. ...",
					"I want you to kill 100 of them. If you succeed, I'll provide you some pretty coins and experience. Are you willing to take on this task?",
				}, npc, creature)
				npcHandler:setTopic(playerId, 2)
			elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.TrollTask) == 1 and player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GoblinTask) == 1 then
				npcHandler:say("Currently there is no new task I could entrust you with. However, you can repeat killing {goblins} or {trolls}. Which would you prefer?", npc, creature)
				npcHandler:setTopic(playerId, 4)
			elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.TrollTask) == 1 then
				npcHandler:say({
					"It's not only the trolls invading from the west coast. <sighs> Goblins also have a lair there where they constantly prepare for their next attack. ...",
					"If you could kill 150 goblins for us, that'd be a good start. Would you be willing to help us in this matter?",
				}, npc, creature)
				npcHandler:setTopic(playerId, 3)
			end
		end
		if player:getLevel() >= 30 and player:getLevel() < 60 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.CyclopsTask) < 0 or player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.CyclopsTask) == 1 then
				npcHandler:say({
					"We've successfully driven the minotaurs off this island, but the underground city of the cyclopes - Cyclopolis - is still standing. ...",
					"We're always looking for adventurers who'd help us decimate the number of cyclopes. Will you assist the city of Edron by killing 500 of them?",
				}, npc, creature)
				npcHandler:setTopic(playerId, 6)
				return true
			end
		end
		if player:getLevel() >= 20 and player:getLevel() < 40 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.RotwormTask) < 0 or player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.RotwormTask) == 1 then
				npcHandler:say("Maybe you have noticed the numerous rotworms that burrowed under Edron. They're quite a pest. You look strong enough to be able to vanquish a few for us. Do you think you can kill 300 rotworms?", npc, creature)
				npcHandler:setTopic(playerId, 5)
				return true
			end
		end
	elseif MsgContains(message, "trolls") and npcHandler:getTopic(playerId) == 4 then
		npcHandler:say("I'm pleased with your eagerness. To reach your goal, you have to kill the brown trolls and troll champions. Good luck!", npc, creature)
		player:setStorageValue(JOIN_STOR, 1)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.TrollCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.TrollCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.TrollChampionCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.TrollTask, 0)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "goblins") and npcHandler:getTopic(playerId) == 4 then
		npcHandler:say("Fine then! You can kill normal goblins as well as scavengers and assassins on the lower levels, but beware, they are a bit harder. Have a good hunt!", npc, creature)
		player:setStorageValue(JOIN_STOR, 1)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.GoblinCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.GoblinCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.GoblinScavengerCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.GoblinAssassinCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GoblinTask, 0)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			player:setStorageValue(Storage.Quest.U8_1.TibiaTales.DefaultStart, 1)
			player:setStorageValue(Storage.Quest.U8_1.TibiaTales.AgainstTheSpiderCult, 1)
			npcHandler:say({
				"Very well, maybe you know that the orcs here in Edron learnt to raise giant spiders. It is going to become a serious threat. ...",
				"The mission is simple: go to the orcs and destroy all spider eggs that are hatched by the giant spider they have managed to catch. The orcs are located in the south of the western part of the island.",
			}, npc, creature)
		elseif npcHandler:getTopic(playerId) == 2 then
			npcHandler:say("I'm pleased with your eagerness. To help you find the trolls' den, I mark both the entrance to the passage and their lair on your map. To reach your goal, you have to kill the normal brown trolls, but troll champions count too. Good luck!", npc, creature)
			player:setStorageValue(JOIN_STOR, 1)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.TrollCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.TrollCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.TrollChampionCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.TrollTask, 0)
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 3 then
			npcHandler:say("Fine then! I'll show you the Goblin den on your map, here. Use the same passage you did when hunting for trolls. You can kill normal goblins as well as scavengers and assassins on the lower levels, but beware, they are a bit harder.", npc, creature)
			player:setStorageValue(JOIN_STOR, 1)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.GoblinCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.GoblinCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.GoblinScavengerCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.GoblinAssassinCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GoblinTask, 0)
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 5 then
			npcHandler:say({
				"Great! You can find rotworms south of the city, for example. Take a rope and shovel and look for loose stone piles to dig open. ...",
				"You can kill normal rotworms as well as their larger brothers, the carrion worms, to fulfil your task. Be careful and good luck!",
			}, npc, creature)
			player:setStorageValue(JOIN_STOR, 1)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.RotwormCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.RotwormCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.CarrionWormnCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.RotwormTask, 0)
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 6 then
			npcHandler:say({
				"I'm impressed with your dedication and courage. I can't show you the exact location of cyclopolis on the map though. It is somewhere north of Edron city. ...",
				"Exit the city and go through a mountain passage leading to the west, then keep on heading north. The entrance is marked by large, obelisk-like stones arranged in a circle. ...",
				"You can kill normal cyclopes as well as drones and smiths to reach your goal. Good hunting!",
			}, npc, creature)
			player:setStorageValue(JOIN_STOR, 1)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.CyclopsCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.CyclopsCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.CyclopsDroneCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.CyclopsSmithCount, 0)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.CyclopsTask, 0)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "no") then
		if npcHandler:getTopic(playerId) == 2 then
			npcHandler:say("Another option if you want to do a task for Edron would be to killing 150 goblins. Would that suit your taste better?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif npcHandler:getTopic(playerId) == 3 then
			npcHandler:say("Another option if you want to do a task for Edron would be to repeat killing 100 trolls. Would that suit your taste better?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif npcHandler:getTopic(playerId) == 5 and player:getLevel() >= 30 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.CyclopsTask) < 0 then
				npcHandler:say("Another option if you want to do a task for Edron would be to killing 500 cyclops. Would that suit your taste better?", npc, creature)
				npcHandler:setTopic(playerId, 6)
			end
		elseif npcHandler:getTopic(playerId) == 6 and player:getLevel() < 40 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.RotwormTask) < 0 or player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.RotwormTask) == 1 then
				npcHandler:say("Another option if you want to do a task for Edron would be to killing 300 rotworms. Would that suit your taste better?", npc, creature)
				npcHandler:setTopic(playerId, 5)
			end
		end
	end
	return true
end

keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I am the {governor} of this isle, {Edron}, and grandmaster of the Knights of {Banor's Blood}." })
keywordHandler:addKeyword({ "king" }, StdModule.say, { npcHandler = npcHandler, text = "LONG LIVE THE KING!" })

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- the greeting as in CipSoft's transcript ("Greetings and Banor with you"; it had "be with you")
npcHandler:setMessage(MESSAGE_GREET, "Greetings and {Banor} with you, |PLAYERNAME|!")
npcHandler:setMessage(MESSAGE_FAREWELL, "PRAISE TO BANOR!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "PRAISE TO BANOR!")
-- swearing in a conversation: "Take this!" and the burn above (any swear word, also a word in a sentence; before,
-- only a message that was exactly one lower-case word), then the talk goes on (TibiaOT A2)
TownGuard.listen(npcHandler, condition)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/ancient_feud.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia Edron/Daniel_Steelsoul.txt); his greeting, job, king, the bribe, "lion" and the Killing in the Name of tasks are in npc/daniel_steelsoul.lua; "curse"/"moon"/"were" and "potion" are The Curse Spreads (lib/quests/curse_spreads.lua)
-- highlights of ours (D108, for the owner to confirm): agaltha, army, banor, banor's blood, benjamin, colony, edron, enemy, join, kaine, monsters, ruins, weapon, willard
keywordHandler:addKeyword({ "noodles academy", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "After the treason of {Kaine}, we observe these mages closely. If even a knight falls prey to the seduction of the forbidden {ruins}, no one can tell how easy some of these mystics might betray his people." })
keywordHandler:addKeyword({ "banor's blood", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We believe that the blood of {Banor} runs through the veins of all humans. Therefore, we are responsible to live up to Banors standards and not to stain his legacy with sinful acts." })
keywordHandler:addKeyword({ "cyclopolis", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They live in an underground city, known as Cyclopolis in the north of the isle. Constantly forging weapons for the servants of darkness." })
keywordHandler:addKeyword({ "unsettling", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Rumour has it that some of the inhabitants are affected by were-sickness. And yes, I believe it. Not because I am of a facile nature, no. Rather because there are {strange} things happening right here on Edron that teach me better." })
keywordHandler:addKeyword({ "within us", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the {governor} of this isle, {Edron}, and grandmaster of the Knights of {Banor's Blood}." })
keywordHandler:addKeyword({ "excalibug", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "With this {weapon} in my hand, I would teach the servants of darkness the true meaning of the word fear." })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Now and then a dwarf comes to this isle. Most behave secretive about their reason to come here. As far as I can tell, they are looking for some dwarfish artifact which was lost in ancient times." })
keywordHandler:addKeyword({ "fisherman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Pemaret is a fisherman on {Cormaya}." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He searched something in the north of the isle years ago. Probably he needed something from the forbidden {ruins}. He was chased and fought by the troops of general {Benjamin}." })
keywordHandler:addKeyword({ "cyclopean", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They live in an underground city, known as Cyclopolis in the north of the isle. Constantly forging weapons for the servants of darkness." })
keywordHandler:addKeyword({ "monsters", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We cleansed the south of any major {enemy}, but watch out while travelling the north." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Do not mention the name of the cursed one!" })
keywordHandler:addKeyword({ "benjamin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He and his men fought against {Ferumbras} somewhere in the north of this isle, long before there were even plans of a colony. Only old Ben returned alive from the battle, but his mind was broken." })
keywordHandler:addKeyword({ "mirabell", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hardly find the time to visit the tavern." })
keywordHandler:addKeyword({ "minotaur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The minotaurs, though evil, were worthy opponents. After the treason of the man who is now known as {Kaine} Kinslayer, we lack the manpower to crush their cyclopean allies, too." })
keywordHandler:addKeyword({ "grimvale", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Grimvale is a small island in the north-east of Edron. Its few inhabitants live quite out of the world but for a long time it was a peaceful place. However, this might have {changed} lately." })
keywordHandler:addKeyword({ "cormaya", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It is a peaceful isle next to {Edron} with a nice village. You should visit the wonderful garden there." })
keywordHandler:addKeyword({ "agaltha", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "She was beautiful but seemed cold hearted. She spoke little to me, preferred the company of {Kaine}." })
keywordHandler:addKeyword({ "bravery", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Only those who live a life of bravery, honour, and piety may {join} our sacred order." })
keywordHandler:addKeyword({ "general", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Harkath Bloodblade declined the governorship because he's needed more in Thais." })
keywordHandler:addKeyword({ "willard", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "When he was young, Willard served in the royal {army}." })
keywordHandler:addKeyword({ "changed", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Rumour has it that some of the inhabitants are affected by were-sickness. And yes, I believe it. Not because I am of a facile nature, no. Rather because there are {strange} things happening right here on Edron that teach me better." })
keywordHandler:addKeyword({ "strange", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "With each full moon {monsters} are roaming the woods. They look like badgers and foxes who are transforming into humans. Unfortunately it's the other way round: Peaceful citizens transform into feral beasts as soon as the moon is full." })
keywordHandler:addKeyword({ "castle", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The castle was built on elder foundations we found on this isle." })
keywordHandler:addKeyword({ "weapon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Look for {Willard}, our local blacksmith." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I belong to a sacred order and don't care about mundane politics." })
keywordHandler:addKeyword({ "colony", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "With the Thaian {army} bound to other duties, our order was entrusted to secure the area. We defeated the evil minotaurs living right here and cleansed the isle of their unholy presence." })
keywordHandler:addKeyword({ "honour", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Only those who live a life of bravery, honour, and piety may {join} our sacred order." })
keywordHandler:addKeyword({ "falcon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The Order of the Falcon inhabited an impressive stronghold here in {Edron}. It lies dormant ever since the disappearance of the order and is unlikely to ever be used again. ...", "Not many even go near the thing, especially during the night. They told stories about weird lights at the tower after midnight since I was a child. I never saw any myself, naturally." } })
keywordHandler:addKeyword({ "amanda", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I think this nun might be a bit young for this position, but I won't question the decisions of the church of {Banor's Blood}." })
keywordHandler:addKeyword({ "maeryn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "You could call her the protector of {Grimvale}. When she was a girl she lived in Edron with her parents, thus I know her from my days of childhood. Later she moved to Grimvale but now and again she used to visit Edron. ...", "But lately I haven't seen her all too often. I guess the {unsettling} occurrences on Grimvale demand all of her attention." } })
keywordHandler:addKeyword({ "enemy", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Evil challenges the forces of good in any shape. Be it the claws of vicious {monsters} or the seductive dark secrets of rotten power." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This isle is rumored to have been the home of a powerful ancient race which became extinct before the corpsewars. It was up to King Tibianus III to reclaim it for humanity and to found this {colony}." })
keywordHandler:addKeyword({ "kaine", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He was my second in command. After learning about the forbidden {ruins}, he, the priestess {Agaltha}, and their followers freed the criminals we brought here as workers and headed to the north." })
keywordHandler:addKeyword({ "ruins", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "An ancient {taboo} forbids to enter the northern ruins." })
keywordHandler:addKeyword({ "taboo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We thought it was only superstition and no one bothered that Kaine and his friends went there to hunt servants of evil that might have hidden there. So we did not notice the dark {cult} they started." })
keywordHandler:addKeyword({ "monks", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We don't know if they came here or already hid in the {ruins} when we arrived. Maybe they seduced {Kaine} or {Agaltha}, maybe they were theirs for years." })
keywordHandler:addKeyword({ "piety", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Only those who live a life of bravery, honour, and piety may {join} our sacred order." })
keywordHandler:addKeyword({ "banor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "His spirit and blood are {within us}. Honour this fact or be cast into hell." })
keywordHandler:addKeyword({ "eremo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Eremo is a very wise man. I visit him sometimes on his little island near Edron. Just ask a {fisherman} for a passage." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am Sir Daniel Steelsoul of the Sacred Order of {Banor's Blood}." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We know only little about them. Kaine and his fallen knights were joined by criminals and remaining forces of darkness that escaped us. They were joined by some ominous dark {monks}." })
keywordHandler:addKeyword({ "brog", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The rotten cyclops worship the raging giant of hell." })
keywordHandler:addKeyword({ "army", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The army protects the Thaian realm. The order of the Knights of {Banor's Blood} supports them with all our skills." })
keywordHandler:addKeyword({ "join", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You may join the order of Banor's blood if you prove your {honour}." })
keywordHandler:addKeyword({ "falk", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A promising young fellow." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
