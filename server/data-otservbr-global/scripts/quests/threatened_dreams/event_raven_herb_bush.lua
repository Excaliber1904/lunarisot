local config = {
	bushId = 25783,
	createItem = LIGHT_STATE_NIGHT,
	removeItem = LIGHT_STATE_SUNRISE,
	pos = Position(33497, 32196, 7),
	herbId = 5953,
	herbWeight = 1,
	storage = Storage.Quest.U11_40.ThreatenedDreams.Mission03.RavenHerbTimer,
}

local createRavenHerb = GlobalEvent("createRavenHerb")

function createRavenHerb.onPeriodChange(period, light)
	local pos = config.pos
	if config.createItem == period then
		local createItem = Game.createItem(config.bushId, 1, pos)
		if createItem then
			pos:sendMagicEffect(CONST_ME_BIGPLANTS)
		end
	elseif config.removeItem == period then
		local target = Tile(pos):getItemById(config.bushId)
		if target then
			pos:removeItem(config.bushId, CONST_ME_BIGPLANTS)
		end
	end
	return true
end

createRavenHerb:register()

local ravenHerb = Action()

function ravenHerb.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- TibiaOT (P0-E): the shared chest messages (QuestChest); the wait is answered before the weight
	if player:getStorageValue(config.storage) > os.time() then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The raven herb cannot be collected right now.")
		return true
	end

	local what = QuestChest.describe(config.herbId)
	if not QuestChest.canTake(player, what, config.herbWeight) then
		return true
	end

	QuestChest.found(player, what)
	player:setStorageValue(config.storage, os.time() + 30 * 60) -- 30 minutes (it added milliseconds to seconds: about 20.8 days)
	player:addItem(config.herbId, 1)
	return true
end

ravenHerb:id(25783)
ravenHerb:register()
