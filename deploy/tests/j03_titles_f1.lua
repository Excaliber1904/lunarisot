-- run.ps1 -Server 2 -Bots 1 -Seconds 20 j03_titles_f1 ; then, one more run (the bot logs out and in; no restart):
-- j03_titles_f2 (run.ps1 -Server 2 -Bots 1 -Seconds 20).
-- Engine chat J (2026-10-05), `j03-cyclopedia-titles`: the title The Way of the Monk gives in 15.11 (Pensive Wanderer,
-- id 95, permanent; tibiaot-72's quest calls player:addTitle(95)) and the daily reward streak titles past 255 days
-- ("Creature of Habit (Grade 5)" needs 365: a byte made it 109). Part 1 records the bot's titles and streak, adds the
-- title and sets a streak of 365; part 2 (after a login, where titles are checked) checks both and puts everything back.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j03_titles_lib.lua")

J03F = J03F or {}
J03F.NAME = "Pensive Wanderer"
J03F.DESCRIPTION = "You have honoured the Merudri by visiting all of their shrines and completing the ancient Three-Fold Path."

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	J03F.orig = {
		titles = J03T.unlocked(bot),
		current = bot:kv():scoped("titles"):get("current-title"),
		streak = bot:kv():scoped("daily-reward"):get("streak"),
	}
	t.check(J03F.orig.titles[J03F.NAME] == nil, "the bot has no Pensive Wanderer yet")
	bot:addTitle(95)
	t.check(J03T.has(bot, J03F.NAME), "addTitle(95) unlocks it (key titles.unlocked.Pensive Wanderer)")
	local found
	for _, title in ipairs(bot:getTitles()) do
		if title.id == 95 then
			found = title
		end
	end
	t.check(found ~= nil and found.name == J03F.NAME and found.description == J03F.DESCRIPTION, string.format('getTitles: id 95 is "%s": "%s"', found and found.name or "?", found and found.description or "?"))
	bot:kv():scoped("daily-reward"):set("streak", 365)
	t.log("streak set to 365 (was " .. tostring(J03F.orig.streak) .. "); the titles are checked at the next login (j03_titles_f2)")
	t.done()
end
