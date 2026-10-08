local internalNpcName = "Ambassador Of Rathleton"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 19/53/61/3, addons 0)
npcConfig.outfit = {
	lookType = 472,
	lookHead = 19,
	lookBody = 53,
	lookLegs = 42,
	lookFeet = 2,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "What a beautiful palace. The Kilmareshians are highly skilful architects." },
	{ text = "The new treaty of amity and commerce with Kilmaresh is of utmost importance." },
	{ text = "The pending freight from the saffron coasts is overdue." },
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

-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath (lib/quests/kilmaresh_fafnar.lua): the Ring of Secret Thoughts as a
-- present. His lines are CipSoft's (KilmareshLines.ambassador: TibiaWiki BR's transcript, and CipSoft's own recorded after
-- the present, "ring / present"); OTServBR's other two answers were its own and are gone.
local F = Kilmaresh.Fafnar
local LINES = KilmareshLines.ambassador

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "present") or MsgContains(message, "ring") then
		local recovering = player:getStorageValue(F.S.Recovering)
		if recovering == 2 and player:getItemCount(F.ITEM.RING) > 0 then
			if player:removeItem(F.ITEM.RING, 1) then
				player:setStorageValue(F.S.Recovering, 3)
				F.logUpdated(player)
				npcHandler:say(LINES.present, npc, creature)
			end
		elseif recovering >= 3 then
			npcHandler:say(LINES.thanks, npc, creature)
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET, LINES.greet)
npcHandler:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")

npcHandler:setCallback(CALLBACK_SET_INTERACTION, onAddFocus)
npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
