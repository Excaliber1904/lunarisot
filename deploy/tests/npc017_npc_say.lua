-- NPC-017: lines that were said with the wrong arguments are heard: Inigo's hints (one at a time) and Seymour's
-- destiny (a keyword action, which now gets the npc).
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
	local heard = {}
	local originalSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return originalSay(self, message, npc, player, ...)
	end
	local function count(pattern)
		local n = 0
		for _, line in ipairs(heard) do
			if line:find(pattern, 1, true) then
				n = n + 1
			end
		end
		return n
	end
	local home = t.player:getPosition()
	-- Seymour guesses a destiny only once per character: start from "never asked", put the old value back after
	local destiny = t.player:getStorageValue(Storage.RookgaardDestiny)
	t.player:setStorageValue(Storage.RookgaardDestiny, -1)
	local function finish(t)
		NpcHandler.say = originalSay
		t.player:setStorageValue(Storage.RookgaardDestiny, destiny)
		t.player:teleportTo(home)
		t.done()
	end
	if not t.check(standNextTo(t, "Inigo"), "standing next to Inigo") then
		return finish(t)
	end
	t.talk({ "hi", "hints", "hints" }, function(t)
		-- where the hints start depends on earlier talks since the last restart (Inigo keeps it per player in his file)
		t.check(#heard >= 3 and heard[#heard] ~= heard[#heard - 1], "Inigo: a hint, then the next (" .. #heard .. " lines)")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, function(t)
			if not t.check(standNextTo(t, "Seymour"), "standing next to Seymour") then
				return finish(t)
			end
			heard = {}
			t.talk({ "hi", "yes", "destiny", "yes" }, function(t)
				t.check(count("let me look at you") == 1, "Seymour tells the destiny")
				t.player:say("bye", TALKTYPE_PRIVATE_PN)
				t.after(1600, finish)
			end, 900)
		end)
	end, 900)
end
