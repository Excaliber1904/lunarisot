-- LunarisOT (2026-10-04): The Curse Spreads' items and objects (data-otservbr-global/lib/quests/curse_spreads.lua,
-- deploy/quests/the-curse-spreads.md). Actions only (safe for the tests' t.capture); each returns the lib's answer
-- (false = the engine's refusal).
local CS = CurseSpreads

-- the central tower's bookcases (floor +4 and +3; bookcases are not walkable, so position actions refuse nothing else)
local bookcases = Action()

function bookcases.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.onBookcase(player, item:getPosition())
end

for _, pos in ipairs(CS.POS.bookcasesGold) do
	bookcases:position(pos)
end
for _, pos in ipairs(CS.POS.bookcasesSilver) do
	bookcases:position(pos)
end
bookcases:register()

-- the box near Puffels (created at startup with its unique id): it never opens as a container (items put in it would be
-- lost when the startup makes it again)
local box = Action()

function box.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	CS.onNoteBox(player)
	return true
end

box:uid(CS.ITEM.BOX_UID)
box:register()

local note = Action()

function note.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.readNote(player, item)
end

note:id(CS.ITEM.NOTE_HASTY)
note:register()

local grind = Action()

function grind.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.onGrind(player, item, target)
end

grind:id(CS.ITEM.GOLD_NUGGETS, CS.ITEM.SILVER_NUGGETS)
grind:register()

local plant = Action()

function plant.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.onPluck(player, item)
end

plant:id(CS.ITEM.PLANT)
plant:register()

-- the four ingredients on the north weird machine in Sinclair's lab
local alchemy = Action()

function alchemy.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.onAlchemy(player, item, target, toPosition)
end

alchemy:id(CS.ITEM.CRIMSON, CS.ITEM.SILVER_DUST, CS.ITEM.GOLD_DUST, CS.ITEM.BERRIES)
alchemy:register()

-- the golden symbol of Suon and the stone tablet: plain uses (neither is "use with" in the client), where the player
-- stands (playtest chat A, A4: the symbol asked for a target the client never sends)
local symbol = Action()

function symbol.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.onSymbol(player)
end

symbol:id(CS.ITEM.SYMBOL)
symbol:register()

local tablet = Action()

function tablet.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.onTablet(player)
end

tablet:id(CS.ITEM.TABLET)
tablet:register()

-- the Moonshadow Temple's five levers
local levers = Action()

function levers.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return CS.onLever(player, item)
end

for _, pos in ipairs(CS.POS.levers) do
	levers:position(pos)
end
levers:register()
