-- A6 (2026-10-01): a transfer to a name nobody has must not write to the server log. Game.getNormalizedPlayerName loaded
-- the character from the database to learn its name and logged "[warning] IOLoginData::loadPlayer" and "[error] Failed
-- to load player" for every typo (!transfer, bank NPCs); Game.getExistingPlayerName asks the database first.
-- run.ps1 prints every warning/error logged during the test: there must be none. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 40 a6_transfer_names).
local NOBODY = "Nobody Xqz Lunaris"

local cases = {
	{ npc = "Naji", lines = {
		{ "hi", "Welcome to the Tibian bank, Bot Tester 1 What can I do for you?" },
		{ "transfer 5 to " .. NOBODY, "This player does not exist." },
		{ "transfer", "Please tell me the amount of gold you would like to transfer." },
		{ "5", "Who would you like transfer 5 gold to?" },
		{ NOBODY, "This player does not exist." },
		{ "transfer 5 to bot tester 5", "So you would like to transfer 5 gold to Bot Tester 5?" },
		{ "no", nil },
		{ "bye", "Good bye." },
	} },
}

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	t.check(Game.getExistingPlayerName(NOBODY) == nil, "a name nobody has: nil")
	t.check(Game.getExistingPlayerName("  bot tester 1 ") == "Bot Tester 1", "an online character: its name as written")
	t.check(Game.getExistingPlayerName("bot tester 5") == "Bot Tester 5", "an offline character: its name as written")
	t.check(Game.getExistingPlayerName("") == nil and Game.getExistingPlayerName(nil) == nil, "empty or no name: nil")

	-- !transfer through the talkaction's own code
	local said = {}
	local realText = Player.sendTextMessage
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == bot:getId() and type(text) == "string" then
			said[#said + 1] = text
		end
		return realText(self, kind, text, ...)
	end
	local ok, err = pcall(function()
		local bank
		for _, c in ipairs(t.capture("data/scripts/talkactions/player/bank.lua")) do
			for _, arg in ipairs(c.args) do
				if arg == "!transfer" then
					bank = c
				end
			end
		end
		bank.onSay(bot, "!transfer", NOBODY .. ", 5")
	end)
	Player.sendTextMessage = realText
	t.check(ok and said[#said] == "A player with name " .. NOBODY .. " does not exist.", "!transfer to a name nobody has: " .. tostring(said[#said] or err))

	-- the bankers (bank_system.lua): enough gold on the account for the question
	local balance = bot:getBankBalance()
	bot:setBankBalance(math.max(balance, 100))
	local run = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")(cases)
	local realDone = t.done
	t.done = function()
		local b = Player("Bot Tester 1")
		if b then
			b:setBankBalance(balance)
		end
		t.done = realDone
		return realDone()
	end
	return run(t)
end
