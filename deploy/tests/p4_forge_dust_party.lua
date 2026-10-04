-- The forge chat (2026-10-04): dust from an influenced or fiendish creature (data/libs/systems/exaltation_forge.lua, as in
-- real Tibia, TibiaWiki "Fiendish and Influenced Creatures"): the killer and every party member with a logout block
-- within 30 squares of the creature (the same floor or one above or below) get the same amount, 1 to 3 a stack. Canary
-- gave every member of a party with shared experience on a roll of their own, wherever they were. Needs no bot: the god
-- is the killer (its dust and dust limit are put back), the other party members are stand-ins that count their dust.
return function(t)
	-- (the library as it is on disk: a server started before the change still runs the old one)
	dofile("data/libs/systems/exaltation_forge.lua")
	local god = t.player
	local savedDust, savedLevel = god:getForgeDusts(), god:getForgeDustLevel()
	local here = god:getPosition()
	local realGetParty = Player.getParty

	local function standIn(name, dx, dy, dz, inFight)
		local s = { name = name, dust = 0, messages = 0 }
		local id = 0x70000000 + #name * 97 + dx * 7 + dy * 3 + dz
		function s.getId()
			return id
		end
		function s.getPosition()
			return Position(here.x + dx, here.y + dy, here.z + dz)
		end
		function s.hasCondition(_, condition)
			return condition == CONDITION_INFIGHT and inFight
		end
		function s.isPremium()
			return true
		end
		function s.getForgeDusts()
			return s.dust
		end
		function s.getForgeDustLevel()
			return 325
		end
		function s.addForgeDusts(_, amount)
			s.dust = s.dust + amount
		end
		function s.sendTextMessage()
			s.messages = s.messages + 1
		end
		return s
	end
	local near = standIn("near, fighting", 12, -8, 0, true)
	local upstairs = standIn("one floor up, fighting", 3, 2, -1, true)
	local edge = standIn("30 squares away, fighting", 30, 0, 0, true)
	local far = standIn("31 squares away, fighting", 31, 0, 0, true)
	local twoFloors = standIn("two floors down, fighting", 0, 0, 2, true)
	local resting = standIn("near, no logout block", 2, 2, 0, false)
	local members = { near, upstairs, edge, far, twoFloors, resting }
	local party = {}
	function party.getMembers()
		local list = {}
		for i, m in ipairs(members) do
			list[i] = m
		end
		return list
	end
	function party.getLeader()
		return god -- (the killer leads: it is not counted twice)
	end
	function party.isSharedExperienceEnabled()
		return false -- (dust needs no shared experience)
	end

	local ok, err = pcall(function()
		Player.getParty = function(self)
			if self:getId() == god:getId() then
				return party
			end
			return realGetParty(self)
		end
		local level = god:getForgeDustLevel()
		if level < 325 then
			god:addForgeDustLevel(325 - level)
		end
		god:setForgeDusts(0)

		local creature = {}
		function creature.getForgeStack()
			return 3
		end
		function creature.getPosition()
			return here
		end

		-- three kills: every receiver gets the same amount each time, 3 to 9 (3 stacks)
		local same, inRange, totals = true, true, {}
		for kill = 1, 3 do
			local before = { god = god:getForgeDusts() }
			for _, m in ipairs(members) do
				before[m.name] = m.dust
			end
			ForgeMonster:onDeath(creature, nil, god)
			local got = god:getForgeDusts() - before.god
			inRange = inRange and got >= 3 and got <= 9
			for _, m in ipairs({ near, upstairs, edge }) do
				if m.dust - before[m.name] ~= got then
					same = false
				end
			end
			totals[#totals + 1] = got
		end
		t.check(inRange, "the killer: 3 to 9 dust a kill of a 3-stack creature (" .. table.concat(totals, ", ") .. ")")
		t.check(same, "members fighting within range (12 squares; one floor up; 30 squares) got the killer's amount every time")
		t.check(far.dust == 0 and twoFloors.dust == 0 and resting.dust == 0, string.format(
			"none for 31 squares away (%d), two floors down (%d), or no logout block (%d)", far.dust, twoFloors.dust, resting.dust))

		-- a summon's kill counts for its master
		local summon = {}
		function summon.isPlayer()
			return false
		end
		function summon.getMaster()
			return god
		end
		local before = god:getForgeDusts()
		ForgeMonster:onDeath(creature, nil, summon)
		t.check(god:getForgeDusts() > before, string.format("a summon's kill: its master got %d dust", god:getForgeDusts() - before))

		-- the limit cuts the amount, and the message says what was really given
		god:setForgeDusts(god:getForgeDustLevel() - 2)
		ForgeMonster:onDeath(creature, nil, god)
		t.check(god:getForgeDusts() == god:getForgeDustLevel(), string.format("2 below the limit: %d of %d after a kill", god:getForgeDusts(), god:getForgeDustLevel()))

		-- no stacks, no dust
		local plain = {}
		function plain.getForgeStack()
			return 0
		end
		function plain.getPosition()
			return here
		end
		before = near.dust
		ForgeMonster:onDeath(plain, nil, god)
		t.check(near.dust == before, "a creature without stacks gives nothing")
	end)
	Player.getParty = realGetParty
	god:setForgeDusts(savedDust)
	local level = god:getForgeDustLevel()
	if level > savedLevel then
		god:removeForgeDustLevel(level - savedLevel)
	elseif level < savedLevel then
		god:addForgeDustLevel(savedLevel - level)
	end
	t.check(ok, ok and string.format("the god's dust %d and limit %d put back", god:getForgeDusts(), god:getForgeDustLevel()) or ("error: " .. tostring(err)))
	t.done()
end
