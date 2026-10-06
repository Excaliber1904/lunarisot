-- run.ps1 -Server 2 -Bots 1 -Seconds 20 j03_titles_f2 (after j03_titles_f1 in the same server run).
-- Engine chat J (2026-10-05), `j03-cyclopedia-titles`, part 2: after a login, Pensive Wanderer is still unlocked (a
-- permanent title the login check keeps) and a streak of 365 days unlocks all five "Creature of Habit" grades (the old
-- byte made 365 109: grades 4 and 5 never came). Then the titles and the streak are put back as part 1 recorded them.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j03_titles_lib.lua")

local HABIT = {
	"Creature of Habit (Grade 1)", -- 7 days
	"Creature of Habit (Grade 2)", -- 30
	"Creature of Habit (Grade 3)", -- 90
	"Creature of Habit (Grade 4)", -- 180
	"Creature of Habit (Grade 5)", -- 365
}

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local orig = J03F and J03F.orig
	if not t.check(orig ~= nil, "part 1 (j03_titles_f1) ran in this server run") then
		return t.done()
	end
	t.check(J03T.has(bot, J03F.NAME), "after a login Pensive Wanderer is still unlocked (permanent)")
	for _, name in ipairs(HABIT) do
		t.check(J03T.has(bot, name), "a streak of 365 days: " .. name)
	end

	-- put back (the bot's logout saves it)
	local kv = bot:kv():scoped("titles"):scoped("unlocked")
	local now = J03T.unlocked(bot)
	for name in pairs(now) do
		if orig.titles[name] == nil then
			kv:remove(name)
		end
	end
	for name, at in pairs(orig.titles) do
		if now[name] ~= at then
			kv:set(name, at)
		end
	end
	local titles = bot:kv():scoped("titles")
	if titles:get("current-title") ~= orig.current then
		if orig.current then
			titles:set("current-title", orig.current)
		else
			titles:remove("current-title")
		end
	end
	local streak = bot:kv():scoped("daily-reward")
	if orig.streak ~= nil then
		streak:set("streak", orig.streak)
	else
		streak:remove("streak")
	end
	local after = J03T.unlocked(bot)
	local same = true
	for name in pairs(after) do
		same = same and orig.titles[name] ~= nil
	end
	for name in pairs(orig.titles) do
		same = same and after[name] ~= nil
	end
	t.check(same and streak:get("streak") == orig.streak, "titles and streak put back as part 1 found them")
	t.done()
end
