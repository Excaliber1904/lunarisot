-- TibiaOT: the Store inbox weighs nothing for the player (owner decision D19). Items reach or leave the inbox in many
-- ways (store purchases, daily rewards, filling potions from a cask, moving or using items), so every 2 seconds the
-- extra capacity that cancels out the inbox's weight is matched to it again (Player.syncStoreInboxCapacity in
-- data/libs/functions/player.lua; only characters whose inbox weight changed are touched).
local inboxWeight = GlobalEvent("TibiaOT Store Inbox Weight")

function inboxWeight.onThink(interval)
	for _, player in ipairs(Game.getPlayers()) do
		player:syncStoreInboxCapacity()
	end
	return true
end

inboxWeight:interval(2000)
inboxWeight:register()
