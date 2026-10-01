-- A2 guards (2026-10-01): Thais' and Venore's guards punish swearing as in CipSoft's transcripts: "Take this!" and a
-- burn (TibiaWiki "Burning": insulting a guard NPC burns), then the talk goes on ("bye" still gets the farewell).
-- Before: Walter, Miles and Baxter answered only a message that was exactly "idiot", "stupid", "tyrant" or "lunatic",
-- without a burn; Grof, Kulag, Tim and Sylvester did nothing. Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 a2_guards).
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

local function guard(name, greet, farewell, swear)
	return { npc = name, lines = {
		{ "hi", greet },
		{ swear, took(true) },
		{ "bye", saidAndCured(farewell) },
	} }
end

return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	guard("Walter, The Guard", "LONG LIVE THE KING!", "LONG LIVE THE KING!", "idiot"),
	guard("Miles, The Guard", "LONG LIVE THE KING!", "LONG LIVE THE KING!", "you stupid IDIOTS"),
	guard("Baxter", "LONG LIVE KING TIBIANUS!", "LONG LIVE THE KING!", "Tyrant!"),
	guard("Grof, The Guard", "LONG LIVE THE KING!", "LONG LIVE THE KING!", "what a lunatic"),
	guard("Kulag, The Guard", "LONG LIVE THE KING!", "LONG LIVE THE KING!", "shit"),
	guard("Tim, The Guard", "LONG LIVE THE KING!", "LONG LIVE THE KING!", "fucking guards"),
	guard("Sylvester", "LONG LIVE THE {KING}!", "LONG LIVE THE KING!", "ass"),
})
