NpcDialog = NpcDialog or {}
NpcDialog._stateByPlayerId = NpcDialog._stateByPlayerId or {}
NpcDialog.ValidProfessions = NpcDialog.ValidProfessions or {
	normal = true,
	sailor = true,
	banker = true,
	king = true,
	queen = true,
	trader = true,
	hireling = true,
}

local BUTTON = {
	Trade = 0,
	TradePotion = 1,
	TradeEquipment = 2,
	Sail = 3,
	DepositAll = 4,
	Withdraw = 5,
	Balance = 6,
	Yes = 7,
	No = 8,
	Bye = 9,
}

local function addAction(actions, buttonId, keyword)
	actions[#actions + 1] = {
		buttonId = buttonId,
		keyword = keyword,
	}
end

local function hasNpcId(list, npcId)
	for _, id in ipairs(list) do
		if id == npcId then
			return true
		end
	end
	return false
end

function NpcDialog._getList(player)
	local playerId = player and player:getId()
	if not playerId then
		return nil
	end

	local list = NpcDialog._stateByPlayerId[playerId]
	if not list then
		list = {}
		NpcDialog._stateByPlayerId[playerId] = list
	end

	return list
end

function NpcDialog.add(player, npcId)
	if not player or not npcId or npcId == 0 then
		return
	end

	local list = NpcDialog._getList(player)
	if not list or hasNpcId(list, npcId) then
		return
	end

	list[#list + 1] = npcId
end

function NpcDialog.remove(player, npcId)
	if not player or not npcId or npcId == 0 then
		return
	end

	-- LunarisOT (playtest chat A, A5): read without making an entry (a farewell, which removes twice, left an empty list
	-- behind for every player who ever said bye)
	local list = NpcDialog._stateByPlayerId[player:getId()]
	if not list then
		return false
	end

	-- (LunarisOT, chat G, G3: true when the NPC was in the list, so the window is sent only for a talk that was in it)
	local removed = false
	for i = #list, 1, -1 do
		if list[i] == npcId then
			table.remove(list, i)
			removed = true
		end
	end
	-- TibiaOT: forget players who talk to no NPC any more (the table otherwise grows with every player id)
	if #list == 0 then
		NpcDialog._stateByPlayerId[player:getId()] = nil
	end
	return removed
end

function NpcDialog.clear(player)
	if not player then
		return
	end

	local playerId = player:getId()
	if not playerId then
		return
	end

	NpcDialog._stateByPlayerId[playerId] = nil -- TibiaOT: drop the entry instead of keeping an empty table
	if NpcDialog._windowOpen then
		NpcDialog._windowOpen[playerId] = nil -- LunarisOT (chat G, G3)
	end
end

function NpcDialog.buildActions(player, npc)
	local actions = {}
	if not player or not npc then
		return actions
	end

	addAction(actions, BUTTON.Yes, "yes")
	addAction(actions, BUTTON.No, "no")
	addAction(actions, BUTTON.Bye, "bye")

	if npc:isMerchant() then
		addAction(actions, BUTTON.Trade, "trade")
	end

	local profession = "normal"
	if NpcDialogProfessionByName then
		profession = NpcDialogProfessionByName[npc:getName():lower()] or profession
	end

	if profession == "sailor" then
		addAction(actions, BUTTON.Sail, "sail")
	end

	if profession == "banker" then
		addAction(actions, BUTTON.DepositAll, "deposit all")
		addAction(actions, BUTTON.Withdraw, "withdraw")
		addAction(actions, BUTTON.Balance, "balance")
	end

	if profession == "hireling" or npc:getSpeechBubble() == SPEECHBUBBLE_HIRELING then
		local skills = player:kv():scoped("hireling-skills")
		if skills:get("banker") then
			addAction(actions, BUTTON.DepositAll, "deposit all")
			addAction(actions, BUTTON.Withdraw, "withdraw")
			addAction(actions, BUTTON.Balance, "balance")
		end
		if skills:get("trader") then
			addAction(actions, BUTTON.TradePotion, "potions")
			addAction(actions, BUTTON.TradeEquipment, "equipment")
		end
	end

	return actions
end

-- TibiaOT: the NPC dialog window (packet 0x1C) exists from client 15.13 on. Older clients (this server runs
-- 15.11) do not know the packet and would be disconnected by it, so they get no window; the NPC conversation
-- itself works the same (and the rest of this module, e.g. "hi" to kings and queens, still applies).
local NPC_DIALOG_MIN_CLIENT = 1513

function NpcDialog.isSupported(player)
	player = player and Player(player) -- NPC callbacks may pass the creature
	local client = player and player:getClient()
	return client ~= nil and (client.version or 0) >= NPC_DIALOG_MIN_CLIENT
end

-- LunarisOT (chat G, part G3; the owner's D113): the Lunaris Client has a dialogue window of its own on 15.11. It says
-- so at each login with extended opcode 104, "window:1" (modules/game_npc_dialog in deploy/ltc/client), and only such a
-- connection gets packet 0x1C: CipSoft's 15.11 client and a Lunaris Client built before the window never do (in the
-- latter, OTClient's 0x1C opens the trade window). An OTClient connection only (operating system 10-12, as the
-- livestream tells the clients apart). The mark holds the connection's login time (`getLastLoginSaved`, which the engine
-- raises at every login and at every reconnect to a character still in the game, where no login event runs), so it
-- ends with its connection; it is also dropped at each login and logout (lunaris_npc_dialog.lua). isSupported stays the
-- 15.13 check: "hi" to a king or queen is still not their title for us (npc_handler.lua onSay).
NpcDialog.WINDOW_OPCODE = 104
NpcDialog._windowClients = NpcDialog._windowClients or {}
-- the players whose client was last sent an open window (a talk's end runs more than one of the calls that close it:
-- one close is sent)
NpcDialog._windowOpen = NpcDialog._windowOpen or {}

