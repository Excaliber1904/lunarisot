-- The Phase Regalia: the art rounds' switches (the owner's R11, 2026-10-07; C4 step 4; deploy/quests/phase-regalia.md
-- 13.1). Proves: the eleven switches (each set's armor and weapons, then the client check); a round cannot go on before
-- the client check (S1's D-S1.3), an unknown name is refused; each switch is written to the table at once (who, when)
-- and only then counts; what can drop follows them (one round: its pieces; the client check off: nothing, whatever the
-- rounds say); the values come back from the table as the server reads it at startup (a reload of the library reads
-- the real table, unchanged by the test), unknown rows are ignored; a database that refuses the write leaves the switch
-- as it was (the error logged, caught here); and the gamemaster's /regalia rounds, round and clientcheck through the
-- real talkaction (captured), with their answers. Everything runs on a copy of the table (dropped at the end); the
-- real switches and table are never written. No bot needed (run.ps1 -Seconds 20 pr11_rounds).
local PR = PhaseRegalia
local TEST_TABLE = "lunaris_regalia_switches_test"

local function rows()
	local list = {}
	local resultId = db.storeQuery("SELECT `name`, `enabled`, `changed_at`, `changed_by` FROM `" .. TEST_TABLE .. "` ORDER BY `name`")
	if resultId then
		repeat
			list[Result.getString(resultId, "name")] = { on = Result.getNumber(resultId, "enabled"), at = Result.getNumber(resultId, "changed_at"), by = Result.getString(resultId, "changed_by") }
		until not Result.next(resultId)
		Result.free(resultId)
	end
	return list
end

local function count(map)
	local n = 0
	for _ in pairs(map) do
		n = n + 1
	end
	return n
end

local function droppableNames()
	local names = {}
	for _, piece in ipairs(PR.droppable()) do
		names[#names + 1] = piece.name
	end
	return table.concat(names, ", ")
end

return function(t)
	local god = t.player
	local realTable, realSwitches = PR.SWITCHES_TABLE, PR.switches
	local realError, realQuery = logger.error, db.query
	local realSend, realDialog = rawget(Player, "sendTextMessage"), rawget(Player, "showTextDialog")
	-- (the methods themselves: the wrappers call these, never Player.x, which is then the wrapper)
	local sendFn, dialogFn = Player.sendTextMessage, Player.showTextDialog
	local ok, err = pcall(function()
		-- the real table exists (made at startup) and is read as the server reads it
		local realRows, realOn = {}, {}
		local resultId = db.storeQuery("SELECT `name`, `enabled` FROM `lunaris_regalia_switches`")
		local tableThere = resultId ~= false
		if resultId then
			repeat
				realRows[#realRows + 1] = Result.getString(resultId, "name")
				if Result.getNumber(resultId, "enabled") == 1 then
					realOn[Result.getString(resultId, "name")] = true
				end
			until not Result.next(resultId)
			Result.free(resultId)
		else
			local check = db.storeQuery("SELECT COUNT(*) AS `n` FROM `lunaris_regalia_switches`")
			tableThere = check ~= false
			if check then
				Result.free(check)
			end
		end
		t.check(tableThere, "the table lunaris_regalia_switches exists (" .. #realRows .. " rows now)")

		-- the eleven switches
		local names = PR.switchNames()
		t.check(table.concat(names, " ") == "zenith-armor zenith-weapons ascendant-armor ascendant-weapons moonless-armor moonless-weapons waning-armor waning-weapons meridian-armor meridian-weapons client-check", "eleven switches: each set's armor and weapons, then the client check")

		db.query("DROP TABLE IF EXISTS `" .. TEST_TABLE .. "`")
		db.query("CREATE TABLE `" .. TEST_TABLE .. "` LIKE `lunaris_regalia_switches`")
		PR.SWITCHES_TABLE = TEST_TABLE
		PR.switches = {}
		t.check(#PR.droppable() == 0, "every switch off (an empty table): nothing can drop")

		-- the rules
		local okSet, why = PR.setSwitch("zenith-armor", true, "Tester")
		t.check(okSet == false and why == "client-check" and count(rows()) == 0 and not PR.switchOn("zenith-armor"), "a round before the client check: refused, nothing written")
		okSet, why = PR.setSwitch("zenith-boots", true, "Tester")
		t.check(okSet == false and why == "unknown" and count(rows()) == 0, "an unknown switch: refused")
		local before = os.time()
		okSet = PR.setSwitch(PR.CLIENT_CHECK, true, "Tester")
		local r = rows()[PR.CLIENT_CHECK]
		t.check(okSet == true and r ~= nil and r.on == 1 and r.by == "Tester" and r.at >= before and r.at <= os.time() and PR.switchOn(PR.CLIENT_CHECK), "the client check on: written at once (by Tester, now) and on")
		t.check(#PR.droppable() == 0, "...no round on: still nothing can drop")
		okSet = PR.setSwitch("zenith-armor", true, "Tester")
		t.check(okSet == true and rows()["zenith-armor"].on == 1 and droppableNames() == "zenith helm, zenith plate, zenith greaves", "zenith's armor round on: only " .. droppableNames())
		okSet = PR.setSwitch("meridian-weapons", true, "Tester")
		t.check(okSet == true and droppableNames() == "zenith helm, zenith plate, zenith greaves, meridian claws", "meridian's weapons too: the claws join (" .. droppableNames() .. ")")
		okSet = PR.setSwitch("meridian-weapons", false, "Tester")
		t.check(okSet == true and rows()["meridian-weapons"].on == 0 and droppableNames() == "zenith helm, zenith plate, zenith greaves", "meridian's weapons off again: written as off, the claws gone")

		-- a restart: the values come back from the table (the same function the library runs when it loads)
		PR.switches = {}
		t.check(#PR.droppable() == 0, "(the memory emptied, as before a restart)")
		db.query("INSERT INTO `" .. TEST_TABLE .. "` (`name`, `enabled`, `changed_at`, `changed_by`) VALUES ('zenith-boots', 1, 1, 'nobody')")
		PR.loadSwitches()
		t.check(PR.switchOn(PR.CLIENT_CHECK) and PR.switchOn("zenith-armor") and not PR.switchOn("meridian-weapons") and PR.switches["zenith-boots"] == nil and droppableNames() == "zenith helm, zenith plate, zenith greaves", "read back from the table: the client check and zenith's armor on, meridian's weapons off, an unknown row ignored")
		t.check(PR.switches["zenith-armor"].by == "Tester" and PR.switches["zenith-armor"].at >= before, "...with who set it and when")

		-- the client check off: nothing drops, whatever the rounds say
		okSet = PR.setSwitch(PR.CLIENT_CHECK, false, "Tester")
		t.check(okSet == true and PR.switchOn("zenith-armor") and #PR.droppable() == 0, "the client check off: zenith's armor round stays on, but nothing can drop")
		PR.setSwitch(PR.CLIENT_CHECK, true, "Tester")

		-- the database refuses the write: the switch stays as it was, the error is logged (caught here)
		local errors = {}
		logger.error = function(fmt, ...)
			errors[#errors + 1] = tostring(fmt)
		end
		db.query = function(q, ...)
			if type(q) == "string" and q:find("INSERT INTO `" .. TEST_TABLE .. "`", 1, true) then
				return false
			end
			return realQuery(q, ...)
		end
		okSet, why = PR.setSwitch("waning-armor", true, "Tester")
		db.query, logger.error = realQuery, realError
		t.check(okSet == false and why == "database" and not PR.switchOn("waning-armor") and rows()["waning-armor"] == nil and #errors == 1 and errors[1]:find("could not be written", 1, true) ~= nil, "the database refuses: waning's armor stays off, nothing written, the error logged")

		-- the gamemaster's verbs, through the real talkaction
		local captured = t.capture("data/scripts/talkactions/god/phase_regalia.lua")
		local cmd = captured[1]
		if t.check(cmd ~= nil and type(rawget(cmd, "onSay")) == "function" and god ~= nil, "the /regalia talkaction captured") then
			local said, dialogs = {}, {}
			rawset(Player, "sendTextMessage", function(self, messageType, message, ...)
				if self:getId() == god:getId() then
					said[#said + 1] = tostring(message)
				end
				return sendFn(self, messageType, message, ...)
			end)
			rawset(Player, "showTextDialog", function(self, itemId, text, ...)
				if self:getId() == god:getId() then
					dialogs[#dialogs + 1] = tostring(text)
					return true
				end
				return dialogFn(self, itemId, text, ...)
			end)
			local function say(param)
				local n = #said
				cmd.onSay(god, "/regalia", param)
				return said[n + 1] or ""
			end
			cmd.onSay(god, "/regalia", "rounds")
			local dialog = dialogs[1] or ""
			t.check(dialog:find("zenith-armor: on (set by Tester on ", 1, true) ~= nil and dialog:find("client-check: on (set by Tester", 1, true) ~= nil and dialog:find("waning-armor: off", 1, true) ~= nil and dialog:find("3 pieces can drop now.", 1, true) ~= nil, "/regalia rounds: each switch, who set it and when, and what can drop")
			local answer = say("round zenith weapons on")
			t.check(answer == "zenith-weapons is on. 9 pieces can drop now." and rows()["zenith-weapons"].by == god:getName(), "/regalia round zenith weapons on: \"" .. answer .. "\" (written with " .. god:getName() .. ")")
			answer = say("round zenit armor on")
			t.check(answer == "No round called zenit-armor. /regalia rounds lists them.", "a misspelt set: \"" .. answer .. "\"")
			answer = say("round zenith armor maybe")
			t.check(answer:find("^Use: /regalia") ~= nil, "on or off only: the usage")
			answer = say("clientcheck off")
			t.check(answer == "client-check is off. No piece drops now, whatever the rounds say." and #PR.droppable() == 0, "/regalia clientcheck off: \"" .. answer .. "\"")
			answer = say("round ascendant armor on")
			t.check(answer:find("^No round goes on before the client check") ~= nil and not PR.switchOn("ascendant-armor"), "a round while the client check is off: refused (\"" .. answer .. "\")")
			cmd.onSay(god, "/regalia", "list")
			t.check((dialogs[#dialogs] or ""):find("26 of 26 pieces exist in the game, 0 can drop now.", 1, true) ~= nil, "/regalia list: 26 of 26 exist, 0 can drop")
			rawset(Player, "sendTextMessage", realSend)
			rawset(Player, "showTextDialog", realDialog)
		end

		-- the library loaded again (as at startup) reads the real table, which the test never wrote
		PR.SWITCHES_TABLE = realTable
		local okLoad, loadErr = pcall(dofile, CORE_DIRECTORY .. "/libs/systems/phase_regalia.lua")
		local same = okLoad and count(realOn) == count((function()
			local on = {}
			for name, s in pairs(PR.switches) do
				if s.on then
					on[name] = true
				end
			end
			return on
		end)())
		for name in pairs(realOn) do
			same = same and PR.switchOn(name)
		end
		t.check(same == true, "the library loaded again reads the real table (" .. count(realOn) .. " switches on there)" .. (okLoad and "" or (": " .. tostring(loadErr))))
		realSwitches = PR.switches -- the real table's values, freshly read
	end)
	rawset(Player, "sendTextMessage", realSend)
	rawset(Player, "showTextDialog", realDialog)
	db.query, logger.error = realQuery, realError
	PR.SWITCHES_TABLE = realTable
	PR.switches = realSwitches
	db.query("DROP TABLE IF EXISTS `" .. TEST_TABLE .. "`")
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	t.check(PR.SWITCHES_TABLE == "lunaris_regalia_switches", "after the test: the real table again")
	t.done()
end
