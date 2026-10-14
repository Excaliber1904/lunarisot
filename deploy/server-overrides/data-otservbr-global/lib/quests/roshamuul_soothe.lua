-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Upper Roshamuul, the Dream Butterfly's Soothing Bad Dreams (truth sheet
-- deploy/quests/truth/roshamuul-quest.md, "Soothing Bad Dreams"; TibiaWiki's spoiler, TibiaWiki BR and its
-- screenshots, s2ward's transcript). The talk is npc/dream_butterfly.lua's; the pan, the blossoms, the dream sand, the
-- reward rooms are scripts/quests/roshamuul_quest/actions_soothe.lua's; the rooms' ids are set at startup
-- (lib/quests/roshamuul.lua, RS.UPPER_OBJECTS).
--
-- "soothe" then "yes" takes the task and a delicate pan. The pan on the Dream Sand River sieves dream sand (or nothing,
-- some pebbles, now and then a broken dream (BR), or the pan is lost); "pan" (or "mission") gets another after a while.
-- The three humming sneeze blossoms (the coast, the aqueduct, the waterfall) each hint at the next; the third, used
-- again, teaches the song: strange good night songs or an eerie song book (BR: luck; TibiaWiki names the first). With
-- the book in a hand, dream sand on a bad dream soothes it: "<humming a disturbing grating tune> - The dream settles down
-- a little." (it vanishes and its spawn brings it back). Five: "soothe" reports it, and the book's room takes the player:
-- the strange songs' by the stairs among the tar (the bookcase), the eerie book's up at the aqueduct (a skeleton, ours
-- a pile of bones);
-- 3 essences of dread ("You have found essence of dread."), out after 30 seconds (BR). Again 3 hours after. "lost": a
-- lost book, the blossoms again (BR).
-- Ours, no source giving them: the chances (the river, the books), the blossoms' hints, the wait for a new pan, the
-- report's line and the rooms' kick-out line, the eerie room's pile of bones (our map has no container there) and both
-- rooms' arrival and way-out squares, the pan not melting away by itself (BR: after some hours).
local RS = Roshamuul
RS.Soothe = RS.Soothe or {}
local S = RS.Soothe
local K = Storage.Quest.U10_30.RoshamuulQuest

S.PAN, S.DREAM_SAND, S.BROKEN_DREAM, S.CRUDE_REMAINS = 20048, 20030, 20029, 20129
S.STRANGE_SONGS, S.EERIE_BOOK = 20050, 20140
S.ESSENCE_OF_DREAD = 20138
S.TAKEN, S.REPORTED, S.DONE = 1, 2, 3 -- SoothingBadDreams
S.SOOTHE = 5
S.WAIT = 3 * 60 * 60 -- again 3 hours after the reward (BR)
S.PAN_WAIT = 30 * 60 -- ours: a new pan after a lost one

