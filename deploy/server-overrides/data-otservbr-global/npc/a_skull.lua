-- LunarisOT (2026-10-02): a Skull, two of them side by side in the Hyaena Lairs (the 15.11 client's NPC data: 33164 and
-- 33165,32492,11), An Ancient Feud (data-otservbr-global/lib/quests/ancient_feud.lua). Invisible: the skull on the stone
-- column next to them is on the map (D-AF7). It talks only at night, Tibian 18:00 to 06:00 (TibiaWiki), and only
-- the skull a player greeted answers that player. Lines: TibiaWiki's transcript ("undead" in the EN version, which
-- goes on with "leader", D-AF18). "undead" counts for the investigation.
local internalNpcName = "a Skull"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 0

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up, the animated skull pillar 33999 on all 6 frames; was invisible, on bare rubble)
npcConfig.outfit = {
	lookTypeEx = 33999,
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

local UNDEAD = "Listen: The undead of Drefia are working together with the werehyaenas. I overheard a secret conversation between the werehyaena leader and a lich right here!"
local LEADER = "A fierce and cunning hyaena named Rhargu. She lives in her own cave down here."

-- player id -> the skull (creature id) that talks to this player: its neighbour keeps quiet
local talkingTo = {}

npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, msgtype, message)
	if not AncientFeud.isNight() then
		return false
	end
	local playerId = creature:getId()
	local other = talkingTo[playerId] and Npc(talkingTo[playerId])
	if other and other:getId() ~= npc:getId() and other:isInteractingWithPlayer(playerId) then
		return false
	end
	talkingTo[playerId] = npc:getId()
	return true
end)

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	if MsgContains(message, "undead") then
		npcHandler:say(UNDEAD, npc, creature)
		local AF = AncientFeud
		if AF.stage(player) == AF.STAGE.INVESTIGATE and not AF.flag(player, "Skull") then
			AF.setFlag(player, "Skull")
		end
	elseif MsgContains(message, "leader") then
		npcHandler:say(LEADER, npc, creature)
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, traveller!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
