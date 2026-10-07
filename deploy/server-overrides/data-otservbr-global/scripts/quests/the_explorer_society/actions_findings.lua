-- LunarisOT (P0-D): the Explorer Society's quest boxes, each on its mission's step only (a box used to set the mission
-- and the questline at any stage). The mission's own storage decides: the missions of ranks I to III come in any order
-- (lib/quests/the_explorer_society.lua keeps the questline). Item ids from TibiaWiki's item pages: the wrinkled
-- parchment is 4846 (OTServBR gave 173, a plain "parchment"), the strange powder 4838 (13974 is another quest's), the
-- damaged logbook 6124 (21378 is a "torn log book"); Angus, Mortimer and Berenice take the same ids, and Black Bert
-- sells these to whoever lost theirs.
local UniqueTable = {
	-- Chests uniques
	[14029] = { rewardItemId = 4834, key = "JoiningTheExplorers", value = 3 }, -- Uzgod's family brooch (Dwacatra)
	[14030] = { rewardItemId = 4846, key = "TheBonelordSecret", value = 31 }, -- wrinkled parchment (the dark pyramid)
	[14031] = { rewardItemId = 4838, key = "TheOrcPowder", value = 34 }, -- strange powder (Ulderek's Rock)
	[14032] = { rewardItemId = 4844, key = "TheElvenPoetry", value = 37 }, -- elven poetry book (Hellgate)
	[14033] = { rewardItemId = 4841, key = "TheMemoryStone", value = 40 }, -- memory stone (Edron)
	[14034] = { rewardItemId = 4836, key = "TheSpectralDress", value = 49 }, -- spectral dress (Ghostlands)
	[14035] = { rewardItemId = 6124, key = "CalassaQuest", value = 2 }, -- damaged logbook (Calassa)
	-- Others uniques
	[40041] = { rewardItemId = 4847, key = "TheLizardUrn", value = 28 }, -- funeral urn (Chor)
}

local explorerSocietyFindings = Action()
function explorerSocietyFindings.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local uniqueItem = UniqueTable[item.uid]
	if not uniqueItem then
		return true
	end
	if player:getStorageValue(item.uid) >= 1 then
		QuestChest.empty(player, item.itemid)
		return true
	end
	-- only on that step of the mission
	if player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety[uniqueItem.key]) ~= uniqueItem.value - 1 then
		return true
	end
	local what = QuestChest.describe(uniqueItem.rewardItemId)
	if not QuestChest.canTake(player, what, ItemType(uniqueItem.rewardItemId):getWeight() / 100) then
		return true
	end
	player:addItem(uniqueItem.rewardItemId, 1)
	QuestChest.found(player, what)
	player:setStorageValue(item.uid, 1)
	ExplorerSociety.advance(player, uniqueItem.key, uniqueItem.value)
	return true
end

for index, value in pairs(UniqueTable) do
	explorerSocietyFindings:uid(index)
end

explorerSocietyFindings:register()
