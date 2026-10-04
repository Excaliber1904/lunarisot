-- Ravenous Madness, the den after a restart (deploy/quests/ravenous-madness.md, rm6; run it right after Canary starts):
-- the spawns (11 rabid wolves, 6 cave rats, 2 ragged rabid wolves, Trollwut; nothing of these names lived there
-- before), every rabid wolf and Trollwut carries the quest's death event, the three creature types (race ids, Bosstiary
-- Bane, corpses, no reward chest), the new items (the maddening mushroom, the ragged rabid wolf's corpse chain), the two
-- quest doors' keys and the two lair doors unlocked. No bot needed (run.ps1 -Bots 1 -Seconds 20 rm6_spawns).
local RM = RavenousMadness

local WANT = { ["Rabid Wolf"] = 11, ["Cave Rat"] = 6, ["Ragged Rabid Wolf"] = 2, ["Trollwut"] = 1 }

local function hasEvent(monster, name)
	for _, event in ipairs(monster:getEvents(CREATURE_EVENT_DEATH) or {}) do
		if event == name or (type(event) == "userdata" and event.getName and event:getName() == name) then
			return true
		end
	end
	return false
end

return function(t)
	local counts, withEvent, needEvent = {}, 0, 0
	for z = 8, 9 do
		-- the den: x 32500-32582, y 32150-32290
		for _, creature in ipairs(Game.getSpectators(Position(32541, 32220, z), false, false, 42, 42, 72, 72)) do
			local monster = creature:getMonster()
			if monster and WANT[monster:getName()] then
				counts[monster:getName()] = (counts[monster:getName()] or 0) + 1
				if monster:getName() == "Rabid Wolf" or monster:getName() == "Trollwut" then
					needEvent = needEvent + 1
					if hasEvent(monster, "RavenousMadnessDeath") then
						withEvent = withEvent + 1
					end
				end
			end
		end
	end
	for name, n in pairs(WANT) do
		t.check(counts[name] == n, string.format("%d %s in the den (found %d)", n, name, counts[name] or 0))
	end
	t.check(needEvent > 0 and withEvent == needEvent, string.format("every rabid wolf and Trollwut carries RavenousMadnessDeath (%d of %d)", withEvent, needEvent))

	local wolf, ragged, boss = MonsterType("Rabid Wolf"), MonsterType("Ragged Rabid Wolf"), MonsterType("Trollwut")
	t.check(wolf and wolf:raceId() == 2417 and wolf:corpseId() == 5968 and wolf:experience() == 90 and wolf:maxHealth() == 75, "Rabid Wolf: race 2417, corpse 5968, 90 exp, 75 hp")
	t.check(ragged and ragged:raceId() == 2418 and ragged:corpseId() == 44187 and ragged:experience() == 126 and ragged:maxHealth() == 120, "Ragged Rabid Wolf: race 2418, corpse 44187, 126 exp, 120 hp")
	t.check(boss and boss:raceId() == 2419 and boss:bossRace() == "Bane" and not boss:isRewardBoss() and boss:corpseId() == 5960 and boss:experience() == 250 and boss:maxHealth() == 280, "Trollwut: race 2419, Bosstiary Bane, loot in the corpse 5960, 250 exp, 280 hp")

	local mushroom = ItemType(RM.ITEM.MUSHROOM)
	t.check(mushroom:getName() == "maddening mushroom" and mushroom:getWeight() == 10, string.format("the maddening mushroom: \"%s\", %d (0.10 oz)", mushroom:getName(), mushroom:getWeight()))
	local chain = {}
	for id = 44184, 44187 do
		local it = ItemType(id)
		chain[#chain + 1] = string.format("%d %s -> %d", id, it:getName(), it:getDecayId())
	end
	t.check(ItemType(44187):getDecayId() == 44186 and ItemType(44186):getDecayId() == 44185 and ItemType(44185):getDecayId() == 44184 and ItemType(44187):getName() == "dead ragged rabid wolf", "the ragged rabid wolf's corpse decays: " .. table.concat(chain, ", "))

	local function aidAt(pos, itemId)
		local tile = Tile(pos)
		local item = tile and tile:getItemById(itemId)
		return item and item:getActionId() or -1
	end
	t.check(aidAt(Position(32531, 32176, 9), 6260) == RM.STORAGE.TrollwutDoor, "the quest door to Trollwut's room opens with TrollwutDoor (" .. aidAt(Position(32531, 32176, 9), 6260) .. ")")
	t.check(aidAt(Position(32529, 32161, 9), RM.ITEM.GATE_H) == RM.STORAGE.DenGate, "the gate to Trollwut's den opens with DenGate (" .. aidAt(Position(32529, 32161, 9), RM.ITEM.GATE_H) .. ")")
	for _, pos in ipairs(RM.POS.lairDoors) do
		local tile = Tile(pos)
		t.check(tile and tile:getItemById(RM.ITEM.LAIR_DOOR) ~= nil and tile:getItemById(RM.ITEM.LAIR_LOCKED) == nil, "the lair door at " .. pos:toString() .. " is unlocked (5733)")
	end
	for _, bones in ipairs(RM.BONES) do
		t.check(aidAt(bones.pos, RM.ITEM.BONES) == RM.AID.BONES, "the pile of bones at " .. bones.pos:toString() .. " has the action id " .. RM.AID.BONES .. " (" .. aidAt(bones.pos, RM.ITEM.BONES) .. ")")
	end
	t.done()
end
