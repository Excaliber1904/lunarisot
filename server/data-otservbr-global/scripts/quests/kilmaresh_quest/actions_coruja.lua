-- LunarisOT (P0-F, 2026-10-08): the owl resting in a tree by the small temple north of the Nykri Delta, an omen of the
-- Midnight Pilgrimage, seen by walking up to it (TibiaWiki: "find the Owl and walk close to it"; Kilmaresh.Rituals.onOwl,
-- lib/quests/kilmaresh_rituals.lua). OTServBR made it a Use on the tree.
local owl = MoveEvent()

function owl.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Kilmaresh.Rituals.onOwl(player)
	end
	return true
end

-- every square within two of the tree (the tree's own square has no ground to stand on)
local tree, near = Kilmaresh.Rituals.OWL_TREE, Kilmaresh.Rituals.NEAR
for dx = -near, near do
	for dy = -near, near do
		if dx ~= 0 or dy ~= 0 then
			owl:position(Position(tree.x + dx, tree.y + dy, tree.z))
		end
	end
end
owl:register()
