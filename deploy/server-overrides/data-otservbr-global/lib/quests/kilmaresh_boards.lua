-- LunarisOT (P0-F, quest lane 2, 2026-10-08): The Boards that Mean the World, Alyxo's mission of the Kilmaresh Quest
-- (TibiaWiki "Kilmaresh Quest/Spoiler", TibiaWiki BR "Kilmaresh Quest"; truth sheet deploy/quests/truth/kilmaresh-quest.md).
-- After Fafnar's Wrath (TibiaWiki BR: the three missions of the Regalia "em qualquer ordem" after it; TibiaWiki "Sculptor
-- Apprentice": "only after finishing Fafnar's Wrath"; CipSoft's transcript: before it, Alyxo sends players to Eshaya),
-- Alyxo of the Seaside Theatre asks for the three demons a play's ballads summoned: Xogixath, Bragrumol and Mozradek.
-- Then three favours, each reported at its own word (TibiaWiki): 300 Fafnar cultists, only Priestesses of the Wild Sun
-- and Burning Gladiators, a kill counting for the one who did the most damage (TibiaWiki BR); her ivory lyre (Moe, the
-- thief, tells where he hid it, and the sealed door opens for those he told; Black Bert also sells one); a small
-- tortoise, a present for Narsai. Then the Sunray Emblem, one of the four parts of the Regalia of Suon. The five animals
-- she petrifies into figurines (a small tortoise, a calamary, a scared frog, a scorpion, a bat) bring the achievement
-- Sculptor Apprentice; a second tortoise she petrifies for the player. A Net (Fishing) catches three of them.
local B = {}
Kilmaresh.Boards = B
local F = Kilmaresh.Fafnar
local LINES = KilmareshLines

