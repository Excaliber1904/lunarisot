-- LunarisOT (P0-F, 2026-10-08): the Aspiring Oracle's objects (lib/quests/kilmaresh_oracle.lua, Kilmaresh.Oracle): the
-- floating cask in the Salt Caves (the frame; by the unique id startup/tables/item.lua gives it), the sarcophagus put in
-- the Krailos Ruins at startup (the gem; by its action id), the red gem used on the frame (the Eye of Suon), the
-- sacramental wine used near a statue (the sacrifices: a plain use, the wine has no "use with"; lesson L66), and Enusat
-- the Onyx Wing's death (the kill, by his damage map). None goes by a square: an Action by square stops the items players
-- carry there (lesson L63).
local O = Kilmaresh.Oracle

local cask = Action()

function cask.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return O.onCask(player)
end

cask:uid(O.CASK_UID)
cask:register()

local sarcophagus = Action()

function sarcophagus.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return O.onSarcophagus(player)
end

sarcophagus:aid(O.SARCOPHAGUS.aid)
sarcophagus:register()

local gem = Action()

function gem.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return O.onGem(player, item, target)
end

gem:id(O.ITEM.GEM)
gem:register()

local wine = Action()

function wine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- (a plain use: the target is the engine's stand-in for none, never a statue; where the player stands counts)
	return O.onWine(player, item)
end

wine:id(O.ITEM.WINE)
wine:register()

local startup = GlobalEvent("KilmareshOracleStartup")

function startup.onStartup()
	local ready, problems = O.placeSarcophagus()
	if #problems > 0 then
		logger.warn("[Kilmaresh] the Aspiring Oracle's sarcophagus: a square is not empty floor ({}); {} of 2 halves ready", table.concat(problems, ", "), ready)
	else
		logger.info("[Kilmaresh] the Aspiring Oracle: the sarcophagus in the Krailos Ruins, {} of 2 halves", ready)
	end
	return true
end

startup:register()

local enusat = CreatureEvent("EnusatTheOnyxWingDeath")

function enusat.onDeath(creature)
	-- (whose kill: his damage map; the engine's mostDamageKiller names a party's leader)
	O.onEnusatKilled(creature)
	return true
end

enusat:register()
