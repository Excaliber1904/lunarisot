-- LunarisOT (chat G, D113): CipSoft's message mode NPC_FROM (11). Since update 10.36 (2014) CipSoft's server sends
-- every part of an NPC's answer at once: the first as NPC_FROM_START_BLOCK (10, TALKTYPE_PRIVATE_NP, with the NPC's
-- place: the client draws it over the NPC's head), every further part as NPC_FROM (the NPC's name and no place: the
-- console, and CipSoft's client shows it over the head after the part before). Sources: both names in the 15.11
-- client's mode table; OpenTibia-Unity's re-creation of CipSoft's client (Core/Chat/MessageBlock.cs); the mode is new
-- in 10.36 (deploy/LAUNCH-PLAN.md D113, 2026-10-16). Canary knows it only as TALKTYPE_NPC_UNKOWN (no Lua name), and
-- its say writes a place for every mode, which a client reading mode 11 takes for the text, so the packet is built here.
local TALKTYPE_NPC_FROM = 11
-- statement ids of our own range: the engine's counters (sendCreatureSay's, sendPrivateMessage's) start at 1
local NPC_FROM_FIRST_STATEMENT, NPC_FROM_LAST_STATEMENT = 0x40000000, 0x7FFFFFFF
local npcFromStatement = NPC_FROM_FIRST_STATEMENT - 1

