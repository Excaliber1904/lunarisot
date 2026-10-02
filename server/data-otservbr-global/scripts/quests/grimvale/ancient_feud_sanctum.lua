-- LunarisOT (2026-10-02): An Ancient Feud in the lower Lion Sanctum (data-otservbr-global/lib/quests/ancient_feud.lua,
-- deploy/LION-SANCTUM-DESIGN.md): the statue and the two mosaics to and from Heliodor's closed room.

-- The statue (a lion warrior: TibiaWiki's "Slightly Feline Statue"). First use: prove yourself (the boss room's door
-- opens for the player); with the four beasts' items: they vanish and the mosaic next to it leads to Heliodor
-- (TibiaWiki; the messages are ours, D-AF2; the four together, D-AF6).
local statue = Action()

function statue.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local AF = AncientFeud
	local stage = AF.stage(player)
	if stage == AF.STAGE.RING then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.STATUE_PROVE)
		player:setStorageValue(AF.STORAGE.BossDoor, 1)
		AF.setStage(player, AF.STAGE.STATUE)
	elseif stage == AF.STAGE.STATUE then
		for _, id in ipairs(AF.BOSS_ITEM_LIST) do
			if player:getItemCount(id) < 1 then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.STATUE_PROVE)
				return true
			end
		end
		for _, id in ipairs(AF.BOSS_ITEM_LIST) do
			player:removeItem(id, 1)
		end
		item:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.STATUE_ITEMS)
		AF.setStage(player, AF.STAGE.AUDIENCE)
	elseif stage == AF.STAGE.AUDIENCE then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.STATUE_ITEMS)
	else
		return false
	end
	return true
end

statue:position(AncientFeud.POS.statue)
statue:register()

-- The mosaic next to the statue takes a player whom the statue accepted (and anyone who finished the quest) into
-- Heliodor's closed room; the mosaic in his room takes anyone back. Moved on the next dispatcher cycle: a player can
-- also arrive on a mosaic by teleport, and the engine refuses a teleport started while another is processed.
local function movePlayer(player, destination)
	local playerId = player:getId()
	addEvent(function()
		local target = Player(playerId)
		if target and target:teleportTo(destination) then
			destination:sendMagicEffect(CONST_ME_TELEPORT)
		end
	end, 0)
end

local toHeliodor = MoveEvent()

function toHeliodor.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player and AncientFeud.stage(player) >= AncientFeud.STAGE.AUDIENCE then
		position:sendMagicEffect(CONST_ME_TELEPORT)
		movePlayer(player, AncientFeud.POS.heliodorRoom)
	end
	return true
end

toHeliodor:type("stepin")
for x = 33120, 33121 do
	for y = 32310, 32311 do
		toHeliodor:position(Position(x, y, 12))
	end
end
toHeliodor:register()

local fromHeliodor = MoveEvent()

function fromHeliodor.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		position:sendMagicEffect(CONST_ME_TELEPORT)
		movePlayer(player, AncientFeud.POS.statueRoom)
	end
	return true
end

fromHeliodor:type("stepin")
for x = 33129, 33130 do
	for y = 32320, 32321 do
		fromHeliodor:position(Position(x, y, 12))
	end
end
fromHeliodor:register()
