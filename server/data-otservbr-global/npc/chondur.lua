local internalNpcName = "Chondur"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 38/113/119/116, addons 3)
npcConfig.outfit = {
	lookType = 154,
	lookHead = 0,
	lookBody = 94,
	lookLegs = 119,
	lookFeet = 116,
	lookAddons = 3,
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

local function handleAddonMessages(npcHandler, npc, creature, message, playerId)
	local player = Player(creature)

	if MsgContains(message, "addon") then
		ShatteredIsles.migrate(player) -- (a character on The Shattered Isles' old counter: its doll mission's own step)
		if player:hasOutfit(player:getSex() == PLAYERSEX_FEMALE and 158 or 154) then
			-- LunarisOT (P0-D): after his voodoo doll mission (TibiaWiki "Shaman Outfits Quest": "Ask him for a 'mission' ...
			-- Give him the pirate voodoo dolls (1 at a time), and then ask him for a 'task'"); it read the old single
			-- reputation counter (10), which now counts finished town missions in any order
			if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) >= 4 and player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove) >= 5 and player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.SabrehavenChondur) >= ShatteredIsles.CHONDUR.DONE and player:getStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask) < 1 then
				npcHandler:say("The time has come, my child. I sense great spiritual wisdom in you and I shall grant you a sign of your progress, if you can fulfil my task.", npc, creature)
				npcHandler:setTopic(playerId, 1)
			elseif player:hasOutfit(158, 2) or player:hasOutfit(154, 2) and not (player:hasOutfit(158, 1) or player:hasOutfit(154, 1)) then
				npcHandler:say("You have successfully passed the first task. If you can fulfil my second task, I will grant you a mask like the one I wear. Will you listen to the requirements?", npc, creature)
				npcHandler:setTopic(playerId, 3)
			end
		else
			npcHandler:say("You must have the Shaman Outfit to proceed with this task.", npc, creature)
		end
		return true
	elseif MsgContains(message, "task") and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say({
			"Deep in the Tiquandian jungle a monster lurks which is seldom seen. It is the revenge of the jungle against humankind. ...",
			"This monster, if slain, carries a rare root called Mandrake. If you find it, bring it to me. Also, gather 5 of the voodoo dolls used by the mysterious dworc voodoomasters. ...",
			"If you manage to fulfil this task, I will grant you your own staff. Have you understood everything and are ready for this test?",
		}, npc, creature)
		npcHandler:setTopic(playerId, 2)
		return true
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 2 then
		npcHandler:say("Good! Come back once you found a mandrake and collected 5 dworcish voodoo dolls.", npc, creature)
		player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask, 1)
		player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.MissionStaff, 1)
		npcHandler:setTopic(playerId, 0)
		return true
	elseif MsgContains(message, "dworc voodoo doll") or MsgContains(message, "mandrake") then
		-- LunarisOT (P0-D): only on the staff's task (anyone with the items got the addon, skipping the task and its order)
		if player:getStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask) == 1 then
			npcHandler:say("Have you gathered the mandrake and the 5 voodoo dolls from the dworcs?", npc, creature)
			npcHandler:setTopic(playerId, 5)
		end
		return true
	elseif MsgContains(message, "tribal masks") or MsgContains(message, "banana staff") then
		-- LunarisOT (P0-D): only on the mask's task
		if player:getStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask) == 3 then
			npcHandler:say("Have you gathered the 5 tribal masks and the 5 banana staves?", npc, creature)
			npcHandler:setTopic(playerId, 6)
		end
		return true
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 5 and player:getStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask) == 1 then
		if player:getItemCount(3002) >= 5 and player:getItemCount(5014) >= 1 then
			player:removeItem(3002, 5)
			player:removeItem(5014, 1)
			player:addOutfitAddon(158, 2)
			player:addOutfitAddon(154, 2)
			player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask, 2)
			player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.MissionStaff, 2)
			player:addAchievement("Way of the Shaman")
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
			npcHandler:say("I am proud of you, my child, excellent work. This staff shall be yours from now on!", npc, creature)
		else
			npcHandler:say("You don't have the necessary items.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 6 and player:getStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask) == 3 then
		if player:getItemCount(3348) >= 5 and player:getItemCount(3403) >= 5 then
			player:removeItem(3348, 5)
			player:removeItem(3403, 5)
			player:addOutfitAddon(158, 1)
			player:addOutfitAddon(154, 1)
			player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask, 4)
			player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.MissionMask, 2)
			player:addAchievement("Way of the Shaman")
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
			npcHandler:say("Well done, my child! I hereby grant you the right to wear a shamanic mask. Do it proudly.", npc, creature)
		else
			npcHandler:say("You don't have the necessary items.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 3 then
		npcHandler:say({
			"The dworcs of Tiquanda like to wear certain tribal masks which I would like to take a look at. Please bring me 5 of these masks. ...",
			"Secondly, the high ape magicians of Banuta use banana staves. I would love to learn more about these staves, so please bring me 5 of them also. ...",
			"If you manage to fulfil this task, I will grant you your own mask. Have you understood everything and are ready for this test?",
		}, npc, creature)
		npcHandler:setTopic(playerId, 4)
		return true
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 4 then
		npcHandler:say({
			"Good! Come back once you have collected 5 tribal masks and 5 banana staves.",
			"I shall grant you a sign of your progress as shaman if you can fulfil my task.",
		}, npc, creature)
		player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask, 3)
		player:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.MissionMask, 1)
		npcHandler:setTopic(playerId, 0)
		return true
	elseif MsgContains(message, "no") and npcHandler:getTopic(playerId) > 2 then
		npcHandler:say("Maybe next time.", npc, creature)
		npcHandler:setTopic(playerId, 0)
	end

	return false
