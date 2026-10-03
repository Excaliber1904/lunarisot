-- Lunaris Client Wheel of Destiny suite, server side (D52). Runs while a test build of the Lunaris Client plays
-- "Wheel Tester" with the client timeline deploy/ltc/feasibility/wheel_suite.lua (same seconds, counted from the
-- character's login), via deploy/ltc/feasibility/wheel-run.ps1.
--
-- Round 1, the wheel message (0x5F) and our client's own parser of it:
--   T+6   one network packet with three messages back to back: a whole wheel message with known values, a second
--         one for a character who may not use the wheel, and a text message. OTClient 4.1's own parser read past the
--         first and threw the rest of the packet away; ours must read each exactly (the client checks every field)
--   T+12  the client asks for the real wheel (a level 120 Elite Knight: 70 points from levels)
--   T+16  the character becomes an unpromoted knight; T+18 the client asks again: "may not use" (no reason sent)
--   T+22  promoted again
local NAME = "Wheel Tester"

-- the crafted wheel message: the client timeline expects exactly these values (wheel_suite.lua, crafted())
local function addCraftedWheel(msg, ownerId)
	msg:addByte(0x5F)
	msg:addU32(ownerId)
	msg:addByte(1) -- may use
	msg:addByte(2) -- may only add (outside a temple)
	msg:addByte(1) -- knight
	msg:addU16(70) -- points from levels
	msg:addU16(13) -- extra points (one scroll)
	local slots = { [9] = 75, [14] = 30, [15] = 50, [16] = 20, [36] = 200 }
	for i = 1, 36 do
		msg:addU16(slots[i] or 0)
	end
	msg:addU16(1) -- scrolls used
	msg:addU16(43949)
	msg:addByte(13)
	msg:addByte(0) -- the monk quest's points
	msg:addByte(2) -- socketed gems
	msg:addU16(1)
	msg:addU16(0)
	msg:addU16(3) -- revealed gems
	for _, gem in ipairs({ { 0, 0, 0, 2, { 31, 9, 4 } }, { 1, 1, 3, 0, { 48 } }, { 2, 0, 1, 1, { 37, 5 } } }) do
		msg:addU16(gem[1])
		msg:addByte(gem[2])
		msg:addByte(gem[3])
		msg:addByte(gem[4])
		for _, mod in ipairs(gem[5]) do
			msg:addByte(mod)
		end
	end
	msg:addByte(46) -- basic mods: every id 0-48 but 32, 42 and 43, grade = id % 4
	for id = 0, 48 do
		if id ~= 32 and id ~= 42 and id ~= 43 then
			msg:addByte(id)
			msg:addByte(id % 4)
		end
	end
	msg:addByte(23) -- supreme mods: 0-22, grade = (id * 3) % 4
	for id = 0, 22 do
		msg:addByte(id)
		msg:addByte((id * 3) % 4)
	end
end

return function(t)
	local start
	local function player()
		return Player(NAME)
	end
	local function at(seconds, label, fn)
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), function(t)
			local p = player()
			if not p then
				t.log(string.format("T+%d %s: %s is not online", seconds, label, NAME))
				return
			end
			-- (a step returns a text when it passed, or false and what it found)
			local ok, err, found = pcall(fn, p)
			if not ok or err == false then
				t.check(false, string.format("T+%d %s%s", seconds, label, ok and (found and (": " .. tostring(found)) or "") or (": " .. tostring(err))))
			elseif type(err) == "string" then
				t.check(true, string.format("T+%d %s: %s", seconds, label, err))
			else
				t.log(string.format("T+%d %s", seconds, label))
			end
		end)
	end

	local function schedule()
		at(6, "one packet: a wheel message, a second one and a text message", function(p)
			local msg = NetworkMessage()
			addCraftedWheel(msg, p:getId())
			msg:addByte(0x5F) -- a character who may not use the wheel: the message ends after "may use"
			msg:addU32(p:getId())
			msg:addByte(0)
			msg:addByte(0xB4) -- a text message (green, in the game window and the console)
			msg:addByte(MESSAGE_LOOK)
			msg:addString("[wheel-suite] the message after the wheel")
			msg:sendToPlayer(p)
			msg:delete()
			return "sent (the client checks what arrived)"
		end)
		at(11, "the real wheel: a level 120 Elite Knight", function(p)
			local found = string.format("level %d, vocation %d", p:getLevel(), p:getVocation():getId())
			return p:getLevel() == 120 and p:getVocation():getId() == 8 and found, found
		end)
		at(16, "an unpromoted knight now", function(p)
			p:setVocation(Vocation(4))
			return p:getVocation():getId() == 4 and "vocation 4", string.format("vocation %d", p:getVocation():getId())
		end)
		at(22, "promoted again", function(p)
			p:setVocation(Vocation(8))
			return p:getVocation():getId() == 8 and "vocation 8", string.format("vocation %d", p:getVocation():getId())
		end)
		t.after(math.max(0, (start + 26) * 1000 - os.time() * 1000), function(t)
			t.done()
		end)
	end

	local waited = 0
	local function wait(t)
		if player() then
			start = os.time()
			t.log(NAME .. " logged in, starting the timeline")
			return schedule()
		end
		waited = waited + 1
		if waited > 240 then
			t.check(false, NAME .. " logged in within 120 s")
			return t.done()
		end
		t.after(500, wait)
	end
	t.after(0, wait)
end
