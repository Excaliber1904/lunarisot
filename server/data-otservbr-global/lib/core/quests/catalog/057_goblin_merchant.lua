-- LunarisOT (2026-10-04): the Goblin Merchant Quest in the Quest Log (data-otservbr-global/lib/quests/goblin_merchant.lua,
-- deploy/quests/goblin-merchant.md): real Tibia's quest name, TibiaWiki's six mission names; CipSoft's log texts are not
-- known: our own plain words (GoblinMerchant.questLog, D-GM18). A mission reads "(completed)" once Rafzan paid; the
-- quest itself never completes (as in real Tibia).
local GMS = Storage.Quest.U9_80.GoblinMerchant

local function mission(n, name, key, id)
	return {
		name = name,
		storageId = GMS[key],
		missionId = id,
		startValue = 1,
		endValue = 3,
		description = function(player)
			return GoblinMerchant.questLog(player, n)
		end,
	}
end

local quest = {
	name = "Goblin Merchant",
	startStorageId = GMS.Questline,
	startStorageValue = 1,
	-- Questline stays 1: the quest never reads "completed", even with all six missions paid (Player.questIsCompleted)
	endStorageId = GMS.Questline,
	endStorageValue = 2,
	missions = {
		[1] = mission(1, "Goblin Advertisement", "Advertising", 57001),
		[2] = mission(2, "Rattraction", "Perfume", 57002),
		[3] = mission(3, "Guardian Angel - Kind Of", "Guards", 57003),
		[4] = mission(4, "To Piss Off Some Rats", "Busy", 57004),
		[5] = mission(5, "Business Opportunities", "Destroy", 57005),
		[6] = mission(6, "Hungry Birds", "Kill", 57006),
	},
}

return quest