end

local function handleOtherMessages(npcHandler, npc, creature, message, playerId)
	local player = Player(creature)

	if MsgContains(message, "stampor") or MsgContains(message, "mount") then
		if not player:hasMount(11) then
			npcHandler:say("You did bring all the items I requested, child. Good. Shall I travel to the spirit realm and try finding a stampor companion for you?", npc, creature)
			npcHandler:setTopic(playerId, 7)
		else
			npcHandler:say("You already have stampor mount.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "mission") then
		-- LunarisOT (P0-D): his mission on his own storage, in any order with the other town missions, one doll per
		-- question as TibiaWiki's transcript (all five at once before); lib/quests/the_shattered_isles.lua
		local SI = ShatteredIsles
		SI.migrate(player)
		local step = player:getStorageValue(SI.ST.SabrehavenChondur)
		npcHandler:setTopic(playerId, 0)
		if not SI.askingAround(player) then
			return true
		elseif step < SI.CHONDUR.ASKED then
			npcHandler:say("The evil cult has placed a curse on one of the captains here. I need at least five of their pirate voodoo dolls to lift that curse.", npc, creature)
			player:setStorageValue(SI.ST.SabrehavenChondur, SI.CHONDUR.ASKED)
			player:setStorageValue(SI.ST.VoodooDolls, 0)
		elseif step == SI.CHONDUR.ASKED then
			if math.max(player:getStorageValue(SI.ST.VoodooDolls), 0) < SI.DOLLS_NEEDED - 1 then
				npcHandler:say("Did you bring one of the required pirate voodoo dolls?", npc, creature)
			else
				npcHandler:say("Did you bring the last of the required voodoo dolls?", npc, creature)
			end
			npcHandler:setTopic(playerId, 8)
		else
			-- CipSoft's transcript (s2ward, Chondur)
			npcHandler:say("At last the curse was lifted.", npc, creature)
		end
		return true
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 7 then
			if player:removeItem(12312, 50) and player:removeItem(12314, 30) and player:removeItem(12313, 100) then
				npcHandler:say({
					"Ohhhhh Mmmmmmmmmmmm Ammmmmgggggggaaaaaaa ...",
					"Aaaaaaaaaahhmmmm Mmmaaaaaaaaaa Kaaaaaamaaaa ...",
					"Brrt! I think it worked! It's a male stampor. I linked this spirit to yours. You can probably already summon him to you ...",
					"So, since we are done here... I need to prepare another ritual, so please let me work, child.",
				}, npc, creature)
				player:addMount(11)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
			else
				npcHandler:say("Sorry you don't have the necessary items.", npc, creature)
			end
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 8 then
			npcHandler:setTopic(playerId, 0)
			local SI = ShatteredIsles
			if player:getStorageValue(SI.ST.SabrehavenChondur) == SI.CHONDUR.ASKED then
				if player:removeItem(5810, 1) then
					local dolls = math.max(player:getStorageValue(SI.ST.VoodooDolls), 0) + 1
					player:setStorageValue(SI.ST.VoodooDolls, dolls)
					if dolls >= SI.DOLLS_NEEDED then
						npcHandler:say("Finally I can put an end to that curse. I thank you so much.", npc, creature)
						player:setStorageValue(SI.ST.SabrehavenChondur, SI.CHONDUR.DONE)
						SI.townMissionFinished(player)
					else
						npcHandler:say("Now I can weaken that curse a bit. Thank you.", npc, creature)
					end
				else
					npcHandler:say("You don't have it...", npc, creature)
				end
			end
			return true
		elseif npcHandler:getTopic(playerId) == 9 then
			npcHandler:say("This is really not advisable. Behind this barrier, strong forces are raging violently. Are you sure that you want to go there?", npc, creature)
			npcHandler:setTopic(playerId, 10)
			return true
		elseif npcHandler:getTopic(playerId) == 10 then
			-- LunarisOT (P0-D): the counterspell starts here, at the last "yes" (its first question set it to 0, and no
			-- answer read 0 again: after a "no" or a goodbye the counterspell could never be asked for); TibiaWiki's lines
			npcHandler:setTopic(playerId, 0)
			if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) <= 0 then
				npcHandler:say({
					"I guess I cannot stop you then. Since you told me about my apprentice, it is my turn to help you. I will perform a ritual for you, but I need a few ingredients. ...",
					"Bring me one fresh dead chicken, one fresh dead rat and one fresh dead black sheep, in that order. Summoned ones will do as well as natural ones.",
				}, npc, creature)
				player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell, 1)
			end
			return true
		elseif npcHandler:getTopic(playerId) >= 11 and npcHandler:getTopic(playerId) <= 13 then
			-- one corpse per question, each step only once (the question stayed open: another "yes" took another corpse)
			local step = npcHandler:getTopic(playerId) - 10
			local CORPSES = {
				{ id = 4330, text = "Very good! <mumblemumble> 'Your soul shall be protected!' Now, I need a fresh dead rat." },
				{ id = 3994, text = "Very good! <chants and dances> 'You shall face black magic without fear!' Now, I need a fresh dead black sheep." },
				{ id = 4095, text = "Very good! <stomps staff on ground> 'EVIL POWERS SHALL NOT KEEP YOU ANYMORE! SO BE IT!'" },
			}
			npcHandler:setTopic(playerId, 0)
			if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) == step then
				if player:removeItem(CORPSES[step].id, 1) then
					player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell, step + 1)
					npcHandler:say(CORPSES[step].text, npc, creature)
				else
					npcHandler:say("You don't have the necessary items.", npc, creature)
				end
			end
			return true
		elseif npcHandler:getTopic(playerId) == 14 then
			-- the blessing (TibiaWiki, The Blessed Stake Quest/Spoiler)
			npcHandler:setTopic(playerId, 0)
			if player:getItemCount(5941) == 0 then
				npcHandler:say("You don't have a wooden stake.", npc, creature)
				return true
			end
			player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheBlessedStakeWaitTime, os.time() + 7 * 86400)
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			player:removeItem(5941, 1)
			player:addItem(5942, 1)
			npcHandler:say("<mumbles> Sha Kesh Mar!", npc, creature)
			return true
		end
	elseif MsgContains(message, "stake") then
		if player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheBlessedStake) == 11 then
			npcHandler:say("Ten prayers for a blessed stake? Don't tell me they made you travel whole Tibia for it! Listen, child, if you bring me a wooden stake, I'll bless it for you. <chuckles>", npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheBlessedStake, 12)
			player:addAchievement("Blessed!")
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			return true
		elseif player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheBlessedStake) == 12 then
			-- LunarisOT (P0-C1): he asks first and blesses on "yes" (TibiaWiki's transcript; he blessed at once before), and
			-- his week of rest answers the stake itself (TibiaWiki's words, written with their capitals)
			if player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheBlessedStakeWaitTime) >= os.time() then
				npcHandler:say("Sorry, I'm still exhausted from the last ritual. Come back later and try again.", npc, creature)
			else
				npcHandler:say("Would you like to receive a spiritual prayer to bless your stake?", npc, creature)
				npcHandler:setTopic(playerId, 14)
			end
			return true
		end
	elseif MsgContains(message, "counterspell") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.DragahsSpellbook) == -1 then
			npcHandler:say("You should not talk about things you don't know anything about.", npc, creature)
			return true
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) <= 0 then
			-- LunarisOT (P0-D): asks without setting anything (0 here locked it for good after a "no"; 0 is still read
			-- as not started, for those already caught)
			npcHandler:say("You mean, you are interested in a counterspell to cross the energy barrier on Goroma?", npc, creature)
			npcHandler:setTopic(playerId, 9)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) == 1 then
			npcHandler:say("Did you bring the fresh dead chicken?", npc, creature)
			npcHandler:setTopic(playerId, 11)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) == 2 then
			npcHandler:say("Did you bring the fresh dead rat?", npc, creature)
			npcHandler:setTopic(playerId, 12)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) == 3 then
			npcHandler:say("Did you bring the fresh dead black sheep?", npc, creature)
			npcHandler:setTopic(playerId, 13)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.TheCounterspell) == 4 then
			npcHandler:say("Hm. I don't think you need another one of my counterspells to cross the barrier on Goroma.", npc, creature)
			return true
		end
	elseif MsgContains(message, "spellbook") then
		if player:getItemCount(6120) > 0 then
			npcHandler:say("Ah, thank you very much! I will honour his memory.", npc, creature)
			player:removeItem(6120, 1)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.DragahsSpellbook, 1)
			return true
		else
			npcHandler:say("You don't have the necessary items.", npc, creature)
			return true
		end
	elseif MsgContains(message, "energy field") then
		npcHandler:say("Ah, the energy barrier set up by the cult is maintained by lousy magic, but is still effective. Without a proper counterspell you won't be able to pass it.", npc, creature)
		return true
	end

	return false
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if handleAddonMessages(npcHandler, npc, creature, message, playerId) then
		return true
	end

	if handleOtherMessages(npcHandler, npc, creature, message, playerId) then
		return true
	end

	return false
