-- LunarisOT (P0-F, 2026-10-08): the sequoia trunk hit by an arrow and shedding blood, in the western Green Belt, an omen of
-- the Midnight Pilgrimage, seen by walking up to it (TibiaWiki BR: "basta chegar próximo do local";
-- Kilmaresh.Rituals.onBleedingTree, lib/quests/kilmaresh_rituals.lua). OTServBR made it a Use on the trunk, only after
-- the owl, with its own words.
local bleeding = MoveEvent()

function bleeding.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Kilmaresh.Rituals.onBleedingTree(player)
	end
	return true
end

-- every square within two of the trunk
local tree, near = Kilmaresh.Rituals.BLEEDING_TREE, Kilmaresh.Rituals.NEAR
for dx = -near, near do
	for dy = -near, near do
		if dx ~= 0 or dy ~= 0 then
			bleeding:position(Position(tree.x + dx, tree.y + dy, tree.z))
		end
	end
end
bleeding:register()
