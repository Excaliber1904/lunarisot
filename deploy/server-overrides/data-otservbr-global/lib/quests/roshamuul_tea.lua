-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Upper Roshamuul, Morax's A Cup of Tea (the Quest Log's "Private
-- Investeagator") and his dream (truth sheet deploy/quests/truth/roshamuul-quest.md, "A Cup of Tea"). The dream is ours
-- to build (owner D-RS3): world/custom/real-roshamuul.otbm, written by deploy/maps/roshamuul/rs_maps.php. The dreaming
-- Morax's talk is npc/morax_dream.lua, his lines RoshamuulLines.moraxDream (lib/quests/roshamuul_lines.lua).
local RS = Roshamuul
RS.Tea = RS.Tea or {}
local T = RS.Tea
local K = Storage.Quest.U10_30.RoshamuulQuest

T.TEA_CUP, T.TEA_LEAVES, T.TEA_SPOON, T.FILLED_CUP = 20094, 20190, 20189, 20210
T.POTTERY, T.RIVER, T.BED = 20186, 20137, 20091
T.CLUSTER_OF_SOLACE = 20062
T.BREW_KEY = "roshamuul-tea" -- the filled cup's custom attribute: 1 watered at the river, 2 stirred with the spoon
-- ours: the filled cup's look after each step (no source tells; the cup's own text is for the leaves alone)
T.LOOK = {
	watered = "The blend inside has turned into a sort of tea glue.",
	stirred = "A spoon sticks solid in the strong brew.",
}

-- A Cup of Tea (Morax's CupOfTea): 1 started ("tea" at Morax, or a quest item found), 2 the tea given in his dream
T.STARTED, T.DONE = 1, 2

-- the broken pottery that holds the quest items (TibiaWiki's spoiler and TibiaWiki BR's marks, all nine on our map);
-- each item once per character (BR), again after its name is said to Morax (BR: a lost item or a wrong step)
T.FINDS = {
	cup = { bit = 1, id = T.TEA_CUP },
	leaves = { bit = 2, id = T.TEA_LEAVES },
	spoon = { bit = 4, id = T.TEA_SPOON },
}
T.POTTERY_AT = {
	["33682,32264,9"] = "cup", ["33674,32280,11"] = "cup", ["33693,32362,9"] = "cup",
	["33737,32296,6"] = "leaves", ["33673,32359,6"] = "leaves", ["33601,32390,7"] = "leaves",
	["33729,32380,7"] = "spoon", ["33712,32418,7"] = "spoon", ["33663,32421,7"] = "spoon",
}

-- Morax's bed and his dream (ours where no source tells: the squares, the way out, the words of the hint)
T.BED_POSITION = Position(33580, 32367, 5)
T.WAKE_POSITION = Position(33579, 32367, 5) -- beside the bed (its west square)
T.DREAM_ARRIVAL = Position(33662, 32222, 15)
T.DREAM_EXIT_AID = 41211 -- the strange vortex on the dream's island

local function has(value, bit)
	return value >= 0 and math.floor(value / bit) % 2 == 1
end

function T.state(player)
	return math.max(0, player:getStorageValue(K.CupOfTea))
end

function T.start(player)
	if T.state(player) < T.STARTED then
		player:setStorageValue(K.CupOfTea, T.STARTED)
	end
	RS.startUpper(player)
end

-- a broken pottery used, with a quest container's messages (QuestChest): "found" (the item given), "had" (this
-- character found this kind already: empty), "done" (the tea was given: empty), "room" (nothing taken), "none" (not
-- one of the nine)
function T.usePottery(player, pottery)
	local p = pottery:getPosition()
	local kind = T.POTTERY_AT[p.x .. "," .. p.y .. "," .. p.z]
	if not kind then
		return "none"
	end
	local find = T.FINDS[kind]
	local finds = player:getStorageValue(K.TeaFinds)
	if T.state(player) >= T.DONE or has(finds, find.bit) then
		QuestChest.empty(player, T.POTTERY)
		return T.state(player) >= T.DONE and "done" or "had"
	end
	local what = QuestChest.describe(find.id, 1)
	if not QuestChest.canTake(player, what, ItemType(find.id):getWeight() / 100) then
		return "room"
	end
	-- a free slot that is no quiver's (as the mines' box: QuestChest.canTake counts those too)
	if not RS.room(player, find.id, 1) or not player:addItem(find.id, 1, false) then
		QuestChest.noRoom(player, what)
		return "room"
	end
	player:setStorageValue(K.TeaFinds, math.max(0, finds) + find.bit)
	T.start(player)
	QuestChest.found(player, what)
	return "found"
