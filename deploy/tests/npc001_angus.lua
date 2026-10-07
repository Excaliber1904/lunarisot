-- NPC-001: Angus' spectral stone step (topic 32) must hand out the spectral stone and set the storages.
local ES = Storage.Quest.U7_6.ExplorerSociety
-- (P0-D, 2026-10-07: the explorer's missions come one after another, so the step needs the ranks and missions before it;
-- lib/quests/the_explorer_society.lua)
local KEYS = { ES.TheSpectralStone, ES.QuestLine, ES.SpectralStone, ES.SpectralStoneDoor, ES.JoiningTheExplorers, ES.TheIceDelivery, ES.TheButterflyHunt,
	ES.ThePlantCollection, ES.TheLizardUrn, ES.TheBonelordSecret, ES.TheOrcPowder, ES.TheElvenPoetry, ES.TheMemoryStone, ES.TheRuneWritings,
	ES.TheEctoplasm, ES.TheSpectralDress }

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

	for key, value in pairs({ JoiningTheExplorers = 5, TheIceDelivery = 8, TheButterflyHunt = 17, ThePlantCollection = 26, TheLizardUrn = 29,
		TheBonelordSecret = 32, TheOrcPowder = 35, TheElvenPoetry = 38, TheMemoryStone = 41, TheRuneWritings = 44, TheEctoplasm = 47, TheSpectralDress = 50 }) do
		t.player:setStorageValue(ES[key], value)
	end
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
