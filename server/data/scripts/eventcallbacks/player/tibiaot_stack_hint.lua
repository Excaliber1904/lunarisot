-- TibiaOT (A1, owner decision D35, 2026-10-01): on our Optional PvP world the engine says "Sorry, not possible." to a
-- player who is not the first creature on its square (it walked through another player, was teleported onto one, or
-- stands on a summon's or familiar's square; Canary's Player::isFirstOnStack) for the spells Tibia refuses there (P0-E2,
-- 2026-10-05, engine diff i08, owner: "match Tibia"; TibiaWiki "Stacking"): attack spells, area and field runes, Heal
-- Friend and the spells around the caster such as Mass Healing; healing oneself, support and runes on a target work.
-- (Before i08 every spell was refused.) The player is told why: one line outside protection zones, at most every 5
-- minutes.
TibiaOTStackHint = {
	text = "You share this square: attack spells and area runes don't work here. Step aside.",
	every = 5 * 60, -- seconds between two hints to one player
	last = {}, -- player guid -> os.time() of the last hint
}

-- the engine's own test (Player::isFirstOnStack): the creature that came first is the bottom one; a ghost at the
-- bottom does not count
function TibiaOTStackHint.isStacked(player)
	local tile = player:getTile()
	if not tile or tile:getCreatureCount() < 2 then
		return false
	end
	local bottom = tile:getBottomCreature()
	if not bottom or bottom:getId() == player:getId() then
		return false
	end
	local bottomPlayer = bottom:getPlayer()
	return not (bottomPlayer and bottomPlayer:isInGhostMode())
end

function TibiaOTStackHint.check(player)
	if Game.getWorldType() ~= WORLD_TYPE_NO_PVP or player:getGroup():getAccess() then
		return false
	end
	if not TibiaOTStackHint.isStacked(player) or player:getTile():hasFlag(TILESTATE_PROTECTIONZONE) then
		return false
	end
	local guid, now = player:getGuid(), os.time()
	local last = TibiaOTStackHint.last[guid]
	if last and now - last < TibiaOTStackHint.every then
		return false
	end
	-- (the quality backlog chat, 2026-10-15; the quality review's (11): entries older than `every` mean nothing, so a
	-- hint written drops them, and the table never grows past the last few minutes' players; not on every think)
	for id, at in pairs(TibiaOTStackHint.last) do
		if now - at >= TibiaOTStackHint.every then
			TibiaOTStackHint.last[id] = nil
		end
	end
	TibiaOTStackHint.last[guid] = now
	player:sendTextMessage(MESSAGE_FAILURE, TibiaOTStackHint.text)
	return true
end

local callback = EventCallback("PlayerOnThinkStackHint")

function callback.playerOnThink(player, interval)
	if player then
		TibiaOTStackHint.check(player)
	end
end

callback:register()
