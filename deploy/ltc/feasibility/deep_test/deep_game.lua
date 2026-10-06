-- The deep check, part 2 (phase "game"): in the game on server 1. Its steps come with the in-game check; until then
-- phase "game" signs in and stops at the character list.
local T = DeepTest
if not T or not T.active then
	return
end
