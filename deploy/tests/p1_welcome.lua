-- Phase 1: starting experience. A first login gets the welcome window (tibiaot_welcome.lua) with the rates at the
-- character's level, the free blessings, the world type, the commands and the website; later logins do not. The
-- website's Sample characters (copied into every new character) hold nothing but their store inbox, so new
-- characters get exactly one set of starting gear (from send_first_items.lua). Needs 1 bot (level 20).
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local text = TibiaOTWelcomeText(bot)
	for _, want in ipairs({ "Welcome to " .. SERVER_NAME .. ", Bot Tester 1!", "x80 at your level", "+50% more up to level 50", "Loot is x1", "Until level 50 you have every blessing for free", "Optional PvP world", "!serverinfo", "!commands", "!autoloot on", "Website: " .. configManager.getString(configKeys.URL) }) do
		t.check(text:find(want, 1, true) ~= nil, "welcome text has: " .. want)
	end
	t.log("welcome text:\n" .. text)

	local event = t.capture("data/scripts/creaturescripts/player/tibiaot_welcome.lua")[1]
	local shown = 0
	local function fake(lastLogin, access)
		return {
			getLastLoginSaved = function()
				return lastLogin
			end,
			getGroup = function()
				return { getAccess = function()
					return access
				end }
			end,
			getId = function()
				shown = shown + 1
				return bot:getId()
			end,
		}
	end
	event.onLogin(fake(os.time() - 3600, false))
	t.check(shown == 0, "a returning player gets no welcome window")
	event.onLogin(fake(0, true))
	t.check(shown == 0, "staff get no welcome window")
	event.onLogin(fake(0, false))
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
