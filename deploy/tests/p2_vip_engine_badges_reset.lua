-- Run by deploy\tests\p2_vip_engine_badges.ps1 with Bot Tester 2 logged out, before and after p2_vip_engine_badges:
-- takes the three Tibia Loyalist badges out of its key-value store (a test account is far younger than 100 days, so it
-- cannot have earned one; earlier tests that set its account's age gave them).
local LOYALIST = { "Tibia Loyalist (Grade 1)", "Tibia Loyalist (Grade 2)", "Tibia Loyalist (Grade 3)" }

return function(t)
	local resultId = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = 'Bot Tester 2'")
	if not t.check(resultId ~= false, "Bot Tester 2 exists") then
		return t.done()
	end
	local guid = Result.getNumber(resultId, "id")
	Result.free(resultId)
	if not t.check(Player("Bot Tester 2") == nil, "Bot Tester 2 is logged out") then
		return t.done()
	end
	local unlocked = kv.scoped("player"):scoped(tostring(guid)):scoped("badges"):scoped("unlocked")
	local left = 0
	for _, name in ipairs(LOYALIST) do
		unlocked:remove(name)
		left = left + (unlocked:get(name) ~= nil and 1 or 0)
	end
	t.check(left == 0, "its Tibia Loyalist badges are cleared")
	t.done()
end
