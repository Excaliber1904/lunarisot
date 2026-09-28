function Party:onJoin(player)
	local playerUid = player:getGuid()
	addEvent(function(playerFuncUid)
		local playerEvent = Player(playerFuncUid)
		if not playerEvent then
			return
		end
		local party = playerEvent:getParty()
		if not party then
			return
		end
		party:refreshHazard()
	end, 100, playerUid)
	return true
end

function Party:onLeave(player)
	local playerUid = player:getGuid()
	local members = self:getMembers()
	table.insert(members, self:getLeader())
	local memberUids = {}
	for _, member in ipairs(members) do
		if member:getGuid() ~= playerUid then
			table.insert(memberUids, member:getGuid())
		end
	end

	addEvent(function(playerFuncUid, memberUidsTableEvent)
		local playerEvent = Player(playerFuncUid)
		if playerEvent then
			playerEvent:updateHazard()
		end

		for _, memberUid in ipairs(memberUidsTableEvent) do
			local member = Player(memberUid)
			if member then
				local party = member:getParty()
				if party then
					party:refreshHazard()
					return -- Only one player needs to refresh the hazard for the party
				end
			end
		end
	end, 100, playerUid, memberUids)
	return true
end

function Party:onDisband()
	local members = self:getMembers()
	table.insert(members, self:getLeader())
	local memberIds = {}
	for _, member in ipairs(members) do
		if member:getId() ~= playerId then
			table.insert(memberIds, member:getId())
		end
	end
	addEvent(function()
		for _, memberId in ipairs(memberIds) do
			local member = Player(memberId)
			if member then
				member:updateHazard()
			end
		end
	end, 100)
	return true
end

-- TibiaOT: shared experience bonus by different vocations, from tibia.com (Support, "shared experience"):
-- 1: +20%, 2: +30%, 3: +60%, 4 or 5: +100%. Canary's formula subtracted 0.1 for every party of 4 or more members, so
-- e.g. four knights got +10% and a two-vocation party of four +20%; the engine counts at most 4 vocations.
local SHARED_EXPERIENCE_MULTIPLIER = { 1.2, 1.3, 1.6, 2.0 }

function Party:onShareExperience(exp)
	local uniqueVocationsCount = math.max(1, math.min(self:getUniqueVocationsCount(), #SHARED_EXPERIENCE_MULTIPLIER))
	local partySize = self:getMemberCount() + 1
	return math.ceil((exp * SHARED_EXPERIENCE_MULTIPLIER[uniqueVocationsCount]) / partySize)
end
