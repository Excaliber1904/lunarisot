-- g06 (deploy/canary/fixes/g06-loyalty-texts.diff): the Cyclopedia's Tibia Loyalist badges compare the loyalty points
-- with their real amounts, 100 / 1000 / 5000 (uint8_t cut 1000 and 5000 to 232 and 136, so Grade 3 came at 136 points,
-- before Grade 2). deploy\tests\p2_vip_engine_badges.ps1 sets Bot Tester 2's account to 200 days old (200 loyalty points
-- with loyaltyPointsPerCreationDay = 1) and logs it in; the badges are given at login. p2_vip_engine_badges_reset clears
-- them before and after.
local BOT = "Bot Tester 2"
local LOYALIST = { "Tibia Loyalist (Grade 1)", "Tibia Loyalist (Grade 2)", "Tibia Loyalist (Grade 3)" }

return function(t)
	local bot = Player(BOT)
	if not t.check(bot ~= nil, BOT .. " is online") then
		return t.done()
	end
	local points = bot:getLoyaltyPoints()
	local unlocked = bot:kv():scoped("badges"):scoped("unlocked")
	local have = {}
	for i, name in ipairs(LOYALIST) do
		have[i] = unlocked:get(name) ~= nil
	end
	t.check(points == 200, "the engine's loyalty points: " .. points .. " (200 days)")
	t.check(have[1] and not have[2] and not have[3], string.format("at 200 points: Grade 1 %s, Grade 2 %s, Grade 3 %s (want yes, no, no; before g06 Grade 3 came at 136)", tostring(have[1]), tostring(have[2]), tostring(have[3])))
	t.done()
end
