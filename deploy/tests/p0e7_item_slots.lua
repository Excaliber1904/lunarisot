-- P0-E (6), 2026-10-05: two helmets that items.xml put in the wrong slot: the stoic iks casque (44636, a paladin's
-- level 250 helmet; TibiaWiki: Helmets) was worn on the feet, one enchanted werewolf helmet (22132, the knight's sword
-- variant) on the neck. Both go on the head now, like their siblings (44637 stoic iks headpiece, 22127 the knight's
-- club variant). No bot needed.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 20 p0e7_item_slots
local function onHead(id)
	local slots = ItemType(id):getSlotPosition()
	return bit.band(slots, SLOTP_HEAD) ~= 0 and bit.band(slots, SLOTP_FEET) == 0 and bit.band(slots, SLOTP_NECKLACE) == 0, slots
end

return function(t)
	for _, entry in ipairs({ { 44636, "the stoic iks casque" }, { 22132, "the enchanted werewolf helmet 22132" }, { 44637, "the stoic iks headpiece (its sibling)" }, { 22127, "the enchanted werewolf helmet 22127 (its sibling)" } }) do
		local ok, slots = onHead(entry[1])
		t.check(ok, string.format("%s goes on the head only (slot bits %d)", entry[2], slots))
	end
	t.done()
end
