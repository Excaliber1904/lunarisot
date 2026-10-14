local setting = {
	-- Sandomo pays for these (the names used here were undefined globals, so no kill was ever counted)
	["frazzlemaw"] = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Frazzlemaws,
	["silencer"] = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Silencers,
	-- LunarisOT (P0-G2): Morax's Not Afraid of the Dark (every kill counts, before the task too: lib/quests/roshamuul_morax.lua)
	["terrorsleep"] = Storage.Quest.U10_30.RoshamuulQuest.TerrorsleepKills,
	-- LunarisOT (P0-G2): the Dream Butterfly's A Retched Beginning and Face Your Fears (lib/quests/roshamuul_butterfly.lua)
	["retching horror"] = Storage.Quest.U10_30.RoshamuulQuest.RetchingHorrorKills,
	["choking fear"] = Storage.Quest.U10_30.RoshamuulQuest.ChokingFearKills,
}

-- LunarisOT (P0-G2): the task whose tracked mission shows the count (the count is not the mission's own storage, so the
-- quest tracker is refreshed here while the task is taken)
local tracked = {
	["terrorsleep"] = Storage.Quest.U10_30.RoshamuulQuest.NotAfraid,
	["retching horror"] = Storage.Quest.U10_30.RoshamuulQuest.RetchedBeginning,
	["choking fear"] = Storage.Quest.U10_30.RoshamuulQuest.FaceYourFears,
}

local lowerRoshamuul = CreatureEvent("RoshamuulKillsDeath")
function lowerRoshamuul.onDeath(creature, _corpse, _lastHitKiller, _mostDamageKiller)
	local name = creature:getName():lower()
	-- LunarisOT (P0-G): a Sight of Surrender counts for every player who hurt it (lib/quests/roshamuul.lua)
	if name == "sight of surrender" then
		Roshamuul.sightKilled(creature)
		return true
	end
	local monster = setting[name]
	if not monster then
		return true
	end

	-- LunarisOT (P0-G2): each player who hurt it, once (Roshamuul.hitters); not onDeathForParty, whose shared-experience
	-- party gave the kill to members who did not fight (tracker finding (90))
	for _, player in ipairs(Roshamuul.hitters(creature)) do
		player:setStorageValue(monster, math.max(0, player:getStorageValue(monster)) + 1)
		if name == "frazzlemaw" or name == "silencer" then
			Roshamuul.startLower(player) -- Sandomo's repairs: the Quest Log's Lower Roshamuul entry
		end
		local task = tracked[name]
		if task and player:getStorageValue(task) == 1 then
			player:refreshTrackedMissions()
		end
	end
	return true
end

lowerRoshamuul:register()

-- LunarisOT (P0-G): silencers leave an excretion now and then while they fight (lib/quests/roshamuul.lua,
-- RS.silencerThink; registered in monster/magicals/silencer.lua's events)
local silencerExcretion = CreatureEvent("RoshamuulSilencerExcretion")
function silencerExcretion.onThink(creature, interval)
	Roshamuul.silencerThink(creature)
	return true
end

silencerExcretion:register()
