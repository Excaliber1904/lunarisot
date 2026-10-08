-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Ancient Dreams in the Roshamuul Mines (lib/quests/roshamuul_morax.lua;
-- truth sheet deploy/quests/truth/roshamuul-quest.md): the box at the mine entrance (placed at startup, unique id 41200:
-- startup_upper.lua), the fog lanterns on the walls, the dream nebuliser used on a trace of an ancient dream.
local box = Action()

function box.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	Roshamuul.Morax.openBox(player)
	return true
end

box:uid(41200)
box:register()

local lanterns = Action()

function lanterns.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Morax.useLantern(player, item)
end

lanterns:id(20095, 20097)
lanterns:register()

local nebuliser = Action()

-- a plain Use passes a table without methods as the target (L48): only an item can be a trace
function nebuliser.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if type(target) ~= "userdata" or not target:isItem() or target:getId() ~= Roshamuul.Morax.TRACE then
		return false
	end
	Roshamuul.Morax.useNebuliser(player, item, target)
	return true
end

nebuliser:id(20049)
nebuliser:register()