-- The river (the tea's: TibiaWiki "Dream Sand River") and the pan's outcomes, out of 100 (ours; the rest "nothing")
S.RIVER = 20137
S.RIVER_ODDS = { sand = 30, crude = 20, dream = 5, lost = 5 }
S.LINES = {
	noLuck = "You sieve the water, but without luck.",
	crude = "You found some useless pebbles and crystals.",
	sand = "You find some dream sand nuggets in your pan.",
	lost = "You accidentally drop the pan in the whirling water.",
	dream = "You found a broken dream.", -- BR: a broken dream from the river too (the plants' message)
	soothed = "<humming a disturbing grating tune> - The dream settles down a little.",
	sore = "Your throat is sore. You soothed enough bad dreams for now.",
	essence = "You have found essence of dread.",
	-- ours
	tooLong = "You took too long. You find yourself outside again.",
}

-- The three humming blossoms (20132, only these three on the map) by square: their bit in SongBlossoms and the hint
-- (ours: TibiaWiki says only that each hints at the next)
S.BLOSSOM = 20132
S.BLOSSOMS = {
	["33712,32274,7"] = { bit = 1, hint = "The sneeze blossom hums a tune. Its echo seems to answer from the aqueduct." },
	["33682,32375,6"] = { bit = 2, hint = "The sneeze blossom hums a tune. Its echo seems to answer from the waterfall." },
	["33633,32386,7"] = { bit = 4, hint = "The sneeze blossom hums a tune. Its echo seems to answer from the coast." },
}
S.ALL_BLOSSOMS = 7
S.SONG, S.SONG_EERIE = 8, 16 -- the song learned; with the eerie song book
S.LEARNED = "The tune sticks in your mind at last. You write it down."

-- The reward rooms by book: the stairs in, where they take the player, the container, the way out
S.ROOM_MS = 30 * 1000
S.OUT_RETRY_MS, S.OUT_TRIES = 2000, 5
S.STRANGE_AID, S.EERIE_AID, S.ROOM_EXIT_AID, S.BOOKCASE_UID, S.BONES_UID = 41215, 41216, 41217, 41218, 41219
-- (the boxes hold every square walked from the arrival, the way-out stairs among them: test rs13_soothe; the strange
-- room's way out is the corridor south of the stairs, past the map's fire field)
S.ROOMS = {
	strange = {
		arrival = Position(33686, 32415, 7), out = Position(33686, 32419, 7),
		box = { from = Position(33686, 32414, 7), to = Position(33688, 32415, 7) },
	},
	eerie = {
		arrival = Position(33687, 32400, 6), out = Position(33687, 32405, 7),
		box = { from = Position(33685, 32396, 6), to = Position(33689, 32400, 6) },
	},
}

-- The five tar-yard stairs this task takes over lead to 0,0,0 on the map file and their step events by action id do the
-- leading: listed for tools/quest-audit (as roshamuul_waters.lua's), once
StartupTeleports = rawget(_G, "StartupTeleports") or {}
for _, p in ipairs({ Position(33686, 32417, 7), Position(33687, 32404, 7), Position(33684, 32414, 7), Position(33688, 32414, 7), Position(33687, 32397, 6) }) do
	local listed = false
	for _, e in ipairs(StartupTeleports) do
		local q = e.itemPos
		listed = listed or (q ~= nil and q.x == p.x and q.y == p.y and q.z == p.z)
	end
	if not listed then
		StartupTeleports[#StartupTeleports + 1] = { itemId = false, itemPos = p, by = "Roshamuul.Soothe (action ids 41215-41217)" }
	end
end

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local function token()
	return os.time() .. ":" .. math.random(1000000)
end

local function inside(p, box)
	return p.z == box.from.z and p.x >= box.from.x and p.x <= box.to.x and p.y >= box.from.y and p.y <= box.to.y
end

local function hasBit(value, bit)
	return math.floor(value / bit) % 2 == 1
end

function S.state(player)
	return math.max(0, player:getStorageValue(K.SoothingBadDreams))
end

function S.soothed(player)
	return math.max(0, player:getStorageValue(K.BadDreamsSoothed))
end

function S.song(player)
	return math.max(0, player:getStorageValue(K.SongBlossoms))
end

-- the book the song gave (its room): "strange", "eerie" or nil
function S.book(player)
	local song = S.song(player)
	if not hasBit(song, S.SONG) then
		return nil
	end
	return hasBit(song, S.SONG_EERIE) and "eerie" or "strange"
end

-- what "soothe" is now: "offer", "help" (taken, fewer than five), "report" (five), "reward" (reported), "rest" (done
-- less than 3 hours ago), "again" (done, the wait over)
function S.talkState(player)
	local state = S.state(player)
	if state == S.TAKEN then
		return (S.soothed(player) >= S.SOOTHE and S.book(player)) and "report" or "help"
	end
	if state == S.REPORTED then
		return "reward"
	end
	if state == S.DONE then
		return RS.value(player, K.SoothingNext) > os.time() and "rest" or "again"
	end
	return "offer"
end

-- "yes": the task, and a pan if the player has none (with room for it). True when taken.
function S.take(player)
	if player:getItemCount(S.PAN) == 0 then
		if not RS.give(player, S.PAN, 1) then
			return false
		end
		player:setStorageValue(K.PanNext, os.time() + S.PAN_WAIT)
	end
	player:setStorageValue(K.SoothingBadDreams, S.TAKEN)
	player:setStorageValue(K.BadDreamsSoothed, 0)
	RS.startUpper(player)
	return true
end

-- "pan" (or "mission" while the task runs): "have", "wait", "new" (a pan given), "room" (no room), or false (no task)
function S.pan(player)
	if S.state(player) ~= S.TAKEN then
		return false
	end
	if player:getItemCount(S.PAN) > 0 then
		return "have"
	end
	if RS.value(player, K.PanNext) > os.time() then
		return "wait"
	end
	if not RS.give(player, S.PAN, 1) then
		return "room"
	end
	player:setStorageValue(K.PanNext, os.time() + S.PAN_WAIT)
	return "new"
end

-- "soothe" with five soothed: the reward room open. True when reported.
function S.report(player)
	if S.state(player) ~= S.TAKEN or S.soothed(player) < S.SOOTHE or not S.book(player) then
		return false
	end
	player:setStorageValue(K.SoothingBadDreams, S.REPORTED)
	return true
end

-- "lost": a player without a song book learns the song again at the blossoms (not once five are soothed or while a
-- room waits: the song picks the room). True when reset.
function S.lost(player)
	if S.state(player) == S.REPORTED or (S.state(player) == S.TAKEN and S.soothed(player) >= S.SOOTHE) or not hasBit(S.song(player), S.SONG) or player:getItemCount(S.STRANGE_SONGS) > 0 or player:getItemCount(S.EERIE_BOOK) > 0 then
		return false
	end
	player:setStorageValue(K.SongBlossoms, 0)
	return true
end

-- the pan used on the river: "sand", "crude", "dream", "lost", "nothing", "room" (no room for any outcome: nothing
-- sieved), or false (not the river, or no task running: a pan kept from an earlier task sieves nothing)
function S.usePan(player, pan, toPosition)
	if S.state(player) ~= S.TAKEN then
		return false
	end
	local tile = toPosition and Tile(toPosition)
	local ground = tile and tile:getGround()
	if not ground or ground:getId() ~= S.RIVER then
		return false
	end
	for _, id in ipairs({ S.DREAM_SAND, S.CRUDE_REMAINS, S.BROKEN_DREAM }) do
		local ok, why = RS.room(player, id, 1)
		if not ok then
			player:sendCancelMessage(why)
			return "room"
		end
	end
	local roll, o = math.random(100), S.RIVER_ODDS
	local outcome, text = "nothing", S.LINES.noLuck
	if roll <= o.sand then
		outcome, text = "sand", S.LINES.sand
		player:addItem(S.DREAM_SAND, 1)
	elseif roll <= o.sand + o.crude then
		outcome, text = "crude", S.LINES.crude
		local remains = player:addItem(S.CRUDE_REMAINS, 1)
		if remains then
			remains:decay() -- they melt away (items.xml: 30 seconds); addItem starts no decay
		end
	elseif roll <= o.sand + o.crude + o.dream then
		outcome, text = "dream", S.LINES.dream
		player:addItem(S.BROKEN_DREAM, 1)
	elseif roll <= o.sand + o.crude + o.dream + o.lost then
		outcome, text = "lost", S.LINES.lost
		pan:remove(1)
	end
	toPosition:sendMagicEffect(CONST_ME_LOSEENERGY)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
	return outcome
end

-- a humming blossom used: "hint" (its bit set), "learned" (the book given), "known" (the song learned already: its
-- hint), "room" (no room for the book), or false (not one of the three)
function S.useBlossom(player, blossom)
	local b = S.BLOSSOMS[key(blossom:getPosition())]
	if not b then
		return false
	end
	local song = S.song(player)
	if hasBit(song, S.SONG) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, b.hint)
		return "known"
	end
	if song % 8 ~= S.ALL_BLOSSOMS then
		if not hasBit(song, b.bit) then
			player:setStorageValue(K.SongBlossoms, song + b.bit)
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, b.hint)
		return "hint"
	end
	-- all three heard: this one, used again, teaches the song (BR: one book or the other, by luck)
	local eerie = math.random(2) == 2
	local book = eerie and S.EERIE_BOOK or S.STRANGE_SONGS
	if not RS.give(player, book, 1) then
		return "room"
	end
	player:setStorageValue(K.SongBlossoms, song + S.SONG + (eerie and S.SONG_EERIE or 0))
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, S.LEARNED)
	return "learned"
end

-- the song book held (either hand)
local function holdsBook(player)
	for _, slot in ipairs({ CONST_SLOT_LEFT, CONST_SLOT_RIGHT }) do
		local item = player:getSlotItem(slot)
		if item and (item:getId() == S.STRANGE_SONGS or item:getId() == S.EERIE_BOOK) then
			return true
		end
	end
	return false
end

-- dream sand on a bad dream: "soothed", "sore" (five already), or false (no task, the song not learned, no song book
-- in a hand, not a bad dream). The song learned picks the reward room, so a book from another player alone is not enough.
function S.soothe(player, sand, creature)
	if not creature:isMonster() or creature:getName() ~= "Bad Dream" or S.state(player) ~= S.TAKEN or not S.book(player) or not holdsBook(player) then
		return false
	end
	local soothed = S.soothed(player)
	if soothed >= S.SOOTHE then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, S.LINES.sore)
		return "sore"
	end
	sand:remove(1)
	player:setStorageValue(K.BadDreamsSoothed, soothed + 1)
	player:refreshTrackedMissions()
	local p = creature:getPosition()
	creature:remove() -- its spawn brings it back
	p:sendMagicEffect(CONST_ME_SOUND_BLUE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, S.LINES.soothed)
	return "soothed"
