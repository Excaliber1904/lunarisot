-- LunarisOT (P0-F, quest lane 2, 2026-10-08): the Kilmaresh Quest's Aspiring Oracle (12.70). Taya, a cleric of the
-- Nykri Delta, would join the Circle of the Midnight Flame but was not born a seer. Narsai knows of the Eye of Suon: its
-- eye-shaped frame lies in the Salt Caves under the Green Belt, its red gem in the Old Empire's ruins under Krailos;
-- restored, it is blessed with sacramental wine poured out in front of the statues of seven Anuma while it is worn. With
-- it Taya sees Enusat the Onyx Wing, a black manticore in a tomb under the Central Steppe. TibiaWiki BR "Kilmaresh
-- Quest" (the walkthrough, its messages), TibiaWiki "Kilmaresh Quest/Spoiler" (the transcripts, the server messages),
-- the item pages; truth sheet deploy/quests/truth/kilmaresh-quest.md. The words marked "ours" are not in any source.
local O = {}
Kilmaresh.Oracle = O
local LINES = KilmareshLines
local F = Kilmaresh.Fafnar

-- the mission's keys, by their full paths (the quest audit follows them)
O.S = {
	-- 1 asked, 2 Narsai told of the Eye, 3 the wine given, 4 the seven sacrifices, 5 the Eye given to Taya (Enusat),
	-- 6 Enusat killed, 7 done (the mosaics given)
	Mission = Storage.Quest.U12_20.KilmareshQuest.Oracle.Mission,
	Statues = Storage.Quest.U12_20.KilmareshQuest.Oracle.Statues, -- the statues the wine was poured out at, one bit each
}
O.ASKED, O.PARTS, O.SACRIFICES, O.SACRIFICED, O.ENUSAT, O.KILLED, O.DONE = 1, 2, 3, 4, 5, 6, 7
O.ITEM = {
	GEM = 36706, -- red gem (the Eye's)
	FRAME = 36707, -- eye-shaped frame
	EYE = 36708, -- the Eye of Suon (an amulet)
	WINE = 36601, -- sacramental wine
	PARCHMENT = 36586, -- old parchment (it names the seven Anuma)
	MOSAIC = { 36915, 36916, 36917 }, -- Sun Mosaic: left, middle, right
}
-- the floating cask in the Salt Caves (TibiaWiki BR 34018,31672,8; ours one square off) holds the frame: its unique id
-- from startup/tables/item.lua
O.CASK_UID = 57521
-- the sarcophagus in the Krailos Ruins that holds the gem: missing on our map, put there at startup with this action
-- id on both halves (O.placeSarcophagus). TibiaWiki BR's screenshot ("Kilmaresh Oracle 1-4"): its head (the container,
-- with the red jewel) west and its foot east, under the sun emblem in the wall (on our map 33544-33545,31553,9); its
-- coordinates (33545,31554,9) name the foot
O.SARCOPHAGUS = {
	aid = 57522,
	parts = { { id = 1994, pos = Position(33544, 31554, 9) }, { id = 1995, pos = Position(33545, 31554, 9) } },
}
-- Squares a startup script puts an item on: tools/quest-audit (harness.lua) reads this list as it reads the startup
-- tables (both halves block). rawget: the harness answers an unknown global with a stand-in, which it never dumps.
StartupItems = rawget(_G, "StartupItems") or {}
for i = #StartupItems, 1, -1 do -- (a reload of this file replaces its own entries)
	if StartupItems[i].by == "Kilmaresh.Oracle.SARCOPHAGUS" then
		table.remove(StartupItems, i)
	end
