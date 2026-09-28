-- Q1-024: the Zathroth Remnants mission shows the soul counts the task records.
return function(t)
	local questId
	for id, quest in pairs(Quests) do
		if quest.name == "Cults of Tibia" then
			questId = id
		end
	end
	if not t.check(questId ~= nil, "quest found") then
		return t.done()
	end
	local H = Storage.Quest.U11_40.CultsOfTibia.Humans
	local saved = { t.player:getStorageValue(H.Mission), t.player:getStorageValue(H.Decaying), t.player:getStorageValue(H.Vaporized) }
	t.player:setStorageValue(H.Mission, 1)
	t.player:setStorageValue(H.Decaying, 7)
	t.player:setStorageValue(H.Vaporized, 4)
	local text = t.player:getMissionDescription(questId, 8)
	t.check(text:find("7 Decaying", 1, true) and text:find("4 Withering", 1, true), "7 Decaying / 4 Withering shown")
	t.player:setStorageValue(H.Mission, saved[1])
	t.player:setStorageValue(H.Decaying, saved[2])
	t.player:setStorageValue(H.Vaporized, saved[3])
	t.done()
end
