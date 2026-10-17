-- G1 (chat G, D113, 2026-10-16): the server half of the Lunaris Client's NPC talk test, run by
-- deploy\ltc\feasibility\npc-talk-run.ps1 on server 2 (run.ps1 -Server 2 -Seconds 240 g1_talk_scene) while a test
-- client plays "Talk Tester" (deploy\ltc\feasibility\npc_talk_test\). Waits for the character, puts it beside Daniel
-- Steelsoul (Edron castle, safe) and tells its client "[talk-scene] ready"; the client says "hi", "curse" (his five-part
-- question: the character never holds The Curse Spreads), "no" and "bye". What Daniel sends the character is logged as
-- the engine is asked to send it: "SENT <part> <mode> <text>" (his first part of a moment by Npc.say, mode 10; every
-- further one by the library's Npc.sayNpcFrom, CipSoft's NPC_FROM, mode 11). 45 s after "ready" the character goes back
-- where it logged in and the client is told "[talk-scene] done". The quest is checked untouched (stage 0).
return function(t)
	local name = "Talk Tester"
	local CS = CurseSpreads
	local function tell(p, text)
		p:sendTextMessage(MESSAGE_STATUS, "[talk-scene] " .. text)
		t.log("told the client: " .. text)
	end

	-- what Daniel sends the character: Npc.say and Npc.sayNpcFrom, every call forwarded as it came
	local rawSay, rawFrom = rawget(Npc, "say"), rawget(Npc, "sayNpcFrom")
	local sayFn = Npc.say
	local testerId, parts = nil, 0
	local function record(npc, who, text, mode)
		pcall(function()
			if testerId and who == testerId and npc:getName() == "Daniel Steelsoul" then
				parts = parts + 1
				t.log(string.format("SENT %d %d %s", parts, mode, tostring(text)))
			end
		end)
	end
	rawset(Npc, "say", function(self, ...)
		local text, _, _, target = ...
		record(self, type(target) == "number" and target or (type(target) == "userdata" and target:getId()), text, 10)
		return sayFn(self, ...)
	end)
	rawset(Npc, "sayNpcFrom", function(self, player, text)
		record(self, player and player:getId(), text, 11)
		return rawFrom(self, player, text)
	end)
	local home
	local finish = t.done
	t.done = function()
		if rawget(Npc, "say") ~= rawSay then
			rawset(Npc, "say", rawSay)
		end
		if rawget(Npc, "sayNpcFrom") ~= rawFrom then
			rawset(Npc, "sayNpcFrom", rawFrom)
		end
		t.done = finish
		finish()
	end

	local function beside(player, npc)
		local p = npc:getPosition()
		for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 0, 2 }, { 2, 0 }, { -2, 0 }, { 0, -2 } }) do
			local pos = Position(p.x + d[1], p.y + d[2], p.z)
			local tile = Tile(pos)
			if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getHouse() and not tile:getTopCreature() then
				if player:teleportTo(pos) and player:getPosition() == pos then
					return true
				end
			end
		end
		return false
	end

	local tries = 0
	local function waitOnline(t)
		local p = Player(name)
		if not p then
			tries = tries + 1
			if tries > 150 then
				t.check(false, name .. " came online within 150 s")
				return t.done()
			end
			return t.after(1000, waitOnline)
		end
		-- (a moment after the login)
		t.after(3000, function(t)
			local p1, npc = Player(name), Npc("Daniel Steelsoul")
			if not t.check(p1 ~= nil and npc ~= nil, name .. " is online and Daniel Steelsoul is spawned") then
				return t.done()
			end
			if not t.check(CS ~= nil and CS.stage(p1) == 0, name .. " has not started The Curse Spreads (stage 0)") then
				return t.done()
			end
			testerId, home = p1:getId(), p1:getPosition()
			if not t.check(beside(p1, npc), name .. " stands beside Daniel Steelsoul") then
				return t.done()
			end
			tell(p1, "ready")
			t.after(45000, function(t)
				local p2 = Player(name)
				if not t.check(p2 ~= nil, name .. " stayed online through the talk") then
					return t.done()
				end
				t.check(CS.stage(p2) == 0, "after \"no\" the quest is untouched (stage " .. tostring(CS.stage(p2)) .. ")")
				t.check(parts >= 5, "the server sent Daniel's parts (" .. parts .. " SENT lines)")
				p2:teleportTo(home)
				tell(p2, "done")
				t.after(2000, function(t)
					t.done()
				end)
			end)
		end)
	end
	waitOnline(t)
end
