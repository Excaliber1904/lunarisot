-- Phase 6 finding (command bugs): !commands described !flask ("Keep or drop empty flasks." - "on" drops them) and
-- !hiddenshop ("Hide items NPCs won't buy." - it hides the items an NPC buys while you carry none) wrongly, and both
-- commands ignored any word but on/off. Checks the !commands lines, then the commands' replies and settings on
-- "Bot Tester 1" (its settings put back afterwards). Needs 1 bot.
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end

	local text = TibiaOTCommandsText(bot)
	t.check(text:find("\n!flask on|off\n  on: empty flasks vanish.\n  off: you keep them.\n", 1, true) ~= nil, "!commands: !flask says what on and off do")
	t.check(text:find("\n!hiddenshop on|off\n  on: NPC sell lists show\n  only the items you carry.\n", 1, true) ~= nil, "!commands: !hiddenshop says what it hides")
	local longest = 0
	for line in text:gmatch("[^\n]+") do
		longest = math.max(longest, #line)
	end
	t.check(longest <= 30, "!commands: no line over 30 letters (" .. longest .. ")")

	local handlers = {}
	for _, file in ipairs({ "data/scripts/talkactions/player/flask.lua", "data/scripts/talkactions/player/hidden_npc_sell_shop_items.lua" }) do
		for _, object in ipairs(t.capture(file)) do
			handlers[object.args[1]] = object.onSay
		end
	end
	local saved = { flask = bot:kv():get("talkaction.potions.flask"), hidden = bot:kv():get("npc-shop-hidden-sell-item") }
	local said = {}
	local realText, realCancel = Player.sendTextMessage, Player.sendCancelMessage
	Player.sendTextMessage = function(self, kind, message, ...)
		if self:getId() == bot:getId() then
			said[#said + 1] = message
		end
		return realText(self, kind, message, ...)
	end
	Player.sendCancelMessage = function(self, message, ...)
		if self:getId() == bot:getId() then
			said[#said + 1] = message
		end
		return realCancel(self, message, ...)
	end
	local function say(words, param)
		said = {}
		handlers[words](bot, words, param)
		return said[#said] or ""
	end

	local ok, err = pcall(function()
		local answer = say("!flask", "on")
		t.check(answer == "Empty flasks now vanish when you drink a potion." and bot:kv():get("talkaction.potions.flask") == true, '!flask on: "' .. answer .. '"')
		answer = say("!flask", "OFF")
		t.check(answer == "You keep the empty flasks again." and not bot:kv():get("talkaction.potions.flask"), '!flask OFF (capitals): "' .. answer .. '"')
		answer = say("!flask", "maybe")
		t.check(answer == "Say !flask on (empty flasks vanish) or !flask off (you keep them).", '!flask maybe: "' .. answer .. '"')
		answer = say("!hiddenshop", "on")
		t.check(answer == "NPC sell lists now show only the items you carry." and bot:kv():get("npc-shop-hidden-sell-item") == true, '!hiddenshop on: "' .. answer .. '"')
		answer = say("!hiddenshop", "off")
		t.check(answer == "NPC sell lists show every item again." and bot:kv():get("npc-shop-hidden-sell-item") == false, '!hiddenshop off: "' .. answer .. '"')
		answer = say("!hiddenshop", "")
		t.check(answer == "Say !hiddenshop on (sell lists show only what you carry) or !hiddenshop off.", '!hiddenshop without a word: "' .. answer .. '"')
	end)
	Player.sendTextMessage, Player.sendCancelMessage = realText, realCancel
	if saved.flask == nil then
		bot:kv():remove("talkaction.potions.flask")
	else
		bot:kv():set("talkaction.potions.flask", saved.flask)
	end
	if saved.hidden == nil then
		bot:kv():remove("npc-shop-hidden-sell-item")
	else
		bot:kv():set("npc-shop-hidden-sell-item", saved.hidden)
	end
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
