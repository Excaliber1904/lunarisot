-- The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md, part 3 of 3 (see pg_setup): GOD's client said each command;
-- check what it did, then put everything back.
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local AF = AncientFeud

return function(t)
	local god, bot = t.player, Player("Bot Tester 1")
	local s = PlaytestGuideTest
	if not t.check(s ~= nil and bot ~= nil, "part 1 ran and Bot Tester 1 is online") then
		return t.done()
	end
	t.check(AF.stage(bot) == AF.STAGE.KILLS, "/setstorage <path to Questline>, 8, Bot Tester 1: stage " .. AF.stage(bot))
	t.check(AF.kills(bot) == 300 and AF.questLog(bot):find("Killed: 300 of 300", 1, true) ~= nil, "/setstorage <path to Kills>, 300, Bot Tester 1: " .. AF.kills(bot) .. " kills, the Quest Log says 300 of 300")
	t.check(bot:getStorageValue(AF.DOOR) == 1, "/setstorage <path to AncientFeudDoors>, 1, Bot Tester 1: the sanctum door's key")
	local items = AFT.snapshot(god)
	t.check(items[9691] - s.godItems[9691] == 5 and items[34017] - s.godItems[34017] == 1, string.format("/i 9691, 5 and /i 34017: GOD got %d lion's manes and %d lit torch", items[9691] - s.godItems[9691], items[34017] - s.godItems[34017]))
	local domizian
	for _, creature in ipairs(Game.getSpectators(god:getPosition(), false, false, 2, 2, 2, 2)) do
		if creature:isNpc() and creature:getName() == "Domizian" then
			domizian = creature
		end
	end
	t.check(domizian ~= nil, "/goto Domizian: GOD stands next to Domizian (" .. god:getPosition().x .. "," .. god:getPosition().y .. "," .. god:getPosition().z .. ")")
	local d = bot:getPosition():getDistance(god:getPosition())
	t.check(bot:getPosition().z == god:getPosition().z and d <= 2, "/c Bot Tester 1: the bot stands next to GOD (" .. d .. " squares)")

	-- everything back
	AFT.restoreItems(god, s.godItems)
	for key, value in pairs(s.botStorages) do
		bot:setStorageValue(key, value)
	end
	god:teleportTo(s.godHome)
	bot:teleportTo(s.botHome)
	local same = true
	for key, value in pairs(s.botStorages) do
		same = same and bot:getStorageValue(key) == value
	end
	t.check(same and god:getPosition() == s.godHome and bot:getPosition() == s.botHome, "GOD and Bot Tester 1 are back home with their items and storages")
	PlaytestGuideTest = nil
	t.done()
end
