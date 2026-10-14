-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the warzone chests as TibiaWiki's Warzone 1-3 tell it: "You will always
-- get 5 out of the 9 items available, but you can never get more than one piece of a statue at the same time and chances
-- to get a Miniature House are very slim" (the nine: two major crystalline tokens, the crystal shards, the necklace or
-- ring, the crystal coins, a mucus plug, the boss's three statue pieces, a miniature house). The five are the first
-- five below; a statue piece (1 in 10) or the miniature house (1 in 25; both chances OTServBR's, no source gives them)
-- takes the place of one of them. OTServBR gave the five plus a sixth (in Deathstrike's chest a second mucus plug among
-- the pieces), the house only in Gnomevil's chest, and its room check compared capacity in hundredths of an oz with 100.
local rewards = {
	[3148] = {
		storage = Storage.Quest.U9_60.BigfootsBurden.Warzone1Reward,
		bossName = "Deathstrike",
		items = {
			{ itemId = 16129, count = 2 },
			{ itemId = 16121, count = 7 },
			{ itemId = 16108, count = 750 },
			{ itemId = 3043, count = 3 },
			{ itemId = 16102 },
		},
		pieces = { 16233, 16234, 16235 },
		achievement = { "Final Strike", "Death on Strike" },
	},
	[3149] = {
		storage = Storage.Quest.U9_60.BigfootsBurden.Warzone2Reward,
		bossName = "Gnomevil",
		items = {
			{ itemId = 16129, count = 2 },
			{ itemId = 16119, count = 10 },
			{ itemId = 16113, count = 750 },
			{ itemId = 3043, count = 4 },
			{ itemId = 16102 },
		},
		pieces = { 16237, 16238, 16239 },
		achievement = { "Gnomebane's Bane", "Fall of the Fallen" },
	},
	[3150] = {
		storage = Storage.Quest.U9_60.BigfootsBurden.Warzone3Reward,
		bossName = "Abyssador",
		items = {
			{ itemId = 16129, count = 2 },
			{ itemId = 16120, count = 12 },
			{ itemId = 16114 },
			{ itemId = 3043, count = 5 },
			{ itemId = 16102 },
		},
		pieces = { 16229, 16230, 16231 },
		achievement = { "Death from Below", "Diplomatic Immunity" },
	},
}
local MINIATURE_HOUSE = 15276

-- the chest's five: the commons, at most one statue piece and rarely the house in place of one of them
local function chestItems(reward)
	local list = {}
	for i, entry in ipairs(reward.items) do
		list[i] = entry
	end
	local slots = {}
	for i = 1, #list do
		slots[i] = i
	end
	for i = #slots, 2, -1 do
		local j = math.random(i)
		slots[i], slots[j] = slots[j], slots[i]
	end
	local used = 0
	if math.random(10) == 1 then
		used = used + 1
		list[slots[used]] = { itemId = reward.pieces[math.random(#reward.pieces)] }
	end
	if math.random(25) == 1 then
		used = used + 1
		list[slots[used]] = { itemId = MINIATURE_HOUSE }
	end
	return list
end

local bigfootRewards = Action()
function bigfootRewards.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.uid == 3147 then
		if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus) == 4 then
			player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus, 5)
			player:addItem(3020, 1)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found some golden fruits.")
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty.")
		end
	elseif item.uid > 3147 and item.uid < 3151 then
		local reward = rewards[item.uid]
		if not reward then
			return false
		end

		if player:getStorageValue(reward.storage) ~= 1 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, reward.bossName .. " defends his belongings and will not let you open his chest.")
			return true
		end

		-- (capacity is in hundredths of an oz)
		local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
		if (backpack and backpack:getEmptySlots(false) < 5) or player:getFreeCapacity() < 100 * 100 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Please make sure that you have at least 5 free inventory slots and that you can carry on additional 100 oz.")
			return true
		end

		for _, entry in ipairs(chestItems(reward)) do
			player:addItem(entry.itemId, entry.count or 1)
		end

		player:setStorageValue(reward.storage, 0)
		player:addAchievement(reward.achievement[1])
		player:addAchievementProgress(reward.achievement[2], 50)
	end
	return true
end

bigfootRewards:uid(3147, 3148, 3149, 3150)
bigfootRewards:register()
