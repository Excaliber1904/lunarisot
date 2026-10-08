-- LunarisOT (P0-F, 2026-10-08): Wanted's objects (lib/quests/kilmaresh_wanted.lua, Kilmaresh.Wanted): the ornate case
-- put in the Ruins of Nuur at startup (the golden hand mirror; by its action id), the mirror used on a fire bowl or a lit
-- wall lamp (blackened; the mirror has the client's "use with"), and the three outlaws' deaths. The soot is scratched off
-- by the knives and the secret agent tools in their own scripts (scripts/lib/register_actions.lua onUseKitchenKnife,
-- scripts/actions/tools/skinning.lua), which hand the blackened mirror to Kilmaresh.Wanted.onScratch. None goes by a
-- square (lesson L63).
local W = Kilmaresh.Wanted

local case = Action()

function case.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return W.onCase(player)
end

case:aid(W.CASE.aid)
case:register()

local mirror = Action()

function mirror.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return W.onSoot(player, item, target)
end

mirror:id(W.ITEM.MIRROR)
mirror:register()

local startup = GlobalEvent("KilmareshWantedStartup")

function startup.onStartup()
	if W.placeCase() then
		logger.info("[Kilmaresh] Wanted: the ornate case in the Ruins of Nuur at {}", W.CASE.pos:toString())
	else
		logger.warn("[Kilmaresh] Wanted: the ornate case's square {} is not empty floor", W.CASE.pos:toString())
	end
	return true
end

startup:register()

local outlaw = CreatureEvent("KilmareshWantedDeath")

function outlaw.onDeath(creature)
	-- (whose kill: the damage map; the engine's mostDamageKiller names a party's leader, L61)
	W.onOutlawKilled(creature)
	return true
end

outlaw:register()
