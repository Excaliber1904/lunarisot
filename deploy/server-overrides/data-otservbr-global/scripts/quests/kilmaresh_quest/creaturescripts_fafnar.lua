-- LunarisOT (P0-F, 2026-10-08): Alyxo's Fafnar cultists (lib/quests/kilmaresh_boards.lua). Registered to the two
-- monsters that count (TibiaWiki: Priestesses of the Wild Sun and Burning Gladiators); a kill counts for the one who did
-- the most damage (TibiaWiki BR), while the favour is open. OTServBR counted it for the whole party, began at 1 (so 299
-- kills made "300") and called it out at every kill.
local fafnar = CreatureEvent("FafnarMissionsDeath")

function fafnar.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	if not Kilmaresh.Boards.CULTIST_NAMES[creature:getName():lower()] then
		return true
	end
	local player = Kilmaresh.Boards.cultistCredit(mostDamageKiller)
	if player then
		Kilmaresh.Boards.onCultistKilled(player)
	end
	return true
end

fafnar:register()
