-- Advanced NPC System by Jiddo

-- LunarisOT (chat G, the owner's D113 of 2026-10-15, which replaces playtest chat A's D107): how the parts of a long NPC
-- answer come. Real Tibia since update 10.36 (2014-03-06): "NPCs will now say all their dialog regarding a keyword at
-- once" (TibiaWiki "Updates/10.36", CipSoft's news 2694). CipSoft's server sends every part in one moment, the first with
-- the NPC's place and the others as message mode 11 (npc.lua, Npc:sayNpcFrom); CipSoft's client shows them all in the
-- console and one by one over the NPC's head. Before 2014 the server paced them (the 7.7 rebuild Nostalrius: about 1 s
-- after the player's line, then about 10 s apart). D107's 2 s rested on "No source gives CipSoft's pause", which missed
-- that update page (lesson L82); it is kept as the mode "fixed", a step back with one line here. Outside the block below,
-- so `/reload npcs` (which runs this file again) or a test can change it on a running server: every answer reads it.
--   mode "together" (D113, and any mode that is not "fixed" or "length"): every part 1 s after the player's line, from
--     one timer (NpcHandler:doNPCTalkALot);
--   mode "fixed": `gap` ms after the part before (D107: 2 s);
--   mode "length": `base` ms plus `perChar` ms for each letter of the part before, at least `min`, at most `max`.
-- The pauses callers pass (npcHandler:say's `delay`, setMessage's, sendMessages') count in "fixed" and "length" only. In
-- "together" none is taken: the 10.36 rule covers every NPC, and no later update brings a pause back (L82's sweep of
-- TibiaWiki's Updates pages for each of these names, chat G, 2026-10-16; 13.37 paces only the trade buttons):
-- OTServBR's 10 ms and 100 ms, its way of saying "at once" (Inigo, Barazbaz, Chavis, Menesto,
-- Paulie, Plunderpurse, the Beggar King, Wentworth, A Beggar, Gregor, Trisha, Walter Jaeger, Zoltan); Jack's 1 s (an
-- 8.70 quest, paced before 10.36; TibiaWiki has no transcript of him); the bankers' 3 s (OTServBR's); the Flickering
-- Soul's 2-5 s ("Flickering Soul/Transcripts" records each answer's parts as one); Lynda's 10 s (OTServBR's own wedding
-- lines: CipSoft's ceremony is a talk whose last answer has two parts, said together: TibiaWiki "Marriage"). A pause
-- CipSoft really makes inside an answer needs its source and its own way here.
NpcTalkPace = {
	mode = "together",
	gap = 2000,
	base = 1000,
	perChar = 15,
	min = 2000,
	max = 5000,
}

