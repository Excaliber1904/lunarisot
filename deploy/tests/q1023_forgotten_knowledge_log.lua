-- Q1-023: a killed Forgotten Knowledge boss shows as its mission in the quest log (the kill timestamp hid it).
return function(t)
	local questId
	for id, quest in pairs(Quests) do
		if quest.name == "Forgotten Knowledge" then
			questId = id
		end
	end
	if not t.check(questId ~= nil, "quest found") then
		return t.done()
	end
	local FK = Storage.Quest.U11_02.ForgottenKnowledge
	local saved = { t.player:getStorageValue(FK.LadyTenebrisKilled), t.player:getStorageValue(FK.LastLoreKilled) }
	t.player:setStorageValue(FK.LadyTenebrisKilled, os.time() + 20 * 3600)
	t.player:setStorageValue(FK.LastLoreKilled, os.time() + 20 * 3600)
	t.check(t.player:missionIsStarted(questId, 1), "mission 1 shown")
	t.check(t.player:getMissionDescription(questId, 1) == "You defeated the rogue Lady Tenebris.", "mission 1 text: " .. tostring(t.player:getMissionDescription(questId, 1)))
	t.check(t.player:getMissionDescription(questId, 7) == "You defeated the Last Lore Keeper.", "mission 7 text")
	t.player:setStorageValue(FK.LadyTenebrisKilled, saved[1])
	t.player:setStorageValue(FK.LastLoreKilled, saved[2])
	t.done()
end
