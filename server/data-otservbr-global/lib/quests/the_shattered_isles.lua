-- LunarisOT (P0-D, quest lane 1): The Shattered Isles (truth sheet deploy/quests/truth/the-shattered-isles.md).
-- Shared rules of the quest's NPCs and map scripts:
--   - Sabrehaven's trust: Raymond Striker sends the player to "ask around in the settlement"; five town missions follow
--     (Ariella's bread and her whisper beer, Morgan's letter to Eremo, Duncan's atlas, Chondur's voodoo dolls), each
--     NPC's own, in any order (TibiaWiki's and TibiaWiki BR's lists give them in different orders and name none).
--     ReputationInSabrehaven counts the finished ones for the Quest Log (1 sent to ask around; 3, 6, 9, 11, 13 after
--     one to five) and goes on with Ray's missions (15 to 21) as before;
--   - the Teleportation Hub (Goroma, Ramoa, Talahu, Malada): each right-hand teleporter works only after the player
--     reached the next island the long way and used its left-hand teleporter back (TibiaWiki "Teleportation Hub");
--   - Ferumbras' Citadel: the electric barrier lets in whoever Zoltan attuned, once (500 gold).
ShatteredIsles = ShatteredIsles or {}
local SI = ShatteredIsles
SI.ST = Storage.Quest.U7_8.TheShatteredIsles

-- the town missions' steps (each NPC's own storage)
SI.ARIELLA = { BREAD_ASKED = 1, BREAD_DONE = 2, BEER_ASKED = 3, BEER_DONE = 4 }
SI.MORGAN = { LETTER_GIVEN = 1, DELIVERED = 2, DONE = 3 }
SI.DUNCAN = { ASKED = 1, DONE = 2 }
SI.CHONDUR = { ASKED = 1, DONE = 2 }
SI.DOLLS_NEEDED = 5
SI.LETTER = 6113 -- the letter to Eremo (TibiaWiki; OTServBR gave a stamped letter, 3506)
SI.LETTER_AGAIN = 7 * 24 * 60 * 60 -- a lost letter: another one after 7 days (TibiaWiki BR)

-- the five town missions: the NPC's storage and the value that finishes each
SI.TOWN = {
	{ key = "SabrehavenAriella", done = SI.ARIELLA.BREAD_DONE },
	{ key = "SabrehavenAriella", done = SI.ARIELLA.BEER_DONE },
	{ key = "SabrehavenMorgan", done = SI.MORGAN.DONE },
	{ key = "SabrehavenDuncan", done = SI.DUNCAN.DONE },
	{ key = "SabrehavenChondur", done = SI.CHONDUR.DONE },
}
-- ReputationInSabrehaven after n town missions (the Quest Log's texts count them)
SI.REPUTATION_SENT = 1
SI.REPUTATION_AFTER = { 3, 6, 9, 11, 13 }
SI.REPUTATION_TRUSTED = 13

local function value(player, key)
	return player:getStorageValue(SI.ST[key] or key)
end

-- Raymond Striker has sent the player to ask around (the town missions are open)
function SI.askingAround(player)
	return value(player, "ReputationInSabrehaven") >= SI.REPUTATION_SENT
end

function SI.townMissionsDone(player)
	local n = 0
	for _, mission in ipairs(SI.TOWN) do
		if value(player, mission.key) >= mission.done then
			n = n + 1
		end
	end
	return n
end

-- the reputation never goes down (a late tortoise egg used to set it back from Cordial to Friendly)
function SI.raiseReputation(player, newValue)
	if value(player, "ReputationInSabrehaven") < newValue then
		player:setStorageValue(SI.ST.ReputationInSabrehaven, newValue)
	end
end

-- after a town mission: the reputation shows the count
function SI.townMissionFinished(player)
	local rep = SI.REPUTATION_AFTER[SI.townMissionsDone(player)]
	if rep then
		SI.raiseReputation(player, rep)
	end
end

-- Characters from before (one counter in a fixed order: 2 the bread asked ... 13 the dolls brought) get each NPC's own
-- step once, at their next talk with a town NPC or Raymond; the counter then shows the count.
function SI.migrate(player)
	local rep = value(player, "ReputationInSabrehaven")
	if rep < 2 then
		return
	end
	for _, key in ipairs({ "SabrehavenAriella", "SabrehavenMorgan", "SabrehavenDuncan", "SabrehavenChondur" }) do
		if value(player, key) >= 0 then
			return -- already on the new steps
		end
	end
	local ariella = rep >= 6 and SI.ARIELLA.BEER_DONE or rep >= 4 and SI.ARIELLA.BEER_ASKED or rep >= 3 and SI.ARIELLA.BREAD_DONE or SI.ARIELLA.BREAD_ASKED
	player:setStorageValue(SI.ST.SabrehavenAriella, ariella)
	if rep >= 7 then
		player:setStorageValue(SI.ST.SabrehavenMorgan, rep >= 9 and SI.MORGAN.DONE or rep == 8 and SI.MORGAN.DELIVERED or SI.MORGAN.LETTER_GIVEN)
		if rep == 7 then
			-- the old letter was a stamped letter (3506), which Eremo no longer takes: Morgan writes the right one at once
			player:setStorageValue(SI.ST.MorganLetterTime, 0)
		end
	end
	if rep >= 10 then
		player:setStorageValue(SI.ST.SabrehavenDuncan, rep >= 11 and SI.DUNCAN.DONE or SI.DUNCAN.ASKED)
	end
	if rep >= 12 then
		player:setStorageValue(SI.ST.SabrehavenChondur, rep >= 13 and SI.CHONDUR.DONE or SI.CHONDUR.ASKED)
		player:setStorageValue(SI.ST.VoodooDolls, rep >= 13 and SI.DOLLS_NEEDED or 0)
	end
	if rep <= SI.REPUTATION_TRUSTED then
		local count = SI.REPUTATION_AFTER[SI.townMissionsDone(player)] or SI.REPUTATION_SENT
		player:setStorageValue(SI.ST.ReputationInSabrehaven, count)
	end
	-- the old tortoise egg set the reputation back to 16 even after Ray's later missions: what they gave, again
	local implied = value(player, "RaysMission4") >= 5 and 21 or value(player, "RaysMission3") >= 3 and 20 or value(player, "RaysMission2") >= 3 and 18 or 0
	SI.raiseReputation(player, implied)
end

-- Gold an NPC gives: the coins that fit into the bags, the rest to the bank, as Canary's own NPC sale does (npc.cpp
-- applyGoldSaleProceeds); player:addMoney alone adds only what fits (lib/quests/the_explorer_society.lua has the same)
function SI.pay(player, amount)
	local ok, added = player:addMoney(amount)
	if type(added) ~= "number" then
		added = ok and amount or 0
	end
	local rest = amount - added
	if rest > 0 then
		Bank.credit(player, rest)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%d gold coins transferred to your bank.", rest))
	end