end

-- The reward rooms: player id -> { token, room }
S.roomVisits = S.roomVisits or {}

local function roomOf(position)
	for name, room in pairs(S.ROOMS) do
		if inside(position, room.box) then
			return name, room
		end
	end
	return nil
end

local function tooLong(playerId, t, tries)
	local visit = S.roomVisits[playerId]
	if not visit or visit.token ~= t then
		return
	end
	local player = Player(playerId)
	local name, room = nil, nil
	if player then
		name, room = roomOf(player:getPosition())
	end
	if room then
		if not player:teleportTo(room.out) then
			tries = (tries or 0) + 1
			if tries < S.OUT_TRIES then
				addEvent(tooLong, S.OUT_RETRY_MS, playerId, t, tries)
				return
			end
			logger.error("[LunarisOT] Soothing Bad Dreams: {} could not be moved out of the {} room ({} tries)", player:getName(), name, tries)
		else
			room.out:sendMagicEffect(CONST_ME_TELEPORT)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, S.LINES.tooLong)
		end
	end
	S.roomVisits[playerId] = nil
end

-- the stairs into a room ("strange" or "eerie"): in with the reward waiting and that book's song ("room"), else false
function S.enterRoom(player, name)
	local room = S.ROOMS[name]
	if not room or S.state(player) ~= S.REPORTED or S.book(player) ~= name then
		return false
	end
	if not player:teleportTo(room.arrival) then
		return false
	end
	room.arrival:sendMagicEffect(CONST_ME_TELEPORT)
	local t = token()
	S.roomVisits[player:getId()] = { token = t, room = name }
	addEvent(tooLong, S.ROOM_MS, player:getId(), t)
	return "room"
