-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Upper Roshamuul, Morax's tasks (truth sheet
-- deploy/quests/truth/roshamuul-quest.md, "Upper Roshamuul: the Tasks in Detail"). His lines are RoshamuulLines.morax
-- (lib/quests/roshamuul_lines.lua, copied from the sources by deploy/n3/p0g2_build.php); the talk is npc/morax.lua's, the
-- rules are here so the tests can call them. Storages: Storage.Quest.U10_30.RoshamuulQuest (lib/core/storages.lua).
local RS = Roshamuul
RS.Morax = RS.Morax or {}
local M = RS.Morax
local K = Storage.Quest.U10_30.RoshamuulQuest

M.HOUR = 60 * 60
M.ESSENCE_OF_DREAD, M.ESSENCE_OF_WISHFUL_THINKING = 20138, 20139

-- Not Afraid of the Dark (TibiaWiki's spoiler; TibiaWiki BR): 100 terrorsleeps for 2 essences of dread. Every kill
-- counts, before the task too (creaturescripts_lower_roshamuul.lua); the hand-in takes 100 of them. The wait before it
-- can be taken again is ours (BR guesses 5 hours; the island's other repeatable tasks wait 3).
M.TERRORS, M.TERRORS_ESSENCES, M.TERRORS_WAIT = 100, 2, 3 * M.HOUR

function M.terrorsKilled(player)
	return RS.value(player, K.TerrorsleepKills)
end

-- what "terrors" is now: "report" (the task is taken), "wait" (turned in less than 3 hours ago) or "offer"
function M.terrorsState(player)
	if player:getStorageValue(K.NotAfraid) == 1 then
		return "report"
	end
	if RS.value(player, K.NotAfraidNext) > os.time() then
		return "wait"
	end
	return "offer"
end

function M.takeTerrors(player)
	player:setStorageValue(K.NotAfraid, 1)
	RS.startUpper(player)
end

-- the hand-in: "done" (100 kills taken, the essences given), "few" (fewer than 100), "room" (no room: nothing taken)
function M.turnInTerrors(player)
	local kills = M.terrorsKilled(player)
	if kills < M.TERRORS then
		return "few"
	end
	if not RS.give(player, M.ESSENCE_OF_DREAD, M.TERRORS_ESSENCES) then
		return "room"
	end
	player:setStorageValue(K.TerrorsleepKills, kills - M.TERRORS)
	player:setStorageValue(K.NotAfraid, 2)
	player:setStorageValue(K.NotAfraidNext, os.time() + M.TERRORS_WAIT)
	return "done"
end

-- Ancient Dreams (TibiaWiki's spoiler; TibiaWiki BR): in the Roshamuul Mines a box gives a dream nebuliser every 3
-- hours; a fog lantern on the walls veils its user for 10 seconds (BR's pictures: the player turns invisible) and is
-- lit, unusable, for 2.5 minutes; only veiled can the nebuliser detach a trace of an ancient dream, which then regrows
-- for 5 minutes. Three ancient dreams buy an essence of dread from Morax, again 3 hours after. A nebuliser takes nine
-- dreams; used once more it breaks, leaving a dream sand (BR). Ours: the chances of the three outcomes (BR: the chance of
-- a dream is "extremely small"), one creature at a time from each trace (the creatures have no spawn: without a limit
-- they would pile up until the next restart), a use without the veil (a puff, no word: no source has one).
M.ANCIENT_DREAM, M.NEBULISER, M.DREAM_SAND = 20047, 20049, 20030
M.REMAINS = 20129 -- remains of a crude dream: it melts in 30 seconds (items.xml)
M.TRACE, M.TRACE_REGROWING = 20051, 20128
M.LANTERNS = { [20095] = 20096, [20097] = 20098 } -- unlit -> lit
M.BOX, M.BOX_UID = 2469, 41200
M.BOX_POSITION = Position(33691, 32346, 8) -- ours: between the two crucibles by the rope ladder (BR's picture; no box on our map)
M.DREAMS_PER_ESSENCE, M.DREAMS_WAIT, M.NEBULISER_WAIT, M.NEBULISER_DREAMS = 3, 3 * M.HOUR, 3 * M.HOUR, 9
M.VEIL_MS, M.LANTERN_BACK_MS, M.TRACE_BACK_MS = 10 * 1000, 150 * 1000, 5 * 60 * 1000
M.VEIL_SUBID = 4720 -- the veil's invisibility, told apart from a spell's
M.ODDS = { dream = 5, creature = 15 } -- in 100, ours; the rest blasts the dream to pieces
M.NEBULISER_KEY = "roshamuul-dreams" -- the dreams a nebuliser has detached (its custom attribute)

-- the mines' box: "The box is empty." for 3 hours after a nebuliser, else the nebuliser (QuestChest's messages). The
-- wait starts only when the nebuliser is in the player's bags (QuestChest.canTake counts a quiver's free slots too, and
-- an item that finds no slot would fall on the floor).
function M.openBox(player)
	if RS.value(player, K.NebuliserNext) > os.time() then
		QuestChest.empty(player, M.BOX)
		return false
	end
	local what = QuestChest.describe(M.NEBULISER, 1)
	if not QuestChest.canTake(player, what, ItemType(M.NEBULISER):getWeight() / 100) then
		return false
	end
	if not RS.room(player, M.NEBULISER, 1) or not player:addItem(M.NEBULISER, 1, false) then
		QuestChest.noRoom(player, what)
		return false
	end
	player:setStorageValue(K.NebuliserNext, os.time() + M.NEBULISER_WAIT)
	QuestChest.found(player, what)
	return true
end

-- lit lantern square -> the token of its timer (a lantern lit again after its timer ran keeps its own: L54)
M.litLanterns = M.litLanterns or {}

local function squareKey(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local function lanternOut(position, unlitId, token)
	local key = squareKey(position)
	if M.litLanterns[key] ~= token then
		return
	end
	M.litLanterns[key] = nil
	local tile = Tile(position)
	local lit = tile and tile:getItemById(M.LANTERNS[unlitId])
	if lit then
		lit:transform(unlitId)
	end
end

function M.isVeiled(player)
	return player:getCondition(CONDITION_INVISIBLE, CONDITIONID_COMBAT, M.VEIL_SUBID) ~= nil
end

-- a fog lantern used: the user veiled for 10 seconds, the lantern lit for 2.5 minutes; false for a lit one
function M.useLantern(player, lantern)
	local litId = M.LANTERNS[lantern:getId()]
	if not litId then
		return false
	end
	local position, unlitId = lantern:getPosition(), lantern:getId()
	local token = os.time() .. ":" .. math.random(1000000)
	M.litLanterns[squareKey(position)] = token
	lantern:transform(litId)
	addEvent(lanternOut, M.LANTERN_BACK_MS, Position(position.x, position.y, position.z), unlitId, token)
	local veil = Condition(CONDITION_INVISIBLE, CONDITIONID_COMBAT, M.VEIL_SUBID)
	veil:setParameter(CONDITION_PARAM_TICKS, M.VEIL_MS)
	player:addCondition(veil)
	player:getPosition():sendMagicEffect(CONST_ME_POFF)
	return true
end

-- regrowing trace square -> the token of its timer (a trace put back early and used again keeps its own 5 minutes: L54)
M.regrowing = M.regrowing or {}
-- trace square -> the id of the creature it liberated (one at a time)
M.traceCreatures = M.traceCreatures or {}

local function traceBack(position, token)
	local key = squareKey(position)
	if M.regrowing[key] ~= token then
		return
	end
	M.regrowing[key] = nil
	local tile = Tile(position)
	local regrowing = tile and tile:getItemById(M.TRACE_REGROWING)
	if regrowing then
		regrowing:transform(M.TRACE)
	end
end

-- the nebuliser used on a trace: "dream", "creature", "blasted", "broken" (its tenth use), "unveiled" (nothing happens),
-- "room" (no room for a dream: nothing used). Each use but those last two leaves the trace regrowing for 5 minutes.
function M.useNebuliser(player, nebuliser, trace)
	local dreams = nebuliser:getCustomAttribute(M.NEBULISER_KEY) or 0
	if dreams >= M.NEBULISER_DREAMS then
		nebuliser:transform(M.DREAM_SAND)
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return "broken"
	end
	if not M.isVeiled(player) then
		trace:getPosition():sendMagicEffect(CONST_ME_POFF)
		return "unveiled"
	end
	local roll = math.random(100)
	if roll <= M.ODDS.dream and not RS.room(player, M.ANCIENT_DREAM, 1) then
		player:sendCancelMessage(select(2, RS.room(player, M.ANCIENT_DREAM, 1)))
		return "room"
	end
	local position = trace:getPosition()
	local key = squareKey(position)
	local token = os.time() .. ":" .. math.random(1000000)
	M.regrowing[key] = token
	trace:transform(M.TRACE_REGROWING)
	addEvent(traceBack, M.TRACE_BACK_MS, Position(position.x, position.y, position.z), token)
	if roll <= M.ODDS.dream then
		nebuliser:setCustomAttribute(M.NEBULISER_KEY, dreams + 1)
		player:addItem(M.ANCIENT_DREAM, 1)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You successfully removed an Ancient Dream from the rock.")
		return "dream"
	end
	-- a creature, while none this trace liberated lives (else, or when none can appear there, the dream is blasted)
	if roll <= M.ODDS.dream + M.ODDS.creature and not Creature(M.traceCreatures[key] or 0) then
		local monster = Game.createMonster(math.random(2) == 1 and "Feversleep" or "Terrorsleep", position)
		if monster then
			M.traceCreatures[key] = monster:getId()
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The nebuliser accidentally liberated hostile living energy.")
			return "creature"
		end
	end
	-- the remains melt in 30 seconds (their decay starts here: addItem starts none, L60)
	if RS.room(player, M.REMAINS, 1) then
		local remains = player:addItem(M.REMAINS, 1)
		if remains then
			remains:decay()
		end
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You blasted the dream to pieces.")
	return "blasted"
end

-- what "ancient" is now: "offer" (never asked, no dreams carried), "report" (asked, or dreams carried), "wait" (handed in
-- less than 3 hours ago)
function M.ancientState(player)
	if RS.value(player, K.AncientDreamsNext) > os.time() then
		return "wait"
	end
	if player:getStorageValue(K.AncientDreams) < 1 and player:getItemCount(M.ANCIENT_DREAM) < 1 then
		return "offer"
	end
	return "report"
end

-- asked (again): the Quest Log's mission is active until the next hand-in
function M.takeAncient(player)
	if player:getStorageValue(K.AncientDreams) ~= 1 then
		player:setStorageValue(K.AncientDreams, 1)
	end
	RS.startUpper(player)
end

-- "give": "done" (three dreams for an essence of dread), "few" (fewer than three), "room", "wait"
function M.giveDreams(player)
	if RS.value(player, K.AncientDreamsNext) > os.time() then
		return "wait"
	end
	if player:getItemCount(M.ANCIENT_DREAM) < M.DREAMS_PER_ESSENCE then
		return "few"
	end
	if not RS.give(player, M.ESSENCE_OF_DREAD, 1) then
		return "room"
	end
	player:removeItem(M.ANCIENT_DREAM, M.DREAMS_PER_ESSENCE)
	player:setStorageValue(K.AncientDreams, 2)
	player:setStorageValue(K.AncientDreamsNext, os.time() + M.DREAMS_WAIT)
	RS.startUpper(player)
	RS.checkSleepwalking(player)
	return "done"
end

-- The Quest Log's texts (ours: no source records them; catalog 060_roshamuul.lua)
function M.ancientLog(player)
	if player:getStorageValue(K.AncientDreams) >= 2 then
		return "Morax gave you an essence of dread for three ancient dreams from the Roshamuul Mines. He takes three more three hours after each time."
	end
	return "Morax wants the ancient dreams that sleep in the Roshamuul Mines. Take a dream nebuliser from the box at the mine entrance, veil yourself with a fog lantern's fog and detach the dreams from the rock. Bring him three."
end

function M.terrorsLog(player)
	local kills = math.min(M.terrorsKilled(player), M.TERRORS)
	if player:getStorageValue(K.NotAfraid) == 1 then
		return string.format("Morax cannot sleep for the terror. Kill 100 terrorsleeps in the Roshamuul Mines and the Roshamuul Cistern and tell him about the terrors. Terrorsleeps killed: %d/100.", kills)
	end
	return "You killed 100 terrorsleeps for Morax, and he can sleep easier. Ask him about the terrors again three hours after."
end
