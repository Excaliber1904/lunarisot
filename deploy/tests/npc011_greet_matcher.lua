-- NPC-011: greet keywords match whole words: Seymour answers "hint" during a conversation (the "hi" greet swallowed it),
-- and Dixi greets men as well.
local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

return function(t)
	t.check(FocusModule.messageMatcherDefault({ "hi" }, "hi") and not FocusModule.messageMatcherDefault({ "hi" }, "hint"), "matcher: 'hi' matches hi, not hint")
	local said = {}
	local originalSay = NpcHandler.say
	NpcHandler.say = function(self, message, ...)
		said[#said + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		return originalSay(self, message, ...)
	end
	local home = t.player:getPosition()
	if not t.check(standNextTo(t, "Seymour"), "standing next to Seymour") then
		NpcHandler.say = originalSay
		return t.done()
	end
	t.talk({ "hi", "yes", "hint" }, function(t)
		local afterGreet = said[#said] or ""
		t.check(#said >= 3 and not afterGreet:find("Welcome to the Academy", 1, true) and not afterGreet:find("Brilliant", 1, true) and not afterGreet:find("nonsense", 1, true), "Seymour answered 'hint' (" .. #said .. " lines): " .. afterGreet:sub(1, 60))
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, function(t)
			if not t.check(standNextTo(t, "Dixi"), "standing next to Dixi") then
				NpcHandler.say = originalSay
				t.player:teleportTo(home)
				return t.done()
			end
			said = {}
			t.talk({ "hi" }, function(t)
				local expected = t.player:getSex() == PLAYERSEX_MALE and "Good day, Sir" or "Good day, Ma'am"
				t.check(said[1] and said[1]:find(expected, 1, true), "Dixi greets: " .. tostring(said[1]))
				t.player:say("bye", TALKTYPE_PRIVATE_PN)
				NpcHandler.say = originalSay
				t.after(1600, function(t)
					t.player:teleportTo(home)
					t.done()
				end)
			end, 900)
		end)
	end, 900)
end
