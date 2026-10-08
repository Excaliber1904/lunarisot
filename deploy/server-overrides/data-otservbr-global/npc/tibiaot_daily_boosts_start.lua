-- TibiaOT: not an NPC. The day's boosted creature and boss, written before Canary reads them (owner D97, 2026-10-07).
-- Canary loads this folder after every creature (canary_server.cpp loadModules: the scripts, the monsters, the NPCs,
-- then Game::loadBoostedCreature and IOBosstiary::loadBoostedBoss), so this is the one moment Lua can write the pair
-- first: on a start that missed the server save Canary would pick its own, any bestiary creature, harmless ones too
-- (the Horse on 3 Oct 2026). DailyBoosts.prepareStart (data/libs/systems/daily_boosts.lua) keeps the last save's pair
-- until the next save or picks one by our rules. Only at start-up: a reload of the NPCs runs this file again after
-- Canary has read the boost, and the game is no longer starting then.
if Game.getGameState() == GAME_STATE_STARTUP and DailyBoosts and DailyBoosts.prepareStart then
	local ok, result = pcall(DailyBoosts.prepareStart)
	if not ok then
		logger.error("[DailyBoosts] the start-up pick failed, Canary picks its own: {}", tostring(result))
	end
end
