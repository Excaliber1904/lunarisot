-- NPC-018: keywords with capitals or a '-' can be matched now: Kais answers "kais", Lothar "four-leaf clover".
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
		heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		return originalSay(self, message, npc, player, ...)
	end
	local function heardText(pattern)
		for _, line in ipairs(heard) do
			if line:find(pattern, 1, true) then
				return true
			end
		end
	end
	local home = t.player:getPosition()
	local function finish(t)
		NpcHandler.say = originalSay
		t.player:teleportTo(home)
		t.done()
	end
	if not t.check(standNextTo(t, "Kais"), "standing next to Kais") then
		return finish(t)
	end
	t.talk({ "hi", "kais" }, function(t)
		t.check(heardText("Kais the Bound"), "Kais answers 'kais'")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, function(t)
			if not t.check(standNextTo(t, "Lothar"), "standing next to Lothar") then
				return finish(t)
			end
			t.talk({ "hi", "four-leaf clover" }, function(t)
				t.check(heardText("nice little plant"), "Lothar answers 'four-leaf clover'")
				t.player:say("bye", TALKTYPE_PRIVATE_PN)
				t.after(1600, finish)
			end, 900)
		end)
	end, 900)
end
