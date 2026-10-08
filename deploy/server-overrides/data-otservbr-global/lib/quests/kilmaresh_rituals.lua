-- LunarisOT (P0-F, quest lane 2, 2026-10-08): Midnight Rituals, Kallimae's mission of the Kilmaresh Quest (TibiaWiki
-- "Kilmaresh Quest/Spoiler", TibiaWiki BR "Kilmaresh Quest"; truth sheet deploy/quests/truth/kilmaresh-quest.md).
-- After Fafnar's Wrath (TibiaWiki BR: "Após terminar a missão Fafnar's Wrath, você poderá ajudar Kallimae"; TibiaQA:
-- "without that you wont be able to start Midnight Rituals"), Kallimae, leader of the Midnight Flame, sends the player to
-- four members who still lack the paraphernalia of their yearly ritual. Yonan, Narsai, Shimun and Tefrit each give their
-- list (Yonan also an enchanted pick) at "mission" and take their ingredients at "ritual". Then the Midnight Pilgrimage:
-- the owl in its tree and the tree that bleeds are seen by walking up to them, the Sun-Marked Goanna's hide is brought to
-- Kallimae; the basin of blood in the catacombs gives the Symbol of Sun and Sea into an empty ring slot, a keepsake the
-- report does not need (TibiaWiki: "The item is not required for the quest but you cannot take it anymore after
-- delivering this mission"). Kallimae gives the Blue and Golden Cordon, one of the four parts of the Regalia of Suon.
-- The gathering tools: Ritual Scissors (a sarcophagus in the catacombs), the Bark Peeler (a crate by the harbour), a Hand
-- Auger (tool shops), empty honey glasses (cultists' loot), the enchanted pick (Yonan).
local R = {}
Kilmaresh.Rituals = R
local F = Kilmaresh.Fafnar
local LINES = KilmareshLines

-- the mission's keys, by their full paths (the quest audit follows them). The members', the owl's, the tree's and the
-- basin's keys keep OTServBR's values, so characters its code started go on where they were.
R.S = {
	Mission = Storage.Quest.U12_20.KilmareshQuest.Rituals.Mission, -- 1 the four members to help, 2 the pilgrimage, 3 done
	PickUses = Storage.Quest.U12_20.KilmareshQuest.Rituals.PickUses, -- the enchanted pick's uses since its last rest
	PickRest = Storage.Quest.U12_20.KilmareshQuest.Rituals.PickRest, -- until when it rests (os.time)
	Owl = Storage.Quest.U12_20.KilmareshQuest.Nine.Owl, -- 1 the pilgrimage told, 2 the owl seen
	Tree = Storage.Quest.U12_20.KilmareshQuest.Tem.Bleeds, -- 1 the bleeding tree seen
	Basin = Storage.Quest.U12_20.KilmareshQuest.Eleven.Basin, -- 1 the symbol taken, 2 the mission reported (the basin gives no more)
	AlyxoBridge = Storage.Quest.U12_20.KilmareshQuest.Twelve.Boss, -- OTServBR's gate for Alyxo's mission (until it is repaired)
}

R.ITEM = {
	SCISSORS = 31327, PEELER = 31328, AUGER = 31334, GLASS = 31331, PICK = 31613,
	HIDE = 31428, -- Goanna Hide with Sun Symbol (the Sun-Marked Goanna)
	SYMBOL = 31431, -- Symbol of Sun and Sea (ring slot)
	CORDON = 31572, -- Blue and Golden Cordon
	VIAL = 2874,
}

-- the four members: their key (1 told by Kallimae, 2 their list given, 3 their ingredients delivered), their lines
-- (KilmareshLines), their list, and what they need (item id, count[, fluid])
R.MEMBERS = {
	["Yonan"] = { key = Storage.Quest.U12_20.KilmareshQuest.Eighth.Yonan, lines = "yonan", list = 31715, extra = 31613, needs = { { 9651, 3 }, { 31325, 12 }, { 31333, 10 } } },
	["Narsai"] = { key = Storage.Quest.U12_20.KilmareshQuest.Eighth.Narsai, lines = "narsai", list = 31717, needs = { { 31335, 10 }, { 10279, 2 }, { 31332, 5 } } },
	["Shimun"] = { key = Storage.Quest.U12_20.KilmareshQuest.Eighth.Shimun, lines = "shimun", list = 31714, needs = { { 31340, 1 }, { 31336, 12 }, { 2874, 5, FLUID_INK } } },
	["Tefrit"] = { key = Storage.Quest.U12_20.KilmareshQuest.Eighth.Tefrit, lines = "tefrit", list = 31716, needs = { { 10272, 5 }, { 31329, 20 }, { 31339, 25 }, { 31330, 15 } } },
}
R.MEMBER_ORDER = { "Yonan", "Tefrit", "Narsai", "Shimun" } -- (Kallimae's order)
R.TOPIC_RITUAL = 81 -- "ritual", then "yes" (a topic no member uses for anything else)

-- the mission's step. OTServBR's code had no key for it: a character it started (the members told, the pilgrimage told,
-- the report made) has the step its keys show; R.step writes it once (at a talk or a use), R.stepOf only reads (the
-- Quest Log).
function R.stepOf(player)
	local step = player:getStorageValue(R.S.Mission)
	if step >= 1 then
		return step
	end
	if player:getStorageValue(R.S.Basin) >= 2 then
		return 3
	elseif player:getStorageValue(R.S.Owl) >= 1 then
		return 2
	elseif player:getStorageValue(R.MEMBERS.Yonan.key) >= 1 then
		return 1
	end
	return 0
end

-- (the step, and true when it was written now: the engine then said "Your questlog has been updated." for it, and the
-- Quest Log's Kilmaresh entry is set too, which OTServBR's code never did)
function R.step(player)
	local step = R.stepOf(player)
	if step >= 1 and player:getStorageValue(R.S.Mission) < 1 then
		player:setStorageValue(R.S.Mission, step)
		Kilmaresh.startQuestLog(player)
		return step, true
	end
	return step, false
end

function R.helped(player, name)
	return player:getStorageValue(R.MEMBERS[name].key) >= 3
end

function R.helpedCount(player)
	local n = 0
	for _, name in ipairs(R.MEMBER_ORDER) do
		if R.helped(player, name) then
			n = n + 1
		end
	end
	return n
end

local function owlSeen(player)
	return player:getStorageValue(R.S.Owl) >= 2
end

local function treeSeen(player)
	return player:getStorageValue(R.S.Tree) >= 1
end

-- ---------------------------------------------------------------- Kallimae (npc/kallimae.lua)
-- the offer's acceptance: the step, the members told (OTServBR's value 1), the Quest Log's entry
function R.accept(player)
	player:setStorageValue(R.S.Mission, 1)
	for _, name in ipairs(R.MEMBER_ORDER) do
		if player:getStorageValue(R.MEMBERS[name].key) < 1 then
			player:setStorageValue(R.MEMBERS[name].key, 1)
		end
	end
	Kilmaresh.startQuestLog(player)
end

-- the four helped: the pilgrimage told
function R.startPilgrimage(player)
	player:setStorageValue(R.S.Mission, 2)
	if player:getStorageValue(R.S.Owl) < 1 then
		player:setStorageValue(R.S.Owl, 1)
	end
end

-- what the report still lacks: "omens" (the owl or the tree not seen), "hide", or nil
function R.missing(player)
	if not owlSeen(player) or not treeSeen(player) then
		return "omens"
	end
	if player:getItemCount(R.ITEM.HIDE) < 1 then
		return "hide"
	end
	return nil
end

-- the report: the hide taken, the cordon into the bags (or nothing, when it cannot be carried), the mission done
function R.reward(player)
	if R.missing(player) or not Kilmaresh.give(player, R.ITEM.CORDON, 1) then
		return false
	end
	player:removeItem(R.ITEM.HIDE, 1)
	player:setStorageValue(R.S.Mission, 3)
	player:setStorageValue(R.S.Basin, 2)
	-- OTServBR opened Alyxo's mission here (Twelve.Boss 1): kept until that mission no longer needs it (P0-F K4)
	if player:getStorageValue(R.S.AlyxoBridge) < 1 then
		player:setStorageValue(R.S.AlyxoBridge, 1)
	end
	return true
end

-- ---------------------------------------------------------------- the four members (their npc files)
local function carriesAll(player, needs)
	for _, need in ipairs(needs) do
		if player:getItemCount(need[1], need[3] or -1) < need[2] then
			return false
		end
	end
	return true
end

-- "mission", "ritual" and the "yes" after "ritual" for one member; true when the message was the mission's
function R.memberSay(npcHandler, npc, creature, player, message, name)
	local member = R.MEMBERS[name]
	local lines = LINES[member.lines]
	local playerId = player:getId()
	if R.step(player) < 1 then
		return false
	end
	local key = player:getStorageValue(member.key)
	if MsgContains(message, "mission") then
		-- (a new subject: a "yes" after it answers no older question, the ritual's or any other of the NPC's)
		npcHandler:setTopic(playerId, 0)
		if key >= 3 then
			return false
		end
		-- the list (and Yonan's pick) into the bags, both or neither; again when lost (ours)
		local needList = player:getItemCount(member.list) < 1
		local needExtra = member.extra ~= nil and player:getItemCount(member.extra) < 1
		if needList or needExtra then
			local first = needList and member.list or member.extra
			if not Kilmaresh.give(player, first, 1) then
				return true
			end
			if needList and needExtra and not Kilmaresh.give(player, member.extra, 1) then
				player:removeItem(first, 1)
				return true
			end
		end
		if key < 2 then
			player:setStorageValue(member.key, 2)
		end
		npcHandler:say(lines.mission, npc, creature)
		return true
	end
	if MsgContains(message, "ritual") then
		if key ~= 2 then
			return false
		end
		npcHandler:say(lines.ritual, npc, creature)
		npcHandler:setTopic(playerId, R.TOPIC_RITUAL)
		return true
	end
	if npcHandler:getTopic(playerId) == R.TOPIC_RITUAL then
		npcHandler:setTopic(playerId, 0)
		if key ~= 2 or not MsgContains(message, "yes") then
			return false
		end
		if not carriesAll(player, member.needs) then
			-- ours: the first sentence of the member's own question
			npcHandler:say(lines.ritual[1]:match("^(I need.-%.)") or lines.ritual, npc, creature)
			return true
		end
		for _, need in ipairs(member.needs) do
			player:removeItem(need[1], need[2], need[3] or -1)
		end
		player:setStorageValue(member.key, 3)
		F.logUpdated(player)
		npcHandler:say(lines.thanks, npc, creature)
		return true
	end
	return false
end

-- ---------------------------------------------------------------- the tools
-- The scissors (the sarcophagus in the catacombs below the library) and the bark peeler (the crates in the small house
-- by the harbour): whoever carries none finds one while Midnight Rituals runs (ours: OTServBR gave them once each, in an
-- order). The words are the engine's usual "You have found ..." (no source records the find). Their places are in
-- scripts/quests/kilmaresh_quest/actions_scissors.lua and actions_peeler.lua.
function R.onToolPlace(player, toolId)
	local step = R.step(player)
	if step < 1 or step > 2 then
		return false
	end
	if player:getItemCount(toolId) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "It is empty.")
		return true
	end
	if Kilmaresh.give(player, toolId, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found " .. ItemType(toolId):getArticle() .. " " .. ItemType(toolId):getName() .. ".")
	end
	return true
end

-- ---------------------------------------------------------------- the ingredients (while Midnight Rituals runs)
-- No source records a message or a limit for the flowers, the snake maws, the roses, the bark, the honey or the cactus
-- milk: the ingredient comes, nothing else (ours). The webs give five shreds, then rest 20 minutes (TibiaWiki BR); the
-- pick works three times, then rests five minutes (TibiaWiki).
R.PLANTS = {
	[30426] = 31325, -- veldt flowers -> veldt flowers
	[30422] = 31336, -- snake maw -> snake maw
	[30427] = 31330, -- wild desert roses -> wild desert rose
}
R.WEB_SHREDS, R.WEB_REST, R.SHREDS = 5, 20 * 60, 31339
R.PICK_USES, R.PICK_REST, R.NUGGET = 3, 5 * 60, 31333
R.BARK, R.HONEY, R.MILK = 31329, 31332, 31335

local function isWeb(id)
	return (id >= 12747 and id <= 12762) or (id >= 12765 and id <= 12781)
end
local function isHoneyPalm(id)
	return id == 31375 or id == 31376
end
local function isCactus(id)
	return id == 22298 or id == 22299 or id == 31377 or id == 31378
end
local function isVeinedStone(id)
	return id >= 30434 and id <= 30443
end

-- the webs cut lately, by position: { cut = shreds taken, last = os.time of the last cut }. An entry counts for 20
-- minutes after its last cut, so a web cut fewer than five times is whole again after its own rest too (the table holds
-- at most one entry per web on the map).
R.webs = {}
local function webKey(pos)
	return string.format("%d:%d:%d", pos.x, pos.y, pos.z)
end

local function running(player)
	local step = R.step(player)
	return step >= 1 and step <= 2
end

local function target(t)
	return type(t) == "userdata" and t.isItem and t:isItem() and t or nil
end

-- the Ritual Scissors on a plant or a large spider web
function R.onScissors(player, item, t, toPosition)
	t = target(t)
	if not t or not running(player) then
		return false
	end
	local id = t:getId()
	local product = R.PLANTS[id]
	if product then
		-- (true either way: a full bag keeps the engine's own reason on screen)
		Kilmaresh.give(player, product, 1)
		return true
	end
	if not isWeb(id) then
		return false
	end
	local key, now = webKey(t:getPosition()), os.time()
	local web = R.webs[key]
	if web and web.last + R.WEB_REST <= now then
		web = nil
		R.webs[key] = nil
	end
	if web and web.cut >= R.WEB_SHREDS then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return true
	end
	if not Kilmaresh.give(player, R.SHREDS, 1) then
		return true
	end
	web = web or { cut = 0 }
	web.cut = web.cut + 1
	web.last = now
	R.webs[key] = web
	return true
end

-- the Bark Peeler on a honey palm
function R.onPeeler(player, item, t)
	t = target(t)
	if not t or not running(player) or not isHoneyPalm(t:getId()) then
		return false
	end
	Kilmaresh.give(player, R.BARK, 1)
	return true
end

-- an empty honey glass on a honey palm: the glass used becomes a jar of honey (the glass goes only when the jar comes)
function R.onHoneyGlass(player, item, t)
	t = target(t)
	if not t or not running(player) or not isHoneyPalm(t:getId()) then
		return false
	end
	if Kilmaresh.give(player, R.HONEY, 1) then
		item:remove(1)
	end
	return true
end

-- the Hand Auger on a flowering cactus
function R.onAuger(player, item, t)
	t = target(t)
	if not t or not running(player) or not isCactus(t:getId()) then
		return false
	end
	Kilmaresh.give(player, R.MILK, 1)
	return true
end

-- the enchanted pick on a veined stone: three nuggets, then five minutes' rest
function R.onPick(player, item, t)
	t = target(t)
	if not t or not running(player) or not isVeinedStone(t:getId()) then
		return false
	end
	local now = os.time()
	if player:getStorageValue(R.S.PickRest) > now then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return true
	end
	if not Kilmaresh.give(player, R.NUGGET, 1) then
		return true
	end
	local uses = math.max(0, player:getStorageValue(R.S.PickUses)) + 1
	if uses >= R.PICK_USES then
		player:setStorageValue(R.S.PickUses, 0)
		player:setStorageValue(R.S.PickRest, now + R.PICK_REST)
	else
		player:setStorageValue(R.S.PickUses, uses)
	end
	return true
end

-- ---------------------------------------------------------------- the omens
-- The owl (in the tree by the small temple north of the Nykri Delta) and the bleeding tree (a sequoia trunk in the
-- western Green Belt) are seen by walking up to them (TibiaWiki: "find the Owl and walk close to it"; BR: "basta chegar
-- próximo do local"): their messages once, during the pilgrimage. The squares around each tree (radius 2) are ours.
R.OWL_TREE = Position(33817, 31458, 7)
R.BLEEDING_TREE = Position(33862, 31616, 7)
R.NEAR = 2

-- (the Quest Log's message once: when R.step has just written the step, the engine already said it)
function R.onOwl(player)
	local step, wrote = R.step(player)
	if step ~= 2 or owlSeen(player) then
		return false
	end
	player:setStorageValue(R.S.Owl, 2)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.messages.owl[1])
	if not wrote then
		F.logUpdated(player)
	end
	return true
end

function R.onBleedingTree(player)
	local step, wrote = R.step(player)
	if step ~= 2 or treeSeen(player) then
		return false
	end
	player:setStorageValue(R.S.Tree, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.messages.tree[1])
	if not wrote then
		F.logUpdated(player)
	end
	return true
end

-- the basin filled with blood (catacombs, 33865,31442,9): the symbol into an empty ring slot, once, during the pilgrimage
R.BASIN = Position(33865, 31442, 9)

-- (ours: a worn ring and too little capacity are said; the report then still goes without the symbol)
R.RING_WORN = "Your ring finger has to be free to take the golden symbol."

function R.onBasin(player)
	if R.step(player) ~= 2 or player:getStorageValue(R.S.Basin) >= 1 then
		return false
	end
	if player:getSlotItem(CONST_SLOT_RING) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, R.RING_WORN)
		return true
	end
	-- (an item added into a slot comes back as nothing even when it is there: the slot is what counts)
	player:addItem(R.ITEM.SYMBOL, 1, false, 1, CONST_SLOT_RING)
	local worn = player:getSlotItem(CONST_SLOT_RING)
	if not worn or worn:getId() ~= R.ITEM.SYMBOL then
		player:sendCancelMessage(RETURNVALUE_NOTENOUGHCAPACITY)
		return true
	end
	player:setStorageValue(R.S.Basin, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, LINES.messages.basin[1])
	return true
end

-- ---------------------------------------------------------------- the Quest Log (catalog 059; texts ours)
function R.questLog(player)
	local step = R.stepOf(player)
	if step >= 3 then
		return "You completed the Midnight Pilgrimage. Kallimae gave you the Blue and Golden Cordon, one of the four parts of the Regalia of Suon."
	elseif step == 2 then
		local found = (owlSeen(player) and 1 or 0) + (treeSeen(player) and 1 or 0)
		return string.format("The Midnight Pilgrimage: find the owl resting in a tree and the tree that bleeds, and bring Kallimae the hide of the goanna that bears the symbol of Suon. The sign of sun and sea lies in a basin of blood.\n\nOmens seen: %d/2", found)
	end
	return string.format("Help four members of the Midnight Flame with their yearly rituals: Yonan, Tefrit, Narsai and Shimun. Ask each of them for a mission.\n\nMembers helped: %d/4", R.helpedCount(player))
end
