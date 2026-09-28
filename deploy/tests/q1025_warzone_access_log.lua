-- Q1-025: after delivering the boss item (access 1) the quest log says the warzone can be entered for free.
return function(t)
	local questId
	for id, quest in pairs(Quests) do
		if quest.name == "Bigfoot's Burden" then
			questId = id
		end
	end
	if not t.check(questId ~= nil, "quest found") then
		return t.done()
	end
	local key = Storage.Quest.U9_60.BigfootsBurden.Warzone1Access
	local saved = t.player:getStorageValue(key)
	t.player:setStorageValue(key, 1)
	local text = t.player:getMissionDescription(questId, 20)
	t.check(text == "You may enter the first warzone without using a mission crystal.", "warzone 1: " .. tostring(text))
	t.check(t.player:missionIsCompleted(questId, 20), "the mission shows completed")
	t.player:setStorageValue(key, saved)
	t.done()
end
