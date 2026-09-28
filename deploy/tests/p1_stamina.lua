-- Phase 1: stamina. Offline regeneration is Canary's own data/scripts/creaturescripts/player/regenerate_stamina.lua
-- (real Tibia's rules, TibiaWiki "Stamina": nothing for 10 minutes, then 1 minute per 3 minutes offline up to 39:00,
-- 1 per 6 minutes up to 42:00); checked here against TibiaWiki's numbers. Online regeneration in protection zones
-- (staminaPz) is faster than real Tibia's resting areas. Run with deploy\tests\p1_stamina.ps1: it sets Bot Tester 3
-- to 1000 minutes of stamina, logged out 600 + 56 * 180 + 90 seconds ago, so the login must give exactly +56 minutes.
return function(t)
	local captured = t.capture("data/scripts/creaturescripts/player/regenerate_stamina.lua")
	local event = captured[1]
	if not t.check(event and type(event.onLogin) == "function", "captured Canary's RegenerateStamina login event") then
		return t.done()
	end
	local function regen(stamina, offlineSeconds)
		local now = os.time()
		local fake = {
			stamina = stamina,
			getLastLogout = function()
				return now - offlineSeconds
			end,
			getStamina = function(self)
				return self.stamina
			end,
			setStamina = function(self, value)
				self.stamina = math.min(2520, math.floor(value)) -- the engine stores an integer (uint16) and caps at 2520
			end,
		}
		event.onLogin(fake)
		return fake.stamina
	end
	local cases = {
		{ 1000, 599, 1000, "less than 10 minutes offline: nothing" },
		{ 1000, 600 + 179, 1000, "10 min + 2:59: nothing yet" },
		{ 1000, 600 + 180, 1001, "10 min + 3 min: +1" },
		{ 1000, 600 + 10 * 3600, 1200, "10 h 10 min: +200 (1 per 3 min)" },
		{ 2330, 600 + 10 * 180 + 360, 2341, "crossing 39:00: 1 per 3 min below, 1 per 6 min above" },
		{ 2340, 600 + 18 * 3600, 2520, "39:00 -> 42:00 in 18 h 10 min (TibiaWiki)" },
		{ 2340, 600 + 18 * 3600 - 360, 2519, "6 minutes short of that: 41:59" },
		{ 0, 600 + 2340 * 180 + 180 * 360, 2520, "0 -> full" },
		{ 2520, 10 * 86400, 2520, "never above 42:00" },
	}
	for _, c in ipairs(cases) do
		local got = regen(c[1], c[2])
		t.check(got == c[3], string.format("%s: %d -> %d (got %d)", c[4], c[1], c[3], got))
	end

	local bot = Player("Bot Tester 3")
	if t.check(bot ~= nil, "Bot Tester 3 is online") then
		t.check(bot:getStamina() == 1056, "real login after 3 h 8 min 30 s offline at 1000 minutes: 1056 (got " .. bot:getStamina() .. ")")
		-- online regeneration in protection zones: logged in in the temple below full stamina, so it is scheduled
		t.check(Tile(bot:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE), "Bot Tester 3 is in a protection zone")
		t.check(staminaBonus.eventsPz[bot:getId()] ~= nil, "online stamina regeneration is running for it")
	end
	t.check(configManager.getBoolean(configKeys.STAMINA_PZ), "staminaPz is on")
	t.check(configManager.getNumber(configKeys.STAMINA_ORANGE_DELAY) == 2 and configManager.getNumber(configKeys.STAMINA_GREEN_DELAY) == 4 and configManager.getNumber(configKeys.STAMINA_PZ_GAIN) == 1, "in protection zones: 1 minute per 2 minutes below 39:00, per 4 minutes above (real Tibia: 3 and 6)")
	-- the first protection-zone tick comes 2 minutes after the login
	t.after(2 * 60 * 1000 + 5000, function(t)
		local bot = Player("Bot Tester 3")
		t.check(bot ~= nil and bot:getStamina() == 1057, "2 minutes in the temple: 1056 -> 1057 (got " .. tostring(bot and bot:getStamina()) .. ")")
		t.done()
	end)
end
