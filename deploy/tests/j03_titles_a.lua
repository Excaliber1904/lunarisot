-- run.ps1 -Server 2 -Bots 1 -Seconds 20 j03_titles_a ; then, one run each (the bot logs out and in between; no
-- restart): j03_titles_b, j03_titles_c, j03_titles_d, j03_titles_e (each run.ps1 -Server 2 -Bots 1 -Seconds 20).
-- Engine chat J (2026-10-05), `j03-cyclopedia-titles` (LAUNCH-PLAN Quests finding (36); lib: j03_titles_lib.lua).
-- Part a: records Bot Tester 1's kill counts and titles, then sets the first state: Extra Dimensional complete,
-- Amphibic one kill short, 10 Bane bosses at Mastery, 40 Archfoe, every Nemesis; nothing else.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j03_titles_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	if not t.check(J03T.orig == nil, "no earlier run left a recorded state (else run j03_titles_d's restore first)") then
		return t.done()
	end
	J03T.record(bot)
	local n = 0
	for name, at in pairs(J03T.orig.titles) do
		n = n + 1
		t.log(string.format("the bot had title %s (unlocked at %s)", name, tostring(at)))
	end
	t.log("titles recorded: " .. n)

	local entries, bosses = J03T.catalog()
	local amphibic = J03T.ids(entries, function(e)
		return e.class == BESTY_RACE_AMPHIBIC
	end)
	local bane = J03T.ids(bosses, function(r)
		return r == 0
	end)
	local archfoe = J03T.ids(bosses, function(r)
		return r == 1
	end)
	if not t.check(#bane >= 40 and #archfoe >= 40 and #amphibic >= 2, string.format("the Bosstiary has %d Bane and %d Archfoe bosses (40 or more each), Amphibic %d entries", #bane, #archfoe, #amphibic)) then
		J03T.orig = nil
		return t.done()
	end
	J03T.short = amphibic[1]
	J03T.apply(bot, function(raceId, e)
		if e.class == BESTY_RACE_EXTRA_DIMENSIONAL then
			return e.toKill
		elseif e.class == BESTY_RACE_AMPHIBIC then
			return raceId == J03T.short and e.toKill - 1 or e.toKill
		end
		return 0
	end, function(raceId, rarity)
		if rarity == 0 then
			return raceId <= bane[10] and J03T.MASTERY[0] or 0
		elseif rarity == 1 then
			return raceId <= archfoe[40] and J03T.MASTERY[1] or 0
		end
		return J03T.MASTERY[2]
	end)
	t.log("state 1 set; the bot's titles are checked at its next login (j03_titles_b)")
	t.done()
end
