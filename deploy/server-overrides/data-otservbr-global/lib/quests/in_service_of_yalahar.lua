-- LunarisOT (P0-E, 2026-10-05): In Service of Yalahar, shared by its NPCs (TibiaWiki "In Service of Yalahar Quest" and
-- its spoiler, revision of 2025-08-31; the truth sheet deploy/quests/truth/in-service-of-yalahar.md).
InServiceOfYalahar = {}
local ISOY = InServiceOfYalahar

ISOY.STORAGE = Storage.Quest.U8_4.InServiceOfYalahar
ISOY.KV = "in-service-of-yalahar"

-- Mission 02, Watching the Watchmen: each of the seven gate guards (Barry, Bruce, Hal, Oliver, Peter, Reed, Tony) gives
-- his report once, in any order, as in CipSoft's game (TibiaWiki: start in the Foreigner Quarter or in the Magician
-- Quarter). OTServBR's guards each took only two fixed steps of the questline, so the reports had to be fetched from
-- one end of the city in its order. The questline counts 7 -> 14, the Quest Log's mission 1 -> 8.
-- Returns true when this guard's report was new.
function ISOY.guardReport(player, guardName)
	local questline = player:getStorageValue(ISOY.STORAGE.Questline)
	if questline < 7 or questline > 13 then
		return false
	end
	local kv = player:kv():scoped(ISOY.KV)
	local key = "report-" .. guardName:lower()
	if kv:get(key) then
		return false
	end
	kv:set(key, 1)
	player:setStorageValue(ISOY.STORAGE.Questline, questline + 1)
	player:setStorageValue(ISOY.STORAGE.Mission02, math.max(1, player:getStorageValue(ISOY.STORAGE.Mission02)) + 1)
	return true
end

-- Mission 04, Good to be Kingpin (P0-E2, 2026-10-05): Mr. West greets the player as a murderer when they killed one of
-- his men on the way ("If going through the gate and killing at least 1 of Mr. West's men", "Kill at least one of Mr.
-- West's henchmen on the way. For example, a Smuggler or a Bandit.", TibiaWiki's spoiler; TibiaWiki BR rev 424529: a
-- gladiator, smuggler, bandit or gang member). His men: those four in the Trade Quarter, his territory from the
-- mechanism's exit (32833,31269,5) to his tower (32771,31355,5), killed while the mission is open (Questline 24): a
-- credited kill (MoonHunts.creditedPlayers: the damage dealers and a sharing party) sets MrWestDoor 2. OTServBR decided
-- by the door used (actions_mr_west_door.lua: the doors stay the ways in, they set nothing now).
ISOY.MR_WEST = {
	men = { ["smuggler"] = true, ["bandit"] = true, ["gang member"] = true, ["gladiator"] = true },
	from = Position(32755, 31270, 3), -- the Trade Quarter, all its floors
	to = Position(32850, 31375, 7),
	murderer = 2, -- MrWestDoor
}

function ISOY.inTradeQuarter(pos)
	local a, b = ISOY.MR_WEST.from, ISOY.MR_WEST.to
	return pos.x >= a.x and pos.x <= b.x and pos.y >= a.y and pos.y <= b.y and pos.z >= a.z and pos.z <= b.z
end

-- one of the four creatures died (scripts/quests/in_service_of_yalahar/mr_west_men_kills.lua)
function ISOY.onMrWestManKilled(monster)
	if monster:getMaster() or not ISOY.MR_WEST.men[monster:getName():lower()] or not ISOY.inTradeQuarter(monster:getPosition()) then
		return
	end
	if not MoonHunts or not MoonHunts.creditedPlayers then
		return
	end
	for _, player in ipairs(MoonHunts.creditedPlayers(monster)) do
		if player:getStorageValue(ISOY.STORAGE.Questline) == 24 and player:getStorageValue(ISOY.STORAGE.MrWestDoor) ~= ISOY.MR_WEST.murderer then
			player:setStorageValue(ISOY.STORAGE.MrWestDoor, ISOY.MR_WEST.murderer)
		end
	end
end

function ISOY.mrWestMurderer(player)
	return player:getStorageValue(ISOY.STORAGE.MrWestDoor) == ISOY.MR_WEST.murderer
end

-- Mission 09, Decision: the achievement for the way the player went (TibiaWiki "Follower of Palimuth", "Follower of
-- Azerus", "Turncoat", and the spoiler's "None" case). Missions 3-8 count on GoodSide (Palimuth's way) and BadSide
-- (Azerus' way); both start at -1 and are 0 or more once a mission was done that way. side: 1 Palimuth, 2 Azerus.
-- Returns the achievement's name, or nil.
function ISOY.sideAchievement(player, side)
	local good = player:getStorageValue(ISOY.STORAGE.GoodSide) >= 0
	local bad = player:getStorageValue(ISOY.STORAGE.BadSide) >= 0
	local name
	if good and bad then
		name = "Turncoat"
	elseif side == 1 and good then
		name = "Follower of Palimuth"
	elseif side == 2 and bad then
		name = "Follower of Azerus"
	end
	if name then
		player:addAchievement(name)
	end
	return name
end
