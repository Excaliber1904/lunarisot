-- A familiar's clock stands while its master is offline; the second half (sz_familiar_offline_a has the story): Bot
-- Tester 3 has logged in again. Its logout kept the seconds left (their kv_store row, saved with the character; the
-- login's removal reaches the database only at the next save), and its login dropped them from the character (level 8:
-- no familiar). The familiar's KV keys are put back from the first half's file, which is then removed. Server 2.
local FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/server2/sz_familiar_offline_state.lua"

return function(t)
	local p = Player("Bot Tester 3")
	local chunk = loadfile(FILE)
	local okState, state = pcall(chunk or error)
	if not t.check(p ~= nil and okState and type(state) == "table", "Bot Tester 3 logged in again and the first half left its state") then
		return t.done()
	end
	local kv = p:kv()
	local rid = db.storeQuery("SELECT 1 FROM `kv_store` WHERE `key_name` = " .. db.escapeString("player." .. p:getGuid() .. ".familiar-time-left"))
	if rid then
		Result.free(rid)
	end
	t.check(rid ~= false and rid ~= nil, "its logout kept the familiar's seconds left, saved with the character")
	t.check(kv:get("familiar-time-left") == nil, "its login dropped them: a character of level 8 has no familiar")
	t.check((state.ratId or 0) ~= 0 and Creature(state.ratId) == nil and Creature(state.familiarId or 0) == nil, "its summon and its familiar went with its logout")
	-- put back
	for _, summon in ipairs(p:getSummons()) do
		summon:remove()
	end
	if FamiliarTimer then
		FamiliarTimer.stop(p:getId())
	end
	for key, value in pairs({ ["familiar-summon-time"] = state.untilTime, ["familiar-time-left"] = state.left }) do
		if value == false then
			kv:remove(key)
		else
			kv:set(key, value)
		end
	end
	for storage, value in pairs(state.storages or {}) do
		p:setStorageValue(storage, value)
	end
	os.remove(FILE)
	t.check(kv:get("familiar-time-left") == (state.left or nil) and loadfile(FILE) == nil, "Bot Tester 3's familiar keys are as before, and the state file is gone")
	t.done()
end
