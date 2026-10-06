-- Part b of the Cyclopedia title test (see j03_titles_a's header): after the login, the titles of state 1; then
-- state 2: Extra Dimensional one kill short, 9 Bane bosses at Mastery, one Nemesis below it.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j03_titles_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil and J03T.orig ~= nil, "Bot Tester 1 is online and part a recorded its state") then
		return t.done()
	end
	local expect = {
		["Interdimensional Destroyer"] = true, -- every Extra Dimensional entry completed
		["Coldblooded"] = false, -- one Amphibic entry a kill short
		["Boss Hunter"] = true, ["Boss Veteran"] = false, ["Boss Slayer"] = false, -- 10 Bane bosses at Mastery
		["Boss Destroyer"] = true, ["Boss Smiter"] = true, ["Boss Eraser"] = false, -- 40 Archfoe
		["Boss Devastator"] = true, ["Boss Obliterator"] = true, ["Boss Annihilator"] = true, -- every Nemesis
		["Boss Executioner"] = false, ["Executioner"] = false, ["Ink Eraser"] = false, ["Bipedantic"] = false,
	}
	for name, want in pairs(expect) do
		t.check(J03T.has(bot, name) == want, string.format("%s: %s", name, want and "unlocked" or "not unlocked"))
	end

	local entries, bosses = J03T.catalog()
	local extra = J03T.ids(entries, function(e)
		return e.class == BESTY_RACE_EXTRA_DIMENSIONAL
	end)
	local bane = J03T.ids(bosses, function(r)
		return r == 0
	end)
	local archfoe = J03T.ids(bosses, function(r)
		return r == 1
	end)
	local nemesis = J03T.ids(bosses, function(r)
		return r == 2
	end)
	J03T.apply(bot, function(raceId, e)
		if e.class == BESTY_RACE_EXTRA_DIMENSIONAL then
			return raceId == extra[1] and e.toKill - 1 or e.toKill
		elseif e.class == BESTY_RACE_AMPHIBIC then
			return raceId == J03T.short and e.toKill - 1 or e.toKill
		end
		return 0
	end, function(raceId, rarity)
		if rarity == 0 then
			return raceId <= bane[9] and J03T.MASTERY[0] or 0
		elseif rarity == 1 then
			return raceId <= archfoe[40] and J03T.MASTERY[1] or 0
		end
		return raceId == nemesis[1] and J03T.MASTERY[2] - 1 or J03T.MASTERY[2]
	end)
	t.log("state 2 set; checked at the next login (j03_titles_c)")
	t.done()
end
