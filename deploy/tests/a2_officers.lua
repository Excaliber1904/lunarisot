-- A2 officers (2026-10-01): officers answer swearing and the bribe question as in CipSoft's transcripts, and the talk
-- goes on. Bunny Bonecrusher, Shauna and Wyat: "Take this!" only (no punishment recorded); Harkath Bloodblade burns
-- (TibiaWiki: 10 hit points every turn for 10 turns, his bribe answer) and Daniel Steelsoul too (TibiaWiki: 10 x 9).
-- The burning ones come last (a burn lasts 9-10 s). Needs 1 bot (run.ps1 -Bots 1 -Seconds 110 a2_officers).
local function took(burning)
	return function(answers, bot)
		local said = false
		for _, a in ipairs(answers) do
			said = said or a == "Take this!"
		end
		local burns = bot ~= nil and bot:getCondition(CONDITION_FIRE) ~= nil
		return said and burns == burning, table.concat(answers, " | ") .. (burns and " (burning)" or " (not burning)")
	end
end

-- this exact answer; then the bot's burn is put out, so the next burn check sees only a new burn
local function saidAndCured(text)
	return function(answers, bot)
		if bot then
			bot:removeCondition(CONDITION_FIRE)
		end
		local found = false
		for _, a in ipairs(answers) do
			found = found or a == text
		end
		return found, #answers == 0 and "(nothing)" or table.concat(answers, " | ")
	end
end

return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Bunny Bonecrusher", lines = {
		{ "hi", "Address me properly Bot Tester 1!" },
		{ "you stupid IDIOTS", took(false) },
		{ "sell", "Are you suggesting I am corruptible?" },
		{ "no", "You should be careful with your words!" },
		{ "sell", "Are you suggesting I am corruptible?" },
		{ "yes", took(false) },
		{ "bye", "LONG LIVE THE QUEEN!" },
	} },
	{ npc = "Shauna", lines = {
		{ "hi", "Howdy, Bot Tester 1!" },
		{ "shit", took(false) },
		{ "bye", "LONG LIVE THE QUEEN!" },
	} },
	{ npc = "Wyat", lines = {
		{ "hi", "Salutations, Bot Tester 1! Speak quick, my time is limited." },
		{ "lunatic", took(false) },
		{ "ferumbras", "He attacked our town at several occasions but was repelled each time." },
		{ "bye", "LONG LIVE THE KING!" },
	} },
	{ npc = "Harkath Bloodblade", lines = {
		{ "hi", "Address me with my title, commoner Bot Tester 1!" },
		{ "hail general", "Salutations, commoner Bot Tester 1!", channel = "say" },
		{ "sell", "Are you suggesting that I'm bribable?" },
		{ "no", "You should be careful with your words!" },
		{ "you idiot", took(true) },
		{ "sell", saidAndCured("Are you suggesting that I'm bribable?") },
		{ "yes", took(true) },
		{ "bye", saidAndCured("LONG LIVE THE KING!") },
	} },
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", "Greetings and {Banor} with you, Bot Tester 1!" }, -- CipSoft's transcript (it had "be with you" until 2026-10-02)
		{ "sell", "Are you suggesting I am corruptible?" },
		{ "no", "Be more careful with your words!" },
		{ "IDIOT", took(true) },
		{ "job", saidAndCured("I am the {governor} of this isle, {Edron}, and grandmaster of the Knights of {Banor's Blood}.") },
		{ "sell", "Are you suggesting I am corruptible?" },
		{ "yes", took(true) },
		{ "bye", saidAndCured("PRAISE TO BANOR!") },
	} },
})