end

-- Morax told an item's name ("cup", "leaves", "spoon"): the pottery gives that item again (BR). True when it was found.
function T.lost(player, kind)
	local find = T.FINDS[kind]
	local finds = player:getStorageValue(K.TeaFinds)
	if not find or not has(finds, find.bit) or T.state(player) >= T.DONE then
		return false
	end
	player:setStorageValue(K.TeaFinds, finds - find.bit)
	return true
end

-- the brew: the leaves on the cup, the filled cup on the Dream Sand River, the spoon on the filled cup (in that order;
-- BR's pictures). The river by its square's ground (some of its squares hold stones, which a "use with" targets).
-- Returns "filled", "watered", "stirred", or false (nothing happens; nothing used).
function T.brew(player, item, target, toPosition)
	if type(target) ~= "userdata" then
		return false
	end
	local id, targetId = item:getId(), target:getId()
	if id == T.FILLED_CUP and targetId ~= T.RIVER and toPosition then
		local tile = Tile(toPosition)
		local ground = tile and tile:getGround()
		if ground and ground:getId() == T.RIVER then
			target, targetId = ground, T.RIVER
		end
	end
	if id == T.TEA_LEAVES and targetId == T.TEA_CUP then
		item:remove(1)
		target:transform(T.FILLED_CUP)
		return "filled"
	end
	if id == T.FILLED_CUP and targetId == T.RIVER then
		if (item:getCustomAttribute(T.BREW_KEY) or 0) ~= 0 then
			return false
		end
		item:setCustomAttribute(T.BREW_KEY, 1)
		item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, T.LOOK.watered)
		target:getPosition():sendMagicEffect(CONST_ME_LOSEENERGY)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The water reacts with the leaves into a sort of tea glue.")
		return "watered"
	end
	if id == T.TEA_SPOON and targetId == T.FILLED_CUP then
		if (target:getCustomAttribute(T.BREW_KEY) or 0) ~= 1 then
			return false
		end
		item:remove(1)
		target:setCustomAttribute(T.BREW_KEY, 2)
		target:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, T.LOOK.stirred)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "That's quite a strong brew stirred up. The spoon stuck solid.")
		return "stirred"
	end
	return false
end

-- the finished tea the player carries (a filled cup watered and stirred), or nil. The bags are read with getItems(true)
-- on the slot's item (Item:getContainer() gives a container without its methods: lesson L61).
function T.finishedTea(player)
	local function isTea(item)
		return item:getId() == T.FILLED_CUP and item:getCustomAttribute(T.BREW_KEY) == 2
	end
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = player:getSlotItem(slot)
		if item then
			if isTea(item) then
				return item
			end
			if item:isContainer() then
				for _, inner in ipairs(item:getItems(true)) do
					if isTea(inner) then
						return inner
					end
				end
			end
		end
	end
	return nil
end

