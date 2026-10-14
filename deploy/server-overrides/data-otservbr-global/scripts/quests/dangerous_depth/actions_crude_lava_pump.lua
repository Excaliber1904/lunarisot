-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the warzones' access as TibiaWiki tells it. The spoiler: "destroy one of
-- the three funnels to gain access", "After destroying a funnel your points will be deducted and when you enter the
-- warzone for the first time you have 8 hours of access", "Every player must do this for each Warzone", "Breaking the
-- Lava machine grants you access to the Warzone, and this access will not expire until you enter the Warzone"; the
-- objects' pages: the crude lava pump is not usable, the fragile lava funnel is ("so fragile that it might break"), and
-- the broken one "will fix itself after 2 minutes". OTServBR put these action ids on the pumps' squares, gave the
-- access to every player within 5 squares, took no points, kept the used item across a 10-minute timer and turned it
-- into a broken funnel and then ancient paving for good. Now the ids are on the fragile lava funnel (27501) one square
-- south of each of the nine pumps (startup/tables/item.lua), which breaks for the one who uses it, for the faction's
-- access cost (DangerousDepths.accessCost: 15, or 10 after Bigfoot's Burden's warzone bosses), and fixes itself after
-- two minutes. (Our first version broke the pump: we had missed the funnels on the map; the review of 2026-10-14 found
-- them.) The messages are OTServBR's ("acessible" fixed), the refusals ours.
local BROKEN_SECONDS = 2 * 60
local FUNNEL, BROKEN = 27501, 27502

-- the action id: the warzone, its faction, the access key and the timer key
local K = Storage.Quest.U11_50.DangerousDepths.Access
local ZONES = {
	[57301] = { name = "IV", faction = "gnomes", access = K.LavaPumpWarzoneIV, timer = K.TimerWarzoneIV },
	[57302] = { name = "V", faction = "dwarves", access = K.LavaPumpWarzoneV, timer = K.TimerWarzoneV },
	[57300] = { name = "VI", faction = "scouts", access = K.LavaPumpWarzoneVI, timer = K.TimerWarzoneVI },
}

-- the funnel fixes itself (found again by its square: the item is never kept across the timer)
local function repair(position)
	local tile = Tile(position)
	local broken = tile and tile:getItemById(BROKEN)
	if broken then
		broken:transform(FUNNEL)
		position:sendMagicEffect(CONST_ME_POFF)
	end
end

local lavaFunnel = Action()
function lavaFunnel.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local zone = ZONES[item:getActionId()]
	if not zone or item:getId() ~= FUNNEL then
		return false
	end

	if player:getStorageValue(zone.access) == 1 or player:getStorageValue(zone.timer) > os.time() then
		-- (ours) the access is still there: nothing to destroy, nothing spent
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You can still enter Zone " .. zone.name .. ".")
		return true
	end
	local cost = DangerousDepths.accessCost(player)
	if DangerousDepths.points(player, zone.faction) < cost then
		-- (ours) not enough of this faction's points
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have not yet proven your worth to the " .. zone.faction .. " of this outpost.")
		return true
	end

	-- the points and the access in one step
	DangerousDepths.addPoints(player, zone.faction, -cost)
	player:setStorageValue(zone.access, 1)
	local position = item:getPosition()
	player:say("With the pump destroyed, the lava stream has been stopped. Zone " .. zone.name .. " is accessible now!", TALKTYPE_MONSTER_SAY, false, player, position)
	position:sendMagicEffect(CONST_ME_FIREAREA)
	item:transform(BROKEN)
	addEvent(repair, BROKEN_SECONDS * 1000, position)
	return true
end

lavaFunnel:aid(57300, 57301, 57302)
lavaFunnel:register()
