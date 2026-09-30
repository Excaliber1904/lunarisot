-- TibiaOT: Hall of Fame boss firsts for the Bosstiary bosses without a reward chest (the Inquisition's seven, the
-- pharaohs, Feroxa...): everyone who damaged it. Reward-chest bosses are recorded by reward_chest.lua with its own
-- participant list. Per ordinary kill this is one name lookup in a table.
local callback = EventCallback("TibiaOTHallOfFameBoss")

function callback.monsterPostDropLoot(monster, corpse)
	if HallOfFame and HallOfFame.bossByName[monster:getName()] then
		HallOfFame.onBossLoot(monster)
	end
end

callback:register()
