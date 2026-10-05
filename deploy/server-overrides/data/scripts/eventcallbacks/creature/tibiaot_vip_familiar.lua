-- TibiaOT (D78, owner 2026-10-04): a VIP's familiar (the Druid, Knight, Monk, Paladin or Sorcerer familiar the player
-- summons) hits VipPerks.familiarDamagePercent harder (data/libs/systems/vip.lua). creatureOnCombat runs for every hit
-- (Combat::CombatHealthFunc, before armor and criticals; damage is negative there), so it leaves at the first check that
-- fails: most casters have no master. Healing is never changed.
local callback = EventCallback("TibiaOTVipFamiliar")

function callback.creatureOnCombat(caster, target, damage)
	if not caster then
		return
	end
	local master = caster:getMaster()
	if not master or not master:isPlayer() or not caster:isMonster() or not caster:getName():lower():find(" familiar$") or not master:isVip() then
		return
	end
	local factor = 1 + VipPerks.familiarDamagePercent / 100
	-- rounded toward zero, as the engine rounds damage
	if damage.primary.type ~= COMBAT_HEALING and damage.primary.value < 0 then
		damage.primary.value = math.ceil(damage.primary.value * factor)
	end
	if damage.secondary.type ~= COMBAT_HEALING and damage.secondary.value < 0 then
		damage.secondary.value = math.ceil(damage.secondary.value * factor)
	end
end

callback:register()
