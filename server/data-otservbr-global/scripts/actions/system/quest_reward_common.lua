-- Common chest reward
-- You just need to add a new table in the data/startup/tables/chest.lua file
-- This script will pull everything from there

local AttributeTable = {
	[6013] = {
		text = [[
Hardek *
Bozo *
Sam ****
Oswald
Partos ***
Quentin *
Tark ***
Harsky ***
Stutch *
Ferumbras *
Frodo **
Noodles ****]],
	},
	[6112] = {
		text = [[
... the dream master retreated to the world behind the curtains of awareness, I can't reach him, now that the last hall of dreams is lost to the forces of evil.
I sealed Goshnar's grave so no one can enter the pits without knowing our secret.
I will try to retreat to Knightwatch Tower and wait for a dreamer in possession of the key.
So we can travel on one of the dream paths to a saver place to regroup and to plan a counter-attack.
I fear we have to recruit new members and we have only little time left to train them.
I hope Taciror will not waste our last forces in a futile attack on the Ruthless Seven.
Our order has never truly recovered from the losses in our war against Goshnar and his undead hordes.
Now that our leaders and best warriors have died in the attack on the demonic forces, we don't stand a chance against our enemies.
Our only hope is to gather new forces and to recapture the chamber of dreams.
Of course I know the right method to distract Hugo long enough to get past him.
The dream master is important to teach our recruits in the old ways and in the art of dreamwalking.
We need a leader for our cause and we need him badly. Headless we will fail and fall.
It is already uncertain who took the Nightmare Chronicles out of the pits and I have no idea where they are hidden.
They are fighting about power and influence but unity is the key to success. Our whole order is centred about unity.
All our rituals and procedures rooted on unity and sharing, they can't neglect that.
]],
	},
	[6183] = {
		text = [[
Looks like the fox is out!
More luck next time!
Signed:
the horned fox
]],
	},
}

local achievementTable = {
	-- [chestUniqueId] = "Achievement name",
	-- Annihilator
	[6085] = "Annihilator",
	[6086] = "Annihilator",
	[6087] = "Annihilator",
	[6088] = "Annihilator",
}

local function playerAddItem(params, item, rewardIndex)
	local player = params.player
	if not QuestChest.canTake(player, params.what, params.weight) then
		return false
	end

	if params.key then
		local itemType = ItemType(params.itemid)
		-- 21392 Is key of Dawnport
		-- Needs independent verification because it cannot be set as "key" in items.xml
		-- Because it generate bug in the item description
		if itemType:isKey() or itemType:getId(21392) then
			-- If is key not in container, uses the "isKey = true" variab
			keyItem = player:addItem(params.itemid, params.count)
			keyItem:setActionId(params.storage)
		end
	else
		addItem = player:addItem(params.itemid, params.count)
		-- If the item is writeable, just put its unique and the text in the "AttributeTable"
		local attribute = AttributeTable[item.uid]
		if attribute then
			addItem:setAttribute(ITEM_ATTRIBUTE_TEXT, attribute.text)
		end
		local achievement = achievementTable[item.uid]
		if achievement then
			player:addAchievement(achievement)
		end
	end

	QuestChest.found(player, params.what)
	if params.useKV then
		player:questKV(params.questName):set("completed", true)
		if params.timer then
			player:questKV(params.questName):set("timer", os.time() + params.time * 3600) -- multiplicação por hora (the key was the literal "params.questName")
		end
	else
		if params.storage == nil then
			logger.warn("Storage key is nil for reward index {}, itemid {}", rewardIndex, params.itemid)
			return false
		end

		if params.time and not params.timer then
			-- a daily chest (e.g. Falcon Bastion): its storage holds when it can be opened again (it was set to 1: looted for good)
			player:setStorageValue(params.storage, os.time() + params.time * 3600)
		else
			player:setStorageValue(params.storage, 1)
			if params.timer then
				player:setStorageValue(params.timer, os.time() + params.time * 3600) -- multiplicação por hora
			end
		end
	end
	return true
end

