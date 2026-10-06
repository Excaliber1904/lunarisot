-- C9's quest half (wheel chat, D55; the review's W07): The Way of the Monk's shrines walked by a character who is not a
-- monk, through the shrine script's own onUse (data-otservbr-global/scripts/quests/the_way_of_the_monk/shrines.lua,
-- loaded with t.capture: nothing is registered twice). The script lets a character who never started stand at the first
-- shrine, so every vocation can reach the 11 the engine asks for (c09-monk-quest-everyone.diff: hasCompletedMonkQuest).
-- The wheel suite (r4_monk_quest_knight) then checks the 10 points with the storage set directly; this test is the path to
-- that storage.
-- P0-B (quest lane 2, 2026-10-05): the rules live in lib/quests/the_way_of_the_monk.lua now; a refusal is the shrine's
-- message (the script always reports the use handled, so no "You cannot use this object." follows it); after the tenth
-- shrine the count stays at 10 until Enpa-Deia Pema hears of the pilgrimage, which sets the 11 (D-WM3, as TibiaWiki).
-- The player is a stand-in (a knight that has never started: storage -1, level 6), the shrine item too; no real
-- character, item or storage changes. No bots (run.ps1 p4_wheel_shrines).
local SCRIPT = "data-otservbr-global/scripts/quests/the_way_of_the_monk/shrines.lua"
local SHRINES_COUNT = 49102 -- STORAGEVALUE_WAY_OF_THE_MONK_SHRINES_COUNT (utils/const.hpp): what the engine reads
local ORDER_REFUSAL = "The Three-Fold Path dictates the order"

-- a character who is not a monk: what the script asks of a player, recorded
local function standIn(vocationId, level)
	local p = { storage = {}, level = level, texts = {}, experience = 0, items = 0, spells = 0, kvWrites = 0, achievements = {}, titles = {} }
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
		return {
			getId = function()
				return vocationId
			end,
			getBaseId = function()
				return vocationId > 4 and vocationId - 4 or vocationId
			end,
		}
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
			get = function()
				return nil
			end,
			set = function()
				p.kvWrites = p.kvWrites + 1
			end,
		}
	end
	-- (every vocation's rewards at the tenth shrine)
	function p:addAchievement(name)
		self.achievements[#self.achievements + 1] = name
	end
	function p:addTitle(id)
		self.titles[#self.titles + 1] = id
	end
	return p
end

local function shrineItem()
	local item = { transforms = {} }
	function item:getId()
		return 50244 -- lit (a shrine just used): the script leaves its look alone
	end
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

		-- a shrine used: the count after it and the text the player got (the script answers "handled" either way)
		local function use(p, index)
			local before = #p.texts
			local handled = shrines.onUse(p, shrineItem(), Position(list[index].pos.x, list[index].pos.y, list[index].pos.z), nil, nil, false)
			return handled, p.texts[#p.texts] ~= nil and #p.texts > before and p.texts[#p.texts] or "(no text)"
		end

		-- a knight who never started, at Guidance (level 6): honoured, the count starts at 2, 300 experience
		local knight = standIn(4, 6)
		local handled, text = use(knight, 1)
		t.check(handled and knight:getStorageValue(SHRINES_COUNT) == 2 and text:find("You honour the ways of the Merudri at the shrine of Guidance", 1, true) ~= nil and knight.experience == 300,
			string.format("Guidance, a knight who never started (storage -1, level 6): storage %d (want 2), %d experience; %s", knight:getStorageValue(SHRINES_COUNT), knight.experience, text))
		-- Tranquility below its level 20: refused (the shrine's message, nothing else), nothing changes
		handled, text = use(knight, 2)
		t.check(handled and knight:getStorageValue(SHRINES_COUNT) == 2 and text:find(ORDER_REFUSAL, 1, true) ~= nil,
			string.format("Tranquility at level 6 (needs 20): refused, storage %d; %s", knight:getStorageValue(SHRINES_COUNT), text))
		-- Respect out of order (on step 2, at a level that is high enough): refused
		knight.level = 30
		handled, text = use(knight, 3)
		t.check(handled and knight:getStorageValue(SHRINES_COUNT) == 2 and text:find(ORDER_REFUSAL, 1, true) ~= nil,
			string.format("Respect on step 2 at level 30: refused (the order), storage %d; %s", knight:getStorageValue(SHRINES_COUNT), text))
		-- a second character who never started cannot begin anywhere but the first shrine
		local late = standIn(8, 300)
		use(late, 2)
		t.check(late:getStorageValue(SHRINES_COUNT) == -1, string.format("Tranquility first, an Elite Knight at level 300: refused, storage %d (want -1)", late:getStorageValue(SHRINES_COUNT)))

		-- the rest in order, each at its own level: 10 after the tenth, the report to Pema then sets the 11
		local walked = {}
		for index = 2, #list do
			knight.level = list[index].level
			local before = knight:getStorageValue(SHRINES_COUNT)
			use(knight, index)
			local after = knight:getStorageValue(SHRINES_COUNT)
			local okStep = (index < #list and after == index + 1) or (index == #list and after == 10 and knight:getStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.Missions.TreeFoldPath) == 3)
			walked[#walked + 1] = list[index].name .. (okStep and " ok" or (" REFUSED (" .. before .. "->" .. after .. ")"))
		end
		t.check(knight:getStorageValue(SHRINES_COUNT) == 10, string.format("the other nine in order at their levels: storage %d (want 10 until the report): %s", knight:getStorageValue(SHRINES_COUNT), table.concat(walked, ", ")))
		TheWayOfTheMonk.pilgrimage(knight)
		t.check(knight:getStorageValue(SHRINES_COUNT) == 11, "the report to Enpa-Deia Pema: storage " .. knight:getStorageValue(SHRINES_COUNT) .. " (want 11, which the engine counts as the quest done)")
		-- a knight's reward is the experience (and at the tenth the achievement and the title); the items, spells and attack
		-- bonus are the monk's
		t.check(knight.items == 0 and knight.spells == 0 and knight.kvWrites == 0 and knight.experience == 847800 and knight.achievements[1] == "Hope of the Merudri" and knight.titles[1] == 95,
			string.format("a knight got %d experience, the achievement and the title, and no monk rewards (%d items, %d spells, %d attack bonus writes)", knight.experience, knight.items, knight.spells, knight.kvWrites))
		-- a shrine used again after the last: refused
		use(knight, #list)
		t.check(knight:getStorageValue(SHRINES_COUNT) == 11 and #knight.titles == 1, "Eternity again after the last shrine: refused, storage " .. knight:getStorageValue(SHRINES_COUNT))
	end)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
