-- G3 (chat G, the owner's D113, 2026-10-16): the server half of the Lunaris Client's NPC Dialog Window test, run by
-- deploy\ltc\feasibility\npc-window-run.ps1 on server 2 (run.ps1 -Server 2 -Seconds 300 g3_window_scene) while a test
-- client plays "Talk Tester" (deploy\ltc\feasibility\npc_window_test\). Puts the character beside Daniel Steelsoul
-- (Edron, safe) on a square with six free squares north or south of it, Daniel held still for the scene
-- (`setMoveLocked`), and tells its client "[talk-scene] ready <north|south>": the way to walk off. Then each time the
-- character stands on that square facing west (the client's
-- request), the next step:
--   1. "ebenizer": Ebenizer (a banker) stands within 2 squares of the character: two NPCs in one talk;
--   2. "chrystal": Ebenizer back where he was; the character beside Chrystal (Edron's post office, a merchant) with 10
--      gold coins more: the trade from the window (a label costs 1);
--   3. "done <labels> <gold>": the labels bought and the gold spent since step 2, as the server counts them; then
--      everything as it was (the character where it logged in, its gold and labels as before, both NPCs on their own
--      squares).
-- The character never starts The Curse Spreads (checked at the end). Everything is put back on every way out (the end
-- of the run included).
return function(t)
	local name = "Talk Tester"
	local CS = CurseSpreads
	local LABEL = 3507
	local function tell(p, text)
		p:sendTextMessage(MESSAGE_STATUS, "[talk-scene] " .. text)
		t.log("told the client: " .. text)
	end

	local function free(pos)
		local tile = Tile(pos)
		return tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE)
			and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getHouse() and tile:getCreatureCount() == 0
	end
	local DIRS = { north = { 0, -1 }, south = { 0, 1 } }
	-- a square beside the NPC with a free way of six squares north or south of it
	local function besideWithWay(player, npc)
		local p = npc:getPosition()
		for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
			local pos = Position(p.x + d[1], p.y + d[2], p.z)
			if free(pos) then
				for word, w in pairs(DIRS) do
					local clear = true
					for i = 1, 6 do
						if not free(Position(pos.x + w[1] * i, pos.y + w[2] * i, pos.z)) then
							clear = false
							break
						end
					end
					if clear and player:teleportTo(pos) and player:getPosition() == pos then
						return pos, word
					end
				end
			end
		end
		return nil
	end
	local function beside(player, npc)
		local p = npc:getPosition()
		for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
			local pos = Position(p.x + d[1], p.y + d[2], p.z)
			if free(pos) and player:teleportTo(pos) and player:getPosition() == pos then
				return pos
			end
		end
		return nil
	end

	-- what is put back
	local home, spot, way
	local moved = {} -- NPC name -> its square before
	-- the NPCs' spawn squares (data-otservbr-global/world/otservbr-npc.xml), the centre each walks around: put back as
	-- that (Canary has no getter for it; G3's review: the square an NPC stood on moved its walk centre run by run)
	local SPAWN = { ["Daniel Steelsoul"] = Position(33192, 31796, 7), ["Ebenizer"] = Position(33173, 31801, 7) }
	local before -- the character's gold, bank and labels before the trade step
	local restored = false
	local function putBack()
		if restored then
			return
		end
		restored = true
		-- (Daniel free to walk again first: a creature that is move-locked can't be teleported either)
		local daniel = Npc("Daniel Steelsoul")
		if daniel then
			daniel:setMoveLocked(false)
		end
		for npcName, pos in pairs(moved) do
			local npc = Npc(npcName)
			if npc then
				npc:teleportTo(pos)
				npc:setMasterPos(SPAWN[npcName] or pos)
			end
		end
		local p = Player(name)
		if p then
			if before then
				local labels = p:getItemCount(LABEL) - before.labels
				if labels > 0 then
					p:removeItem(LABEL, labels)
				end
				p:setBankBalance(before.bank)
				local gold = p:getMoney() - before.gold
				if gold > 0 then
					p:removeMoney(gold)
				end
				t.log(string.format("put back: gold %d (was %d), bank %d, labels %d", p:getMoney(), before.gold, p:getBankBalance(), p:getItemCount(LABEL)))
			end
			if home then
				p:teleportTo(home)
			end
		end
	end
	local finish = t.done
	t.done = function()
		putBack()
		t.done = finish
		finish()
	end

	local step, armed = 0, false
	local deadline = os.time() + 270
	local function poll(t)
		local p = Player(name)
		if not p then
			t.check(false, name .. " stayed online through the test")
			return t.done()
		end
		if os.time() > deadline then
			t.check(false, "the client asked for every step before the time ran out (step " .. step .. ")")
			return t.done()
		end
		local facing = p:getDirection()
		if facing ~= DIRECTION_WEST then
			armed = true
		elseif armed and p:getPosition() == spot then
			armed = false
			step = step + 1
			if step == 1 then
				local eben = Npc("Ebenizer")
				local placed = false
				if eben and not moved.Ebenizer then
					moved.Ebenizer = eben:getPosition()
					local w = DIRS[way]
					-- (a square next to the character first: Ebenizer walks 2 squares around it and must stay within 4)
					for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 2, 0 }, { -2, 0 } }) do
						local pos = Position(spot.x + d[1], spot.y + d[2], spot.z)
						-- (not on the way off)
						if not (d[1] == 0 and d[2] * w[2] > 0) and free(pos) and eben:teleportTo(pos) and eben:getPosition() == pos then
							eben:setMasterPos(pos)
							placed = true
							break
						end
					end
				end
				t.check(placed, "Ebenizer stands within 2 squares of the character")
				tell(p, "ebenizer")
			elseif step == 2 then
				local eben = Npc("Ebenizer")
				if eben and moved.Ebenizer then
					eben:teleportTo(moved.Ebenizer)
					eben:setMasterPos(SPAWN.Ebenizer)
					moved.Ebenizer = nil
				end
				local chrystal = Npc("Chrystal")
				before = { gold = p:getMoney(), bank = p:getBankBalance(), labels = p:getItemCount(LABEL) }
				local at = chrystal and beside(p, chrystal)
				if not t.check(at ~= nil, name .. " stands beside Chrystal") then
					return t.done()
				end
				spot = at
				p:addMoney(10)
				local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
				t.log(string.format("gave 10 gold: %d now (was %d), bank %d; backpack %s, free capacity %d", p:getMoney(), before.gold, before.bank,
					backpack and tostring(backpack:getId()) or "none", p:getFreeCapacity()))
				tell(p, "chrystal")
			else
				t.check(CS == nil or CS.stage(p) == 0, name .. " has not started The Curse Spreads (stage " .. tostring(CS and CS.stage(p)) .. ")")
				-- (the trade as the server counts it, before it is put back)
				local bought, spent = 0, 0
				if before then
					bought = p:getItemCount(LABEL) - before.labels
					spent = before.gold + before.bank + 10 - p:getMoney() - p:getBankBalance()
				end
				putBack()
				tell(p, string.format("done %d %d", bought, spent))
				return t.after(2000, function(t)
					t.done()
				end)
			end
		end
		t.after(250, poll)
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
		t.after(3000, function(t)
			local p1, daniel = Player(name), Npc("Daniel Steelsoul")
			if not t.check(p1 ~= nil and daniel ~= nil and Npc("Ebenizer") ~= nil and Npc("Chrystal") ~= nil, name .. " is online, Daniel Steelsoul, Ebenizer and Chrystal are spawned") then
				return t.done()
			end
			-- (the spawn squares above still the spawn file's: each NPC within its walk radius, 2, of its square)
			for npcName, pos in pairs(SPAWN) do
				local at = Npc(npcName):getPosition()
				if not t.check(at.z == pos.z and math.max(math.abs(at.x - pos.x), math.abs(at.y - pos.y)) <= 2, npcName .. " walks around its spawn square " .. pos.x .. "," .. pos.y .. "," .. pos.z .. " (now " .. at.x .. "," .. at.y .. ")") then
					return t.done()
				end
			end
			if not t.check(CS == nil or CS.stage(p1) == 0, name .. " has not started The Curse Spreads (stage 0)") then
				return t.done()
			end
			home = p1:getPosition()
			-- (Daniel walks up to 2 squares around his spawn: held still for the scene, before the character's square and its
			-- way off are chosen, so he neither walks off nor into that way (a run of 2026-10-17 02:55: he stepped into it and
			-- the walk-off stopped after one step; lesson L94); free again and his walk centre his spawn at the end)
			moved["Daniel Steelsoul"] = daniel:getPosition()
			daniel:setMoveLocked(true)
			daniel:setMasterPos(daniel:getPosition())
			spot, way = besideWithWay(p1, daniel)
			if not t.check(spot ~= nil, name .. " stands beside Daniel Steelsoul with a free way north or south") then
				return t.done()
			end
			p1:setDirection(DIRECTION_NORTH)
			tell(p1, "ready " .. way)
			t.after(250, poll)
		end)
	end
	waitOnline(t)
end