-- the mission's keys, by their full paths (the quest audit follows them)
B.S = {
	Mission = Storage.Quest.U12_20.KilmareshQuest.Boards.Mission, -- 1 the three demons, 2 the three favours, 3 done
	Cultists = Storage.Quest.U12_20.KilmareshQuest.Boards.Cultists, -- Fafnar cultists killed for her (up to 300)
	Tasks = Storage.Quest.U12_20.KilmareshQuest.Boards.Tasks, -- the favours done, one bit each (B.TASK)
	LyreDoor = Storage.Quest.U12_20.KilmareshQuest.Boards.LyreDoor, -- 1 Moe told where the lyre is, 2 the lyre taken from its bag (the sealed door's action id: either opens it)
	Gifts = Storage.Quest.U12_20.KilmareshQuest.Boards.Gifts, -- the animals given to her, one bit each (B.GIFTS)
	-- the demons: OTServBR's keys and values (1 to kill, 2 killed)
	Xogixath = Storage.Quest.U12_20.KilmareshQuest.Twelve.Xogixath,
	Bragrumol = Storage.Quest.U12_20.KilmareshQuest.Twelve.Bragrumol,
	Mozradek = Storage.Quest.U12_20.KilmareshQuest.Twelve.Mozradek,
	-- OTServBR's own keys, only read to carry its characters over (B.step)
	OldBoss = Storage.Quest.U12_20.KilmareshQuest.Twelve.Boss, -- 2 the demons asked, 3 reported, 4 the favours asked
	OldCultists = Storage.Quest.U12_20.KilmareshQuest.Thirteen.Fafnar, -- 1 asked, 2-300 one more than the kills, 301 reported
	OldLyre = Storage.Quest.U12_20.KilmareshQuest.Thirteen.Lyre, -- 2 Moe told, 3 found, 4 given
	OldPresent = Storage.Quest.U12_20.KilmareshQuest.Thirteen.Presente, -- 3 given
}

B.DEMONS = { "Xogixath", "Bragrumol", "Mozradek" }
B.TASK = { CULTISTS = 1, LYRE = 2, TORTOISE = 4 }
B.CULTISTS = 300
B.CULTIST_NAMES = { ["priestess of the wild sun"] = true, ["burning gladiator"] = true }
B.ITEM = {
	LYRE = 31447, -- Ivory Lyre
	TORTOISE = 31445, -- Small Tortoise
	PETRIFIED = 31446, -- Small Petrified Tortoise
	EMBLEM = 31574, -- Sunray Emblem
}
-- the animals she takes, by the word that names them (TibiaWiki "Sculptor Apprentice"; the tortoise is the favour's)
B.GIFTS = {
	{ word = "tortoise", bit = 1, item = 31445 }, -- Small Tortoise (young and adult goannas, a net)
	{ word = "calamary", bit = 2, item = 31486 }, -- Calamary (a net on the water)
	{ word = "frog", bit = 4, item = 31488 }, -- Scared Frog (goannas)
	{ word = "scorpion", bit = 8, item = 31485 }, -- Scorpion (a net on a scorpion)
	{ word = "bat", bit = 16, item = 31487 }, -- Bat (a net on a bat)
}
B.ALL_GIFTS = 31
B.ACHIEVEMENT = "Sculptor Apprentice"
-- ours: her words when she petrifies a second tortoise (no source records them)
B.PETRIFIED_LINE = "Here is your small petrified tortoise."
B.TOPIC_OFFER, B.TOPIC_DEMONS, B.TOPIC_TASKS = 1, 2, 3
-- the words her transcript answers alike ("mission / demon / help / quest / task")
B.MISSION_WORDS = { "mission", "demon", "help", "quest", "task" }

local function bits(player, key)
	return math.max(0, player:getStorageValue(key))
end

local function has(value, bitValue)
	return bit.band(value, bitValue) ~= 0
end

local function says(message, words)
	for _, word in ipairs(words) do
		if MsgContains(message, word) then
			return true
		end
	end
	return false
end

-- a sentence of one of her lines, or the whole line
local function part(line, pattern)
	return line:match(pattern) or line
end

-- the mission's step (1 the demons, 2 the favours, 3 done, 0 not taken). A character OTServBR's code started has the
-- step its keys show: B.step writes it once (at a talk or a kill), with the favours its keys had done; B.stepOf only
-- reads (the Quest Log). The old code kept no "done" key but gave Sculptor Apprentice with its emblem, and only there
-- (ours gives the achievement only once the mission's key exists): without the key, the achievement means done.
function B.stepOf(player)
	local step = player:getStorageValue(B.S.Mission)
	if step >= 1 then
		return step
	end
	if player:hasAchievement(B.ACHIEVEMENT) then
		return 3
	end
	local old = player:getStorageValue(B.S.OldBoss)
	if old >= 3 then
		return 2
	elseif old == 2 then
		return 1
	end
	return 0
end

-- (the step, and true when it was written now: the engine then said "Your questlog has been updated." for it)
function B.step(player)
	local step = B.stepOf(player)
	if step < 1 or player:getStorageValue(B.S.Mission) >= 1 then
		return step, false
	end
	-- the favours' old keys only once the old code had asked for them (Twelve.Boss 4): its first counter counted the
	-- cultists for everyone, always
	if step == 2 and player:getStorageValue(B.S.OldBoss) >= 4 then
		local tasks = 0
		local cultists = player:getStorageValue(B.S.OldCultists)
		if cultists >= 301 then
			tasks = bit.bor(tasks, B.TASK.CULTISTS)
		elseif cultists >= 2 then
			-- (its count began at 1; 300 was its "done", kept)
			player:setStorageValue(B.S.Cultists, cultists >= B.CULTISTS and B.CULTISTS or cultists - 1)
		end
		local lyre = player:getStorageValue(B.S.OldLyre)
		if lyre >= 4 then
			tasks = bit.bor(tasks, B.TASK.LYRE)
		end
		if lyre >= 3 then
			player:setStorageValue(B.S.LyreDoor, 2)
		elseif lyre == 2 then
			player:setStorageValue(B.S.LyreDoor, 1)
		end
		if player:getStorageValue(B.S.OldPresent) >= 3 then
			tasks = bit.bor(tasks, B.TASK.TORTOISE)
		end
		if tasks ~= 0 then
			player:setStorageValue(B.S.Tasks, tasks)
		end
	end
	player:setStorageValue(B.S.Mission, step)
	Kilmaresh.startQuestLog(player)
	return step, true
end

function B.demonsKilled(player)
	local n = 0
	for _, name in ipairs(B.DEMONS) do
		if player:getStorageValue(B.S[name]) >= 2 then
			n = n + 1
		end
	end
	return n
end

-- the first favour not done yet: "cultists", "lyre", "present", or nil
function B.missingTask(player)
	local tasks = bits(player, B.S.Tasks)
	if not has(tasks, B.TASK.CULTISTS) then
		return "cultists"
	elseif not has(tasks, B.TASK.LYRE) then
		return "lyre"
	elseif not has(tasks, B.TASK.TORTOISE) then
		return "present"
	end
	return nil
end

-- ours: what a favour still open asks, in her own words (her report of the demons names the three)
function B.taskLine(task)
	local asked = LINES.alyxo.demonsDone
	if task == "cultists" then
		return part(asked[2], "^(On the one hand.-%.)")
	elseif task == "lyre" then
		return part(asked[2], "(On the other hand.-bring it back%.)")
	end
	return asked[3]
end

-- ---------------------------------------------------------------- Alyxo (npc/alyxo.lua)
-- the offer's acceptance: the step, the three demons to kill (OTServBR's value 1), the Quest Log's entry
function B.accept(player)
	for _, name in ipairs(B.DEMONS) do
		if player:getStorageValue(B.S[name]) < 1 then
			player:setStorageValue(B.S[name], 1)
		end
	end
	player:setStorageValue(B.S.Mission, 1)
	Kilmaresh.startQuestLog(player)
end

-- the demons reported: the favours asked, the cultists counted from now on
function B.reportDemons(player)
	if B.demonsKilled(player) < #B.DEMONS then
		return false
	end
	player:setStorageValue(B.S.Cultists, 0)
	player:setStorageValue(B.S.Mission, 2)
	return true
end

-- the last report: the Sunray Emblem into the bags (or nothing, when it cannot be carried), the mission done. Once: the
-- step is 3 from then on (OTServBR gave an emblem at every "mission" and "yes" after the three favours).
function B.reward(player)
	if B.stepOf(player) ~= 2 or B.missingTask(player) or not Kilmaresh.give(player, B.ITEM.EMBLEM, 1) then
		return false
	end
	player:setStorageValue(B.S.Mission, 3)
	return true
end

local function checkAchievement(player)
	if bits(player, B.S.Gifts) == B.ALL_GIFTS then
		player:addAchievement(B.ACHIEVEMENT)
	end
end

-- an animal at its word (from the favours on): the tortoise is the favour while it is open, a second one she petrifies
-- for the player; the others she keeps, once each. True when she answered.
local function animal(npcHandler, npc, creature, player, gift, step)
	local lines = LINES.alyxo
	local gifts = bits(player, B.S.Gifts)
	local tasks = bits(player, B.S.Tasks)
	local favour = gift.bit == 1 and step == 2 and not has(tasks, B.TASK.TORTOISE)
	if player:getItemCount(gift.item) < 1 then
		-- ours: the open favour's request again, in her words
		if favour then
			npcHandler:say(B.taskLine("present"), npc, creature)
			return true
		end
		return false
	end
	if gift.bit == 1 then
		if favour then
			if not player:removeItem(gift.item, 1) then
				return true
			end
			player:setStorageValue(B.S.Tasks, bit.bor(tasks, B.TASK.TORTOISE))
			player:setStorageValue(B.S.Gifts, bit.bor(gifts, gift.bit))
			F.logUpdated(player)
			npcHandler:say(lines.tortoise, npc, creature)
			checkAchievement(player)
			return true
		end
		-- the second tortoise: petrified for the player (the figurine first, then the tortoise goes, or the figurine back)
		if not Kilmaresh.give(player, B.ITEM.PETRIFIED, 1) then
			return true
		end
		if not player:removeItem(gift.item, 1) then
			player:removeItem(B.ITEM.PETRIFIED, 1)
			return true
		end
		player:setStorageValue(B.S.Gifts, bit.bor(gifts, gift.bit))
		npcHandler:say(B.PETRIFIED_LINE, npc, creature)
		checkAchievement(player)
		return true
	end
	if has(gifts, gift.bit) or not player:removeItem(gift.item, 1) then
		return false
	end
	player:setStorageValue(B.S.Gifts, bit.bor(gifts, gift.bit))
	-- ours: no source records her words for these; the first two sentences of her thanks for the tortoise
	npcHandler:say(part(lines.tortoise[1], "^(.-figurine%.)"), npc, creature)
	checkAchievement(player)
	return true
end

-- her mission's words; true when the message was the mission's (else her plain topics answer, npc/alyxo.lua)
function B.alyxoSay(npcHandler, npc, creature, player, message)
	local lines = LINES.alyxo
	local playerId = player:getId()
	local step = B.step(player)

	if says(message, B.MISSION_WORDS) then
		-- (a new subject: a "yes" after it answers no older question)
		npcHandler:setTopic(playerId, 0)
		if step < 1 then
			if F.done(player) then
				npcHandler:say(lines.offer, npc, creature)
				npcHandler:setTopic(playerId, B.TOPIC_OFFER)
			else
				npcHandler:say(lines.notYet, npc, creature)
			end
		elseif step == 1 then
			npcHandler:say(lines.demonsAsk, npc, creature)
			npcHandler:setTopic(playerId, B.TOPIC_DEMONS)
		elseif step == 2 then
			npcHandler:say(lines.tasksAsk, npc, creature)
			npcHandler:setTopic(playerId, B.TOPIC_TASKS)
		end
		-- (ours: after the emblem, nothing)
		return true
	end

	local topic = npcHandler:getTopic(playerId)
	if topic ~= 0 then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") then
			if topic == B.TOPIC_OFFER and step < 1 and F.done(player) then
				B.accept(player)
				npcHandler:say(lines.accepted, npc, creature)
			elseif topic == B.TOPIC_DEMONS and step == 1 then
				if B.reportDemons(player) then
					npcHandler:say(lines.demonsDone, npc, creature)
				else
					-- ours: the demons' names again, from her own line
					npcHandler:say(part(lines.accepted[2], "(One of the demons is called.*)$"), npc, creature)
				end
			elseif topic == B.TOPIC_TASKS and step == 2 then
				local missing = B.missingTask(player)
				if missing then
					npcHandler:say(B.taskLine(missing), npc, creature)
				elseif B.reward(player) then
					npcHandler:say(lines.reward, npc, creature)
				end
			end
			return true
		end
	end

	if step == 2 then
		local tasks = bits(player, B.S.Tasks)
		if not has(tasks, B.TASK.CULTISTS) and says(message, { "cultists", "cultist" }) then
			if bits(player, B.S.Cultists) >= B.CULTISTS then
				player:setStorageValue(B.S.Tasks, bit.bor(tasks, B.TASK.CULTISTS))
				F.logUpdated(player)
				npcHandler:say(lines.cultists, npc, creature)
			else
				npcHandler:say(B.taskLine("cultists"), npc, creature)
			end
			return true
		end
		if not has(tasks, B.TASK.LYRE) and MsgContains(message, "lyre") then
			if player:getItemCount(B.ITEM.LYRE) > 0 and player:removeItem(B.ITEM.LYRE, 1) then
				player:setStorageValue(B.S.Tasks, bit.bor(tasks, B.TASK.LYRE))
				F.logUpdated(player)
				npcHandler:say(lines.lyre, npc, creature)
			else
				npcHandler:say(B.taskLine("lyre"), npc, creature)
			end
			return true
		end
	end

	if step >= 2 then
		for _, gift in ipairs(B.GIFTS) do
			if MsgContains(message, gift.word) then
				return animal(npcHandler, npc, creature, player, gift, step)
			end
		end
	end
	return false
end

-- ---------------------------------------------------------------- Moe (npc/moe.lua)
-- "lyre" while the favour is open: where he hid it (TibiaWiki BR); the sealed door opens for the player from then on.
-- True when he answered.
function B.moeSay(npcHandler, npc, creature, player)
	if B.step(player) ~= 2 or has(bits(player, B.S.Tasks), B.TASK.LYRE) then
		return false
	end
	if player:getStorageValue(B.S.LyreDoor) < 1 then
		player:setStorageValue(B.S.LyreDoor, 1)
	end
	npcHandler:say(LINES.moe.lyre, npc, creature)
	return true
end

-- ---------------------------------------------------------------- the lyre's hiding place
-- The bag behind the sealed door, two floors below Xogixath's tomb (TibiaWiki; startup/tables/item.lua puts it at
-- 33792,31472,9 with unique id 57529): the lyre once, for whoever Moe told while the favour is open (Black Bert sells
-- one for 50,000 gold: a lyre from the bag at every use could be sold instead; a lost one is bought there, as TibiaWiki
-- BR says). The words are ours (no source records them), as Midnight Rituals' tools.
function B.onLyreBag(player)
	if B.step(player) == 2 and not has(bits(player, B.S.Tasks), B.TASK.LYRE) and player:getStorageValue(B.S.LyreDoor) == 1 then
		if Kilmaresh.give(player, B.ITEM.LYRE, 1) then
			player:setStorageValue(B.S.LyreDoor, 2)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found an ivory lyre.")
		end
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "It is empty.")
	return true
