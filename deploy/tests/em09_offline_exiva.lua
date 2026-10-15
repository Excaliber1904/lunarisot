-- run.ps1 -Server 2 -Seconds 20 em09_offline_exiva (only through deploy\tests\em_gold.ps1: once while "Gold Tester" is online, once after its logout)
-- Engine chat M, m09 (C4's finding (15), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part B1): an offline save wrote
-- the defaults over a player's own Exiva settings. A player loaded offline (the reward chest's offline participants, a
-- Market sale to an offline seller, Game.getOfflinePlayer) gets no Exiva settings (IOLoginData::loadOnlyDataForOnline-
-- Player), while IOLoginDataSave::savePlayerFirst saved them at every save: five flags back to "allowed", both lists
-- emptied (found by pr8_drop: Bot Tester 2's flags went from 3000 to 3001). With m09 only an online player's save writes
-- them.
-- The tester's settings live in the key-value store (player.<id>.exiva-restrictions.*). E1, offline: the five flags set
-- to "not allowed" there, the tester loaded offline and saved: the flags stay. E2, online (what must not change): the
-- online save writes the player's settings over the store's, as before. E3, after the logout (what must not change
-- either): the logout save still writes them; and (m11, found by E3) a relog reads them as they were written. E4 (m09's
-- review, the same rule): the player's conditions (a spell cooldown given in the online run) survive the offline save.
-- On the engine before m09 (exe 79C7FE86) E1 fails (the flags back to "allowed"), and E4 before m09's second version
-- (exe 21BCDAA0: the conditions wiped, 28 bytes to 0). Before m11 (exe 1FE89F9C, m01-m09) E3 fails when em02's relog
-- ran first: the five flags that are "allowed" by default read back as "not allowed". E2 passes on all.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local FLAGS = { "allowAll", "allowOwnGuild", "allowOwnParty", "allowVipList", "allowPlayerWhitelist", "allowGuildWhitelist" }
-- the engine's defaults (Player::ExivaRestrictions): every case sets each flag to the other value
local DEFAULT = { allowAll = false, allowOwnGuild = true, allowOwnParty = true, allowVipList = true, allowPlayerWhitelist = true, allowGuildWhitelist = true }

return function(t)
	local id
	local query = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = " .. db.escapeString(EM.NAME))
	if query then
		id = Result.getNumber(query, "id")
		Result.free(query)
	end
	if not t.check(id ~= nil and id > 0, EM.NAME .. " is in the database") then
		return t.done()
	end
	local scope = kv.scoped("player." .. id):scoped("exiva-restrictions")
	-- every flag the other way from the default
	local function setOpposite()
		for _, flag in ipairs(FLAGS) do
			scope:set(flag, not DEFAULT[flag])
		end
	end
	local function read()
		local values = {}
		for _, flag in ipairs(FLAGS) do
			values[#values + 1] = flag .. "=" .. tostring(scope:get(flag))
		end
		return table.concat(values, ", ")
	end
	-- whether every flag in the store is the default (or, with `opposite`, the other way)
	local function allAre(opposite)
		for _, flag in ipairs(FLAGS) do
			local want = DEFAULT[flag]
			if opposite then
				want = not want
			end
			if scope:get(flag) ~= want then
				return false
			end
		end
		return true
	end

	-- the bytes of the player's conditions in the database (E4)
	local function conditionBytes()
		local result = db.storeQuery("SELECT LENGTH(`conditions`) AS `n` FROM `players` WHERE `id` = " .. id)
		local n = result and Result.getNumber(result, "n") or -1
		if result then
			Result.free(result)
		end
		return n
	end

	local online = EM.tester()
	if online then
		-- (E4's condition: a spell cooldown, which the server keeps over a logout; no spell has the number 254)
		local cooldown = Condition(CONDITION_SPELLCOOLDOWN, CONDITIONID_DEFAULT)
		cooldown:setParameter(CONDITION_PARAM_SUBID, 254)
		cooldown:setParameter(CONDITION_PARAM_TICKS, 10 * 60 * 1000)
		online:addCondition(cooldown)
		-- E2: the online save writes the player's own settings (loaded at its login: the defaults, it has set none)
		setOpposite()
		t.check(online:save() == true, "E2: Gold Tester, online, is saved")
		t.check(allAre(false), "E2: the online save writes the player's settings over the store's, as before (" .. read() .. ")")
	else
		-- E3: the logout save is an online one (the player keeps its id until it is gone): it wrote the player's settings
		-- again after the online run removed them. With em02 in the run the tester logged out and in again before: the
		-- settings the first logout wrote were read at that login, and the last logout wrote them as read (m11: a flag
		-- written as a boolean was read back as "not allowed")
		t.check(allAre(false), "E3: the logout save wrote the player's settings again, the online run had removed them, and a relog read them as written: the defaults (" .. read() .. ")")
		-- E1: offline: the store's settings are the player's own; a save of the player loaded offline leaves them
		setOpposite()
		local before = conditionBytes()
		t.check(before > 0, "E4: the player's conditions are in the database (the spell cooldown of the online run, " .. before .. " bytes)")
		local p = Game.getOfflinePlayer(EM.NAME)
		if not t.check(p ~= nil, "E1: Gold Tester loaded offline") then
			return t.done()
		end
		t.check(p:save() == true, "E1: the offline Gold Tester is saved")
		t.check(allAre(true), "E1: the offline save keeps the player's Exiva settings, none back to its default (" .. read() .. ")")
		-- E4 (m09's review): the conditions an offline player loaded are saved again, not wiped
		t.check(conditionBytes() == before, "E4: the offline save keeps the player's conditions (" .. before .. " -> " .. conditionBytes() .. " bytes)")
	end
	-- (the keys go with the tester: em_tester_keys.lua removes every player.<id>.* key after this)
	for _, flag in ipairs(FLAGS) do
		scope:remove(flag)
	end
	t.done()
end
