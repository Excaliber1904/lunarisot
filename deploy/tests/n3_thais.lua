-- N3 batch 1, Thais: the NPCs that answered only hi/bye now speak as in the CipSoft transcripts (s2ward/tibia) and
-- TibiaWiki. The Towncryer and Lungelen are too busy to talk (one line, no conversation), the Prisoner never answers.
-- (Stutch and Harsky are covered by pp1_royal_guards.) Needs 1 bot.
return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Towncryer", lines = {
		{ "hi", "Sorry, I'm busy!" },
		{ "job", false },
		{ "bye", false },
	} },
	{ npc = "Lungelen", lines = {
		{ "hello", "Please don't disturb me, I am very busy in my recent researches. Have a nice day!" },
		{ "sorcerer", false },
		{ "bye", false },
	} },
	{ npc = "Prisoner", lines = {
		{ "hi", false },
		{ "bye", false },
	} },
})
