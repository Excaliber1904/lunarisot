-- Part c of the Cyclopedia title test (see j03_titles_a's header): after the login, state 2's titles: the titles that
-- are not permanent went (Interdimensional Destroyer, Boss Annihilator), the permanent ones stayed (Boss Hunter at 9 Bane
-- bosses, Boss Devastator and Boss Obliterator); then state 3: every entry completed, every boss at Mastery.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j03_titles_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil and J03T.orig ~= nil, "Bot Tester 1 is online and part a recorded its state") then
		return t.done()
	end
	local expect = {
		["Interdimensional Destroyer"] = false, -- not permanent: one entry a kill short now
		["Boss Annihilator"] = false, -- not permanent: one Nemesis below Mastery now
		["Boss Hunter"] = true, -- permanent: kept at 9 Bane bosses
		["Boss Devastator"] = true, ["Boss Obliterator"] = true, -- permanent
		["Boss Destroyer"] = true, ["Boss Smiter"] = true,
		["Coldblooded"] = false,
	}
	for name, want in pairs(expect) do
		t.check(J03T.has(bot, name) == want, string.format("%s: %s", name, want and "unlocked" or "not unlocked"))
	end
	J03T.apply(bot, function(_, e)
		return e.toKill
	end, function(_, rarity)
		return J03T.MASTERY[rarity]
	end)
	t.log("state 3 set: everything complete; checked at the next login (j03_titles_d)")
	t.done()
end
