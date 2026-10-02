-- An Ancient Feud, the phrase for real, part 3 of 3 (see af4_phrase_setup.lua): GOD's client said "The sun guides our
-- hearts. The moon guards our dreams" next to the door: GOD now holds the door's key. GOD's storages and place go back.
local AF = AncientFeud

return function(t)
	local god = t.player
	local saved = AncientFeudPhraseTest
	t.check(saved ~= nil, "part 1 ran before")
	t.check(god:getStorageValue(AF.DOOR) == 1, "said in normal chat by the client next to the door, the phrase gave GOD the sanctum door's key (" .. god:getStorageValue(AF.DOOR) .. ")")
	if saved then
		god:setStorageValue(AF.STORAGE.Questline, saved.stage)
		god:setStorageValue(AF.DOOR, saved.door)
		god:teleportTo(saved.home)
		AncientFeudPhraseTest = nil
	end
	t.check(god:getStorageValue(AF.STORAGE.Questline) == (saved and saved.stage or -1), "GOD's quest storages and place put back")
	t.done()
end
