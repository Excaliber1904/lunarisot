-- LunarisOT (P0-E2, 2026-10-05): The Postman Missions, Mission 07 (Measurements), shared by the six post officers' NPCs.
-- "Kevin will tell you that Hugo needs the measurements of all of the Post Officers (in any order)": Chrystal (Edron),
-- Liane (Carlin, 12 arrows), Lokur (Kazordoon, who sends the player to his armorer Kroox), Benjamin (Thais), Dove
-- (Venore, grapes), Olrik (Ab'Dendriel, the dice) (TibiaWiki's spoiler, revision 1108605 of 2025-07-05; Kevin's own
-- line: "the measurements of Ben, Lokur, Dove, Liane, Chrystal and Olrik"). Mission07 shows the count in the Quest Log
-- (1 + measurements, 8 = all six: the catalog's states 1-6 and 8). OTServBR counted a running number instead: Lokur
-- needed the other five first (6 or more) and added a step each time he was asked, Kroox needed 7, and Ninos (Issavi's
-- postman, not one of them) counted as Benjamin, so the six could not be fetched in any order.
ThePostmanMissions = {}
local PM = ThePostmanMissions
local S = Storage.Quest.U7_24.ThePostmanMissions

PM.MEASUREMENTS = { S.MeasurementsBenjamin, S.MeasurementsChrystal, S.MeasurementsDove, S.MeasurementsLiane, S.MeasurementsOlrik, S.MeasurementsKroox }
PM.ALL = 8 -- Mission07 once all six are in (Kevin's "report back", the catalog's state 8)

-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): the rest of the quest's things (truth sheet
-- deploy/quests/truth/the-postman-missions.md). Mission 4: 20 bones (3115 only: "bones like the one in my room"), one
-- at a time or all at once, counted in S.BonesBrought. Grand Postman for Special Operations: the post horn (2957;
-- OTServBR gave the horn of sundering 3252).
PM.BONE = 3115
PM.BONES = 20
PM.POST_HORN = 2957

-- the Assistant Postman's reward: every post officer sells letters for 5 and parcels for 10 gold to a member (Rank 1 and
-- up; Kevin: "All Postofficers will charge you less money from now on"; TibiaWiki "Letter", "Parcel": 8 and 15
-- otherwise). The post officers' files call PM.postOffice(npcHandler, npcConfig) last: a member's trade window is the
-- NPC's own list with these prices (npc:openShopWindowTable; the engine charges from that same list). Any trade
-- callback the NPC had runs first and can still refuse.
PM.POST_PRICES = { [3505] = 5, [3503] = 10 } -- letter, parcel

-- a copy of a shop list with the member prices, its keys spelled as npc:openShopWindowTable reads them and with the
-- same fallbacks the NPC's registration takes (scripts/lib/register_npc_type.lua: clientid, subtype or count, ...)
function PM.memberPrices(shop)
	local list = {}
	for _, entry in ipairs(shop) do
		local copy = {}
		for key, val in pairs(entry) do
			copy[key] = val
		end
		copy.clientId = entry.clientId or entry.clientid
		copy.subType = entry.subType or entry.subtype or entry.count
		copy.itemName = entry.itemName or entry.itemname
		copy.storageKey = entry.storageKey or entry.storagekey
		copy.storageValue = entry.storageValue or entry.storagevalue
		local price = PM.POST_PRICES[copy.clientId]
		if price and copy.buy and copy.buy > price then
			copy.buy = price
		end
		list[#list + 1] = copy
	end
	return list
end

function PM.postOffice(npcHandler, npcConfig)
	local before = npcHandler:getCallback(CALLBACK_ON_TRADE_REQUEST)
	npcHandler:setCallback(CALLBACK_ON_TRADE_REQUEST, function(npc, creature, message)
		if before and not before(npc, creature, message) then
			return false
		end
		local player = Player(creature)
		if not player or player:getStorageValue(S.Rank) < 1 or type(npcConfig.shop) ~= "table" then
			return true -- the NPC's usual window and prices
		end
		npc:openShopWindowTable(player, PM.memberPrices(npcConfig.shop))
		npcHandler:say(npcHandler:parseMessage(npcHandler:getMessage(MESSAGE_SENDTRADE), { [TAG_PLAYERNAME] = player:getName() }), npc, creature)
		return false -- (the window is open: the default one would replace it with the usual prices)
	end)
end

-- mission 1's passages (Bluebear Thais-Carlin 1 -> 2, Uzon Femor Hills-Edron 2 -> 3, Seahorse Edron-Venore 3 -> 4,
-- Brodrosch Kazordoon-Cormaya 4 -> 5), as the travel keyword's action: only when the player really arrived
-- (StdModule.travel answers true also when it refused for money, a fight or the 3 seconds between trips)
function PM.passage(destination, from)
	return function(player)
		if player:getPosition() == destination and player:getStorageValue(S.Mission01) == from then
			player:setStorageValue(S.Mission01, from + 1)
		end
	end
end

-- the mission is running: Kevin gave it (1) and the six are not all in yet
function PM.measuring(player)
	local value = player:getStorageValue(S.Mission07)
	return value >= 1 and value < PM.ALL
end

function PM.measured(player)
	local count = 0
	for _, key in ipairs(PM.MEASUREMENTS) do
		if player:getStorageValue(key) == 1 then
			count = count + 1
		end
	end
	return count
end

-- one officer's measurements (their flag); returns false when they were already taken or the mission is not running
function PM.addMeasurement(player, key)
	if not PM.measuring(player) or player:getStorageValue(key) == 1 then
		return false
	end
	player:setStorageValue(key, 1)
	local count = PM.measured(player)
	player:setStorageValue(S.Mission07, count >= #PM.MEASUREMENTS and PM.ALL or 1 + count)
	return true
end
