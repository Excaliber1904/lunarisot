-- C9's quest half (wheel chat, D55; the review's W07): The Way of the Monk's shrines walked by a character who is not a
-- monk, through the shrine script's own onUse (data-otservbr-global/scripts/quests/the_way_of_the_monk/shrines.lua,
-- loaded with t.capture: nothing is registered twice). Only Ambassador Manop starts the count, and only for monks: the
-- script lets a character who never started stand at the first shrine, so every vocation can reach the 11 the engine
-- asks for (c09-monk-quest-everyone.diff: hasCompletedMonkQuest). The wheel suite (r4_monk_quest_knight) then checks the
-- 10 points with the storage set directly; this test is the path to that storage.
-- The player is a stand-in (a knight that has never started: storage -1, level 6), the shrine item too; no real
-- character, item or storage changes. No bots (run.ps1 p4_wheel_shrines).
local SCRIPT = "data-otservbr-global/scripts/quests/the_way_of_the_monk/shrines.lua"
local SHRINES_COUNT = 49102 -- STORAGEVALUE_WAY_OF_THE_MONK_SHRINES_COUNT (utils/const.hpp): what the engine reads
local ORDER_REFUSAL = "The Three-Fold Path dictates the order"

-- a character who is not a monk: what the script asks of a player, recorded
local function standIn(vocationId, level)
	local p = { storage = {}, level = level, texts = {}, experience = 0, items = 0, spells = 0, kvWrites = 0 }
	function p:getStorageValue(key)
		return self.storage[key] or -1
	end
	function p:setStorageValue(key, value)
		self.storage[key] = value
	end
	function p:getLevel()
		return self.level
	end
	function p:getVocation()
		return { getId = function() return vocationId end }
	end
	function p:sendTextMessage(_, text)
		self.texts[#self.texts + 1] = text
	end
	function p:addExperience(amount)
		self.experience = self.experience + amount
	end
	-- (a monk's rewards: a non-monk must get none of them)
	function p:addItem()
		self.items = self.items + 1
	end
	function p:learnSpell()
		self.spells = self.spells + 1
	end
	function p:kv()
		return {
			get = function() return nil end,
			set = function() p.kvWrites = p.kvWrites + 1 end,
		}
	end
	return p
end

local function shrineItem()
	local item = { transforms = {} }
	function item:transform(id)
		self.transforms[#self.transforms + 1] = id
	end
	return item
end

return function(t)
	local ok, err = pcall(function()
		local captured = t.capture(SCRIPT)
		local shrines = captured[1]
		if not t.check(shrines and shrines.kind == "Action" and type(shrines.onUse) == "function", "the shrine script made its action with an onUse") then
			return
		end
		local list = TheWayOfTheMonkShrines
		t.check(type(list) == "table" and #list == 10, "ten shrines in the script's list (" .. tostring(list and #list) .. ")")
		-- the storage the script writes is the one the engine reads
		t.check(Storage.Quest.U14_15.TheWayOfTheMonk.ShrinesCount == SHRINES_COUNT, "the script's ShrinesCount storage is the engine's " .. SHRINES_COUNT .. " (" .. tostring(Storage.Quest.U14_15.TheWayOfTheMonk.ShrinesCount) .. ")")
		local positions = 0
		for _, call in ipairs(shrines.calls) do
			if call[1] == "position" then
				positions = positions + 1
			end
		end
		t.check(positions == 10, "the action is registered on the ten shrines' squares (" .. positions .. ")")

		-- a shrine used: true when the script took it; the text the player got
		local function use(p, index)
			local before = #p.texts
			local taken = shrines.onUse(p, shrineItem(), Position(list[index].pos.x, list[index].pos.y, list[index].pos.z), nil, nil, false)
			return taken, p.texts[#p.texts] ~= nil and #p.texts > before and p.texts[#p.texts] or "(no text)"
		end

		-- a knight who never started, at Guidance (level 6): taken, the count starts at 2, 300 experience
		local knight = standIn(4, 6)
		local taken, text = use(knight, 1)
		t.check(taken and knight:getStorageValue(SHRINES_COUNT) == 2 and text:find("You honour the ways of the Merudri at the shrine of Guidance", 1, true) ~= nil and knight.experience == 300,
			string.format("Guidance, a knight who never started (storage -1, level 6): storage %d (want 2), %d experience; %s", knight:getStorageValue(SHRINES_COUNT), knight.experience, text))
		-- Tranquility below its level 20: refused, nothing changes
		taken, text = use(knight, 2)
		t.check(not taken and knight:getStorageValue(SHRINES_COUNT) == 2 and text:find(ORDER_REFUSAL, 1, true) ~= nil,
			string.format("Tranquility at level 6 (needs 20): refused, storage %d; %s", knight:getStorageValue(SHRINES_COUNT), text))
		-- Respect out of order (on step 2, at a level that is high enough): refused
		knight.level = 30
		taken, text = use(knight, 3)
		t.check(not taken and knight:getStorageValue(SHRINES_COUNT) == 2 and text:find(ORDER_REFUSAL, 1, true) ~= nil,
			string.format("Respect on step 2 at level 30: refused (the order), storage %d; %s", knight:getStorageValue(SHRINES_COUNT), text))
		-- a second character who never started cannot begin anywhere but the first shrine
		local late = standIn(8, 300)
		taken, text = use(late, 2)
		t.check(not taken and late:getStorageValue(SHRINES_COUNT) == -1, string.format("Tranquility first, an Elite Knight at level 300: refused, storage %d (want -1)", late:getStorageValue(SHRINES_COUNT)))

		-- the rest in order, each at its own level: 11 at the end, which the engine counts as the quest done
		local walked = {}
		for index = 2, #list do
			knight.level = list[index].level
			taken = use(knight, index)
			walked[#walked + 1] = list[index].name .. (taken and knight:getStorageValue(SHRINES_COUNT) == index + 1 and " ok" or " REFUSED")
		end
		t.check(knight:getStorageValue(SHRINES_COUNT) == 11, string.format("the other nine in order at their levels: storage %d (want 11): %s", knight:getStorageValue(SHRINES_COUNT), table.concat(walked, ", ")))
		-- a knight's reward is the experience only: the items, spells and attack bonus are the monk's
		t.check(knight.items == 0 and knight.spells == 0 and knight.kvWrites == 0 and knight.experience > 300,
			string.format("a knight got %d experience and no monk rewards (%d items, %d spells, %d attack bonus writes)", knight.experience, knight.items, knight.spells, knight.kvWrites))
		-- a shrine used again after the last: refused
		taken = use(knight, #list)
		t.check(not taken and knight:getStorageValue(SHRINES_COUNT) == 11, "Eternity again after the last shrine: refused, storage " .. knight:getStorageValue(SHRINES_COUNT))
	end)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
