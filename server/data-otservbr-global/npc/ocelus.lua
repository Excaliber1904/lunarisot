local internalNpcName = "Ocelus"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 80,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- LunarisOT (P0-D): the date starts with "mermaid" (TibiaWiki BR: "Hi - Mermaid - Date - Yes"; Raymond's and Marina's
	-- talks before are optional); it needed "eleonore" first and both talks. After the quest CipSoft's lines (s2ward).
	local djinnInLove = player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove)
	if MsgContains(message, "eleonore") then
		npcHandler:say("I heard the birds sing about her beauty. But how could a human rival the enchanting beauty of a {mermaid}?", npc, creature)
		npcHandler:setTopic(playerId, djinnInLove < 1 and 1 or 0)
	elseif djinnInLove >= 5 and (MsgContains(message, "mermaid") or MsgContains(message, "marina") or MsgContains(message, "date")) then
		npcHandler:say("Marina and I have arranged a date already, I am so excited.", npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif djinnInLove >= 5 and MsgContains(message, "raymond striker") then
		npcHandler:say("Now that Marina and me have arranged a date, I hope this human is forgotten soon.", npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "mermaid") or MsgContains(message, "marina") then
		if djinnInLove < 1 then
			npcHandler:say({
				"Oh yes, I noticed that lovely mermaid. From afar of course. I would not dare to step into the eyes of such a lovely creature. ...",
				"... I guess I am quite shy. Oh my, if I were not blue, I would turn red now. If there would be someone to arrange a {date} with her.",
			}, npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove) == 2 then
			npcHandler:say("Oh my. Its not easy to impress a mermaid I guess. Please get me a {love poem}. I think elves are the greatest poets so their city seems like a good place to look for one.", npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove, 3)
		end
	elseif MsgContains(message, "date") then
		if npcHandler:getTopic(playerId) == 2 then
			npcHandler:say("Will you ask the mermaid Marina if she would date me?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 3 then
			npcHandler:say("Thank you. How ironic, a human granting a djinn a wish.", npc, creature)
			npcHandler:setTopic(playerId, 0)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove, 1)
		elseif npcHandler:getTopic(playerId) == 4 then
			if player:removeItem(6119, 1) then
				npcHandler:say("Excellent. Here, with this little spell I enable you to recite the poem like a true elven poet. Now go and ask her for a date again.", npc, creature)
				player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove, 4)
				player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.APoemForTheMermaid, 3)
				npcHandler:setTopic(playerId, 0)
			else
				npcHandler:setTopic(playerId, 0)
				npcHandler:say("You don't have it...", npc, creature)
			end
		end
	elseif MsgContains(message, "love poem") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove) == 3 then
			npcHandler:say("Did you get a love poem from Ab'Dendriel?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, dear {visitor} |PLAYERNAME|.")
-- LunarisOT (P0-D): CipSoft's greeting and goodbye (s2ward transcript)
npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Oh well.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/shattered_isles.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/.../Ocelus.txt; copy in deploy/n3/src/shattered_isles): the plain topics (P0-D); the quest's words stay in the NPC's quest code (lib/quests/the_shattered_isles.lua)
-- highlights of ours (D108, for the owner to confirm): magic currents
keywordHandler:addKeyword({ "magic currents", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Yes, magic is strong on these isles. In the past, two ancient races lived here. One on land and the others in the shadows of the deep sea ...", "The creatures of the sea tried to gain control over the island. They started a war against the land dwellers during which the isle was shattered and both civilisations destroyed ...", "All that has remained are distant memories, some of their work and the fact that the magic of the isles has turned into chaos." } })
keywordHandler:addKeyword({ "liberty bay", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The noisy human cities are of absolutely no interest for me." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Even the djinns heard about that evil human. But his days of humanity are over since quite a while and he turned into something different ...", "No human, not yet a demon. One of the champions of the dark gods. At the peak of his powers he might rival any archdemon ...", "The only chance for humanity is to defeat him while he just returns to existence. At this time he is still weak." } })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is some overseer of the human king, as far as I've understood it." })
keywordHandler:addKeyword({ "visitor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "As you can see I am a {djinn}. We usually don't have jobs in your sense of the word. I am just here to watch and to listen to the music of the sea." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The noisy human cities are of absolutely no interest for me." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Many humans sail the seas, I can't tell them apart. You humans look all the same to me." })
keywordHandler:addKeyword({ "voodoo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some humans are tapping the energy of these isles with some strange results. Perhaps that explains the voodoo we've heard about." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We djinns are a powerful and proud race. But look out human, not all djinns are as nice as I am. Especially the green djinns don't like humans at all." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The noisy human cities are of absolutely no interest for me." })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The quara are the leftover minions of a powerful undersea race that once battled for the control of the {magic currents} here." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Human kings come and go. Djinns are not such short-lived creatures and don't care much about humans." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "As you can see I am a {djinn}. We usually don't have jobs in your sense of the word. I am just here to watch and to listen to the music of the sea." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
