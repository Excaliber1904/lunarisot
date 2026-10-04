-- LunarisOT (client launch chat, 2026-10-04; owner D70): Options > Gameplay > Auto Loot in the Lunaris Client, the same
-- setting as !autoloot (the player's features.autoloot: 0 off, 1 monsters, 2 monsters and bosses). Extended opcode 103:
--   server -> client, at login and after each change: "autoloot:off", "autoloot:monsters", "autoloot:all", or
--   "autoloot:unavailable" (auto loot is off on this server, or for VIPs only and the player is not one);
--   client -> server: "set:off", "set:monsters" or "set:all" (anything else changes nothing); at most one change a
--   second; the answer is always the setting as it then is.
-- OTClient-based clients only: the Standard Client never sends or gets these, and !autoloot stays for everyone.
local AUTOLOOT_OPCODE = 103
local VALUES = { off = 0, monsters = 1, all = 2 }
local NAMES = { [0] = "off", [1] = "monsters", [2] = "all" }

LunarisAutoLoot = LunarisAutoLoot or {}
LunarisAutoLoot.lastChange = LunarisAutoLoot.lastChange or {}

local function allowed(player)
	if not configManager.getBoolean(configKeys.AUTOLOOT) then
		return false
	end
	if configManager.getBoolean(configKeys.VIP_SYSTEM_ENABLED) and configManager.getBoolean(configKeys.VIP_AUTOLOOT_VIP_ONLY) and not player:isVip() then
		return false
	end
	return true
end

function LunarisAutoLoot.sendTo(player)
	if not player:isUsingOtClient() then
		return
	end
	local state = "unavailable"
	if allowed(player) then
		state = NAMES[tonumber(player:getFeature(Features.AutoLoot)) or 0] or "off"
	end
	player:sendExtendedOpcode(AUTOLOOT_OPCODE, "autoloot:" .. state)
end

local option = CreatureEvent("LunarisAutoLootOption")

function option.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= AUTOLOOT_OPCODE then
		return
	end
	local wanted = type(buffer) == "string" and #buffer <= 16 and VALUES[buffer:match("^set:(%a+)$") or ""] or nil
	local guid = player:getGuid()
	local now = systemTime()
	if wanted and allowed(player) and now - (LunarisAutoLoot.lastChange[guid] or 0) >= 1000 then
		LunarisAutoLoot.lastChange[guid] = now
		player:setFeature(Features.AutoLoot, wanted)
	end
	LunarisAutoLoot.sendTo(player)
end

option:register()

local login = CreatureEvent("LunarisAutoLootOptionLogin")

function login.onLogin(player)
	player:registerEvent("LunarisAutoLootOption")
	LunarisAutoLoot.sendTo(player)
	return true
end

login:register()

local logout = CreatureEvent("LunarisAutoLootOptionLogout")

function logout.onLogout(player)
	LunarisAutoLoot.lastChange[player:getGuid()] = nil
	return true
end

logout:register()
