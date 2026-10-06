-- The Almanac of the Dark Orders, the Moon Hunts' "Hall of Phases" (design 9, 10.5; test al8_hunt of section 11): the
-- hunt exists (list 4: level 200, 700 kills, 4 Moon Marks; the four creatures of the catacombs, which all load, and
-- each counts for it); Orion lists it only to a character who has entered the crypt (Seal 1+; the level faked to 250)
-- and refuses it before ("You have not found the Hall of Phases yet."); taken with Seal 1 (when a slot is free) and
-- dropped again. The website's hunt catalog lists it. Bot Tester 1's Moon Hunts rows are put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 20 al8_hunt).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local MH = MoonHunts
local ID = "hall-of-phases"
local CREATURES = { "moonbound werehyaena", "moonbound shaman", "phase keeper", "moonwailer" }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local record = AL.begin(bot)
	local s = MH.state(bot) or MH.load(bot)
	local hadEntry = s.hunts[ID] ~= nil
	local storages = { [MH.STORAGE_STARTED] = bot:getStorageValue(MH.STORAGE_STARTED) }
	for _, key in ipairs(MH.STORAGE_SLOTS) do
		storages[key] = bot:getStorageValue(key)
	end
	local undoLevel = AL.fake(bot, "getLevel", 250)
	local ok, err = pcall(function()
		local hunt = MH.byId[ID]
		t.check(hunt ~= nil and hunt.list == 4 and hunt.level == 200 and hunt.kills == 700 and hunt.marks == 4 and hunt.name == "Hall of Phases", "the hunt: Hall of Phases, list 4 (level 200), 700 kills, 4 Moon Marks")
		local all = true
		for _, name in ipairs(CREATURES) do
			local counted = false
			for _, h in ipairs(MH.byCreature[name] or {}) do
				counted = counted or h.id == ID
			end
			all = all and MonsterType(name) ~= nil and counted
		end
		t.check(all and hunt and #hunt.creatures == #CREATURES, "its four creatures exist and each counts for it")
		local function listed()
			for _, h in ipairs(MH.available(bot)) do
				if h.id == ID then
					return true
				end
			end
			return false
		end
		bot:setStorageValue(A.STORAGE.Seal, -1)
		t.check(not listed(), "not entered the crypt: Orion does not list it")
		local took, text = MH.take(bot, ID)
		t.check(not took and text == "You have not found the Hall of Phases yet.", "not entered: taking it is refused: \"" .. tostring(text) .. "\"")
		bot:setStorageValue(A.STORAGE.Seal, 1)
		t.check(listed() or (s.hunts[ID] and s.hunts[ID].slot > 0), "Seal 1: Orion lists it")
		if MH.freeSlot(s) and not (s.hunts[ID] and s.hunts[ID].slot > 0) then
			took, text = MH.take(bot, ID)
			t.check(took and text:find("The Hall of Phases hunt is yours: 700 kills of", 1, true) ~= nil, "Seal 1: taken: \"" .. tostring(text):sub(1, 80) .. "...\"")
			local dropped = MH.drop(bot, ID)
			t.check(dropped, "and dropped again")
		else
			t.log("the bot's three hunt slots are full: the take is not tried")
		end
		local resultId = db.storeQuery("SELECT `name`, `list`, `kills`, `min_level` FROM `lunaris_hunts_catalog` WHERE `hunt_id` = " .. db.escapeString(ID))
		local row
		if resultId then
			row = { name = Result.getString(resultId, "name"), list = Result.getNumber(resultId, "list"), kills = Result.getNumber(resultId, "kills"), level = Result.getNumber(resultId, "min_level") }
			Result.free(resultId)
		end
		t.check(row ~= nil and row.name == "Hall of Phases" and row.list == 4 and row.kills == 700 and row.level == 200, "the website's hunt catalog lists it")
	end)
	undoLevel()
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	-- the hunt's entry and row go if the bot never had them (after the asynchronous writes of take and drop)
	local guid = bot:getGuid()
	t.after(1500, function(t)
		if not hadEntry and s.hunts[ID] then
			s.hunts[ID] = nil
			s.dirty[ID] = nil
		end
		if not hadEntry then
			db.query(string.format("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` = %d AND `hunt_id` = %s", guid, db.escapeString(ID)))
		end
		local b = Player(guid)
		if b then
			for key, value in pairs(storages) do
				if b:getStorageValue(key) ~= value then
					b:setStorageValue(key, value)
				end
			end
			local fixed = AL.finish(b, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		end
		local resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n` FROM `lunaris_hunts_progress` WHERE `player_id` = %d AND `hunt_id` = %s", guid, db.escapeString(ID)))
		local rows = resultId and Result.getNumber(resultId, "n") or 0
		if resultId then
			Result.free(resultId)
		end
		t.check(hadEntry or (s.hunts[ID] == nil and rows == 0), "the bot's Moon Hunts as before (no Hall of Phases entry or row)")
		t.done()
	end)
end
