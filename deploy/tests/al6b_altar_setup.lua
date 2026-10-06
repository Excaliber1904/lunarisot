-- The Almanac of the Dark Orders, the altar's words for real, part 1 of 3:
--   run.ps1 -Seconds 40 al6b_altar_setup "@say The sun guides our hearts. The moon guards our dreams." al6b_altar_check
-- GOD (whom monsters ignore) stands on the mosaic before the altar of the sun and the moon (33097,32267,11) on Almanac
-- stage 8 with a lion ring on the finger; then GOD's client says the werelions' words in normal chat (An Ancient Feud's
-- phrase listener, ancient_feud_events.lua) and part 3 checks the blessing and puts everything back. (The rules
-- around it: al6b_altar.)
local A = Almanac
local AF = AncientFeud
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")

return function(t)
	local god = t.player
	if not t.check(god:getSlotItem(CONST_SLOT_RING) == nil, "GOD's ring slot is free (the test puts a lion ring there)") then
		return t.done()
	end
	AlmanacAltarTest = { home = god:getPosition(), keys = AL.saveKeys(god), rings = god:getItemCount(A.ITEM.LION_RING) }
	god:setStorageValue(AF.STORAGE.Questline, AF.STAGE.DONE)
	AL.resetAlmanac(god)
	A.setStage(god, A.STAGE.ALTAR)
	god:addItem(A.ITEM.LION_RING, 1, false, 1, CONST_SLOT_RING)
	god:teleportTo(AF.POS.altar)
	local ring = god:getSlotItem(CONST_SLOT_RING)
	t.check(god:getPosition() == AF.POS.altar and ring ~= nil and ring:getId() == A.ITEM.LION_RING and A.stage(god) == A.STAGE.ALTAR,
		"GOD stands on the mosaic before the altar, on stage 8, with a lion ring on the finger")
	t.done()
end
