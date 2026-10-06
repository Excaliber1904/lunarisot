-- LunarisOT (2026-10-02): Heliodor, the werelions' king, in his closed room in the lower Lion Sanctum (the 15.11
-- client's place), An Ancient Feud (data-otservbr-global/lib/quests/ancient_feud.lua, deploy/LION-SANCTUM-DESIGN.md).
-- CipSoft's file for him is empty: TibiaWiki's transcripts ("curse"; BR: his greeting "Greetings!"). Once the statue
-- accepted the four beasts' items, "curse" tells him about the pact: the achievement Drama in Darama (TibiaWiki).
local internalNpcName = "Heliodor"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- a werelion with a white mane and a red cape, as on TibiaWiki's picture (D-AF7)
-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 0/0/94/88, addons 3)
npcConfig.outfit = {
	lookType = 1301,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 94,
	lookFeet = 86,
	lookAddons = 3,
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

local STORY = {
	"Alas, this is a very interesting story you are telling me! Thank you, human, for acquainting me! I will consider to pardon Domizian but I have to take my time to think it through. ...",
	"But now, please leave this place. You did us a certain favour but for all that, humans are not welcome here.",
}

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	-- LunarisOT (2026-10-05): on The Almanac of the Dark Orders' stages 7-12 the Almanac answers first
	-- (lib/quests/almanac.lua); An Ancient Feud's "curse" stays for its own steps
	if Almanac and Almanac.onHeliodor(npcHandler, npc, creature, message) then
		return true
	end
	local AF = AncientFeud
	if MsgContains(message, "curse") and AF.stage(player) >= AF.STAGE.AUDIENCE then
		if AF.stage(player) == AF.STAGE.AUDIENCE then
			AF.setStage(player, AF.STAGE.HELIODOR)
			player:addAchievement("Drama in Darama")
		end
		npcHandler:say(STORY, npc, creature)
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
