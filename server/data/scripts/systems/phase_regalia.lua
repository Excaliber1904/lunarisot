-- LunarisOT (C4, 2026-10-06): the Phase Regalia's hooks. The rules, numbers and texts are in
-- data/libs/systems/phase_regalia.lua (deploy/quests/phase-regalia.md); here only the registrations. Each hook leaves at
-- once for a player who wears no piece (one table lookup).

local login = CreatureEvent("PhaseRegaliaLogin")

function login.onLogin(player)
	player:registerEvent("PhaseRegaliaAdvance")
	-- never in the way of a login: an error here is logged, and the login goes on (a false would remove the player)
	local ok, err = pcall(PhaseRegalia.refresh, player, true)
	if not ok then
		logger.error("[PhaseRegalia] the login refresh of {} failed: {}", player:getName(), tostring(err))
	end
	return true
end

login:register()

local logout = CreatureEvent("PhaseRegaliaLogout")

function logout.onLogout(player)
	PhaseRegalia.onLogout(player)
	return true
end

logout:register()

-- every player (the login registers it): a level crossing 300 with the pieces on changes what they give
local advance = CreatureEvent("PhaseRegaliaAdvance")

function advance.onAdvance(player, skill, oldLevel, newLevel)
	if skill == SKILL_LEVEL and (oldLevel < PhaseRegalia.LEVEL) ~= (newLevel < PhaseRegalia.LEVEL) then
		local ok, err = pcall(PhaseRegalia.refresh, player)
		if not ok then
			logger.error("[PhaseRegalia] the refresh of {} failed: {}", player:getName(), tostring(err))
		end
	end
	return true
end

advance:register()

-- registered on wearers only (PhaseRegalia.refresh)
local death = CreatureEvent("PhaseRegaliaDeath")

function death.onDeath(creature)
	local player = creature and creature:getPlayer()
	if player then
		PhaseRegalia.onLogout(player)
	end
	return true
end

death:register()

-- registered on wearers with a defensive perk only (PhaseRegalia.refresh)
local health = CreatureEvent("PhaseRegaliaHealth")

function health.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	local player = creature and creature:getPlayer()
	if not player then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	return PhaseRegalia.onHealthChange(player, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
end

health:register()

-- every hit and heal a player makes (Combat::CombatHealthFunc): the offensive and healing perks
local combat = EventCallback("PhaseRegaliaCombat")

function combat.playerOnCombat(player, target, item, damage)
	if PhaseRegalia.busy then
		return
	end
	local st = PhaseRegalia.wearers[player:getId()]
	if st then
		PhaseRegalia.onPlayerCombat(player, st, target, item, damage)
	end
end

combat:register()

-- an equip or unequip (also fired for a mere "may I wear it?" check: the refresh reads the slots on the next tick)
local inventory = EventCallback("PhaseRegaliaInventory")

function inventory.playerOnInventoryUpdate(player, item, slot, equip)
	PhaseRegalia.onInventoryUpdate(player, item)
end

inventory:register()

-- a step: Still Water and Tidal Step
local walk = EventCallback("PhaseRegaliaWalk")

function walk.playerOnWalk(player, direction)
	local st = PhaseRegalia.wearers[player:getId()]
	if st then
		PhaseRegalia.onWalk(player, st)
	end
end

walk:register()

-- the attuned players' glow back after a light spell ended (once a minute; the attuned are few)
local glow = GlobalEvent("PhaseRegaliaGlow")

function glow.onThink(interval)
	local ok, err = pcall(PhaseRegalia.refreshGlows)
	if not ok then
		logger.error("[PhaseRegalia] glow refresh failed: {}", tostring(err))
	end
	return true
end

glow:interval(60000)
glow:register()
