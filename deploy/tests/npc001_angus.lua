-- NPC-001: Angus' spectral stone step (topic 32) must hand out the spectral stone and set the storages.
local ES = Storage.Quest.U7_6.ExplorerSociety
local KEYS = { ES.TheSpectralStone, ES.QuestLine, ES.SpectralStone, ES.SpectralStoneDoor }

return function(t)
	local npc = Npc("Angus")
	if not t.check(npc ~= nil, "Angus is spawned") then
		return t.done()
	end
	local home = t.player:getPosition()
	local saved = {}
	for _, key in ipairs(KEYS) do
		saved[key] = t.player:getStorageValue(key)
	end
	local stones = t.player:getItemCount(4840)

	t.player:setStorageValue(ES.TheSpectralStone, 52)
	t.player:setStorageValue(ES.QuestLine, 52)
	t.player:setStorageValue(ES.SpectralStone, 1)
	t.player:setStorageValue(ES.SpectralStoneDoor, -1)
	local p = npc:getPosition()
	t.player:teleportTo(Position(p.x + 1, p.y, p.z))

	t.talk({ "hi", "mission", "yes" }, function(t)
		t.check(t.player:getStorageValue(ES.TheSpectralStone) == 53, "TheSpectralStone = 53 (is " .. t.player:getStorageValue(ES.TheSpectralStone) .. ")")
		t.check(t.player:getStorageValue(ES.QuestLine) == 53, "QuestLine = 53")
		t.check(t.player:getStorageValue(ES.SpectralStoneDoor) == 1, "SpectralStoneDoor = 1")
		t.check(t.player:getItemCount(4840) == stones + 1, "got a spectral stone")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.player:removeItem(4840, t.player:getItemCount(4840) - stones)
		for key, value in pairs(saved) do
			t.player:setStorageValue(key, value)
		end
		t.player:teleportTo(home)
		t.done()
	end)
end
