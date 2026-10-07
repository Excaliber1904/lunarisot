-- Phase 1: starting experience. A first login gets the welcome window (tibiaot_welcome.lua): its own title, three
-- plain-language points (fast levelling, safe start, no player killing), first steps for the starting town, and
-- buttons that open the rates and the commands; plus a reminder line in the chat log. Later logins get nothing. The
-- website's Sample characters (copied into every new character) hold nothing but their store inbox, so new
-- characters get exactly one set of starting gear (from send_first_items.lua). Needs 1 bot (level 20, Thais).
--   run.ps1 -Bots 1 -Seconds 20 p1_welcome
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local text = TibiaOTWelcome.message(bot)
	for _, want in ipairs({ "Welcome, Bot Tester 1!\n\nWhat You Get\n\n", "- Fast levelling: 80 times\n  the normal experience, and\n  50% more until level 50.\n\n", "- A safe start: all blessings\n  free until level 50, so you\n  keep your items if you die.\n\n", "- No player killing: nobody\n  can attack you here.\n\nYour First Steps\n\n", "1. Hunt wolves and trolls\n   near Thais. Rats in the\n   sewers are an easy start.\n\n", "2. Say !autoloot on to loot\n   your kills automatically.\n\n3. Stuck? Say !commands." }) do
		t.check(text:find(want, 1, true) ~= nil, "welcome text has: " .. want)
	end
	-- the client wraps at about 30-34 letters: every line but the greeting (the name's length varies) fits in 30
	local longest, first = 0, true
	for line in text:gmatch("[^\n]+") do
		if not first then
			longest = math.max(longest, #line)
		end
		first = false
	end
	t.check(longest <= TibiaOTWelcome.MAX_LINE and TibiaOTWelcome.MAX_LINE <= 30, "no line longer than 30 letters: " .. longest)
	for town, hunt in pairs(TibiaOTWelcome.firstHunt) do
		for _, line in ipairs(hunt) do
			t.check(#line + 3 <= 30, town .. " hunt line fits with its indent: " .. line)
		end
	end
	t.check(not text:find("x%d") and not text:find("Tibia", 1, true), "no 'x80' jargon and no 'Tibia' in the text")
	t.log("welcome window:\n" .. text)

	local window = TibiaOTWelcome.window(bot)
	t.check(window.title == "Welcome to " .. SERVER_NAME, "window title: " .. tostring(window.title))
	t.check(#window.buttons == 3 and window.buttons[1].name == "Let's go!" and window.buttons[2].name == "Rates" and window.buttons[3].name == "Help", "buttons: Let's go! / Rates / Help")
	for _, b in ipairs(window.buttons) do
		t.check(#b.name <= 9, "button label fits (the client cuts after about 9 letters): " .. b.name)
	end
	-- (client chat 2, 2026-10-07: every button now also opens Customise Character and ends the welcome's KV mark; both
	-- stay in the stand-in, so Bot Tester 1 gets no outfit window and keeps no mark)
	local fakeKv = {
		scoped = function()
			return { get = function() return nil end, set = function() return true end, remove = function() return true end }
		end,
	}
	local dialogs, outfits = {}, 0
	local fake = setmetatable({
		showTextDialog = function(_, _, dialogText)
			dialogs[#dialogs + 1] = dialogText
		end,
		sendOutfitWindow = function()
			outfits = outfits + 1
		end,
		kv = function()
			return fakeKv
		end,
	}, { __index = function(_, key)
		return function(_, ...)
			return bot[key](bot, ...)
		end
	end })
	window.buttons[2].callback(fake)
	window.buttons[3].callback(fake)
	t.check(#dialogs == 2 and dialogs[1]:find("Rates and Rules", 1, true) ~= nil and dialogs[2]:find("Player Commands", 1, true) ~= nil and outfits == 2,
		"the buttons open !serverinfo and !commands, each with Customise Character (" .. outfits .. ")")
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
			kv = function()
				return fakeKv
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
