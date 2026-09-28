-- Q3-024: with fame points from Spike tasks the quest log shows the Spike Task quest and the points.
return function(t)
	local questId
	for id, quest in pairs(Quests) do
		if quest.name == "Spike Task" then
			questId = id
		end
	end
	if not t.check(questId ~= nil, "quest found") then
		return t.done()
	end
	local key = Storage.Quest.U10_20.SpikeTaskQuest.Spike_Fame_Points
	local saved = t.player:getStorageValue(key)
	t.player:setStorageValue(key, -1)
	t.check(not t.player:questIsStarted(questId), "no fame yet: not shown")
	t.player:setStorageValue(key, 42)
	t.check(t.player:questIsStarted(questId) and t.player:missionIsStarted(questId, 1), "with fame: shown")
	t.check(t.player:getMissionDescription(questId, 1):find("42 fame points", 1, true) ~= nil, "shows 42 fame points")
	t.player:setStorageValue(key, saved)
	t.done()
end
