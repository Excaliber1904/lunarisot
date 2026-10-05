-- An Ancient Feud, the phrase for real (deploy/LION-SANCTUM-DESIGN.md), part 1 of 3:
--   run.ps1 -Seconds 40 af4_phrase_setup "@say The sun guides our hearts. The moon guards our dreams" af4_phrase_check
-- GOD (whom monsters ignore) is put next to the Lion Sanctum's door at the quest's ritual step without the door's key;
-- then GOD's client says the phrase in normal chat (the talkaction listener in ancient_feud_events.lua) and part 3
-- checks the key and puts everything back.
local AF = AncientFeud

return function(t)
	local god = t.player
	AncientFeudPhraseTest = {
		home = god:getPosition(),
		stage = god:getStorageValue(AF.STORAGE.Questline),
		door = god:getStorageValue(AF.DOOR),
		started = god:getStorageValue(Storage.Quest.U10_80.GrimvaleQuest.Started), -- AF.setStage sets it
	}
	AF.setStage(god, AF.STAGE.RITUAL)
	god:setStorageValue(AF.DOOR, -1)
	god:teleportTo(Position(33124, 32262, 10))
	t.check(god:getPosition() == Position(33124, 32262, 10) and god:getStorageValue(AF.DOOR) == -1, "GOD stands south of the sanctum's door, at the ritual step, without the key")
	t.done()
end
