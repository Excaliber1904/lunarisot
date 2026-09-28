-- NPC-019: temple NPCs recognise the blessings the player has (Azalea: spiritual shielding yes, embrace no).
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
	local counts = {}
	for id = 1, 8 do
		counts[id] = t.player:getBlessingCount(id)
		if counts[id] > 0 then
			t.player:removeBlessing(id, counts[id])
		end
	end
	t.player:addBlessing(5, 1) -- spiritual shielding only
	local heard = {}
	local originalSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		return originalSay(self, message, npc, player, ...)
	end
	local home = t.player:getPosition()
	local function finish(t)
		NpcHandler.say = originalSay
		for id = 1, 8 do
			local now = t.player:getBlessingCount(id)
			if now > counts[id] then
				t.player:removeBlessing(id, now - counts[id])
			elseif now < counts[id] then
				t.player:addBlessing(id, counts[id] - now)
			end
		end
		t.player:teleportTo(home)
		t.done()
	end
	if not t.check(standNextTo(t, "Azalea"), "standing next to Azalea") then
		return finish(t)
	end
	t.talk({ "hi", "spiritual", "embrace" }, function(t)
		local all = table.concat(heard, " | ")
		t.check(all:find("I see you received the spiritual shielding", 1, true) ~= nil, "spiritual: she sees it")
		t.check(all:find("provided you with the Embrace", 1, true) == nil, "embrace: she does not claim it")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, finish)
	end, 900)
end