end

-- ---------------------------------------------------------------- the kills
-- a demon slain: for every player who hurt it and was sent for it (its key 1)
function B.onDemonKilled(player, name)
	local key = B.S[name]
	if not key or player:getStorageValue(key) ~= 1 then
		return false
	end
	player:setStorageValue(key, 2)
	F.logUpdated(player)
	return true
end

-- who a cultist's kill counts for: the creature that did the most damage, or a summon's master (TibiaWiki BR: in a
-- group, each player has to do the most damage for a kill to count)
function B.cultistCredit(killer)
	if killer and not killer:isPlayer() then
		killer = killer:getMaster()
	end
	if not killer or not killer:isPlayer() then
		return nil
	end
	return Player(killer)
end

-- a Fafnar cultist slain while the favour is open: one more, up to 300 (the Quest Log counts them; at 300 its message)
function B.onCultistKilled(player)
	local step, wrote = B.step(player)
	if step ~= 2 or has(bits(player, B.S.Tasks), B.TASK.CULTISTS) then
		return false
	end
	local kills = bits(player, B.S.Cultists)
	if kills >= B.CULTISTS then
		return false
	end
	kills = kills + 1
	player:setStorageValue(B.S.Cultists, kills)
	if kills == B.CULTISTS and not wrote then
		F.logUpdated(player)
	end
	return true
