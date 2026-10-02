local internalNpcName = "Vasko"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- a boar man, as on TibiaWiki's picture of Vasko
npcConfig.outfit = {
	lookType = 1603,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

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

-- LunarisOT (2026-10-01): The Cradle of Monsters, mission 1 "Access to the Laboratory" (TibiaWiki's transcript): ask
-- Vasko for a mission, bring him the meat of ten bugs and a mushroom pie and say "mission" again: he opens the door
-- south of him (Access.Laboratory, startup/tables/door_quest.lua). Owner 2026-10-01: only this door; the deeper
-- floors stay closed until the quest's later missions exist. No line is known for "mission" after that.
local BUG_MEAT, MUSHROOM_PIE = 24382, 16103
local questLine = Storage.Quest.U13_10.CradleOfMonsters.QuestLine
local laboratory = Storage.Quest.U13_10.CradleOfMonsters.Access.Laboratory

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "mission") and player:getStorageValue(laboratory) < 1 then
		if player:getStorageValue(questLine) >= 1 and player:getItemCount(BUG_MEAT) >= 10 and player:getItemCount(MUSHROOM_PIE) >= 1 then
			player:removeItem(BUG_MEAT, 10)
			player:removeItem(MUSHROOM_PIE, 1)
			player:setStorageValue(laboratory, 1)
			player:setStorageValue(questLine, 2)
			npcHandler:say("Mmmm, smells delicious! Thank you! You can pass now - and I can eat now.", npc, creature)
		else
			if player:getStorageValue(questLine) < 1 then
				player:setStorageValue(questLine, 1)
			end
			npcHandler:say({
				"Doctor told me not to open the door for anyone. But doesn't give me enough food. Wants me to work for him but lets me starve. Not funny. You know what? Bring me some food and I will open the door for you. ...",
				"Bugs ... so tasty but I ate all of them down here. And mushrooms. They are most delicious when spiced and cooked. Mushroom pie! That's it. I want the meat of ten bugs and a mushroom pie.",
			}, npc, creature)
		end
		return true
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Hello, small one.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
