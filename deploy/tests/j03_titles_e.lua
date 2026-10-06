-- Part e of the Cyclopedia title test (see j03_titles_a's header): after the login, the bot is as part a found it:
-- every kill count and every title (with its date) as recorded, none added (the login's check changed nothing).
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j03_titles_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil and J03T.orig ~= nil and J03T.done, "Bot Tester 1 is online and part d put it back") then
		return t.done()
	end
	local wrong = 0
	for raceId, value in pairs(J03T.orig.kills) do
		if bot:getStorageValue(J03T.KILLS + raceId) ~= value then
			wrong = wrong + 1
		end
	end
	t.check(wrong == 0, "every Bestiary and Bosstiary kill count is back (" .. wrong .. " differ)")
	local now, extra, missing = J03T.unlocked(bot), {}, {}
	for name, at in pairs(now) do
		if J03T.orig.titles[name] ~= at then
			table.insert(extra, name)
		end
	end
	for name in pairs(J03T.orig.titles) do
		if now[name] == nil then
			table.insert(missing, name)
		end
	end
	t.check(#extra == 0 and #missing == 0, "the titles are as recorded" .. ((#extra + #missing > 0) and (": added/changed " .. table.concat(extra, ", ") .. "; missing " .. table.concat(missing, ", ")) or ""))
	t.check(bot:kv():scoped("titles"):get("current-title") == J03T.orig.current, "the shown title is as recorded")
	J03T.orig, J03T.short, J03T.done = nil, nil, nil
	t.done()
end