-- LunarisOT (playtest chat A, part A3; the owner's playtest of 2026-10-14: "make sure it says quest log updated after
-- accepting a quest or completing"): "Your questlog has been updated." comes right after the NPC's line that moved the
-- quest, as in real Tibia (TibiaWiki's spoilers). It went out the moment the quest's storage changed: about a second
-- before the NPC's first part and seconds before its last (deploy/tests/pa3_questlog.lua). While an NPC handles a
-- player's line (NpcHandler:onSay, from its start to its end), Player.sendQuestLogUpdate
-- (data/libs/functions/quests.lua) hands the message to NpcTalk.afterAnswer; when the handling ends, the message is
-- sent just after the last part of the NPC's answer, or at once if the NPC said nothing. If the answer is cut short
-- (a new answer to the player, the talk's end), the message goes at that moment: its parts will not be said. At any
-- other moment it is sent at once, as before (several scripts order their own message around it).
NpcTalk = NpcTalk or {}
NpcTalk.frames = NpcTalk.frames or {} -- the handlings in progress, the newest last (one NPC's callback can make a player speak to others)
NpcTalk.pending = NpcTalk.pending or {} -- [playerId] = { send, timer }: a message waiting for an answer being said

-- an NPC handles a line of this player now (NpcHandler:onSay, at its start). A frame left by an error (another moment)
-- goes first: one moment is one dispatcher cycle, systemTime() is fixed within it
function NpcTalk.handling(playerId)
	local now = systemTime()
	while #NpcTalk.frames > 0 and NpcTalk.frames[#NpcTalk.frames].at ~= now do
		table.remove(NpcTalk.frames)
	end
	NpcTalk.frames[#NpcTalk.frames + 1] = { player = playerId, at = now }
end

local function frameOf(playerId)
	local frame = NpcTalk.frames[#NpcTalk.frames]
	if frame and frame.player == playerId and frame.at == systemTime() then
		return frame
	end
	return nil
end

-- a message waiting for an earlier answer to this player goes now: that answer is over or cut short
function NpcTalk.cut(playerId)
	local entry = NpcTalk.pending[playerId]
	if entry then
		NpcTalk.pending[playerId] = nil
		stopEvent(entry.timer)
		entry.send(playerId)
	end
end

-- the NPC has handled the player's line (NpcHandler:onSay, at its end): a message asked for meanwhile is sent 100 ms
-- after the last part of the answer, or now when the NPC said nothing
function NpcTalk.handled(playerId)
	local frame = frameOf(playerId)
	if not frame then
		return
	end
	table.remove(NpcTalk.frames)
	if not frame.send then
		return
	end
	local wait = frame.answerEnd and (frame.answerEnd - systemTime()) or 0
	if wait <= 0 then
		frame.send(playerId)
		return
	end
	NpcTalk.cut(playerId)
	local entry = { send = frame.send }
	entry.timer = addEvent(function()
		if NpcTalk.pending[playerId] == entry then
			NpcTalk.pending[playerId] = nil
			entry.send(playerId)
		end
	end, wait + 100)
	NpcTalk.pending[playerId] = entry
end

-- the NPC answers the line it handles: the answer's last part is said `delay` ms from now (NpcHandler:say,
-- doNPCTalkALot; a later answer replaces the earlier one's parts, so it is the one that counts)
function NpcTalk.answered(playerId, delay)
	local frame = frameOf(playerId)
	if frame then
		frame.answerEnd = systemTime() + delay
	end
end

-- true when an NPC handles this player's line now: `send(playerId)` then runs once the NPC has answered (once,
-- however often it is asked for while the line is handled)
function NpcTalk.afterAnswer(playerId, send)
	local frame = frameOf(playerId)
	if not frame then
		return false
	end
	frame.send = frame.send or send
	return true
end
if NpcHandler == nil then
	-- Fallback for load-order issues: npc_handler may be loaded before npc_dialog.
	NpcDialog = NpcDialog or {}
	NpcDialog.add = NpcDialog.add or function() end
	NpcDialog.remove = NpcDialog.remove or function() end
	NpcDialog.clear = NpcDialog.clear or function() end
	NpcDialog.sendWindow = NpcDialog.sendWindow or function() end

	-- Constant talkdelay behaviors.
	TALKDELAY_NONE = 0 -- No talkdelay. Npc will reply immedeatly.
	TALKDELAY_ONTHINK = 1 -- Talkdelay handled through the onThink callback function. (Default)
	TALKDELAY_EVENT = 2 -- Not yet implemented

	-- Currently applied talkdelay behavior. TALKDELAY_ONTHINK is default.
	NPCHANDLER_TALKDELAY = TALKDELAY_ONTHINK

	-- Constant indexes for defining default messages.
	MESSAGE_GREET = 1 -- When the player greets the npc.
	MESSAGE_FAREWELL = 2 -- When the player unGreets the npc.
	MESSAGE_BUY = 3 -- When the npc asks the player if he wants to buy something.
	-- EMPTY = 4
	-- EMPTY = 5
	-- EMPTY = 6
	-- EMPTY = 7
	-- EMPTY = 8
	MESSAGE_MISSINGMONEY = 9 -- When the player does not have enough money.
	MESSAGE_NEEDMONEY = 10 -- Same as above, used for shop window.
	MESSAGE_MISSINGITEM = 11 -- When the player is trying to sell an item he does not have.
	MESSAGE_NEEDITEM = 12 -- Same as above, used for shop window.
	MESSAGE_NEEDSPACE = 13 -- When the player don't have any space to buy an item
	MESSAGE_NEEDMORESPACE = 14 -- When the player has some space to buy an item, but not enough space
	-- EMPTY = 15
	MESSAGE_WALKAWAY = 16 -- When the player walks out of the talkRadius of the npc.
	MESSAGE_DECLINE = 17 -- When the player says no to something.
	MESSAGE_SENDTRADE = 18 -- When the npc sends the trade window to the player
	MESSAGE_NOSHOP = 19 -- When the npc's shop is requested but he doesn't have any
	MESSAGE_ONCLOSESHOP = 20 -- When the player closes the npc's shop window
	MESSAGE_ALREADYFOCUSED = 21 -- When the player already has the player of this npc.
	MESSAGE_WALKAWAY_MALE = 22 -- When a male player walks out of the talkRadius of the npc.
	MESSAGE_WALKAWAY_FEMALE = 23 -- When a female player walks out of the talkRadius of the npc.

	-- Constant indexes for callback functions. These are also used for module callback ids.
	CALLBACK_ON_APPEAR = 1
	CALLBACK_ON_DISAPPEAR = 2
	CALLBACK_ON_SAY = 3
	CALLBACK_ON_THINK = 4
	CALLBACK_GREET = 5
	CALLBACK_FAREWELL = 6
	CALLBACK_MESSAGE_DEFAULT = 7
	CALLBACK_PLAYER_END_TRADE = 8
	CALLBACK_CLOSE_CHANNEL = 9
	CALLBACK_ON_MOVE = 10
	CALLBACK_SET_INTERACTION = 18
	CALLBACK_REMOVE_INTERACTION = 19
	CALLBACK_ON_TRADE_REQUEST = 20

	-- Addidional module callback ids
	CALLBACK_MODULE_INIT = 12
	CALLBACK_MODULE_RESET = 13

	-- Constant strings defining the keywords to replace in the default messages.
	TAG_PLAYERNAME = "|PLAYERNAME|"
	TAG_ITEMCOUNT = "|ITEMCOUNT|"
	TAG_TOTALCOST = "|TOTALCOST|"
	TAG_ITEMNAME = "|ITEMNAME|"
	TAG_TIME = "|TIME|"
	TAG_BLESSCOST = "|BLESSCOST|"
	TAG_PVPBLESSCOST = "|PVPBLESSCOST|"
	TAG_TRAVELCOST = "|TRAVELCOST|"

	NpcHandler = {
		keywordHandler = nil,
		talkStart = nil,
		talkDelay = 300, -- Delay of the walk-away line (LunarisOT, A1: the parts of an answer follow NpcTalkPace)
		talkDelayTimeForOutgoingMessages = 1, -- Seconds to delay outgoing messages
		callbackFunctions = nil,
		modules = nil,
		npcName = nil,
		eventSay = nil,
		eventDelayedSay = nil,
		topic = nil,
		talkRange = 4,
		messages = {
			-- These are the default replies of all npcs. They can/should be changed individually for each npc.
			-- Leave empty for no send message
			[MESSAGE_GREET] = "Greetings, |PLAYERNAME|.",
			[MESSAGE_FAREWELL] = "Good bye, |PLAYERNAME|.",
			[MESSAGE_BUY] = "Do you want to buy |ITEMCOUNT| |ITEMNAME| for |TOTALCOST| gold coins?",
			[MESSAGE_MISSINGMONEY] = "You don't have enough money.",
			[MESSAGE_NEEDMONEY] = "You don't have enough money.",
			[MESSAGE_MISSINGITEM] = "You don't have so many.",
			[MESSAGE_NEEDITEM] = "You do not have this object.",
			[MESSAGE_NEEDSPACE] = "There is not enought room.",
			[MESSAGE_NEEDMORESPACE] = "You do not have enough capacity for all items.",
			[MESSAGE_WALKAWAY] = "Good bye.",
			[MESSAGE_DECLINE] = "Then not.",
			[MESSAGE_SENDTRADE] = "Of course, just browse through my wares.",
			[MESSAGE_NOSHOP] = "Sorry, I'm not offering anything.",
			[MESSAGE_ONCLOSESHOP] = "Thank you, come back whenever you're in need of something else.",
			[MESSAGE_ALREADYFOCUSED] = "|PLAYERNAME|, I am already talking to you.",
			[MESSAGE_WALKAWAY_MALE] = "",
			[MESSAGE_WALKAWAY_FEMALE] = "",
		},
	}

	-- Creates a new NpcHandler with an empty callbackFunction stack.
	function NpcHandler:new(keywordHandler)
		local obj = {}
		obj.callbackFunctions = {}
		obj.modules = {}
		obj.npcName = ""
		obj.eventSay = {}
		obj.eventSayAt = {} -- LunarisOT (chat G): the moment (systemTime) each one-line answer was scheduled (onWalkAway)
		obj.eventDelayedSay = {}
		obj.topic = {}
		obj.talkStart = {}
		obj.keywordHandler = keywordHandler
		obj.messages = {}

		setmetatable(obj.messages, self.messages)
		self.messages.__index = self.messages

		setmetatable(obj, self)
		self.__index = self
		return obj
	end

	function NpcHandler:getTalkRange()
		return self.talkRange
	end

	function NpcHandler:setTalkRange(newRange)
		self.talkRange = newRange
	end

	-- NpcHandler get and set obj
	-- Get keyword handler of this npc handler
	function NpcHandler:getKeywordHandler()
		return self.keywordHandler
	end

	-- Attackes a new keyword handler to this npc handler
	function NpcHandler:setKeywordHandler(newHandler)
		self.keywordHandler = newHandler
	end

	-- local playerId = player:getId()
	-- npcHandler:getEventDelayedSay(playerId)
	function NpcHandler:getEventDelayedSay(playerId)
		return self.eventDelayedSay[playerId]
	end

	-- npcHandler:setEventDelayedSay(playerId, nil)
	function NpcHandler:setEventDelayedSay(playerId, newEventDelayedSay)
		self.eventDelayedSay[playerId] = newEventDelayedSay
	end

	-- npcHandler:getEventSay(playerId)
	function NpcHandler:getEventSay(playerId)
		return self.eventSay[playerId]
	end

	-- npcHandler:setEventSay(playerId, nil)
	function NpcHandler:setEventSay(playerId, newEventSay)
		self.eventSay[playerId] = newEventSay
	end

	-- npcHandler:getTalkStart(playerId)
	function NpcHandler:getTalkStart(playerId)
		return self.talkStart[playerId]
	end

	-- npcHandler:setTalkStart(playerId, nil)
	function NpcHandler:setTalkStart(playerId, newTalkStart)
		self.talkStart[playerId] = newTalkStart
	end

	-- npcHandler:getTopic(playerId) == topicId
	function NpcHandler:getTopic(playerId)
		return self.topic[playerId]
	end

	-- npcHandler:setTopic(playerId, nil)
	function NpcHandler:setTopic(playerId, newTopic)
		self.topic[playerId] = newTopic
	end

	-- Npc handler interaction functions
	-- It will check if the npc is interacting with the player
	function NpcHandler:checkInteraction(npc, player)
		return npc:isInteractingWithPlayer(player)
	end

	-- If the player is not interacting with the npc, it set the npc's interaction with the player
	-- It clean the eventDelayedSay and turn npc to the player
	function NpcHandler:updateInteraction(npc, player)
		local playerId = player:getId()
		if not self:checkInteraction(npc, player) then
			npc:setPlayerInteraction(player, 0)
			return true
		end
		if self:getEventDelayedSay(playerId) then
			self:cancelNPCTalk(self:getEventDelayedSay(playerId))
			NpcTalk.cut(playerId) -- LunarisOT (A3): a quest log message for the answer cut goes now
		end
		return npc:turnToCreature(player, true)
	end

	-- This function is used to set an interaction between the npc and the player
	-- Also set the default (0) topic and call "updateInteraction"
	function NpcHandler:setInteraction(npc, player)
		local playerId = player:getId()
		if self:checkInteraction(npc, player) then
			return false
		end

		self:setTopic(playerId, 0)
		local callback = self:getCallback(CALLBACK_SET_INTERACTION)
		if callback == nil or callback(npc, player) then
			self:processModuleCallback(CALLBACK_SET_INTERACTION, npc, player)
		end
		self:updateInteraction(npc, player)
		return true
	end

	-- This function removes the npc interaction with the player and clear the objects
	-- Also close the shop (if is opened) and clear eventDelayedSay
	function NpcHandler:removeInteraction(npc, player)
		local playerId = player:getId()
		if Player(player) == nil then
			return logger.error("[{} NpcHandler:removeInteraction] - Player parameter for npc '{}' is missing or nil", npc:getName(), npc:getName())
		end

		if self:getEventDelayedSay(playerId) then
			self:cancelNPCTalk(self:getEventDelayedSay(playerId))
		end
		NpcTalk.cut(playerId) -- LunarisOT (A3): the talk ends: a quest log message waiting for its answer goes now

		self:setEventDelayedSay(playerId, nil)
		self:setEventSay(playerId, nil)
		if self.eventSayAt then
			self.eventSayAt[playerId] = nil
		end
		self:setTalkStart(playerId, nil)
		self:setTopic(playerId, nil)

		local callback = self:getCallback(CALLBACK_REMOVE_INTERACTION)
		if callback == nil or callback(npc, player) then
			self:processModuleCallback(CALLBACK_REMOVE_INTERACTION, npc, player)
		end

		-- If it is an npc that has a shop and the shop is open, it will be closed
		if npc:isMerchant() then
			npc:closeShopWindow(player)
		end
		npc:removePlayerInteraction(player)
		-- LunarisOT (chat G, G3): the talk ends here (a farewell, a walk-away, an NPC's own end of the talk), so the NPC
		-- leaves the dialog window's list here. It left in resetNpc, which a keyword's `reset` (a "no" to a question) runs
		-- too: the window shut in the middle of a talk (G3's review). The window is sent only when the NPC was in the list
		-- (a greeting callback that refuses calls this with no talk)
		local talker = Player(player)
		if talker and NpcDialog.remove(talker, npc:getId()) then
			NpcDialog.sendWindow(talker)
		end
	end

	-- Returns the callback function with the specified id or nil if no such callback function exists
	function NpcHandler:getCallback(id)
		local ret = nil
		if self.callbackFunctions ~= nil then
			ret = self.callbackFunctions[id]
		end
		return ret
	end

	-- Changes the callback function for the given id to callback
	function NpcHandler:setCallback(id, callback)
		if self.callbackFunctions ~= nil then
			self.callbackFunctions[id] = callback
		end
	end

	-- Adds a module to this npc handler and inits it
	-- Variables "greetCallback, farewellCallback and tradeCallback" are boolean value, true by default
	function NpcHandler:addModule(module, initNpcName, greetCallback, farewellCallback, tradeCallback)
		if self.modules ~= nil then
			self.modules[#self.modules + 1] = module
			self.npcName = initNpcName
			if greetCallback == nil then
				logger.warn("[NpcHandler:addModule] - Greet callback is missing for npc with name: {}, setting to true", initNpcName)
				greetCallback = true
			end
			if farewellCallback == nil then
				logger.warn("[NpcHandler:addModule] - Farewell callback is missing for npc with name: {}, setting to true", initNpcName)
				farewellCallback = true
			end
			if tradeCallback == nil then
				logger.warn("[NpcHandler:addModule] - Trade callback is missing for npc with name: {}, setting to true", initNpcName)
				tradeCallback = true
			end
			module:init(self, greetCallback, farewellCallback, tradeCallback)
		end
	end

	-- Calls the callback function represented by id for all modules added to this npc handler with the given arguments
	function NpcHandler:processModuleCallback(id, ...)
		local ret = true
		for _, module in pairs(self.modules) do
			local tmpRet = true
			if id == CALLBACK_ON_APPEAR and module.callbackOnAppear ~= nil then
				tmpRet = module:callbackOnAppear(...)
			elseif id == CALLBACK_ON_DISAPPEAR and module.callbackOnCreatureDisappear ~= nil then
				tmpRet = module:callbackOnCreatureDisappear(...)
			elseif id == CALLBACK_ON_SAY and module.callbackOnCreatureSay ~= nil then
				tmpRet = module:callbackOnCreatureSay(...)
			elseif id == CALLBACK_PLAYER_END_TRADE and module.callbackOnPlayerEndTrade ~= nil then
				tmpRet = module:callbackOnPlayerEndTrade(...)
			elseif id == CALLBACK_CLOSE_CHANNEL and module.callbackOnCloseChannel ~= nil then
				tmpRet = module:callbackOnCloseChannel(...)
			elseif id == CALLBACK_ON_TRADE_REQUEST and module.callbackOnTradeRequest ~= nil then
				tmpRet = module:callbackOnTradeRequest(...)
			elseif id == CALLBACK_SET_INTERACTION and module.callbackOnAddFocus ~= nil then
				tmpRet = module:callbackOnAddFocus(...)
			elseif id == CALLBACK_REMOVE_INTERACTION and module.callbackOnReleaseFocus ~= nil then
				tmpRet = module:callbackOnReleaseFocus(...)
			elseif id == CALLBACK_ON_THINK and module.callbackOnThink ~= nil then
				tmpRet = module:callbackOnThink(...)
			elseif id == CALLBACK_ON_MOVE and module.callbackOnMove ~= nil then
				tmpRet = module:callbackOnMove(...)
			elseif id == CALLBACK_GREET and module.callbackOnGreet ~= nil then
				tmpRet = module:callbackOnGreet(...)
			elseif id == CALLBACK_FAREWELL and module.callbackOnFarewell ~= nil then
				tmpRet = module:callbackOnFarewell(...)
			elseif id == CALLBACK_MESSAGE_DEFAULT and module.callbackOnMessageDefault ~= nil then
				tmpRet = module:callbackOnMessageDefault(...)
			elseif id == CALLBACK_MODULE_RESET and module.callbackOnModuleReset ~= nil then
				tmpRet = module:callbackOnModuleReset(...)
			end
			if not tmpRet then
				ret = false
				break
			end
		end
		return ret
	end

	-- Returns the message represented by id
	function NpcHandler:getMessage(id)
		local ret = nil
		if self.messages ~= nil then
			ret = self.messages[id]
		end
		return ret
	end

	-- Changes the default response message with the specified id to newMessage
	-- LunarisOT (A1): a `delay` is this NPC's own pause between the parts of its answers, taken when longer than
	-- NpcTalkPace's in its modes "fixed" and "length" (upstream changed talkDelay, which is also the walk-away line's delay)
	function NpcHandler:setMessage(id, newMessage, delay)
		if self.messages ~= nil then
			self.messages[id] = newMessage
			if type(delay) == "number" and delay > 1 then
				self.partGap = delay
			end
		end
	end

	-- Translates all message tags found in msg using parseInfo
	function NpcHandler:parseMessage(msg, parseInfo, player, message)
		local ret = msg
		if type(ret) ~= "string" and type(ret) ~= "table" then
			return ret -- nothing to say (a node without text)
		elseif type(ret) == "string" then
			for search, replace in pairs(parseInfo) do
				if type(replace) == "string" then
					ret = string.gsub(ret, search, replace)
				elseif type(replace) == "function" then
					ret = string.gsub(ret, search, replace(player, message))
				else
					ret = string.gsub(ret, search, replace)
				end
			end
		else
			-- a new table: the message tables are shared (greetings, keyword texts), and writing into them kept the
			-- first player's name, price or fare in the text for everyone after
			ret = {}
			for i = 1, #msg do
				local line = msg[i]
				for search, replace in pairs(parseInfo) do
					if type(replace) == "function" then
						line = string.gsub(line, search, replace(player, message))
					else
						line = string.gsub(line, search, replace)
					end
				end
				ret[i] = line
			end
		end
		return ret
	end

	-- Undoes the action of talking to the player, thus resetting the direct interaction with the npc and the player
	function NpcHandler:unGreet(npc, player)
		if not self:checkInteraction(npc, player) then
			return false
		end

		local callback = self:getCallback(CALLBACK_FAREWELL)
		if callback == nil or callback(player) then
			if self:processModuleCallback(CALLBACK_FAREWELL) then
				local msg = self:getMessage(MESSAGE_FAREWELL)
				local playerName = player:getName() or -1
				local parseInfo = { [TAG_PLAYERNAME] = playerName }
				self:resetNpc(npc, player)
				msg = self:parseMessage(msg, parseInfo)
				self:say(msg, npc, player)
				self:removeInteraction(npc, player)
			end
		end
	end

	-- Greets the player, thus initiating the direct interaction between the npc and the player
	function NpcHandler:greet(npc, player, message)
		if self:checkInteraction(npc, player) then
			return
		end

		-- LunarisOT (chat N1's trap 1, playtest chat A's A5): the talk starts only when the greeting callback accepts
		-- (returns true: the default greeting is said). A callback that returns false refuses, and the player is not in a
		-- talk (it used to start whatever the callback said: a djinn's refused human could still take its missions). A
		-- callback that says a greeting of its own and goes on starts the talk itself (setInteraction, as the djinns'
		-- DjinnWar.greeting does) before it returns false. A callback that returns nothing refuses too, with a warning
		-- (a forgotten return would otherwise send everyone away without a trace).
		local callback = self:getCallback(CALLBACK_GREET)
		local accepted = true
		if callback ~= nil then
			accepted = callback(npc, player, message)
			if accepted == nil then
				logger.warn("[NpcHandler:greet] - the greeting callback of npc '{}' returned nothing: the player is not greeted", npc:getName())
			end
		end
		if accepted then
			if self:processModuleCallback(CALLBACK_GREET, npc, player) then
				local msg = self:getMessage(MESSAGE_GREET)
				local playerName = player:getName() or -1
				local parseInfo = { [TAG_PLAYERNAME] = playerName }
				msg = self:parseMessage(msg, parseInfo)
				self:say(msg, npc, player)
			end
			self:setInteraction(npc, player)
		end
	end

	-- Handles onAppear events. If you with to handle this yourself, please use the CALLBACK_ON_APPEAR callback.
	function NpcHandler:onAppear(npc, player)
		local callback = self:getCallback(CALLBACK_ON_APPEAR)
		if callback == nil or callback(npc, player) then
			if self:processModuleCallback(CALLBACK_ON_APPEAR, npc, player) then
				return callback
			end
		end
	end

	-- Handles onDisappear events. If you with to handle this yourself, please use the CALLBACK_ON_DISAPPEAR callback.
	function NpcHandler:onDisappear(npc, player)
		local callback = self:getCallback(CALLBACK_ON_DISAPPEAR)
		if callback == nil or callback(npc, player) then
			if self:processModuleCallback(CALLBACK_ON_DISAPPEAR, npc, player) then
				self:onWalkAway(npc, player)
			end
		end
		self:forgetPlayer(player)
	end

	-- LunarisOT (chat N1's trap 1, playtest chat A's A5): a player gone from the game (Canary calls onDisappear when a
	-- creature is removed: a logout, a kick, a death; not when it walks out of sight) leaves nothing in this NPC's
	-- tables, also when they were in no talk: a refused greeting's line (eventSay), a word said without a greeting
	-- (talkStart), a topic or an open keyword question. A talk is ended by onWalkAway first; this clears what no talk's
	-- end clears.
	function NpcHandler:forgetPlayer(player)
		if not player or (player.isPlayer and not player:isPlayer()) then
			return
		end
		local playerId = player:getId()
		if self.eventDelayedSay[playerId] then
			self:cancelNPCTalk(self.eventDelayedSay[playerId])
		end
		if self.eventSay[playerId] then
			stopEvent(self.eventSay[playerId])
		end
		self.eventDelayedSay[playerId] = nil
		self.eventSay[playerId] = nil
		if self.eventSayAt then
			self.eventSayAt[playerId] = nil
		end
		self.talkStart[playerId] = nil
		self.topic[playerId] = nil
		if self.keywordHandler then
			self.keywordHandler:reset(player)
		end
		-- the dialog window's list of NPCs in a talk with the player (a talk ended by removeInteraction alone keeps its
		-- entry; N1's item 5): emptied when the player leaves the game in an NPC's sight. A logout no NPC sees keeps it,
		-- one entry a character at most (a player keeps its creature id across logins)
		NpcDialog.clear(player)
	end

	-- Handles onSay events. If you with to handle this yourself, please use the CALLBACK_ON_SAY callback.
	function NpcHandler:onSay(npc, player, msgtype, msg)
		local playerId = player:getId()
		-- LunarisOT (A3): this NPC handles the player's line now: a quest log message waits for its answer (NpcTalk)
		NpcTalk.handling(playerId)
		-- TibiaOT: only for clients with the NPC dialog window (15.13+, see npc_dialog.lua). On the 15.11 client "hi" is
		-- typed, and the king and queen ignore it (TibiaWiki: greet them with their title)
		if type(msg) == "string" and msg:lower() == "hi" and NpcDialogProfessionByName and NpcDialog and NpcDialog.isSupported and NpcDialog.isSupported(player) then
			local profession = NpcDialogProfessionByName[npc:getName():lower()]
			if profession == "king" then
				msg = "hail king"
			elseif profession == "queen" then
				msg = "hail queen"
			end
		end
		local callback = self:getCallback(CALLBACK_ON_SAY)
		if callback == nil or callback(npc, player, msgtype, msg) then
			if self:processModuleCallback(CALLBACK_ON_SAY, npc, player, msgtype, msg) then
				if not self:isInRange(npc, player) then
					NpcTalk.handled(playerId)
					return false
				end

				if self.keywordHandler ~= nil then
					if self:checkInteraction(npc, player) and msgtype == TALKTYPE_PRIVATE_PN or not self:checkInteraction(npc, player) then
						local ret = self.keywordHandler:processMessage(npc, player, msg)
						if not ret then
							callback = self:getCallback(CALLBACK_MESSAGE_DEFAULT)
							if callback ~= nil and callback(npc, player, msgtype, msg) then
								self:setTalkStart(playerId, os.time())
							end
							-- LunarisOT (chat N1's trap 2, playtest chat A's A5): a word that is not an answer of a keyword's open
							-- question closes it, as in Tibia ("yes" does the thing, anything else closes the topic: TibiaWiki
							-- "Transcripts", deploy/content-research/D-quest-design.md 3.1). It stayed open, so after a word only
							-- the NPC's own code answers, the next "yes" answered the old question (King Tibianus: "promotion", a
							-- quest word, then "yes" promoted the player instead of answering the quest). An NPC whose code
							-- re-asks the open question itself (Captain Dreadnought) sets keepsKeywordQuestion. Only the NPC
							-- in the talk closes it: every NPC of one kind shares this handler, and another one in sight hears
							-- the line too.
							if not self.keepsKeywordQuestion and self:checkInteraction(npc, player) then
								self.keywordHandler:reset(player)
							end
						else
							self:setTalkStart(playerId, os.time())
						end
					end
				end
			end
		end
		NpcTalk.handled(playerId)
	end

	-- Handles onCloseChannel events. If you wish to handle this yourself, use the CALLBACK_CLOSE_CHANNEL callback.
	function NpcHandler:onCloseChannel(npc, player)
		local callback = self:getCallback(CALLBACK_CLOSE_CHANNEL)
		if callback == nil or callback(npc, player) then
			if self:processModuleCallback(CALLBACK_CLOSE_CHANNEL, player) then
				self:onWalkAway(npc, player)
			end
		end
	end

	-- Handles tradeRequest events. If you wish to handle this yourself, use the CALLBACK_ON_TRADE_REQUEST callback.
	function NpcHandler:tradeRequest(npc, player, message)
		local callback = self:getCallback(CALLBACK_ON_TRADE_REQUEST)
		if callback == nil or callback(npc, player, message) then
			if self:processModuleCallback(CALLBACK_ON_TRADE_REQUEST, npc, player) then
				local parseInfo = { [TAG_PLAYERNAME] = Player(player):getName() }
				local msg = self:parseMessage(self:getMessage(MESSAGE_SENDTRADE), parseInfo)

				-- If is npc shop, send shop window and parse default message (if not have callback on the npc)
				if npc:isMerchant() then
					npc:openShopWindow(player)
					self:say(msg, npc, player)
				end
				return true
			end
		end
	end

	-- Callback for requesting a trade window with the NPC.
	function NpcHandler:onTradeRequest(npc, player, message)
		if self:checkInteraction(npc, player) then
			self:tradeRequest(npc, player, message)
			return true
		end
	end

	-- Handles onThink events. If you wish to handle this yourself, please use the CALLBACK_ON_THINK callback.
	function NpcHandler:onThink(npc, interval)
		local callback = self:getCallback(CALLBACK_ON_THINK)
		if callback == nil or callback(npc, interval) then
			if self:processModuleCallback(CALLBACK_ON_THINK, npc, interval) then
				return true
			end
		end
	end

	-- Handles onMove events. If you wish to handle this yourself, please use the CALLBACK_ON_MOVE callback.
	function NpcHandler:onMove(npc, player, fromPosition, toPosition)
		local callback = self:getCallback(CALLBACK_ON_MOVE)
		if callback == nil or callback(npc, player, fromPosition, toPosition) then
			if self:processModuleCallback(CALLBACK_ON_MOVE, npc, player, fromPosition, toPosition) then
				return true
			end
		end
	end

	-- Tries to greet the player with the given player.
	function NpcHandler:onGreet(npc, player, message)
		if npc:isInTalkRange(Player(player):getPosition(), self:getTalkRange()) then
			if not self:checkInteraction(npc, player) then
				self:greet(npc, player, message)
			end
			-- LunarisOT (N1, A5): a refused greeting starts no talk, so no dialog window entry either (nothing would
			-- remove it: the walk-away and the farewell only end talks)
			if self:checkInteraction(npc, player) then
				NpcDialog.add(player, npc:getId())
				NpcDialog.sendWindow(player)
			end
			return true
		end
	end

	-- Simply calls the underlying unGreet function.
	function NpcHandler:onFarewell(npc, player)
		if self:checkInteraction(npc, player) then
			-- (LunarisOT, chat G, G3: unGreet's removeInteraction takes the NPC out of the dialog window's list)
			self:unGreet(npc, player)
			return true
		end
	end

	-- Should be called on this npc's player if the distance to player is greater then talkRadius.
	function NpcHandler:onWalkAway(npc, player)
		if not self:checkInteraction(npc, player) then
			-- LunarisOT (chat G, G3): a talk the engine ended by itself (the NPC moved out of the player's reach or of its
			-- spawn) runs no removeInteraction: the NPC leaves the dialog window's list here (G3's review)
			local talker = Player(player)
			if talker and NpcDialog.remove(talker, npc:getId()) then
				NpcDialog.sendWindow(talker)
			end
			return false
		end

		local callback = self:getCallback(CALLBACK_ON_DISAPPEAR)
		if callback == nil or callback() then
			if self:processModuleCallback(CALLBACK_ON_DISAPPEAR, npc, player) then
				-- LunarisOT (chat G; finding (128) of P0-G2): an answer of one line not said yet goes with the talk, as an
				-- answer's parts do (removeInteraction cancels those); it came after the walk-away line. Only here: a
				-- farewell, or an NPC's line before its code ends the talk (Carlos), is said after removeInteraction. And
				-- not for a line said in this same moment: an NPC that says a line and teleports the player (the riddler,
				-- Captain Waverider, the Gate Guardian) ends the talk through this walk-away (Npc::onCreatureMove, then
				-- onCloseChannel) in the same callback, and its line must still come
				local playerId = player:getId()
				if self.eventSay[playerId] and not (self.eventSayAt and self.eventSayAt[playerId] == systemTime()) then
					stopEvent(self.eventSay[playerId])
					self.eventSay[playerId] = nil
				end
				local msg = self:getMessage(MESSAGE_WALKAWAY)
				local playerName = player and player:getName() or -1
				local playerSex = player and player:getSex() or 0

				local parseInfo = { [TAG_PLAYERNAME] = playerName }
				local message = self:parseMessage(msg, parseInfo)

				local msg_male = self:getMessage(MESSAGE_WALKAWAY_MALE)
				local message_male = self:parseMessage(msg_male, parseInfo)
				local msg_female = self:getMessage(MESSAGE_WALKAWAY_FEMALE)
				local message_female = self:parseMessage(msg_female, parseInfo)
				if message_female ~= message_male then
					if playerSex == PLAYERSEX_FEMALE then
						npc:sayWithDelay(npc:getId(), message_female, TALKTYPE_SAY, self.talkDelay, self.eventDelayedSay)
					else
						npc:sayWithDelay(npc:getId(), message_male, TALKTYPE_SAY, self.talkDelay, self.eventDelayedSay)
					end
				elseif message ~= "" then
					npc:sayWithDelay(npc:getId(), message, TALKTYPE_SAY, self.talkDelay, self.eventDelayedSay)
				end
				-- (LunarisOT, chat G, G3: removeInteraction takes the NPC out of the dialog window's list)
				self:resetNpc(npc, player)
				self:removeInteraction(npc, player)
			end
		end
	end

	-- Returns true if player is within the talk range of the npc
	function NpcHandler:isInRange(npc, player)
		return npc:isInTalkRange(player:getPosition())
	end

	-- Resets the npc into its initial state (in regard of the keywordhandler).
	--	All modules are also receiving a reset call through their callbackOnModuleReset function.
	-- (LunarisOT, chat G, G3: a reset starts the keywords over and the talk goes on, so the NPC stays in the dialog
	-- window's list; removeInteraction takes it out when the talk ends)
	function NpcHandler:resetNpc(npc, player)
		if self:processModuleCallback(CALLBACK_MODULE_RESET) then
			self.keywordHandler:reset(player)
		end
	end

	function NpcHandler:cancelNPCTalk(events)
		for aux = 1, #events do
			stopEvent(events[aux].event)
		end
		events = nil
	end

	-- LunarisOT (A1; chat G, D113): NpcTalkPace's mode, read with care (a test or a reload may set anything): "fixed",
	-- "length", else "together"
	local function paceMode()
		local mode = type(NpcTalkPace) == "table" and NpcTalkPace.mode
		if mode == "fixed" or mode == "length" then
			return mode
		end
		return "together"
	end

	-- LunarisOT (A1): NpcTalkPace's pause after the part `previousText` in its modes "fixed" and "length", its values read
	-- with care: a number from 100 ms to 10 s, else 2 s
	local function paceGap(previousText)
		local pace = type(NpcTalkPace) == "table" and NpcTalkPace or {}
		local gap
		if pace.mode == "length" then
			-- the letters the player reads: the client draws {keyword} without its braces
			local plain = ""
			if type(previousText) == "string" then
				plain = previousText:gsub("[{}]", "")
			end
			local ms = (tonumber(pace.base) or 1000) + (tonumber(pace.perChar) or 15) * #plain
			gap = math.max(tonumber(pace.min) or 2000, math.min(tonumber(pace.max) or 5000, ms))
		else
			gap = tonumber(pace.gap) or 2000
		end
		if gap ~= gap or gap < 100 or gap > 10000 then
			return 2000
		end
		return gap
	end

	-- LunarisOT (A1; chat G, D113): the pause in ms before the part of an answer that follows `previousText`. In the mode
	-- "together" none (NpcTalkPace's comment: no caller's pause is taken). In "fixed" and "length" NpcTalkPace's, or a
	-- longer one of the NPC's own (setMessage) or of the caller's for this answer only (Lynda's wedding, 10 s; the
	-- bankers' 3 s); a shorter one is not taken there (OTServBR's 10 ms and 100 ms), and upstream kept a caller's delay
	-- for every later answer of the NPC, to every player. Carlos ends his talk by it (carlos.lua, releaseAfter).
	function NpcHandler:talkGap(previousText, delay)
		if paceMode() == "together" then
			return 0
		end
		local gap = paceGap(previousText)
		if type(self.partGap) == "number" and self.partGap > gap then
			gap = self.partGap
		end
		if type(delay) == "number" and delay > gap then
			gap = delay
		end
		return gap
	end

	-- From now on, when you have several messages and inside brackets, use the tag |PLAYERNAME| recognition will be possible.
	function NpcHandler:doNPCTalkALot(msgs, delay, npc, player)
		local playerId = player:getId()
		if self:getEventDelayedSay(playerId) then
			self:cancelNPCTalk(self:getEventDelayedSay(playerId))
		end
		NpcTalk.cut(playerId) -- LunarisOT (A3): this answer replaces an earlier one; its quest log message goes now

		local playerUniqueId = player.uid
		if not playerUniqueId then
			return logger.error("[NpcHandler:doNPCTalkALot] - playerUniqueId is wrong or unsafe.")
		end

		local npcUniqueId = npc.uid
		if not npcUniqueId then
			return logger.error("[NpcHandler:doNPCTalkALot] - npcUniqueId is wrong or unsafe.")
		end

		self.eventDelayedSay[playerId] = {}
		local ret = {}
		local parseInfo = {
			[TAG_PLAYERNAME] = player:getName(),
		}

		-- LunarisOT (A1; chat G, D113): the first part "self.talkDelayTimeForOutgoingMessages * 1000" after the player's
		-- line, each next part talkGap after the part before it (in NpcTalkPace's mode "together" none: every part then).
		-- The parts due at one time are said by one timer, in their order: Canary's timers due at the same time have no
		-- promised order (the dispatcher's btree orders them by time only), and the first part of the moment goes with the
		-- NPC's place, every further one as CipSoft's NPC_FROM (npc.lua). Upstream: 300 ms apart, a timer each.
		local at, before, moment = self.talkDelayTimeForOutgoingMessages * 1000, nil, nil
		for messagesTable = 1, #msgs do
			local messageString = msgs[messagesTable]
			local parsedMessage = self:parseMessage(messageString, parseInfo, player, messageString)
			if messagesTable > 1 then
				at = at + self:talkGap(before, delay)
			end
			if not moment or moment.at ~= at then
				moment = { at = at, parts = {} }
				ret[#ret + 1] = moment
			end
			moment.parts[#moment.parts + 1] = parsedMessage
			before = parsedMessage
		end
		for i, m in ipairs(ret) do
			local event = {}
			self.eventDelayedSay[playerId][i] = event
			npc:sayWithDelay(npcUniqueId, m.parts, TALKTYPE_PRIVATE_NP, m.at, event, playerUniqueId)
			ret[i] = event
		end
		NpcTalk.answered(playerId, at) -- LunarisOT (A3): when the last part is said
		return ret
	end

	-- Makes the npc represented by this instance of NpcHandler say something.
	-- This implements the currently set type of talkdelay.
	-- The "delay" variable sets the delay for the interval between messages
	function NpcHandler:say(message, npc, player, delay, textType)
		if not player then
			return
		end
		local playerId = player:getId()
		if type(message) == "table" then
			return self:doNPCTalkALot(message, delay, npc, player)
		end

		if self:getEventDelayedSay(playerId) then
			self:cancelNPCTalk(self:getEventDelayedSay(playerId))
		end

		stopEvent(self.eventSay[playerId])
		NpcTalk.cut(playerId) -- LunarisOT (A3): this line replaces an earlier answer; its quest log message goes now
		self.eventSay[playerId] = addEvent(SayEvent, self.talkDelayTimeForOutgoingMessages * 1000, npc:getId(), player:getId(), message, self, textType)
		if self.eventSayAt then
			self.eventSayAt[playerId] = systemTime() -- LunarisOT (chat G): onWalkAway keeps a line of this moment
		end
		NpcTalk.answered(playerId, self.talkDelayTimeForOutgoingMessages * 1000) -- LunarisOT (A3): when it is said
	end

	-- sendMessages(msg, messagesTable, npc, player, useDelay(true or false), delay)
	-- If not have useDelay = true and delay, then send npc:talk(), this function not have delay of one message to other
	function NpcHandler:sendMessages(message, messageTable, npc, player, useDelay, delay)
		for index, value in pairs(messageTable) do
			if MsgFind(message, index) then
				if useDelay and useDelay == true then
					self:say(value, npc, player, delay or 1000)
				else
					npc:talk(Player(player), value)
				end
				return true
			end
		end
	end
end
