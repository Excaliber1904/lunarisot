-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the warzone bosses' rooms are DangerousDepths.BOSS_ROOMS
-- (lib/quests/dangerous_depths.lua), by every form's name: the bosses change during the fight, and one that died
-- changed opened no way out. (Each form's monster file lists this event: Monster:setType swaps the events.)
local function closeWay(bossName)
	local room = DangerousDepths.roomOf(bossName)
	if room then
		DangerousDepths.closeWay(room)
	end
end

local bossesMissionDepth = CreatureEvent("DepthWarzoneBossDeath")
function bossesMissionDepth.onDeath(creature)
	local room = DangerousDepths.BOSS_ROOMS[creature:getName():lower()]
	if not room then
		return true
	end

	-- "If the boss is defeated successfully, the cooldown starts when the boss dies" (TibiaWiki's spoiler): 4 hours from
	-- now for whoever is in the room
	for _, player in ipairs(DangerousDepths.playersInRoom(room)) do
		player:setBossCooldown(room.name, os.time() + DangerousDepths.BOSS_COOLDOWN)
	end

	-- the way out to the boss's lava pump, for 20 minutes (the time-out closes it sooner)
	if DangerousDepths.openWay(room) then
		addEvent(closeWay, DangerousDepths.WAY_OPEN * 1000, room.name)
	end
	return true
end

bossesMissionDepth:register()
