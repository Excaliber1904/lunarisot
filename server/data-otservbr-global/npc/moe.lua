local internalNpcName = "Moe"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 118,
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

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "The menu of the day sounds delicious!" },
	{ text = "The last visit to the theatre was quite rewarding." },
	{ text = "Such a beautiful and wealthy city - with so many opportunities ..." },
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

-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath, Gifts for Moe (lib/quests/kilmaresh_fafnar.lua): ten sphinx feathers, an
-- hour, the charged Ring of Secret Thoughts. His lines are CipSoft's (KilmareshLines.moe, TibiaWiki BR's transcript); he
-- answers "ring", "thief" (TibiaWiki: "ask if he is a thief") and "help" (TibiaWiki BR). Ours, where no source says:
-- without the feathers and while he waits he repeats a sentence of his own; the ring comes only when it can be carried.
-- (The lyre is Alyxo's mission: its part below is OTServBR's until that mission is repaired.)
local F = Kilmaresh.Fafnar
local LINES = KilmareshLines.moe

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local moe = player:getStorageValue(F.S.Moe)
	if MsgContains(message, "ring") or MsgContains(message, "thief") or MsgContains(message, "help") then
		if moe == 1 or moe == 2 then
			player:setStorageValue(F.S.Moe, 2)
			npcHandler:say(LINES.offer, npc, creature)
		elseif moe == 3 then
			if player:getStorageValue(F.S.MoeTimer) > os.time() then
				npcHandler:say(LINES.feathers[1]:match("(Just be patient.*)$") or LINES.feathers, npc, creature)
			elseif Kilmaresh.give(player, F.ITEM.CHARGED_RING, 1) then
				player:setStorageValue(F.S.Moe, 4)
				npcHandler:say(LINES.ringStolen, npc, creature)
			end
		elseif moe >= 4 and player:getStorageValue(F.S.Memories) <= 5 and player:getItemCount(F.ITEM.CHARGED_RING) == 0 then
			-- ours: the charged ring lost before the Empress's audience (a death in the Ambassador's Mind can take it, and
			-- only it leads there): Moe gets it back again, or the mission could not go on; one ring an hour at most, his
			-- hour as the first time (a ring at every "ring" was an endless supply)
			if player:getStorageValue(F.S.MoeTimer) > os.time() then
				npcHandler:say(LINES.feathers[1]:match("(Just be patient.*)$") or LINES.feathers, npc, creature)
			elseif Kilmaresh.give(player, F.ITEM.CHARGED_RING, 1) then
				player:setStorageValue(F.S.MoeTimer, os.time() + F.MOE_WAIT)
				npcHandler:say(LINES.ringStolen, npc, creature)
			end
		elseif MsgContains(message, "thief") then
			-- CipSoft's transcript: his answer to anyone else
			npcHandler:say(LINES.busy, npc, creature)
		end
		return true
	elseif MsgContains(message, "feathers") then
		if moe == 2 then
			if player:getItemCount(F.ITEM.FEATHER) >= F.FEATHERS and player:removeItem(F.ITEM.FEATHER, F.FEATHERS) then
				player:setStorageValue(F.S.Moe, 3)
				player:setStorageValue(F.S.MoeTimer, os.time() + F.MOE_WAIT)
				npcHandler:say(LINES.feathers, npc, creature)
			else
				npcHandler:say(LINES.offer[1]:match("(If you bring me.*)$") or LINES.offer, npc, creature)
			end
		elseif moe == 3 then
			npcHandler:say(LINES.feathers[1]:match("(Just be patient.*)$") or LINES.feathers, npc, creature)
		end
		return true
	elseif MsgContains(message, "lyre") then
		if player:getStorageValue(Storage.Quest.U12_20.KilmareshQuest.Thirteen.Lyre) == 1 then
			npcHandler:say("I'm upset to accuse myself, the lyre is hidden in a tomb west of Kilmaresh.", npc, creature)
			player:setStorageValue(Storage.Quest.U12_20.KilmareshQuest.Thirteen.Lyre, 2)
		else
			npcHandler:say("You already know about the lyre's location.", npc, creature)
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