end

-- The Teleportation Hub. The map's teleporters there have their destinations cleared at start-up (a teleporter moves
-- a creature before any script on its square runs: Tile::postAddNotification) and these scripts do the moves:
--   back (left-hand, to the island before): always open; using one unlocks the way to its own island;
--   on (right-hand, to the next island): open once that island's way back was used.
-- The destinations are the map's own, read before they are cleared (SI.hubTo).
SI.HUB = {
	on = {
		{ from = Position(32046, 32559, 8), key = "AccessToRamoa" }, -- Goroma -> Ramoa
		{ from = Position(31954, 32555, 8), key = "AccessToTalahu" }, -- Ramoa -> Talahu
		{ from = Position(31929, 32656, 8), key = "AccessToMalada" }, -- Talahu -> Malada
	},
	back = {
		{ from = Position(31937, 32555, 8), key = "AccessToRamoa" }, -- Ramoa -> Goroma
		{ from = Position(31912, 32656, 8), key = "AccessToTalahu" }, -- Talahu -> Ramoa
		{ from = Position(32010, 32677, 8), key = "AccessToMalada" }, -- Malada -> Talahu
	},
}
SI.hubTo = SI.hubTo or {} -- [x .. "," .. y .. "," .. z] = the map's destination

function SI.hubKey(pos)
	return pos.x .. "," .. pos.y .. "," .. pos.z
end

-- Ferumbras' Citadel: the electric barrier across the entrance (TibiaWiki "Ferumbras' Citadel": "you must attempt to
-- step inside the electric barrier"; the spoiler: Zoltan's attuning grants access "ONLY ONCE"; inside, the way out is
-- not through the barrier). FerumbrasCitadel: 1 = the barrier touched (Zoltan talks about it), 2 = attuned (one entry).
SI.CITADEL = { xFrom = 32119, xTo = 32124, yInner = 32705, yOuter = 32706, z = 7 }
SI.CITADEL_SEEN, SI.CITADEL_ATTUNED = 1, 2
SI.CITADEL_FEE = 500

function SI.isCitadelBarrier(pos)
	local c = SI.CITADEL
	return pos.z == c.z and pos.x >= c.xFrom and pos.x <= c.xTo and (pos.y == c.yInner or pos.y == c.yOuter)
end
