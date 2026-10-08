-- LunarisOT (P0-F, quest lane 2, 2026-10-08): the Kilmaresh Quest's Wanted (12.70). Eshaya of the Sapphire Blade seeks
-- four suspects (Amenef, Neferi, Petaris, Hetai), one of whom might be innocent. Kallimae of the Midnight Flame knows a
-- ritual: a golden hand mirror, blackened over a fire and scratched clean in front of the statue of Suon on the shrine
-- of the Nykri Delta by someone wearing an ivory mask, names the innocent one: Petaris. The other three, minibosses in
-- rooms of their own, are brought to justice, and Eshaya gives the Citizen of Issavi outfit. TibiaWiki "Kilmaresh
-- Quest/Spoiler" (the walkthrough, the transcripts, the server message), TibiaWiki BR "Kilmaresh Quest" (the walkthrough,
-- the transcripts, the screenshots); truth sheet deploy/quests/truth/kilmaresh-quest.md. The words marked "ours" are not
-- in any source.
local W = {}
Kilmaresh.Wanted = W
local LINES = KilmareshLines
local F = Kilmaresh.Fafnar

-- the mission's keys, by their full paths (the quest audit follows them)
W.S = {
	-- 1 asked, 2 Kallimae told of the ritual, 3 the ritual seen (Petaris), 4 Eshaya told (the three), 5 done (the outfit)
	Mission = Storage.Quest.U12_20.KilmareshQuest.Wanted.Mission,
	Outlaws = Storage.Quest.U12_20.KilmareshQuest.Wanted.Outlaws, -- the outlaws killed, one bit each
}
W.ASKED, W.RITUAL, W.SEEN, W.HUNT, W.DONE = 1, 2, 3, 4, 5
W.ITEM = {
	MIRROR = 36875, -- golden hand mirror
	BLACKENED = 36876, -- blackened hand mirror
	MASK = 31371, -- ivory mask (Fafnar's Wrath's; worn on the head)
	CASE = 28522, -- ornate case (TibiaWiki BR "Ornate Case": the object matched on the client's own sprites)
}
-- the fires that blacken the mirror: fire bowls (TibiaWiki's spoiler: "a Fire Bowl anywhere in Issavi") and lit wall
-- lamps (TibiaWiki BR: "qualquer Lit Wall Lamp ou Fire Bowl"): every item items.xml calls "fire bowl" or "lit wall lamp"
-- (Issavi's own lamps are 30961 and 31158)
W.FIRES = {}
for _, id in ipairs({ 30965, 31283, 2908, 2910, 2937, 2939, 2945, 2947, 8832, 8833, 8834, 8835, 30961, 31158, 38530, 38532, 38534, 38536, 38624, 38626 }) do
	W.FIRES[id] = true
end
-- the outlaws by their names (lower case) and their bits in W.S.Outlaws; Petaris is the innocent one
W.OUTLAWS = { ["neferi the spy"] = 1, ["sister hetai"] = 2, ["amenef the burning"] = 4 }
W.ALL_OUTLAWS = 7
W.OUTFIT = { FEMALE = 1387, MALE = 1386 } -- Citizen of Issavi (outfits.xml)
-- the shrine's altar: the squares in front of the statue of Suon (30616 at 33810,31458,6) inside the red border of the
-- shrine's top (TibiaWiki BR's screenshot "Kilmaresh Wanted 1-6": the player right in front of the statue)
W.ALTAR = { from = Position(33809, 31459, 6), to = Position(33811, 31461, 6) }
-- the ornate case in the Ruins of Nuur that holds the mirror (TibiaWiki BR 33861,31712,10; its screenshot shows the case
-- in the north-east corner of the small room, on our map 33862,31713,10): missing there on our map, put there at startup
-- with this action id
W.CASE = { aid = 57523, pos = Position(33862, 31713, 10) }
-- Squares a startup script puts an item on: tools/quest-audit (harness.lua) reads this list as it reads the startup
-- tables (the case blocks its square). rawget: the harness answers an unknown global with a stand-in, never dumped.
StartupItems = rawget(_G, "StartupItems") or {}
for i = #StartupItems, 1, -1 do -- (a reload of this file replaces its own entry)
	if StartupItems[i].by == "Kilmaresh.Wanted.CASE" then
		table.remove(StartupItems, i)
	end
end
StartupItems[#StartupItems + 1] = { itemId = W.ITEM.CASE, itemPos = W.CASE.pos, by = "Kilmaresh.Wanted.CASE" }
-- the case takes nothing (its Action never opens it: scripts/quests/kilmaresh_quest/sealed_containers.lua)
Kilmaresh.SEALED[W.CASE.aid] = true
W.TOPIC_OFFER = 21 -- (Eshaya's handler also keeps Fafnar's Wrath's topic 1)

function W.step(player)
	return math.max(0, player:getStorageValue(W.S.Mission))
end

local function bits(player)
	return math.max(0, player:getStorageValue(W.S.Outlaws))
end

local function has(value, bit)
	return math.floor(value / bit) % 2 == 1
end

local function lastLine(lines)
	return lines[#lines]
end

-- the outlaws killed so far (0-3)
function W.outlawCount(player)
	local done, n = bits(player), 0
	for _, bit in pairs(W.OUTLAWS) do
		if has(done, bit) then
			n = n + 1
		end
	end
	return n
end

-- ---------------------------------------------------------------- Eshaya (npc/eshaya.lua; Fafnar's Wrath's words stay)
-- "wanted": the offer and its "yes"; after the ritual, the hunt; with the three brought to justice, the outfit. Between
-- the steps his last word again (ours). His topics on it and his farewell: the spoiler. True when the message was his.
function W.eshayaSay(npcHandler, npc, creature, player, message)
	local lines = LINES.eshaya
	local playerId = player:getId()
	local step = W.step(player)
	if MsgContains(message, "wanted") then
		npcHandler:setTopic(playerId, 0)
		if step < W.ASKED then
			npcHandler:say(lines.wantedOffer, npc, creature)
			npcHandler:setTopic(playerId, W.TOPIC_OFFER)
		elseif step < W.SEEN then
			npcHandler:say(lastLine(lines.wantedAccepted), npc, creature) -- ours: his request again
		elseif step == W.SEEN then
			player:setStorageValue(W.S.Mission, W.HUNT)
			npcHandler:say(lines.wantedInnocent, npc, creature)
		elseif step == W.HUNT then
			if bits(player) == W.ALL_OUTLAWS then
				player:addOutfit(W.OUTFIT.FEMALE)
				player:addOutfit(W.OUTFIT.MALE)
				player:setStorageValue(W.S.Mission, W.DONE)
				npcHandler:say(lines.wantedReward, npc, creature)
			else
				npcHandler:say(lines.wantedInnocent[1]:match("(Bring the rest.*)$") or lines.wantedInnocent[1], npc, creature) -- ours
			end
		else
			return false
		end
		return true
	end
	if npcHandler:getTopic(playerId) == W.TOPIC_OFFER then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") and step < W.ASKED then
			player:setStorageValue(W.S.Mission, W.ASKED)
			Kilmaresh.startQuestLog(player)
			npcHandler:say(lines.wantedAccepted, npc, creature)
			return true
		end
		if MsgContains(message, "no") then
			return true -- (no source gives his answer: none)
		end
	end
	-- (an open question of Fafnar's Wrath is closed by them: a "yes" after them answers nothing)
	if MsgContains(message, "midnight flame") then
		npcHandler:setTopic(playerId, 0)
		npcHandler:say(lines.midnightFlame, npc, creature)
		return true
	elseif MsgContains(message, "kallimae") then
		npcHandler:setTopic(playerId, 0)
		npcHandler:say(lines.kallimae, npc, creature)
		return true
	end
	return false
end

-- ---------------------------------------------------------------- Kallimae (npc/kallimae.lua; Midnight Rituals' words stay)
-- "wanted": the ritual once Eshaya asked; while it waits, her last word again (ours). True when the message was hers.
function W.kallimaeSay(npcHandler, npc, creature, player, message)
	if not MsgContains(message, "wanted") then
		return false
	end
	local step = W.step(player)
	if step == W.ASKED then
		npcHandler:setTopic(player:getId(), 0) -- (an open question of Midnight Rituals is closed: a "yes" after it answers nothing)
		player:setStorageValue(W.S.Mission, W.RITUAL)
		npcHandler:say(LINES.kallimae.wanted, npc, creature)
	elseif step == W.RITUAL then
		npcHandler:setTopic(player:getId(), 0)
		npcHandler:say(lastLine(LINES.kallimae.wanted), npc, creature) -- ours: her last word again
	else
		return false
	end
	return true
end

-- ---------------------------------------------------------------- the mirror
-- the ornate case in the Ruins of Nuur: the mirror while the mission seeks the innocent one and neither mirror is
-- carried (the words ours, as the other missions' finds); for anyone else it stays shut (ours: "The ornate case is
-- empty."), so nobody keeps things in a box the next start-up puts there anew
function W.onCase(player)
	local step = W.step(player)
	if step < W.ASKED or step >= W.SEEN or player:getItemCount(W.ITEM.MIRROR) > 0 or player:getItemCount(W.ITEM.BLACKENED) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The ornate case is empty.")
		return true
	end
	if Kilmaresh.give(player, W.ITEM.MIRROR, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a golden hand mirror.")
	end
	return true
end

-- at startup: the case on its square with the action id (a square that holds an item is left as it is and named; a
-- creature there does not stop it: a girtablilu warrior spawns next to it); true when the case stands there
function W.placeCase()
	local tile = Tile(W.CASE.pos)
	local item = tile and tile:getItemById(W.ITEM.CASE)
	if not item and tile and tile:getGround() and tile:getItemCount() == 0 then
		item = Game.createItem(W.ITEM.CASE, 1, W.CASE.pos)
	end
	if not item then
		return false
	end
	if item:getActionId() ~= W.CASE.aid then
		item:setActionId(W.CASE.aid)
	end
	return true
end

-- the mirror used on a fire (the mirror has the client's "use with"): blackened with soot (no source gives words: a
-- puff of smoke, ours)
function W.onSoot(player, mirror, target)
	if type(target) ~= "userdata" or not target.isItem or not target:isItem() or not W.FIRES[target:getId()] then
		return false
	end
	if not mirror:transform(W.ITEM.BLACKENED) then
		return false
	end
	target:getPosition():sendMagicEffect(CONST_ME_POFF)
	return true
end

-- a knife or a secret agent tool used on the blackened mirror (scripts/lib/register_actions.lua onUseKitchenKnife,
-- scripts/actions/tools/skinning.lua): the soot comes off. On the shrine's altar, the ivory mask worn, while the ritual is
-- the mission's step: the vision (TibiaWiki's server message), step 3. Elsewhere, or without the mask, the soot is lost
-- and the mirror must be blackened again (TibiaWiki's spoiler); a puff of smoke (ours)
function W.onScratch(player, tool, mirror)
	if type(mirror) ~= "userdata" or not mirror.isItem or not mirror:isItem() or mirror:getId() ~= W.ITEM.BLACKENED then
		return false
	end
	if not mirror:transform(W.ITEM.MIRROR) then
		return false
	end
	local pos = player:getPosition()
	local onAltar = pos.z == W.ALTAR.from.z and pos.x >= W.ALTAR.from.x and pos.x <= W.ALTAR.to.x and pos.y >= W.ALTAR.from.y and pos.y <= W.ALTAR.to.y
	local head = player:getSlotItem(CONST_SLOT_HEAD)
	local masked = head and head:getId() == W.ITEM.MASK
	if W.step(player) == W.RITUAL and onAltar and masked then
		-- (the vision first: the step's key sends "Your questlog has been updated." at once)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.wanted.ritual[1])
		player:setStorageValue(W.S.Mission, W.SEEN)
		pos:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	else
		pos:sendMagicEffect(CONST_ME_POFF)
	end
	return true
end

-- ---------------------------------------------------------------- the outlaws
-- an outlaw slain: it counts for the player who did the most damage (Kilmaresh.mostDamagePlayer; each room holds one
-- player: TibiaWiki's spoiler "minibosses you must kill alone") while the hunt is the mission's step
function W.onOutlawKilled(creature)
	local bit = creature and W.OUTLAWS[creature:getName():lower()]
	if not bit then
		return false
	end
	local player = Kilmaresh.mostDamagePlayer(creature)
	if not player or W.step(player) ~= W.HUNT then
		return false
	end
	local done = bits(player)
	if has(done, bit) then
		return false
	end
	player:setStorageValue(W.S.Outlaws, done + bit)
	F.logUpdated(player)
	return true
end

-- ---------------------------------------------------------------- the Quest Log (texts ours)
function W.questLog(player)
	local step = W.step(player)
	if step == W.ASKED then
		return "Eshaya of the Sapphire Blade is looking for four suspects: Amenef, Neferi, Petaris and Hetai. One of them might be innocent. Kallimae of the Midnight Flame might know more."
	elseif step == W.RITUAL then
		return "Kallimae told you of a ritual: blacken a golden hand mirror over a fire, then scratch the soot off in front of the statue of Suon on the shrine of the Nykri Delta while wearing an ivory mask."
	elseif step == W.SEEN then
		return "The mirror showed you that Petaris is innocent. Tell Eshaya."
	elseif step == W.HUNT then
		return string.format("Bring Amenef, Neferi and Hetai to justice. Each of them hides in a chamber of their own. Outlaws: %d/3.", W.outlawCount(player))
	elseif step >= W.DONE then
		return "You helped the Sapphire Blade to bring the outlaws to justice. Eshaya allowed you to wear the robes of an Issavi citizen."
	end
	return ""
end
