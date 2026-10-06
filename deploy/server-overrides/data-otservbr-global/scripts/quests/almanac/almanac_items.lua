-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, the objects players use (data-otservbr-global/lib/quests/
-- almanac.lua; the design deploy/quests/almanac-of-the-dark-orders.md 7.4). Actions only (tests load this file with
-- t.capture). A handler whose conditions do not hold returns false: the object then does what it always did (a
-- scroll shows its text, a bookcase opens).

-- the quest items: their text (the scorched page, the star key, the slip, Antaly's chart, the two almanacs)
local items = Action()

function items.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.readItem(player, item)
end

for aid = Almanac.AID.ITEMS_FIRST, Almanac.AID.ITEMS_LAST do
	items:aid(aid)
end
items:register()

-- mission 1: the ashes of the bone shrine (its five items; An Ancient Feud's torch is used *with* the shrine, so the
-- torch's own action runs and this one never interferes)
local ashes = Action()

function ashes.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onAshes(player, item)
end

ashes:aid(Almanac.AID.SHRINE)
ashes:register()

-- mission 3: Antaly's scroll and Antirra's bookcase, used while the star key is carried
local scroll = Action()

function scroll.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onScroll(player, item)
end

scroll:aid(Almanac.AID.SCROLL)
scroll:register()

local bookcase = Action()

function bookcase.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onBookcase(player, item)
end

bookcase:aid(Almanac.AID.BOOKCASE)
bookcase:register()

-- mission 5: the four fires of the ritual room in Drefia (the seal of the Hall of Phases)
local fires = Action()

function fires.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onFires(player, item)
end

fires:aid(Almanac.AID.FIRES)
fires:register()

-- the Gate of Phases: the team on its five stones to a free wing
local gate = Action()

function gate.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onGate(player, item)
end

gate:aid(Almanac.AID.GATE)
gate:register()

-- the wings' standing mirrors (the client's Rotate comes here through the guard in almanac_places.lua)
local mirror = Action()

function mirror.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onMirror(player, item)
end

mirror:aid(Almanac.AID.MIRROR)
mirror:register()

-- the wings' seals (opened by the light only) and the Door of Phases (a quest door for Seal 2): their action ids run
-- before Canary's door scripts, which act by item id
local seal = Action()

function seal.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onSeal(player, item)
end

seal:aid(Almanac.AID.SEAL)
seal:register()

local door = Action()

function door.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onDoor(player, item, toPosition)
end

door:aid(Almanac.AID.DOOR)
door:register()

-- the lectern of the inner hall
local lectern = Action()

function lectern.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onLectern(player, item)
end

lectern:aid(Almanac.AID.LECTERN)
lectern:register()

-- Suhayla's telescope on the palace gallery
local telescope = Action()

function telescope.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onTelescope(player)
end

telescope:aid(Almanac.AID.TELESCOPE)
telescope:register()

-- the four wall mirrors of the binding circle (the lever and the fight: almanac_boss.lua)
local circleMirror = Action()

function circleMirror.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onCircleMirror(player, item)
end

for aid = Almanac.AID.CIRCLE_MIRROR_FIRST, Almanac.AID.CIRCLE_MIRROR_LAST do
	circleMirror:aid(aid)
end
circleMirror:register()

-- the crypt's other marked objects: the moon phase statues, the reliefs, the light slits and the kennel bars. Their aids
-- carry their names and look texts (set at startup) and keep them in place (the move guard); a use does what it always
-- did (false: the engine's own answer)
local marked = Action()

function marked.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return false
end

for _, aid in ipairs({ Almanac.AID.STATUE, Almanac.AID.RELIEF, Almanac.AID.SLIT, Almanac.AID.KENNEL }) do
	marked:aid(aid)
end
marked:register()
