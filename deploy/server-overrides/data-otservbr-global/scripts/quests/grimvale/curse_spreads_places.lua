-- LunarisOT (2026-10-04): The Curse Spreads' places (data-otservbr-global/lib/quests/curse_spreads.lua,
-- deploy/quests/the-curse-spreads.md): the basin room in the Last Sanctum, the Last Sanctum's mystic flame and the two
-- death portals (their map destinations removed at startup, so these step-ins decide), and at startup the map objects
-- our map lacks (D-CS7).
local CS = CurseSpreads

local basin = Zone("curse_spreads_basin")
basin:addArea(CS.POS.basinFrom, CS.POS.basinTo)

local basinEvent = ZoneEvent(basin)

function basinEvent.afterEnter(zone, creature)
	local player = creature:getPlayer()
	if player then
		CS.onBasin(player)
	end
end

basinEvent:register()

local flame = MoveEvent()

function flame.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		CS.onFlame(player, fromPosition)
	end
	return true
end

flame:type("stepin")
flame:position(CS.POS.flame)
flame:register()

local portals = MoveEvent()

function portals.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		CS.onPortal(player, position, fromPosition)
	end
	return true
end

portals:type("stepin")
portals:position(CS.POS.edronPortal)
portals:position(CS.POS.cormayaPortal)
portals:register()

local startup = GlobalEvent("CurseSpreadsStartup")

function startup.onStartup()
	CS.startup()
	return true
end

startup:register()
