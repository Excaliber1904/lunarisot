-- N3: the elvish farewell "asha thrazi" (21 NPC files listened for the misspelled "asgha thrazi", so it never worked).
-- A few of them, greeted and then bidden farewell in elvish. Needs 1 bot.
local greeted = function(a)
	return #a > 0, table.concat(a, " | ")
end
return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Anerui", lines = { { "hi", greeted }, { "asha thrazi", "Asha Thrazi." }, { "job", false } } },
	{ npc = "Dario", lines = { { "hi", greeted }, { "asha thrazi", "Asha Thrazi, Bot Tester 1." } } },
	{ npc = "Elvith", lines = { { "hi", greeted }, { "asha thrazi", "Asha Thrazi, Bot Tester 1." } } },
	{ npc = "Shiriel", lines = { { "hi", greeted }, { "asha thrazi", "Goodbye, Bot Tester 1." } } },
})
