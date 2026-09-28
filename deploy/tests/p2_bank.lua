-- Phase 2: bank commands (data/scripts/talkactions/player/bank.lua). Negative, zero and broken amounts are refused
-- (before, "!withdraw -100" answered "You have withdrawn -100 gold coins"), "!deposit all" without gold says so, and
-- real amounts still move gold. Refusals use a stand-in player; the real moves use "Bot Tester 1". Needs 1 bot.
return function(t)
	local handlers = {}
	for _, object in ipairs(t.capture("data/scripts/talkactions/player/bank.lua")) do
		handlers[object.args[1]] = object.onSay
	end

	local fake = { messages = {} }
	function fake.sendTextMessage(_, _, text)
		fake.messages[#fake.messages + 1] = text
	end
	function fake.getMoney()
		return 0
	end
	local function say(words, param)
		fake.messages = {}
		handlers[words](fake, words, param)
		return fake.messages[1] or ""
	end

	for _, case in ipairs({
		{ "!withdraw", "-100" },
		{ "!withdraw", "0" },
		{ "!withdraw", "10.5" },
		{ "!withdraw", "abc" },
		{ "!withdraw", "" },
		{ "!deposit", "-3" },
		{ "!deposit", "0" },
		{ "!transfer", "Bot Tester 1, -5" },
		{ "!transfer", "Bot Tester 1, 2.5" },
		{ "!transfer", "Bot Tester 1" },
	}) do
		local answer = say(case[1], case[2])
		t.check(answer == "Invalid amount.", string.format('%s %s: "%s"', case[1], case[2], answer))
	end
	local answer = say("!deposit", "all")
	t.check(answer == "You don't have any gold to deposit.", '!deposit all without gold: "' .. answer .. '"')

	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local balance, money = bot:getBankBalance(), bot:getMoney()
	bot:setBankBalance(1000)
	handlers["!withdraw"](bot, "!withdraw", "100")
	t.check(bot:getBankBalance() == 900 and bot:getMoney() == money + 100, "!withdraw 100 takes 100 from the bank")
	handlers["!deposit"](bot, "!deposit", "100")
	t.check(bot:getBankBalance() == 1000 and bot:getMoney() == money, "!deposit 100 puts it back")
	handlers["!withdraw"](bot, "!withdraw", "-100")
	t.check(bot:getBankBalance() == 1000 and bot:getMoney() == money, "!withdraw -100 moves nothing")
	bot:setBankBalance(balance)
	t.done()
end
