-- P0-E known-bug sweep, part 3b (check): after p0e3_yalahar_use and GOD's "@use" on the fourth reward chest: the real
-- Action (in_service_of_yalahar/actions_reward.lua, found by the chest's unique id 30091) gave a pair of Yalahari
-- Footwraps, set the questline to 54 and mission 10 to 5. Then puts GOD back: the footwraps, both storages, his place
-- and the Quest Log tracker.
--   (run with p0e3_yalahar_use: see its header)
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

return function(t)
	local god = t.player
	local S = Storage.Quest.U8_4.InServiceOfYalahar
	local saved = P0E3USE
	if not t.check(saved ~= nil and saved.godId == god:getId(), "p0e3_yalahar_use ran first") then
		return t.done()
	end
	t.check(god:getItemCount(50289) == saved.footwraps + 1, string.format("the real client's use gave a pair of Yalahari Footwraps (%d -> %d)", saved.footwraps, god:getItemCount(50289)))
	t.check(god:getStorageValue(S.Questline) == 54 and god:getStorageValue(S.Mission10) == 5, string.format("questline 54 and mission 10 at 5 (%d, %d)", god:getStorageValue(S.Questline), god:getStorageValue(S.Mission10)))
	local now = god:getItemCount(50289)
	if now > saved.footwraps then
		god:removeItem(50289, now - saved.footwraps)
	end
	god:setStorageValue(S.Questline, saved.questline)
	god:setStorageValue(S.Mission10, saved.mission10)
	if saved.questline < 1 then
		AFT.forgetTracker(god, "In Service of Yalahar")
	end
	god:teleportTo(saved.home)
	t.check(god:getItemCount(50289) == saved.footwraps and god:getStorageValue(S.Questline) == saved.questline and god:getStorageValue(S.Mission10) == saved.mission10 and god:getPosition() == saved.home, "GOD is as before")
	P0E3USE = nil
	t.done()
end