end
for _, part in ipairs(O.SARCOPHAGUS.parts) do
	StartupItems[#StartupItems + 1] = { itemId = part.id, itemPos = part.pos, by = "Kilmaresh.Oracle.SARCOPHAGUS" }
end
-- the sarcophagus takes nothing (its Action never opens the head: scripts/quests/kilmaresh_quest/sealed_containers.lua)
Kilmaresh.SEALED[O.SARCOPHAGUS.aid] = true
-- the seven statues (TibiaWiki BR), in the parchment's order; one bit each in O.S.Statues
O.STATUES = {
	{ name = "Nasramet", pos = Position(33848, 31579, 7) },
	{ name = "Zabaya", pos = Position(33854, 31480, 7) },
	{ name = "Anunit", pos = Position(33741, 31505, 8) },
	{ name = "Nesertis", pos = Position(33947, 31526, 7) },
	{ name = "Kematef", pos = Position(33933, 31477, 3) },
	{ name = "Yaeta", pos = Position(33896, 31438, 9) },
	{ name = "Rimush", pos = Position(33836, 31714, 10) },
}
O.ALL_STATUES = 2 ^ #O.STATUES - 1
O.TOPIC_OFFER = 1

function O.step(player)
	return math.max(0, player:getStorageValue(O.S.Mission))
end

local function bits(player)
	return math.max(0, player:getStorageValue(O.S.Statues))
end

local function has(value, bit)
	return math.floor(value / bit) % 2 == 1
end

local function lastLine(lines)
	return lines[#lines]
end

-- ---------------------------------------------------------------- Taya (npc/taya.lua)
-- "oracle": the offer and its "yes"; at the steps between, her last word again (ours); the Eye blessed: she takes it and
-- sees Enusat; Enusat killed: the mosaics. True when the message was the mission's.
function O.tayaSay(npcHandler, npc, creature, player, message)
	local lines = LINES.taya
	local playerId = player:getId()
	local step = O.step(player)

	if MsgContains(message, "oracle") then
		npcHandler:setTopic(playerId, 0)
		if step < O.ASKED then
			npcHandler:say(lines.offer, npc, creature)
			npcHandler:setTopic(playerId, O.TOPIC_OFFER)
		elseif step < O.SACRIFICED then
			npcHandler:say(lines.accepted, npc, creature) -- ours: her request again
		elseif step == O.SACRIFICED then
			if player:getItemCount(O.ITEM.EYE) < 1 then
				return false -- ours: without the Eye nothing (Narsai: "bring her the Eye of Suon")
			end
			if not player:removeItem(O.ITEM.EYE, 1) then
				return false
			end
			player:setStorageValue(O.S.Mission, O.ENUSAT)
			npcHandler:say(lines.blessed, npc, creature)
		elseif step == O.ENUSAT then
			npcHandler:say(lastLine(lines.blessed), npc, creature) -- ours: her request again
		elseif step == O.KILLED then
			if O.reward(player) then
				npcHandler:say(lines.reward, npc, creature)
			end
		else
			return false
		end
		return true
	end

	if npcHandler:getTopic(playerId) == O.TOPIC_OFFER then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") and step < O.ASKED then
			player:setStorageValue(O.S.Mission, O.ASKED)
			Kilmaresh.startQuestLog(player)
			npcHandler:say(lines.accepted, npc, creature)
			return true
		end
		if MsgContains(message, "no") then
			return true -- (no source gives her answer: none)
		end
	end
	return false
end

-- the mosaic, three parts: all into the bags or none (the report waits)
function O.reward(player)
	if O.step(player) ~= O.KILLED then
		return false
	end
	local given = {}
	for _, itemId in ipairs(O.ITEM.MOSAIC) do
		if not Kilmaresh.give(player, itemId, 1) then
			for _, back in ipairs(given) do
				player:removeItem(back, 1)
			end
			return false
		end
		given[#given + 1] = itemId
	end
	player:setStorageValue(O.S.Mission, O.DONE)
	return true
end

-- ---------------------------------------------------------------- Narsai (npc/narsai.lua; her Midnight Rituals words stay)
-- "oracle": the Eye's legend; with the Eye restored, the wine and the parchment (both into the bags or neither); after
-- the seven sacrifices, the good news. Between the steps her last word again (ours). True when the message was the
-- mission's.
function O.narsaiSay(npcHandler, npc, creature, player, message)
	if not MsgContains(message, "oracle") then
		return false
	end
	local lines = LINES.narsai
	local step = O.step(player)
	npcHandler:setTopic(player:getId(), 0)
	if step == O.ASKED then
		player:setStorageValue(O.S.Mission, O.PARTS)
		npcHandler:say(lines.oracleEye, npc, creature)
	elseif step == O.PARTS then
		if player:getItemCount(O.ITEM.EYE) < 1 then
			npcHandler:say(lastLine(lines.oracleEye), npc, creature) -- ours: her request again
			return true
		end
		if not Kilmaresh.give(player, O.ITEM.WINE, 1) then
			return true
		end
		if not Kilmaresh.give(player, O.ITEM.PARCHMENT, 1) then
			player:removeItem(O.ITEM.WINE, 1)
			return true
		end
		player:setStorageValue(O.S.Statues, 0)
		player:setStorageValue(O.S.Mission, O.SACRIFICES)
		npcHandler:say(lines.oracleWine, npc, creature)
	elseif step == O.SACRIFICES then
		-- ours: her last word again, and new wine when none is carried (the sacrifices so far count)
		if player:getItemCount(O.ITEM.WINE) < 1 and not Kilmaresh.give(player, O.ITEM.WINE, 1) then
			return true
		end
		npcHandler:say(lastLine(lines.oracleWine), npc, creature)
	elseif step == O.SACRIFICED then
		npcHandler:say(lines.oracleDone, npc, creature)
	else
		return false
	end
	return true
end

-- ---------------------------------------------------------------- the Eye's two parts (from Narsai's word on)
-- whether the player still seeks the parts: Narsai told, the Eye not yet with Taya, neither the part nor the Eye carried
local function seeking(player, partId)
	local step = O.step(player)
	return step >= O.PARTS and step <= O.SACRIFICED and player:getItemCount(partId) < 1 and player:getItemCount(O.ITEM.EYE) < 1
end

-- the floating cask in the Salt Caves: the frame (the words ours, as the other missions' finds)
function O.onCask(player)
	if not seeking(player, O.ITEM.FRAME) then
		return false
	end
	if Kilmaresh.give(player, O.ITEM.FRAME, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found an eye-shaped frame.")
	end
	return true
end

-- the sarcophagus in the Krailos Ruins: the gem (the words: TibiaWiki BR's screenshot). Its head is a container: for
-- anyone else it stays shut (ours: "The sarcophagus is empty.", the words of the masks' sarcophagi), so nobody keeps
-- things in a box that the next start-up puts there anew
function O.onSarcophagus(player)
	if not seeking(player, O.ITEM.GEM) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The sarcophagus is empty.")
		return true
	end
	if Kilmaresh.give(player, O.ITEM.GEM, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a red gem.")
	end
	return true
end

-- at startup: the sarcophagus's two halves on their squares, each with the action id (a square that is not empty floor
-- is left as it is and named); the number of halves placed or found, and the problems
function O.placeSarcophagus()
	local ready, problems = 0, {}
	for _, part in ipairs(O.SARCOPHAGUS.parts) do
		local tile = Tile(part.pos)
		local item = tile and tile:getItemById(part.id)
		if not item and tile and tile:getGround() and tile:getItemCount() == 0 and not tile:getTopCreature() then
			item = Game.createItem(part.id, 1, part.pos)
		end
		if item then
			if item:getActionId() ~= O.SARCOPHAGUS.aid then
				item:setActionId(O.SARCOPHAGUS.aid)
			end
			ready = ready + 1
		else
			problems[#problems + 1] = part.pos:toString()
		end
	end
	return ready, problems
end

-- the gem used on the frame (the gem has the client's "use with"): the Eye of Suon, the frame becomes the Eye
-- (TibiaWiki's server message)
function O.onGem(player, gem, target)
	if type(target) ~= "userdata" or not target.isItem or not target:isItem() or target:getId() ~= O.ITEM.FRAME then
		return false
	end
	if not target:transform(O.ITEM.EYE) then
		return false
	end
	gem:remove(1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.oracle.gemJoined[1])
	return true
end

-- ---------------------------------------------------------------- the sacrifices (the wine near a statue, the Eye worn)
-- The wine is used, never used with something: its appearance has no "use with" (multiuse), so the client offers none
-- and the engine hands the Action no target (lesson L66). The sacrifice goes by where the player stands (TibiaWiki's
-- spoiler: "use the Sacramental Wine near each statue"): a listed statue on the player's floor within O.NEAR squares
-- (ours; the spoiler's marked places stand up to two squares from the statues).
O.NEAR = 2

local function statueNear(position)
	for i, statue in ipairs(O.STATUES) do
		local p = statue.pos
		if p.z == position.z and math.abs(p.x - position.x) <= O.NEAR and math.abs(p.y - position.y) <= O.NEAR then
			return i, statue
		end
	end
	return nil
end

function O.onWine(player, wine)
	if O.step(player) ~= O.SACRIFICES then
		return false
	end
	local index, statue = statueNear(player:getPosition())
	if not statue then
		-- (TibiaWiki BR: the wine used where none of the seven stands)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.oracle.wineWrong[1])
		return true
	end
	local worn = player:getSlotItem(CONST_SLOT_NECKLACE)
	if not worn or worn:getId() ~= O.ITEM.EYE then
		-- the ritual fails without the Eye worn (TibiaWiki BR: a red animation)
		statue.pos:sendMagicEffect(CONST_ME_MAGIC_RED)
		return true
	end
	local done = bits(player)
	local bit = 2 ^ (index - 1)
	-- each statue's own words (TibiaWiki's server messages); a blue sparkle at the statue (ours, against the red one)
	local poured = LINES.oracle["poured" .. statue.name]
	if poured then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, poured[1])
	end
	statue.pos:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	if has(done, bit) then
		return true -- (once each: again only the words)
	end
	done = done + bit
	if done == O.ALL_STATUES then
		-- the wine is gone once all seven were given their sacrifice (TibiaWiki BR)
		if not wine:remove(1) then
			return true
		end
		player:setStorageValue(O.S.Statues, done)
		player:setStorageValue(O.S.Mission, O.SACRIFICED)
		return true
	end
	player:setStorageValue(O.S.Statues, done)
	F.logUpdated(player)
	return true
end

-- ---------------------------------------------------------------- Enusat the Onyx Wing
-- slain while Taya's request is open: it counts for the player who did the most damage (TibiaWiki BR), a summon's damage
-- for its master, from his damage map (Kilmaresh.mostDamagePlayer: the engine's mostDamageKiller names a party's leader)
function O.onEnusatKilled(creature)
	local player = Kilmaresh.mostDamagePlayer(creature)
	if not player or O.step(player) ~= O.ENUSAT then
		return false
	end
	player:setStorageValue(O.S.Mission, O.KILLED)
	return true
end

-- ---------------------------------------------------------------- the Quest Log (texts ours)
function O.questLog(player)
	local step = O.step(player)
	if step == O.ASKED then
		return "Taya, a cleric of the Nykri Delta, dreams of joining the Circle of the Midnight Flame. She asked you to find an artefact that grants true seeing. Narsai in Issavi may know more."
	elseif step == O.PARTS then
		return "Narsai told you of the Eye of Suon: its eye-shaped frame lies in the Salt Caves underneath the Green Belt, its red gem in the ruins of the Old Empire underneath Krailos. Combine them and return to Narsai."
	elseif step == O.SACRIFICES then
		local done, count = bits(player), 0
		for i = 1, #O.STATUES do
			if has(done, 2 ^ (i - 1)) then
				count = count + 1
			end
		end
		return string.format("Wear the Eye of Suon and pour out Narsai's sacramental wine in front of the statues of the seven Anuma named on her parchment. Sacrifices: %d/%d.", count, #O.STATUES)
	elseif step == O.SACRIFICED then
		return "The Eye of Suon is blessed. Tell Taya the good news and bring her the Eye."
	elseif step == O.ENUSAT then
		return "With the Eye of Suon, Taya saw Enusat the Onyx Wing, a black manticore who threatens the steppe villages. Kill him: he might dwell in one of the old tombs underneath the steppe."
	elseif step == O.KILLED then
		return "You killed Enusat the Onyx Wing. Tell Taya."
	elseif step >= O.DONE then
		return "Taya became an oracle, and the steppe villages are safe from Enusat the Onyx Wing. She gave you a Sun Mosaic in three parts."
	end
	return ""
end
