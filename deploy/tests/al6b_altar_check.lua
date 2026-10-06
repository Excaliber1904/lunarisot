-- The Almanac of the Dark Orders, the altar's words for real, part 3 of 3 (see al6b_altar_setup.lua): GOD's client said
-- "The sun guides our hearts. The moon guards our dreams." on the mosaic: the ring is blessed (its description), `Ring`
-- 1, stage 9. GOD's ring, storages, tracker and place go back.
local A = Almanac
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")

return function(t)
	local god = t.player
	local saved = AlmanacAltarTest
	if not t.check(saved ~= nil, "part 1 ran before") then
		return t.done()
	end
	local ring = god:getSlotItem(CONST_SLOT_RING)
	local text = ring and ring:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
	t.check(A.stage(god) == A.STAGE.BINDING and god:getStorageValue(A.STORAGE.Ring) == 1,
		string.format("said in normal chat by the client on the mosaic, the words blessed the ring: stage %d, Ring %d", A.stage(god), god:getStorageValue(A.STORAGE.Ring)))
	t.check(ring ~= nil and ring:getId() == A.ITEM.LION_RING and text == A.MSG.RING_DESCRIPTION, "the ring on GOD's finger: \"It is warm to the touch, as if it held a little of the sun.\"")
	if ring and ring:getId() == A.ITEM.LION_RING then
		ring:remove()
	end
	AL.resetAlmanac(god)
	AL.restoreKeys(god, saved.keys)
	god:teleportTo(saved.home)
	AlmanacAltarTest = nil
	-- setting the stage made GOD's quest tracker (it auto-tracks new quests) keep the mission
	t.log("quest tracker entries removed: " .. AL.forgetTracker(god))
	t.check(god:getSlotItem(CONST_SLOT_RING) == nil and god:getItemCount(A.ITEM.LION_RING) == saved.rings and god:getPosition() == saved.home and A.stage(god) == math.max(saved.keys[A.STORAGE.Questline], 0),
		"GOD's ring slot, rings, quest storages and place put back")
	t.done()
end
