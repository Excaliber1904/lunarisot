-- TibiaOT: tells the Lunaris Client whether the character stands in a PvP zone (an arena: the only place a player can
-- be hit on an Optional PvP world), where the client's Helper waits, healing too (owner, D46). Only OTClient-based
-- clients get the note (extended opcode 101, "zone:pvp" or "zone:other"; the official client never sees it). Canary
-- runs the zone change at every move between zones and once when the character is placed at login.
local HELPER_ZONE_OPCODE = 101

local callback = EventCallback("TibiaotHelperZoneNote")

function callback.playerOnChangeZone(player, zone)
	player:sendExtendedOpcode(HELPER_ZONE_OPCODE, zone == ZONE_PVP and "zone:pvp" or "zone:other")
end

callback:register()