-- "parched" in the dream: "done" (the tea taken, a cluster of solace given), "none" (no finished tea), "room", "had"
function T.giveTea(player)
	if T.state(player) >= T.DONE then
		return "had"
	end
	local tea = T.finishedTea(player)
	if not tea then
		return "none"
	end
	if not RS.room(player, T.CLUSTER_OF_SOLACE, 1) then
		player:sendCancelMessage(select(2, RS.room(player, T.CLUSTER_OF_SOLACE, 1)))
		return "room"
	end
	tea:remove()
	player:addItem(T.CLUSTER_OF_SOLACE, 1)
	player:setStorageValue(K.CupOfTea, T.DONE)
	RS.startUpper(player)
	RS.checkSleepwalking(player)
	return "done"
end

-- the dream's trade, after the tea (TibiaWiki "Essence of Dread", "Essence of Wishful Thinking"): 3 essences of dread or
-- 2 of wishful thinking for a cluster of solace. "done", "few", "room"
function T.trade(player)
	local M = RS.Morax
	local id, count
	if player:getItemCount(M.ESSENCE_OF_DREAD) >= 3 then
		id, count = M.ESSENCE_OF_DREAD, 3
	elseif player:getItemCount(M.ESSENCE_OF_WISHFUL_THINKING) >= 2 then
		id, count = M.ESSENCE_OF_WISHFUL_THINKING, 2
	else
		return "few"
	end
	if not RS.room(player, T.CLUSTER_OF_SOLACE, 1) then
		player:sendCancelMessage(select(2, RS.room(player, T.CLUSTER_OF_SOLACE, 1)))
		return "room"
	end
	if not player:removeItem(id, count) then
		return "few"
	end
	player:addItem(T.CLUSTER_OF_SOLACE, 1)
	return "done"
end

-- Morax's bed: into his dream with an essence of dread or of wishful thinking carried (TibiaWiki, BR)
function T.useBed(player)
	local M = RS.Morax
	-- ours: the dream is a protection zone, so no way out of a fight with players
	if player:isPzLocked() then
		player:sendCancelMessage(RETURNVALUE_PLAYERISPZLOCKED)
		return false
	end
	if player:getItemCount(M.ESSENCE_OF_DREAD) + player:getItemCount(M.ESSENCE_OF_WISHFUL_THINKING) < 1 then
		-- ours: no source has the bed's answer without an essence
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You lie down, but you cannot find Morax's dream. Perhaps an essence of dread or of wishful thinking would lead you there.")
		return false
	end
	-- the dream is its own map file (world/custom/real-roshamuul.otbm): without it the bed does nothing (said once in the log)
	if not Tile(T.DREAM_ARRIVAL) then
		if not T.warnedNoDream then
			T.warnedNoDream = true
			logger.warn("[LunarisOT] Morax's dream: no square at {} (world/custom/real-roshamuul.otbm is not loaded)", T.DREAM_ARRIVAL:toString())
		end
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	local from = player:getPosition()
	if not player:teleportTo(T.DREAM_ARRIVAL) then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	from:sendMagicEffect(CONST_ME_POFF)
	T.DREAM_ARRIVAL:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

-- the dream's way out: back beside the bed; before the tea a hint where its things lie (BR: the dream gives hints; the
-- words are ours)
function T.wake(player)
	if not player:teleportTo(T.WAKE_POSITION) then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	T.WAKE_POSITION:sendMagicEffect(CONST_ME_TELEPORT)
	if T.state(player) < T.DONE then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You wake up. In the dream you saw a tea cup deep below the city, a bowl of tea leaves and a tea spoon in broken pottery among the ruins.")
	end
	return true
end

-- The Quest Log's text (ours: no source records it; catalog 060_roshamuul.lua)
function T.questLog(player)
	if T.state(player) >= T.DONE then
		return "You brewed Morax a strong tea and gave it to him in his dream. There he trades a cluster of solace for three essences of dread or two essences of wishful thinking."
	end
	return "Morax longs for a cup of strong tea. Find a tea cup, a bowl of tea leaves and a tea spoon in broken pottery, put the leaves into the cup, fill it at the Dream Sand River and stir it with the spoon. Then lie down on Morax's bed with an essence of dread or of wishful thinking and give him the tea in his dream."
end
