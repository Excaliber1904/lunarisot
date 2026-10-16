-- LunarisOT (C4, 2026-10-06): the Phase Regalia's hooks. The rules, numbers and texts are in
-- data/libs/systems/phase_regalia.lua (deploy/quests/phase-regalia.md); here only the registrations. Each hook leaves at
-- once for a player who wears no piece (one table lookup).

-- never in the way of a login or a logout (a false, or a Lua error, refuses it): the library is looked up when the
-- event runs and called under pcall, and each distinct failure is logged once a start or reload (at most 20), with what
-- was left undone (the second quality backlog chat, 2026-10-15; finding (7), lesson L70:
-- `pcall(PhaseRegalia.refresh, ...)` read the library before pcall, and the logout had no guard)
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
			logger.error("[PhaseRegalia] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[PhaseRegalia] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local login = CreatureEvent("PhaseRegaliaLogin")

function login.onLogin(player)
	player:registerEvent("PhaseRegaliaAdvance")
	guardedCall(player, "the worn pieces' perks were not refreshed at the login", PhaseRegalia and PhaseRegalia.refresh, player, true)
	return true
end

login:register()

local logout = CreatureEvent("PhaseRegaliaLogout")

function logout.onLogout(player)
	guardedCall(player, "the wearer's entry was not cleared at the logout", PhaseRegalia and PhaseRegalia.onLogout, player)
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