end

-- ---------------------------------------------------------------- the Net (Fishing)
-- Sold by the tool shops (TibiaWiki: 50 gold). On the water it catches a calamary or, at times, a small tortoise; on a
-- scorpion or a bat, the creature (TibiaWiki's item pages, their messages). The chances are ours (TibiaWiki: "it may take
-- several attempts"); the creature caught leaves the world, as an animal in a net. The net's one Action is An Ancient
-- Feud's, for its cave rats (scripts/quests/grimvale/ancient_feud_items.lua): it hands every other target here.
B.NET_WATER = {}
for _, range in ipairs({ { 629, 634 }, { 4597, 4602 }, { 4609, 4614 } }) do -- shallow water, as the fishing rod's
	for id = range[1], range[2] do
		B.NET_WATER[id] = true
	end
end
B.NET_CALAMARY, B.NET_TORTOISE, B.NET_CREATURE = 10, 2, 33 -- percent, ours
B.NET_CREATURES = {
	["scorpion"] = { item = 31485, caught = "scorpion", escapes = "scorpionEscapes" },
	["bat"] = { item = 31487, caught = "bat", escapes = "batEscapes" },
}

function B.onNet(player, item, target, toPosition)
	local net = LINES.net
	if type(target) ~= "userdata" then
		return false
	end
	if target.isCreature and target:isCreature() then
		-- (a wild one: no summon)
		local catch = target:isMonster() and not target:getMaster() and B.NET_CREATURES[target:getName():lower()]
		if not catch then
			return false
		end
		if math.random(100) > B.NET_CREATURE then
			player:say(net[catch.escapes][1], TALKTYPE_MONSTER_SAY)
		elseif Kilmaresh.give(player, catch.item, 1) then
			player:say(net[catch.caught][1], TALKTYPE_MONSTER_SAY)
			target:remove()
		end
		return true
	end
	if not (target.isItem and target:isItem() and B.NET_WATER[target:getId()]) then
		return false
	end
	toPosition:sendMagicEffect(CONST_ME_LOSEENERGY)
	local roll = math.random(100)
	if roll <= B.NET_TORTOISE then
		if Kilmaresh.give(player, B.ITEM.TORTOISE, 1) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, net.tortoise[1])
		end
	elseif roll <= B.NET_TORTOISE + B.NET_CALAMARY then
		if Kilmaresh.give(player, 31486, 1) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, net.calamary[1])
		end
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, net.nothing[1])
	end
	return true
