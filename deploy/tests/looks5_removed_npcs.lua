-- NPC looks follow-up (2026-10-05; the owner asked to fix the open findings, report deploy/NPC-LOOKS-AUDIT.md):
-- OTServBR's custom NPCs that no spawn of our world places are stubs that register nothing, so no one can place them
-- (Game.createNpc returns nil for a name that is not registered; if one comes back, it is removed at once). And
-- "Awareness Of The Emperor" carries the game's name (Canary's datapack had "Awarness"). Needs no bot.
local REMOVED = {
	"Archery Rook", "Canary", "Gnome", "Guide Kroak", "Jack Drone", "Jeronimo", "Nymph Challenging", "Test Server",
	"Archery", "Battlemart", "Cassino", "Imbuement Assistant", "Rashid of Island", "Runtel Blackspark", "The Lootmonger",
	"Zuma Magehide", "Awarness Of The Emperor",
}

return function(t)
	local spot = Position(32312, 32122, 7)
	-- control: a registered NPC can be placed on this spot, so a nil below means the name is not registered
	local control = Game.createNpc("A Fluffy Squirrel", spot, true, true)
	if not t.check(control ~= nil, "the spot takes a registered NPC (control)") then
		return t.done()
	end
	control:remove()
	local placed = {}
	for _, name in ipairs(REMOVED) do
		local npc = Game.createNpc(name, spot, true, true)
		if npc then
			placed[#placed + 1] = name
			npc:remove()
		end
	end
	t.check(#placed == 0, string.format("%d removed NPC names cannot be placed%s", #REMOVED, #placed == 0 and "" or ("; placed: " .. table.concat(placed, ", "))))
	local emperor = Npc("Awareness Of The Emperor")
	t.check(emperor ~= nil, "Awareness Of The Emperor is spawned under the game's name")
	if emperor then
		local p = emperor:getPosition()
		t.check(p.z == 15 and math.abs(p.x - 33062) <= 2 and math.abs(p.y - 31153) <= 2, string.format("at its place below Razachai (%d,%d,%d)", p.x, p.y, p.z))
		t.check(emperor:getOutfit().lookType == 231, "it wears its TibiaWiki look (231)")
	end
	t.done()
end
