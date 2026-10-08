-- LunarisOT (P0-F, 2026-10-08): The Revenge of the Ogres, floor 8 (lib/quests/kilmaresh.lua, Kilmaresh.Ogres):
-- the wooden cage key in the box beside the fire pit (TibiaWiki BR's picture: "You have found a wooden cage key."), and
-- the key on the cage gate, which opens it for good and is used up (TibiaWiki: "you'll gain permanent access but the
-- key will be destroyed"). OTServBR's version needed Alyxo's storage and its unique id was on no map item; the box's id
-- is set by startup/tables/item.lua now, the gate is a quest door keyed to Ogres.CageGate (door_quest.lua).
local O = Kilmaresh.Ogres

local keyBox = Action()

function keyBox.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(O.S.CageGate) >= 1 or player:getItemCount(O.CAGE_KEY) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The box is empty.")
		return true
	end
	local key = Game.createItem(O.CAGE_KEY, 1)
	local ret = key and player:addItemEx(key, false) or RETURNVALUE_NOTPOSSIBLE
	if ret ~= RETURNVALUE_NOERROR then
		player:sendCancelMessage(ret)
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a wooden cage key.")
	return true
end

keyBox:uid(O.KEY_BOX_UID)
keyBox:register()

local cageKey = Action()

function cageKey.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- a plain Use passes a table without methods (lesson L48)
	if type(target) ~= "userdata" or not target:isItem() or target:getId() ~= 5287 or target:getPosition() ~= O.CAGE_GATE then
		return false
	end
	if player:getStorageValue(O.S.CageGate) < 1 then
		player:setStorageValue(O.S.CageGate, 1)
		item:remove(1)
	end
	target:transform(5288)
	O.CAGE_GATE:sendSingleSoundEffect(SOUND_EFFECT_TYPE_ACTION_OPEN_DOOR)
	-- the engine can refuse the teleport (its rate limit): then the gate closes again (only a player stepping off an open
	-- quest door closes it)
	if not player:teleportTo(toPosition, true) then
		local opened = Tile(O.CAGE_GATE) and Tile(O.CAGE_GATE):getItemById(5288)
		if opened then
			opened:transform(5287)
		end
	end
	return true
end

cageKey:id(O.CAGE_KEY)
cageKey:register()