end

-- ---------------------------------------------------------------- the Quest Log (catalog 059; texts ours)
function B.questLog(player)
	local step = B.stepOf(player)
	if step >= 3 then
		return "You did all Alyxo asked of you. She gave you the Sunray Emblem, one of the four parts of the Regalia of Suon."
	elseif step == 2 then
		local tasks = bits(player, B.S.Tasks)
		local cultists = has(tasks, B.TASK.CULTISTS) and "reported" or string.format("%d/%d", math.min(B.CULTISTS, bits(player, B.S.Cultists)), B.CULTISTS)
		return string.format(
			"Alyxo asked three favours of you. Tell her of each one when it is done, then ask her for the mission.\n\n"
				.. "Fafnar cultists (Priestesses of the Wild Sun and Burning Gladiators; a kill counts if you did the most damage): %s\n"
				.. "Her ivory lyre, stolen from the theatre: %s\n"
				.. "A small tortoise as a present for Narsai: %s",
			cultists,
			has(tasks, B.TASK.LYRE) and "brought back" or "not yet",
			has(tasks, B.TASK.TORTOISE) and "given" or "not yet"
		)
	end
	return string.format("Alyxo of the Seaside Theatre asked you to kill three demons that the ballads of a play summoned into the steppe outside Issavi: Xogixath, Bragrumol and Mozradek.\n\nDemons killed: %d/3", B.demonsKilled(player))
end
