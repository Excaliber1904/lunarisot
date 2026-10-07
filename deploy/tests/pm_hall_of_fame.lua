-- The Postman Missions in the Hall of Fame (P0-C2, quest lane 2, 2026-10-07; the owner's D-C2.4): the entry counts the
-- quest's last rank, Archpostman (Rank 5, with its achievement), and is named so; it was named "Grand Postman" (rank 3).
-- Also its Server Log text and the start-up's copy for the website (lunaris_hof_subjects). No bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 20 pm_hall_of_fame (lane 2: -Server 2)
return function(t)
	local entry
	for _, q in ipairs(HallOfFame and HallOfFame.quests or {}) do
		if q.key == "postman" then
			entry = q
		end
	end
	if not t.check(entry ~= nil, "the Hall of Fame has The Postman Missions' entry") then
		return t.done()
	end
	local S = Storage.Quest.U7_24.ThePostmanMissions
	t.check(entry.storage == S.Rank and entry.value == 5, string.format("it counts Rank 5, Archpostman (storage %s, value %s)", tostring(entry.storage), tostring(entry.value)))
	t.check(entry.title == "Archpostman", "its title is Archpostman (" .. tostring(entry.title) .. ")")
	t.check(entry.done == "become an Archpostman", "its Server Log text: \"... the first to become an Archpostman\" (" .. tostring(entry.done) .. ")")
	local resultId = db.storeQuery("SELECT `title` FROM `lunaris_hof_subjects` WHERE `subject` = 'quest:postman'")
	local stored
	if resultId then
		stored = Result.getString(resultId, "title")
		Result.free(resultId)
	end
	t.check(stored == "Archpostman", "the website's copy, written at start-up (" .. tostring(stored) .. ")")
	t.done()
end