local function playerAddContainerItem(params, item, rewardIndex)
	local player = params.player

	local reward = params.containerReward
	local itemType = ItemType(params.itemid)
	if itemType:isKey() then
		keyItem = reward:addItem(params.itemid, params.count)
		if params.storage then
			keyItem:setActionId(params.action)
		end
	else
		local rewardItem = reward:addItem(params.itemid, params.count)
		local attribute = AttributeTable[item.uid]
		if attribute and rewardItem then
			rewardItem:setAttribute(ITEM_ATTRIBUTE_TEXT, attribute.text)
		end
	end

	local achievement = achievementTable[item.uid]
	if achievement then
		player:addAchievement(achievement)
	end

	if params.useKV then
		player:questKV(params.questName):set("completed", true)
		if params.timer then
			player:questKV(params.questName):set("timer", os.time() + params.time * 3600) -- multiplicação por hora (the key was the literal "params.questName")
		end
	else
		if params.storage == nil then
			logger.warn("Storage key is nil for reward index {}, itemid {} in container", rewardIndex, params.itemid)
			return false
		end

		if params.time and not params.timer then
			-- a daily chest (e.g. Falcon Bastion): its storage holds when it can be opened again (it was set to 1: looted for good)
			player:setStorageValue(params.storage, os.time() + params.time * 3600)
		else
			player:setStorageValue(params.storage, 1)
			if params.timer then
				player:setStorageValue(params.timer, os.time() + params.time * 3600) -- multiplicação por hora
			end
		end
	end
	return true
end

local questReward = Action()

function questReward.onUse(player, item, fromPosition, itemEx, toPosition)
	local setting = ChestUnique[item.uid]
	if not setting then
		return true
	end

	-- TibiaOT (P0-E): the shared chest messages (QuestChest, data/libs/functions/functions.lua); "empty" is answered
	-- before the weight (a looted chest said "too heavy" to a player without capacity)
	if setting.useKV then
		if player:questKV(setting.questName):get("completed") then
			QuestChest.empty(player, setting.itemId)
			return true
		end
		if setting.timerStorage and player:questKV(setting.questName):get("timer") and player:questKV(setting.questName):get("timer") > os.time() then
			QuestChest.empty(player, setting.itemId)
			return true
		end
	else
		if setting.time and not setting.timerStorage then
			if player:getStorageValue(setting.storage) > os.time() then -- a daily chest: empty until it refills
				QuestChest.empty(player, setting.itemId)
				return true
			end
		elseif player:getStorageValue(setting.storage) >= 1 then
			QuestChest.empty(player, setting.itemId)
			return true
		end
		if setting.timerStorage and player:getStorageValue(setting.timerStorage) > os.time() then
			QuestChest.empty(player, setting.itemId)
			return true
		end
	end

	if setting.container and not QuestChest.canTake(player, QuestChest.describe(setting.container), setting.weight or getItemWeight(setting.container)) then
		return true
	end

	if setting.randomReward then
		local randomReward = math.random(#setting.randomReward)
		setting.reward[1][1] = setting.randomReward[randomReward][1]
		setting.reward[1][2] = setting.randomReward[randomReward][2]
	end

	local container = setting.container and player:addItem(setting.container)
	for i = 1, #setting.reward do
		local itemid = setting.reward[i][1]
		local count = setting.reward[i][2]
		local itemBagName = setting.container
		local itemBag = container

		if not setting.container then
			local addItemParams = {
				player = player,
				itemid = itemid,
				count = count,
				what = QuestChest.describe(itemid, count), -- "2 salmons", "a sudden death rune", "an amulet of loss"
				weight = getItemWeight(itemid) * count,
				storage = setting.storage,
				key = setting.isKey,
				timer = setting.timerStorage,
				time = setting.time,
				questName = setting.questName,
				useKV = setting.useKV,
			}

			if not (count > 1 and ItemType(itemid):isStackable()) and ItemType(itemid):getCharges() > 0 and not ItemType(itemid):isRune() then
				addItemParams.weight = getItemWeight(itemid) -- the count is its charges
			end
			if not playerAddItem(addItemParams, item, i) then
				return true
			end
		end

		if setting.container then
			local addContainerItemParams = {
				player = player,
				itemid = itemid,
				count = count,
				weight = setting.weight,
				storage = setting.storage,
				action = setting.keyAction,
				itemBagName = itemBagName,
				containerReward = itemBag,
				questName = setting.questName,
				useKV = setting.useKV,
				timer = setting.timerStorage,
				time = setting.time,
			}

			if not playerAddContainerItem(addContainerItemParams, item, i) then
				return true
			end
		end
	end

	if setting.container then
		QuestChest.found(player, QuestChest.describe(setting.container)) -- once (it was said for every item inside)
	end
	return true
end

-- map chests in this range that belong to quest_system1 (aid 2000, their uid is their storage): three Bounac chests,
-- which this script used to take over with the key chests' entries (now 5025-5027)
local questSystemChests = { [5000] = true, [5001] = true, [5002] = true }

for uniqueRange = 5000, 9000 do
	if not questSystemChests[uniqueRange] then
		questReward:uid(uniqueRange)
	end
end

for uniqueRange = 10000, 12000 do
	questReward:uid(uniqueRange)
end

questReward:uid(14092)

questReward:register()
