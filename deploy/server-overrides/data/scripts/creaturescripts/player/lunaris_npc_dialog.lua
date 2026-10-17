-- LunarisOT (chat G, part G3; the owner's D113): the Lunaris Client's NPC dialogue window. At each login the client
-- sends extended opcode 104 with "window:1"; from then on this connection gets the dialogue window's packet 0x1C
-- (NpcDialog.onClientSays, modules/scripts/npc/npc_dialog.lua). The mark is dropped at each login, before the client can
-- say it again, and at each logout: a character that logs in again with another client gets no packet it can't read.
-- Nothing is sent back. OTClient connections only (NpcDialog checks the operating system).
local dialogWindow = CreatureEvent("LunarisNpcDialogWindow")

function dialogWindow.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= (NpcDialog and NpcDialog.WINDOW_OPCODE) then
		return
	end
	NpcDialog.onClientSays(player, buffer)
end

dialogWindow:register()

-- (lesson L70: a Lua error in a login or logout event refuses that login or logout, so the library is looked up when
-- the event runs and called under pcall; each distinct failure is logged once a start or reload, at most 20)
local loggedErrors, loggedCount = {}, 0

local function guardedCall(player, undone, fn, ...)
	local ok, result = false, "its library is not loaded"
	if type(fn) == "function" then
		ok, result = pcall(fn, ...)
	end
	local text = undone .. ": " .. tostring(result)
	if not ok and not loggedErrors[text] and loggedCount <= 20 then
		loggedErrors[text] = true
		loggedCount = loggedCount + 1
		if loggedCount > 20 then
			logger.error("[LunarisNpcDialog] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[LunarisNpcDialog] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local login = CreatureEvent("LunarisNpcDialogLogin")

function login.onLogin(player)
	player:registerEvent("LunarisNpcDialogWindow")
	guardedCall(player, "the NPC dialogue window's mark was not dropped at the login", NpcDialog and NpcDialog.forgetClient, player)
	return true
end

login:register()

local logout = CreatureEvent("LunarisNpcDialogLogout")

function logout.onLogout(player)
	guardedCall(player, "the NPC dialogue window's mark was not dropped at the logout", NpcDialog and NpcDialog.forgetClient, player)
	return true
end

logout:register()
