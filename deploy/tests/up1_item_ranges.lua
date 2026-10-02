-- Upstream sync (Phase 6, owner D39): Canary #4034 (a879c931) fixed four reversed fromid/toid ranges in items.xml. In
-- v3.6.1 a reversed range defines nothing, so these ids had no name: large totem pole 22328-22333, RESERVED SPRITE
-- 25139-25140, buttress 33227-33231, dark wall 49318-49321 (its "toid" even pointed at 39321, a dead noxious ripptor).
-- Checks every id of the four ranges and that their neighbours are unchanged. Needs no bot.
return function(t)
	local function name(id)
		local itemType = ItemType(id)
		return itemType and itemType:getName() or ""
	end
	local function all(from, to, want)
		local bad = {}
		for id = from, to do
			if name(id) ~= want then
				bad[#bad + 1] = string.format("%d '%s'", id, name(id))
			end
		end
		return #bad == 0, table.concat(bad, ", ")
	end
	for _, r in ipairs({ { 22328, 22333, "large totem pole" }, { 25139, 25140, "RESERVED SPRITE" }, { 33227, 33231, "buttress" }, { 49318, 49321, "dark wall" } }) do
		local ok, bad = all(r[1], r[2], r[3])
		t.check(ok, string.format("%d-%d: %s%s", r[1], r[2], r[3], ok and "" or (" (not: " .. bad .. ")")))
	end
	t.check(name(22327) == "stone spiked club" and name(22334) == "clay hut" and name(25138) == "unknown item" and name(25141) == "unknown item" and name(33226) == "wall" and name(33232) == "ramp" and name(39321) == "dead noxious ripptor",
		"the neighbours keep their names (22327, 22334, 25138, 25141, 33226, 33232, 39321)")
	t.done()
end
