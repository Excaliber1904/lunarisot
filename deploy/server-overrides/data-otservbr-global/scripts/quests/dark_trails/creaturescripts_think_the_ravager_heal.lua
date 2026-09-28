-- The Ravager is healed when it steps onto a stone tile with the lizard rune (item 519). The rune covers most of the
-- room and onThink runs every second, so it heals only on stepping onto such a tile, at most every 10 seconds (the
-- event was never registered; registered as it was, it healed 7,500-9,000 per second on most of the floor).
local cooldown = 10 -- seconds
local state = {} -- per Ravager: the last position seen and the time of the last heal

local theRavagerHeal = CreatureEvent("TheRavagerHeal")

function theRavagerHeal.onThink(creature)
	if not creature or creature:getName() ~= "The Ravager" then
		return true
	end
	local id = creature:getId()
	local s = state[id] or { healed = 0 }
	state[id] = s
	local position = creature:getPosition()
	local moved = not s.position or s.position ~= position
	s.position = position
	if not moved or os.time() - s.healed < cooldown or creature:getHealth() >= creature:getMaxHealth() then
		return true
	end
	local tile = Tile(position)
	if not tile or not tile:getItemById(519) then
		return true
	end
	s.healed = os.time()
	creature:addHealth(math.random(7500, 9000))
	creature:say("The Ravager is healed by the strange floor rune!", TALKTYPE_MONSTER_SAY)
	return true
end

theRavagerHeal:register()