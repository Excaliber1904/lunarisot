local internalNpcName = "The Empress"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up, every frame on the client's own sprites; was 79/0/0/3, addons 3)
npcConfig.outfit = {
	lookType = 1188,
	lookHead = 79,
	lookBody = 19,
	lookLegs = 19,
	lookFeet = 3,
	lookAddons = 3,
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

-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath (lib/quests/kilmaresh_fafnar.lua, truth sheet
-- deploy/quests/truth/kilmaresh-quest.md). Her lines are CipSoft's (KilmareshLines.empress, TibiaWiki BR's transcript).
-- She speaks only to a player Eshaya sent with the proof (the three memory shards, which she takes: TibiaWiki BR) and to
-- one on her favour; "If you talk to her without having been granted an audience, she will kick you out of the palace"
-- (TibiaWiki): before, she said "Greetings." to anyone. The sceptre and the medal go into the bags or her answer waits.
-- Ours, where no source says: her words to the one sent out and the place (the palace's entrance), her question when the
-- audience is granted but the shards are missing (a lost shard can be fetched again: Faloriel still sells the flask), and,
-- while the favour runs, the two sentences of her request that name the statues.
local F = Kilmaresh.Fafnar
local LINES = KilmareshLines.empress
local KICK_OUT = "You have not been granted an audience, mortal being. Leave my palace!"
local NO_PROOF = "Where is the proof of the Ambassador's treason, mortal being?" -- ours: the audience granted, the shards missing
local KICK_DELAY = 1100 -- ms: after her words reach the player (NpcHandler:say sends them after one second)

-- one token per kick-out (lesson L54), from a count that only goes up: a later greeting answered normally voids it, so a
-- pending event never ends a newer talk, and a newer kick-out never takes an older one's token; the entry lives only for
-- the event's 1.1 seconds
local kickTokens, kickCount = {}, 0

-- no talk: her words, then the talk ends (if the greeting set one: since 2026-10-15, playtest chat A's A5, a refused
-- greeting starts none) and the player is moved out of the palace, unless the player has left her sight by then
local function kickOut(npc, player)
	npcHandler:say(KICK_OUT, npc, player)
	local npcId, playerId = npc:getId(), player:getId()
	kickCount = kickCount + 1
	local token = kickCount
	kickTokens[playerId] = token
	addEvent(function()
		if kickTokens[playerId] ~= token then
			return
		end
		kickTokens[playerId] = nil
		local n, p = Npc(npcId), Player(playerId)
		if not n or not p then
			return
		end
		npcHandler:removeInteraction(n, p)
		local at, home = p:getPosition(), n:getPosition()
		if at.z == home.z and at:getDistance(home) <= 7 and p:teleportTo(F.PALACE_DOOR) then
			F.PALACE_DOOR:sendMagicEffect(CONST_ME_TELEPORT)
		end
	end, KICK_DELAY)
	return false
end

-- the reward could not be carried (the engine's reason was sent): no talk now, she answers again at the next greeting
local function noRoom(npc, player)
	local npcId, playerId = npc:getId(), player:getId()
	addEvent(function()
		local n, p = Npc(npcId), Player(playerId)
		if n and p then
			npcHandler:removeInteraction(n, p)
		end
	end, 0)
	return false
end

local function greetCallback(npc, creature)
	local player = Player(creature)
	if not player then
		return false
	end
	local memories, favor = player:getStorageValue(F.S.Memories), player:getStorageValue(F.S.Favor)
	if memories == 5 and favor < 1 then
		kickTokens[player:getId()] = nil
		if not Kilmaresh.hasAll(player, F.ITEM.SHARDS) then
			npcHandler:setMessage(MESSAGE_GREET, NO_PROOF)
			return true
		end
		if not F.grantFavor(player) then
			return noRoom(npc, player)
		end
		npcHandler:setMessage(MESSAGE_GREET, LINES.audience)
		return true
	elseif F.favorOpen(player) then
		kickTokens[player:getId()] = nil
		if not F.allStatues(player) then
			npcHandler:setMessage(MESSAGE_GREET, { LINES.audience[4], LINES.audience[5] })
			return true
		end
		if not F.reward(player) then
			return noRoom(npc, player)
		end
		npcHandler:setMessage(MESSAGE_GREET, LINES.medal)
		return true
	end
	return kickOut(npc, player)
end

npcHandler:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")

npcHandler:setCallback(CALLBACK_SET_INTERACTION, onAddFocus)
npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
npcHandler:setCallback(CALLBACK_GREET, greetCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
