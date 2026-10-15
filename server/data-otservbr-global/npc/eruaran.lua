local internalNpcName = "Eruaran"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 63,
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

-- LunarisOT (P0-G): his idle lines (CipSoft's transcript)
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Transformations! Bring your bad dreams." },
	{ text = "Bring your essences." },
	{ text = "Sacrifice your efforts." },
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

-- LunarisOT (P0-G): Eruaran as CipSoft's transcript has him (deploy/n3/src/roshamuul/Eruaran.txt; truth sheets
-- deploy/quests/truth/roshamuul-quest.md, dream-warden-outfits.md): the Umbral creation (lib/quests/roshamuul.lua,
-- RS.umbralStep) and the Dream Warden outfit (RS.dreamWardenBase, RS.dreamWardenAddon; P0-G2: the base outfit and its
-- refusal as CipSoft's, "You already have the dream warden outfit" ours); his plain topics are the N3 block below
-- (deploy/n3/roshamuul_eruaran.json). Ours: the katar in his lists (it came with the monks, after the recording), the
-- results of a step (OTServBR's words, what a failure took added), the forge's refusal, the claw before the mask and the
-- addon a player has already (OTServBR's line, without its "son"). OTServBR's script had "a or b and c" (L16: "blade"
-- and "axe" answered at any time), 70, 55 and 45% against TibiaWiki's measured 63, 39 and 8%, no forge check, a failed
-- creation that took the dream matter and kept the clusters (the other way round), and kept the mask's flag on the
-- Percht sleigh's storage (30043).
local TOPIC = { KIND = 1, HAND = 2, CONFIRM = 3, OUTFIT = 4, ADDON = 5 }
local LIST = "{swords}, {axes}, {clubs}, {bows}, {crossbows}, {spellbooks} and {katars}"
local FORGE = "But please know that this is possible only for unfused equipment that has not been treated at the Exaltation Forge."
-- a weapon word: its group (asked one or two handed) or its kind (RS.UMBRAL's key)
local GROUPS = {
	sword = { "blade", "slayer" },
	swords = { "blade", "slayer" },
	axes = { "axe", "chopper" },
	club = { "mace", "hammer" },
	clubs = { "mace", "hammer" },
}
local KINDS = { "blade", "slayer", "axe", "chopper", "mace", "hammer", "bow", "crossbow", "spellbook", "katar", "bows", "crossbows", "spellbooks", "katars" }
local talks = {} -- player id -> { step = "create"|"improve"|"transform", group = {...}, kind = "..." }; emptied when the talk ends

local function piece(step, kind)
	return (step == "create" or step == "improve") and "crude umbral " .. kind or "umbral " .. kind
end

local function ask(npc, creature, talk)
	if talk.step == "create" then
		npcHandler:say("Do you want to spend your dream matter with those 20 clusters of solace and give it a shot. {Yes} or {no}?", npc, creature)
	else
		npcHandler:say("Do you want to spend your " .. piece(talk.step, talk.kind) .. " with those " .. Roshamuul.UMBRAL_CLUSTERS[talk.step] .. " clusters of solace and give it a shot. {Yes} or {no}?", npc, creature)
	end
	npcHandler:setTopic(creature:getId(), TOPIC.CONFIRM)
end

local RESULT = {
	materials = "Ah, it looks like you forgot to bring enough materials!",
	fused = "I can only shape what the Exaltation Forge has not touched. Bring me an unfused piece.",
	room = "You would not be able to carry it. Make some room first.",
	failed = "Oh no! The process failed. The clusters of solace dissolved into the realm of dreams, but your dream matter is still whole.",
	["lost-piece"] = "Oh no! The process failed. Your crude umbral %s shattered.",
	["lost-clusters"] = "Oh no! The process failed. The clusters of solace dissolved, but your crude umbral %s is still whole.",
	["lost-umbral"] = "Oh no! The process failed. Your umbral %s shattered.",
	downgraded = "Oh no! The process failed. Your umbral %s fell back to a crude one, and half of the clusters of solace dissolved.",
}

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player or not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId)
	local talk = talks[playerId]

	if MsgContains(message, "create") then
		talks[playerId] = { step = "create" }
		npcHandler:say("Know this: the creation is an unsecure and dubious procedure. You can try to obtain " .. LIST .. ".", npc, creature)
		npcHandler:setTopic(playerId, TOPIC.KIND)
	elseif MsgContains(message, "improve") then
		talks[playerId] = { step = "improve" }
		npcHandler:say({
			"The raw object is nothing but a pale shadow of its potential. As unsafe and unpredictable the improvement is, it might boot the powers of your item immensely. You can try to improve " .. LIST .. ". ...",
			FORGE,
		}, npc, creature)
		npcHandler:setTopic(playerId, TOPIC.KIND)
	elseif MsgContains(message, "transform") then
		talks[playerId] = { step = "transform" }
		npcHandler:say({
			"From time to time fate smiles upon those who take great risks and have strong dreams! If you have the {ingredients}, we can try to give the ultimate refinement to " .. LIST .. ". ...",
			FORGE,
		}, npc, creature)
		npcHandler:setTopic(playerId, TOPIC.KIND)
	elseif MsgContains(message, "outfit") then
		npcHandler:say({
			"For your noble deeds, I can offer you to make some of your dreams come true. I sense the potential of an unique outfit in your mind. You can make it real! ...",
			"Are you interested?",
		}, npc, creature)
		npcHandler:setTopic(playerId, TOPIC.OUTFIT)
	elseif topic == TOPIC.KIND and talk then
		-- "axe" is the axes' group when creating (the transcript: "sword / axe / club" -> "One handed or two handed?"),
		-- the crude umbral axe itself when improving or transforming
		local group
		if talk.step == "create" and MsgContains(message, "axe") then
			group = GROUPS.axes
		end
		for word, kinds in pairs(GROUPS) do
			if not group and MsgContains(message, word) then
				group = kinds
			end
		end
		if group then
			talk.group = group
			npcHandler:say("One handed or two handed?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.HAND)
			return true
		end
		for _, word in ipairs(KINDS) do
			if MsgContains(message, word) then
				talk.kind = word:gsub("s$", "")
				ask(npc, creature, talk)
				return true
			end
		end
	elseif topic == TOPIC.HAND and talk and talk.group then
		if MsgContains(message, "one handed") or MsgContains(message, "one") then
			talk.kind = talk.group[1]
			ask(npc, creature, talk)
		elseif MsgContains(message, "two handed") or MsgContains(message, "two") then
			talk.kind = talk.group[2]
			ask(npc, creature, talk)
		end
	elseif topic == TOPIC.CONFIRM and talk and talk.kind then
		if MsgContains(message, "yes") then
			local result, itemId = Roshamuul.umbralStep(player, talk.step, talk.kind)
			if result == "success" then
				local done = { create = "the creation", improve = "the improvement", transform = "the transforming" }
				npcHandler:say("Your dreams are strong, " .. done[talk.step] .. " was successful. Take your " .. ItemType(itemId):getName() .. ".", npc, creature)
			else
				npcHandler:say(string.format(RESULT[result], talk.kind), npc, creature)
			end
			talks[playerId] = nil
			npcHandler:setTopic(playerId, 0)
		elseif MsgContains(message, "no") then
			npcHandler:say("No? Really? So be it.", npc, creature)
			talks[playerId] = nil
			npcHandler:setTopic(playerId, 0)
		end
	elseif topic == TOPIC.OUTFIT then
		if MsgContains(message, "yes") then
			npcHandler:say("The dream warden outfit! Let's see if you are worthy. Tell me: {base}, {claw} or {mask}?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.ADDON)
		elseif MsgContains(message, "no") then
			npcHandler:say("Go sleeping!", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif topic == TOPIC.ADDON then
		-- the base outfit after four Upper Roshamuul missions (P0-G2: RS.dreamWardenBase), with the addons he kept
		if MsgContains(message, "base") then
			local result = Roshamuul.dreamWardenBase(player)
			if result == "given" then
				npcHandler:say("Receive the base outfit, " .. player:getName() .. ".", npc, creature)
			elseif result == "have" then
				npcHandler:say("You already have the dream warden outfit, " .. player:getName() .. ".", npc, creature)
			else
				npcHandler:say("In order to get the dream warden outfit, you have to prove yourself worthy, " .. player:getName() .. ".", npc, creature)
			end
		elseif MsgContains(message, "mask") or MsgContains(message, "claw") then
			local mask = MsgContains(message, "mask")
			local result = Roshamuul.dreamWardenAddon(player, mask and 1 or 2)
			if result == "kept" or result == "given" then
				npcHandler:say("Receive the " .. (mask and "mask" or "claw") .. ", " .. player:getName() .. ".", npc, creature)
			elseif result == "no-item" then
				npcHandler:say("You have to find a dream warden " .. (mask and "mask" or "claw") .. " in order to wear it!", npc, creature)
			elseif result == "need-mask" then
				npcHandler:say("The claw comes after the mask. Bring me a dream warden {mask} first.", npc, creature)
			else
				npcHandler:say("It seems you already have this addon. Don't you try to mock me!", npc, creature)
			end
		end
	end
	return true
end

-- the talk's choices forgotten when it ends (bye, walking away, logging out)
local function onReleaseFocus(npc, creature)
	talks[creature:getId()] = nil
	return true
end

npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- the elvish greeting and farewell (his greeting is CipSoft's, below; his elvish farewell answers as the other elves')
keywordHandler:addGreetKeyword({ "ashari" }, { npcHandler = npcHandler, text = "Ashari |PLAYERNAME|, so we meet {again}! What brings you here this time, general {information}, {transform}, {improve}, {create}, {outfit} or {talk}?" })
keywordHandler:addFarewellKeyword({ "asha thrazi" }, { npcHandler = npcHandler, text = "Asha Thrazi, |PLAYERNAME|." })
npcHandler:setMessage(MESSAGE_WALKAWAY, "Asha Thrazi, |PLAYERNAME|! Now where was I ... ah, yes.")
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/roshamuul_eruaran.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Roshamuul/Eruaran.txt; copy in deploy/n3/src/roshamuul): his plain topics (P0-G); the Umbral creation and the Dream Warden addons are his quest code
-- highlights of ours (D108, for the owner to confirm): again, amazing, apparatus, city, clusters of solace, create, demon, demons, doing, dream matter, dreamcatcher, dreams, frightening, humans, improve, information, outfit, phenomenon, place, process, shape, stuff, talk, transform
keywordHandler:addKeyword({ "clusters of solace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Clusters of solace are full of raw options, but they are powerless on their own. Combined with true potential, they can be used to {create} something powerful, or refine it even more by giving the idea of the item more reality." })
keywordHandler:addKeyword({ "cluster of solace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Clusters of solace are full of raw options, but they are powerless on their own. Combined with true potential, they can be used to {create} something powerful, or refine it even more by giving the idea of the item more reality." })
keywordHandler:addKeyword({ "nightmare knights", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We were intrigued by the way they handled their {dreams}. We taught them what we thought would help. Then we walked with them for a while to learn on our own, but we couldn't. ...", "Our ways were too different. In the end, their noble goals fell prey to treachery, as far as I know." } })
keywordHandler:addKeyword({ "nightmare knight", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We were intrigued by the way they handled their {dreams}. We taught them what we thought would help. Then we walked with them for a while to learn on our own, but we couldn't. ...", "Our ways were too different. In the end, their noble goals fell prey to treachery, as far as I know." } })
keywordHandler:addKeyword({ "ruthless seven", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I heard about them in some {dreams}. Gladly they can't and never will be able to enter the realm of dreams. ...", "Only a few {demons} with a special affinity are able to truly enter the dream realms, others can only send you vague nightmares at best ...", "Even the nightmares of their enemies did not give the Seven enough foothold to enter the dreams, and as far as I can tell they never even bothered ...", "It's almost as if they were afraid of dreams for some strange reason." } })
keywordHandler:addKeyword({ "dream matter", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "True dream matter is something like an idea in the {process} of becoming solid. It's quite rare, and many creatures covet it, because even possessing it gives them some sort of comfort. ...", "So it's likely that you will have to fight for it. But dream matter is so much unformed power that it might be worth it. Combined with {clusters of solace}, the idea gets substance and form." } })
keywordHandler:addKeyword({ "dreamcatcher", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I have no better word for this {apparatus}. It's not even exactly of this world. What we see is only its representation in our minds. Even you and I see something different when we look at it, but we both see at least some kind of machine. ...", "Other creatures again might see totally different things. Its original purpose is hard to tell. By its very nature, its mere existence is like a connection between the world of {dreams} and this one. But it's far more than that. ...", "It's obviously also a {dream matter} dispenser and dream shaper. I assume in the past it was used to alter the {shape} of the {city} at the leisure of its creators. It was most certainly used to {create} items of craftsmanship only limited by imagination. ...", "It is both impressive and {frightening} that one single race accomplished so much. Yet with all possibility in this design, I feel something is... lacking. I can't put my finger on it yet, but everything we see here seems to be flawed in a strange way. ...", "I can't yet tell the nature of this flaw, but I'm sure that it set some severe limitation to the power of the creatures that once lived here. Perhaps when I find out what the flaw is, I might be able to do even more with our findings here." } })
keywordHandler:addKeyword({ "dreamwalking", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Your kind responds in a different way to the art. It's hard to comprehend the human way. It's exclusive to {humans}, it seems. ...", "Other races will most likely respond to the art in an even different way, while others can't grasp it at all." } })
keywordHandler:addKeyword({ "frightening", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Whoever created this {place} was accustomed to handling the substance of {dreams}. No, not only handling it, but mastering it. ...", "But whoever it was, they only meddled with the most disturbing dreams, bordering on madness. Not only that, this place seems to draw those very dreams here somehow. ...", "I can still feel it. The pull... it might be weak compared to what it once must have been, but it's still here, like a magnet of some kind." } })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What once was a dream became true. I acknowledge that at least." })
keywordHandler:addKeyword({ "inquisition", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Oh, they are quite unhappy with my appearance but they seem to accept that I'm of more help than harm by keeping the rampaging {dreams} in that {city} at bay. ...", "What I can do is really limited, but if they ever want to stabilise this area, it will depend on how the dreams here are handled. ...", "If left unchecked, they would warp this {place} to something unrecognisable, now that the hold of that {demon} thing over the {dreamcatcher} has been broken." } })
keywordHandler:addKeyword({ "information", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "So you are here for the creation of a {dream matter} item. I guess you are familiar with the general {process}." })
keywordHandler:addKeyword({ "ingredients", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For the creation we'd need {dream matter} and some {clusters of solace}. For any {process} of refinement we'd also need a lesser version of the item you want to refine, of course." })
keywordHandler:addKeyword({ "phenomenon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This is a {place} unlike any other on this world. There are other places where dream and reality might mix, but this here is unique in a {frightening} way." })
keywordHandler:addKeyword({ "apparatus", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Not only were those who once dwelled here able to seemingly handle {dream matter} with ease, they also created this construct, which works in a way that should not be possible at all. ...", "In truth, it is a potent dream in itself; that is probably why it can interact with dream matter at all. ...", "For now, it only seems to {create} a vortex of some sort in the realm of {dreams}, still dragging dreams here and turning them into... something. But it is so much more. It seems to work like a musical instrument of some sort. ...", "That is, if you create the right 'tune' with it, you can use it to {shape} the dreams it draws upon." } })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That one brings bad {dreams} even to the most brave." })
keywordHandler:addKeyword({ "dreamers", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I can't yet grasp what creatures once dwelled here. I have the vague feeling it's better that way." })
keywordHandler:addKeyword({ "amazing", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "It is one thing to have a certain amount of control over one's {dreams}, it is another thing to {shape} them. ...", "It is incredibly difficult even for the most skilled to manipulate reality through dreams and even more so, to manifest something of a dream in the waking world. ...", "Still, the latter is something that has been done almost casually here everywhere. You can't understand what a {frightening} power that is. Even more so considering this {apparatus} I found here." } })
keywordHandler:addKeyword({ "teshial", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "That's only a word. Words are rough and imprecise. If you'd walk the {dreams} for a while, things would become far more clear because they are lost in obscurity. ...", "I'm a living dream, a rider of nightmares, a wanderer of paradises and hells. I have seen wonders beyond compare. I experienced things an untrained mind could not even grasp. I am what I am." } })
keywordHandler:addKeyword({ "dwarves", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I've walked with them in their {dreams}. A bit single-minded and repetitive in imagination, but if it's what they like and care for, it's good for them and not for me to judge." })
keywordHandler:addKeyword({ "process", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I can refine some of the raw essences like {dream matter} you may find here, together with lesser dream substances like {clusters of solace}, and {shape} them with the help of the {dreamcatcher}. I can try to shape them into several forms of your liking ...", "Yet when shaping the essence, it comes closer to being a dream once more for a short time. It might be that I lose the grasp on that matter, and then everything will dissolve into nothingness and be lost. ...", "If we created a basic version of the object you desired, we could use more material to refine it even further, making it stronger by making it more real and defining it more. ...", "This, though, comes with an extreme risk since the dream matter of the item is very likely to shatter. ...", "Even this stronger item can be further refined, at an even greater risk. I'm not even sure I can do it at all without harm to myself, but I will still do it." } })
keywordHandler:addKeyword({ "solace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Clusters of solace are full of raw options, but they are powerless on their own. Combined with true potential, they can be used to {create} something powerful, or refine it even more by giving the idea of the item more reality." })
keywordHandler:addKeyword({ "dreams", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Don't ask others to explain you dreams. Experience them. Dreams are your friend, your mentor, your private fortress and they could be so much more if you just listened to them." })
keywordHandler:addKeyword({ "dwarfs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I've walked with them in their {dreams}. A bit single-minded and repetitive in imagination, but if it's what they like and care for, it's good for them and not for me to judge." })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Humans have impressively big {dreams}. Yet they are strangely insubstantial, very different to those of other races." })
keywordHandler:addKeyword({ "demons", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Some demons sleep and some demons even dream, but strangely enough they usually walk in another world of {dreams}, entirely separate from that of our own; and the gap between the worlds can only be bridged by brute force. ...", "Something that is accomplished only by a few, special breeds of demons." } })
keywordHandler:addKeyword({ "again", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We met occasionally, in your {dreams}. Never mind, it's rare that such incidents are remembered at all." })
keywordHandler:addKeyword({ "doing", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I came here not by choice but due to circumstance. I was drawn into this {place} by the power of {dreams}. Imagine it like swimming in a lake and suddenly getting into a vortex. ...", "I could still have avoided it, but curiosity did not allow such a {phenomenon} to be ignored." } })
keywordHandler:addKeyword({ "place", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Much of what you can see here is made from the substance of {dreams}. It might look like stone and structures, but in its core it's the {stuff} dreams are made of. It's dreams that became solid and remain that way. ...", "The matter is still subject to change though. I can feel the change, the malleable form of things, but they are stable and not threatened to become the insubstantial {dream matter} that they were once. It is just {amazing}." } })
keywordHandler:addKeyword({ "shape", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I can certainly do some minor transformations of {dream matter}, using the {apparatus}. It still needs some extremely raw dream matter as a basis and a number of {clusters of solace} to refine it. ...", "Still, it would be a very unreliable {process} since I'm not familiar with that apparatus, and also due to its damaged state. Chances are that it will yield nothing and the material only dissipates into the realm of {dreams} again. ...", "If I'm successful, though, I could draw upon the dreams of countless warriors and magicians to shape them into something wonderful." } })
keywordHandler:addKeyword({ "stuff", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "There are many objects completely made of {dreams} and imagination that have become solid. Some of them might be useful for being transformed or refined into something else. Look out for {clusters of solace} or {dream matter}." })
keywordHandler:addKeyword({ "elves", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Maybe I was once an elf, or perhaps that was only a dream. Does it really matter after all? I think not. Dream, reality, human or elf, all of that is of no consequence at all. ...", "We are what we do, we are what we decide. To limit yourself to being an elf or whatever, is to abandon the potential of what you COULD be. - I'm sorry though, I'm not here to preach or teach, and I'm terrible in such things." } })
keywordHandler:addKeyword({ "dwarf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I've walked with them in their {dreams}. A bit single-minded and repetitive in imagination, but if it's what they like and care for, it's good for them and not for me to judge." })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Humans have impressively big {dreams}. Yet they are strangely insubstantial, very different to those of other races." })
keywordHandler:addKeyword({ "demon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Some demons sleep and some demons even dream, but strangely enough they usually walk in another world of {dreams}, entirely separate from that of our own; and the gap between the worlds can only be bridged by brute force. ...", "Something that is accomplished only by a few, special breeds of demons." } })
keywordHandler:addKeyword({ "talk", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "So I take it you are curious what I'm {doing} here." })
keywordHandler:addKeyword({ "city", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That {place} is made of {dreams}, but not of good dreams, that's for sure. Still, dreams are dreams and may be adjusted or even reshaped." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I came here not by choice but due to circumstance. I was drawn into this {place} by the power of {dreams}. Imagine it like swimming in a lake and suddenly getting into a vortex. ...", "I could still have avoided it, but curiosity did not allow such a {phenomenon} to be ignored." } })
keywordHandler:addKeyword({ "elf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Maybe I was once an elf, or perhaps that was only a dream. Does it really matter after all? I think not. Dream, reality, human or elf, all of that is of no consequence at all. ...", "We are what we do, we are what we decide. To limit yourself to being an elf or whatever, is to abandon the potential of what you COULD be. - I'm sorry though, I'm not here to preach or teach, and I'm terrible in such things." } })
npcHandler:setMessage(MESSAGE_GREET, "Ashari |PLAYERNAME|, so we meet {again}! What brings you here this time, general {information}, {transform}, {improve}, {create}, {outfit} or {talk}?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Yes, yes. Goodbye, |PLAYERNAME|.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, false)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