end

-- LunarisOT (P0-D): his greeting as TibiaWiki's and CipSoft's transcripts
npcHandler:setMessage(MESSAGE_GREET, "Be greeted, child. What do you want in an old shaman's hut?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/shattered_isles.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/.../Chondur.txt; copy in deploy/n3/src/shattered_isles): the plain topics (P0-D); the quest's words stay in the NPC's quest code (lib/quests/the_shattered_isles.lua)
-- highlights of ours (D108, for the owner to confirm): dark power, disaster, isles, magic, spirits
keywordHandler:addKeyword({ "magic currents", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm, well one could call it like this I guess. Magic is strong on these {isles}. Too strong for many to handle it safely." })
keywordHandler:addKeyword({ "civilisations", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The {spirits} tell about two powerful races that once called this area their home. They annihilated themselves in a war." })
keywordHandler:addKeyword({ "plantations", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "In the past the plantations were in possession of free people who enjoyed their work. The workers were singing about the joy of live. Nowadays, their songs have turned melancholic." })
keywordHandler:addKeyword({ "disarranged", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm, well one could call it like this I guess. {Magic} is strong on these {isles}. Too strong for many to handle it safely." })
keywordHandler:addKeyword({ "wyrmslicer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Great anger leads to great danger. In his pride he is too blind to see the obvious truth. That makes him a dangerous man." })
keywordHandler:addKeyword({ "dark power", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "In the shadow of the depth, a strange and enigmatic race evolved. Using {magic} to the darkest purposes. ...", "What they lacked in understanding magic like the dwellers, they made up for in number and destructive determination." } })
keywordHandler:addKeyword({ "ancestors", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The ancestors still have contact to the world of those alive. If you know how to talk to them, they can be wise guides and powerful friends." })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The man is a captive of his orders and papers. He lacks to see the true world of spirituality." })
keywordHandler:addKeyword({ "loveless", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sense no evil in this man. Actually I sense nothing in him. This man is hollow and has more of a machine than of a person." })
keywordHandler:addKeyword({ "theodore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sense no evil in this man. Actually I sense nothing in him. This man is hollow and has more of a machine than of a person." })
keywordHandler:addKeyword({ "disaster", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, the ancestors hint that there has been some disaster in the past that {disarranged} the magic of the isles and destroyed whole {civilisations}." })
keywordHandler:addKeyword({ "striker", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is a venturous man with honour and ideals." })
keywordHandler:addKeyword({ "secrets", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The {spirits} speak about a great battle on these {isles}. Cause for the conflict was the strong {magic} here. ...", "The peaceful dwellers, that used to live here in a magical paradise created by themselves, were attacked by a {dark power} from the depths of the ocean. ...", "The war destroyed both races and changed the flow of magic {forever}." } })
keywordHandler:addKeyword({ "forever", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, the ancestors hint that there has been some disaster in the past that {disarranged} the magic of the isles and destroyed whole {civilisations}." })
keywordHandler:addKeyword({ "spirits", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Spirits are all around us and on these {isles} they are especially strong and numerous." })
keywordHandler:addKeyword({ "mermaid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The mermaids are a possible offspring of one of the magical creatures that some ancient race once created here. ...", "They are vain and self-centred. Their {magic} is powerful and almost impossible to reverse once it is cast on some human. ...", "The only good thing is they quickly lose interest into their victims if something of slightly more interest comes up. ...", "If you are ever in trouble with a mermaid, look for a distraction." } })
keywordHandler:addKeyword({ "shaman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I was chosen by the {spirits} of the {ancestors} to serve the people as healer and spiritual leader." })
keywordHandler:addKeyword({ "goroma", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "One of the Forbidden Islands. No sane captain will agree to bring you there." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "You have to understand that there are two groups of people that are called pirates. One consists of evil thieves and murderers for whom the word pirate actually stands for. ...", "The others are resistance fighters for whom old ideals are hold true and that are the assertors of the native people." } })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The tradesmen of Venore are tainted with greed. They have so little spirituality that their souls must be starving." })
keywordHandler:addKeyword({ "ghosts", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Spirits are all around us and on these {isles} they are especially strong and numerous." })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This race rose from slavery to a shadow of their former masters. The {dark power} that once ruled the ocean here was annihilated by some {disaster} and the quara used to be one of their serving races." })
keywordHandler:addKeyword({ "sugar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The sugar belongs to the native people of the {isles}, not to greedy trade barons or oppressors." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The people see the Thaian occupation like a crippling disease that befalls our isles. Some try to live with it, others are looking for a {cure}." })
keywordHandler:addKeyword({ "isles", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "These isles are a place of strong but secret {magic}. This magic is strong enough to devour the souls of the weak." })
keywordHandler:addKeyword({ "magic", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Magic here is like a powerful and wild beast. You need all your strength to master it. If you fail, your punishment will be swift and hard. {Voodoo} gives me the power and wisdom necessary to handle those energies." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The cult is a mockery of true voodoo. They play with powers they don't even rudimentarily understand and some dark and sinister power is working behind the curtains. Some evil puppet master is misusing them for plans unknown to me." })
keywordHandler:addKeyword({ "cure", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It's my part to cure the body and the spirit. Only the people can cure the land they inhabit." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The king is far away. Our myth are closer to us than any king in faraway {Thais} could ever be." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I was chosen by the {spirits} of the {ancestors} to serve the people as healer and spiritual leader." })
keywordHandler:addKeyword({ "rum", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The rum is the only thing left to give some comfort to the most desperate. And there are many of them these days." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "black skull", clientId = 9056, sell = 4000 },
	{ itemName = "blood goblet", clientId = 8531, sell = 10000 },
	{ itemName = "blood herb", clientId = 3734, sell = 500 },
	{ itemName = "enigmatic voodoo skull", clientId = 5669, sell = 4000 },
	{ itemName = "mysterious voodoo skull", clientId = 5668, sell = 4000 },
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
