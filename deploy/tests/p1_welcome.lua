-- Phase 1: starting experience. A first login gets the welcome window (tibiaot_welcome.lua): its own title, three
-- plain-language points (fast levelling, safe start, no player killing), first steps for the starting town, and
-- buttons that open the rates and the commands; plus a reminder line in the chat log. Later logins get nothing. The
-- website's Sample characters (copied into every new character) hold nothing but their store inbox, so new
-- characters get exactly one set of starting gear (from send_first_items.lua). Needs 1 bot (level 20, Thais).
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local text = TibiaOTWelcome.message(bot)
	for _, want in ipairs({ "Welcome, Bot Tester 1!", "80 times the normal experience", "plus 50% extra until level 50", "until level 50 you keep all your", "nobody can attack you here", "Your first steps:", "1. Hunt the rats in the Thais sewers first,", "2. Say !autoloot on", "3. Need help? Say !commands" }) do
		t.check(text:find(want, 1, true) ~= nil, "welcome text has: " .. want)
	end
	local longest = 0
	for line in text:gmatch("[^\n]+") do
		longest = math.max(longest, #line)
	end
	t.check(longest <= 52, "no line longer than 52 letters (the client does not wrap): " .. longest)
	t.check(not text:find("x%d") and not text:find("Tibia", 1, true), "no 'x80' jargon and no 'Tibia' in the text")
	t.log("welcome window:\n" .. text)

	local window = TibiaOTWelcome.window(bot)
	t.check(window.title == "Welcome to " .. SERVER_NAME, "window title: " .. tostring(window.title))
	t.check(#window.buttons == 3 and window.buttons[1].name == "Let's go!" and window.buttons[2].name == "Rates & rules" and window.buttons[3].name == "Commands", "buttons: Let's go! / Rates & rules / Commands")
	local dialogs = {}
	local fake = setmetatable({
		showTextDialog = function(_, _, dialogText)
			dialogs[#dialogs + 1] = dialogText
		end,
	}, { __index = function(_, key)
		return function(_, ...)
			return bot[key](bot, ...)
		end
	end })
	window.buttons[2].callback(fake)
	window.buttons[3].callback(fake)
	t.check(#dialogs == 2 and dialogs[1]:find("rates and rules", 1, true) ~= nil and dialogs[2]:find("Player commands", 1, true) ~= nil, "the buttons open !serverinfo and !commands")
	t.check(TibiaOTWelcome.reminder():find("!serverinfo", 1, true) ~= nil, "chat reminder: " .. TibiaOTWelcome.reminder())

	local event = t.capture("data/scripts/creaturescripts/player/tibiaot_welcome.lua")[1]
	local shown = 0
	local function fakeLogin(lastLogin, access)
		return {
			getLastLoginSaved = function()
				return lastLogin
			end,
			getGroup = function()
				return { getAccess = function()
					return access
				end }
			end,
			sendTextMessage = function() end,
			getId = function()
				shown = shown + 1
				return bot:getId()
			end,
		}
	end
	event.onLogin(fakeLogin(os.time() - 3600, false))
	t.check(shown == 0, "a returning player gets no welcome window")
	event.onLogin(fakeLogin(0, true))
	t.check(shown == 0, "staff get no welcome window")
	event.onLogin(fakeLogin(0, false))
	t.check(shown == 1, "a first login schedules the welcome window")

	local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `player_items` `i` JOIN `players` `p` ON `p`.`id` = `i`.`player_id` WHERE `p`.`account_id` = 1 AND `p`.`name` LIKE '% Sample' AND `i`.`pid` <> 11")
	local extra = resultId and Result.getNumber(resultId, "n") or -1
	if resultId then
		Result.free(resultId)
	end
	t.check(extra == 0, "the website's Sample characters carry no gear (" .. extra .. " items besides their store inbox)")
	t.after(3500, function(t)
		t.done()
	end)
end