local function isOtClientConnection(player)
	local client = player:getClient()
	local os = client and client.os or 0
	return os >= CLIENTOS_OTCLIENT_LINUX and os <= CLIENTOS_OTCLIENT_MAC
end

function NpcDialog.onClientSays(player, buffer)
	if not player or buffer ~= "window:1" or not isOtClientConnection(player) then
		return false
	end
	NpcDialog._windowClients[player:getId()] = player:getLastLoginSaved()
	return true
end

function NpcDialog.forgetClient(player)
	if player then
		NpcDialog._windowClients[player:getId()] = nil
		NpcDialog._windowOpen[player:getId()] = nil
	end
end

function NpcDialog.hasWindow(player)
	player = player and Player(player)
	if not player then
		return false
	end
	if NpcDialog.isSupported(player) then
		return true
	end
	local mark = NpcDialog._windowClients[player:getId()]
	return mark ~= nil and mark == player:getLastLoginSaved() and isOtClientConnection(player)
end

function NpcDialog.sendWindow(player)
	if not player then
		return
	end
	if not NpcDialog.hasWindow(player) then
		return
	end

	local playerId = player:getId()
	local npcIds = NpcDialog._stateByPlayerId[playerId] or {} -- TibiaOT: read without creating an entry

	local msg = NetworkMessage()
	msg:addByte(0x1C)
	msg:addByte(#npcIds > 0 and 0x00 or 0x01)

	if #npcIds <= 0 then
		if not NpcDialog._windowOpen[playerId] then
			return
		end
		NpcDialog._windowOpen[playerId] = nil
		msg:sendToPlayer(player)
		return
	end

	msg:addByte(#npcIds)
	for _, npcId in ipairs(npcIds) do
		msg:addU32(npcId)
	end

	local actions = {}
	local lastNpc = Npc(npcIds[#npcIds])
	if not lastNpc then
		NpcDialog.clear(player)
		NpcDialog._windowOpen[playerId] = nil
		msg = NetworkMessage()
		msg:addByte(0x1C)
		msg:addByte(0x01)
		msg:sendToPlayer(player)
		return
	end

	actions = NpcDialog.buildActions(player, lastNpc)

	msg:addByte(#actions)
	for _, action in ipairs(actions) do
		msg:addByte(action.buttonId)
		msg:addString(action.keyword)
	end

	NpcDialog._windowOpen[playerId] = true
	msg:sendToPlayer(player)
end