-- a further part of an answer to the player, as CipSoft's server sends it (0xAA as ProtocolGame::sendCreatureSay
-- writes it, mode 11 and no place). Mode 10 instead for a client on the old protocol (10.x, allowOldProtocol: it has no
-- such mode) and for a player streaming to viewers: the livestream forwards every speech but the private modes
-- (livestream.cpp isPrivateSpeakType: 10, not 11), and an NPC's answer to the player is private
function Npc:sayNpcFrom(player, text)
	local client = player:getClient()
	if not client or (client.version or 0) <= 1100 or (player.getLivestreamViewersCount and player:getLivestreamViewersCount() > 0) then
		return self:say(text, TALKTYPE_PRIVATE_NP, false, player, self:getPosition())
	end
	npcFromStatement = npcFromStatement >= NPC_FROM_LAST_STATEMENT and NPC_FROM_FIRST_STATEMENT or npcFromStatement + 1
	local msg = NetworkMessage()
	msg:addByte(0xAA)
	msg:addU32(npcFromStatement)
	msg:addString(self:getName())
	msg:addByte(0x00) -- the suffix after the name (sendCreatureSay's "Show (Traded)"), sent with a statement id
	msg:addU16(0x00) -- the speaker's level: an NPC has none
	msg:addByte(TALKTYPE_NPC_FROM)
	msg:addString(text)
	msg:sendToPlayer(player)
	return true
end

-- Function called with by the function "Npc:sayWithDelay"
-- (LunarisOT, chat G: the mode is `messageType`, not upstream's `type`, which hid Lua's type() from the list check, L72)
local sayFunction = function(npcId, text, messageType, eventDelay, playerId)
	local npc = Npc(npcId)
	if not npc then
		-- LunarisOT (playtest chat A, A1): an NPC removed while its parts came (a hireling sent away) says no more, without
		-- an error per part: nothing went wrong (L17)
		eventDelay.done = true
		return false
	end

	-- LunarisOT (playtest chat A, A1): a part of an answer for a player who is gone (logged out before it was said: 1 s after
	-- the line since D113, 2 s a part in the mode "fixed") is said to nobody: with no player to say it to, the engine says
	-- an NPC's line to everyone in view
	-- (Game::internalCreatureSay, an empty spectator list)
	if playerId ~= nil and not Player(playerId) then
		eventDelay.done = true
		return false
	end

	-- LunarisOT (chat G, D113): a list is the parts of an answer due in one moment, said by this one timer in their
	-- order (Canary's timers due at the same time have no promised order: the dispatcher's btree orders them by time
	-- only): the first with the NPC's place, every further one as NPC_FROM. An empty part is skipped, as the engine
	-- skips an empty line
	if type(text) == "table" then
		local player, started = playerId and Player(playerId), false
		if not player then
			eventDelay.done = true -- an answer's parts are for one player
			return false
		end
		for _, part in ipairs(text) do
			if type(part) == "string" and part ~= "" then
				if started then
					npc:sayNpcFrom(player, part)
				else
					npc:say(part, messageType, false, playerId, npc:getPosition())
					started = true
				end
			end
		end
		eventDelay.done = true
		return
	end

	npc:say(text, messageType, false, playerId, npc:getPosition())
	eventDelay.done = true
end

function MsgContains(message, keyword)
	local msg = " " .. message:lower() .. " "
	local kw = keyword:lower():gsub("(%W)", "%%%1")
	return msg:find("%W" .. kw .. "%W") ~= nil
end

function MsgFind(message, keyword)
	local lowerMessage, lowerKeyword = message:lower(), keyword:lower()
	if lowerMessage == lowerKeyword then
		return true
	end

	return string.find(lowerMessage, lowerKeyword) and string.find(lowerMessage, lowerKeyword .. "(%w+)") and string.find(lowerMessage, "(%w+)" .. lowerKeyword)
end

function GetFormattedShopCategoryNames(itemsTable)
	local formattedCategoryNames = {}
	for categoryName, _ in pairs(itemsTable) do
		table.insert(formattedCategoryNames, "{" .. categoryName .. "}")
	end

	if #formattedCategoryNames > 1 then
		local lastCategory = table.remove(formattedCategoryNames)
		return table.concat(formattedCategoryNames, ", ") .. " and " .. lastCategory
	else
		return formattedCategoryNames[1] or ""
	end
end

function Npc:getRemainingShopCategories(selectedCategory, itemsTable)
	local remainingCategories = {}
	for categoryName, _ in pairs(itemsTable) do
		if categoryName ~= selectedCategory then
			table.insert(remainingCategories, "{" .. categoryName .. "}")
		end
	end
	return table.concat(remainingCategories, " or ")
end

-- Npc talk
-- npc:talk({text, text2}) or npc:talk(text)
function Npc:talk(player, text)
	if type(text) == "table" then
		for i = 0, #text do
			self:sendMessage(player, text[i])
		end
	else
		self:sendMessage(player, text)
	end
end

-- Npc send message to player
-- npc:sendMessage(text)
function Npc:sendMessage(player, text)
	return self:say(string.format(text or "", player:getName()), TALKTYPE_PRIVATE_NP, true, player)
end

function Npc:sayWithDelay(npcId, text, messageType, delay, eventDelay, player)
	eventDelay.done = false
	eventDelay.event = addEvent(sayFunction, delay < 1 and 1000 or delay, npcId, text, messageType, eventDelay, player)
end

function SayEvent(npcId, playerId, messageDelayed, npcHandler, textType)
	-- LunarisOT (playtest chat A, A5; L17 seen again, as sayFunction's in A1): an NPC removed or a player gone (logged out
	-- out of the NPC's sight in the second before the line) says no line and logs no error: nothing went wrong
	local npc = Npc(npcId)
	if not npc then
		return
	end

	local player = Player(playerId)
	if not player then
		return
	end

	local parseInfo = {
		[TAG_PLAYERNAME] = player:getName(),
		[TAG_TIME] = getFormattedWorldTime(),
		[TAG_BLESSCOST] = Blessings.getBlessingCost(player:getLevel(), false, (npc:getName() == "Kais" or npc:getName() == "Nomad") and true),
		[TAG_PVPBLESSCOST] = Blessings.getPvpBlessingCost(player:getLevel(), false),
	}
	npc:say(npcHandler:parseMessage(messageDelayed, parseInfo), textType or TALKTYPE_PRIVATE_NP, false, player, npc:getPosition())
end

function GetCount(string)
	local b, e = string:find("%d+")
	return b and e and tonumber(string:sub(b, e)) or -1
end