end

-- the bookcase or the pile of bones: 3 essences of dread once a task, from the container of the room the player's song
-- opens, used from inside that room ("You have found essence of dread.": TibiaWiki's screenshot; QuestChest's messages
-- without room)
S.REWARDS = { [S.BOOKCASE_UID] = "strange", [S.BONES_UID] = "eerie" }

function S.openReward(player, container)
	local containerId = container:getId()
	local room = S.REWARDS[container:getUniqueId()]
	if S.state(player) ~= S.REPORTED or room ~= S.book(player) or roomOf(player:getPosition()) ~= room then
		QuestChest.empty(player, containerId)
		return false
	end
	local what = "3 essences of dread"
	if not QuestChest.canTake(player, what, ItemType(S.ESSENCE_OF_DREAD):getWeight() * 3 / 100) then
		return false
	end
	if not RS.room(player, S.ESSENCE_OF_DREAD, 3) or not player:addItem(S.ESSENCE_OF_DREAD, 3, false) then
		QuestChest.noRoom(player, what)
		return false
	end
	player:setStorageValue(K.SoothingBadDreams, S.DONE)
	player:setStorageValue(K.SoothingNext, os.time() + S.WAIT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, S.LINES.essence)
	return true
end

-- a room's stairs out (or a login inside after its time): to its way out (the visit ends once the player is out)
function S.leaveRoom(player)
	local _, room = roomOf(player:getPosition())
	if not room then
		return false
	end
	if player:teleportTo(room.out) then
		S.roomVisits[player:getId()] = nil
		room.out:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end
	return false
end

function S.onLogin(player)
	if roomOf(player:getPosition()) and not S.roomVisits[player:getId()] then
		if S.leaveRoom(player) then
			return true
		end
		logger.error("[LunarisOT] Soothing Bad Dreams: {} logged in inside a reward room and could not be moved out", player:getName())
	end
	return false
end

-- The Quest Log's text (ours: no source records it; catalog 060_roshamuul.lua)
function S.questLog(player)
	local state = S.state(player)
	if state >= S.DONE then
		return "You soothed five bad dreams and took the essences. Ask the Dream Butterfly about soothing again three hours after."
	end
	if state == S.REPORTED then
		local where = S.book(player) == "eerie" and "go up the stairs in the aqueduct of the tar yard" or "go down the stairs among the tar of the tar yard"
		return "Five bad dreams are soothed. To take the essences, " .. where .. "."
	end
	return string.format("The Dream Butterfly wants the bad dreams of the junkyard soothed. Sieve dream sand from the Dream Sand River with the delicate pan, learn the song of the humming sneeze blossoms, and with its book in your hand use the dream sand on the bad dreams. Soothed: %d/5.", math.min(S.soothed(player), S.SOOTHE))
end
