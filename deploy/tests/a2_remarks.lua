-- A2 remarks (2026-10-01): NPCs that answer swearing with a remark and no punishment (CipSoft transcripts): Cipfried
-- and Inigo ("We have rules here!") and Edowir. Before: no answer. Needs 1 bot (run.ps1 -Bots 1 -Seconds 50 a2_remarks).
return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Cipfried", lines = {
		{ "hi", nil },
		{ "you fucking idiot", "Hey Bot Tester 1! We have rules here! You'll have a much easier life if you respect them." },
		{ "dickens", false },
		{ "bye", "Farewell, Bot Tester 1!" },
	} },
	{ npc = "Inigo", lines = {
		{ "hi", nil },
		{ "asshole", "Now, now, young Bot Tester 1! We have rules here! You'll have a much easier life if you respect them." },
		{ "bye", "Good hunting!" },
	} },
	{ npc = "Edowir", lines = {
		{ "hi", "Oh, hello Bot Tester 1! How nice of you to visit an old man like me." },
		{ "fuck", "If that's all you can think about..." },
		{ "bye", "Come back whenever you're in need of wisdom." },
	} },
})
