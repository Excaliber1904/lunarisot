-- Lunaris Client Exaltation Forge suite, server side (the forge chat, deploy/FORGE-CHAT-PROMPT.md). Runs while a test
-- build of the Lunaris Client plays "Forge Tester" with the client timeline deploy/ltc/feasibility/forge_suite.lua (same
-- seconds, counted from the character's login), via deploy/ltc/feasibility/forge-run.ps1.
--
-- Round 1 (T+3), the crash the owner hit (C1): the character stands in front of the Adventurers' Guild's forge with
--   items for every tab, dust, slivers, cores and gold in the bank; the forge opens as using it does
--   (player:openForge()). The client clicks every item picture in every tab in every control mode.
-- Round 2 (T+52), our engine's forge fixes (deploy/canary/fixes: 00-upstream-4010, -4120, e04, e05, e09, e15): case by
--   case the server sets the scene, says "[forge-suite] go <case>" and the client sends a forge request as a modified
--   client could (g_game.forgeRequest with any values); 3 s later the server compares the character's items, dust and
--   gold with the expected change. Refused cases must change nothing.
-- Round 3 (T+140), the engine-wide fixes (speech, balances, the forge list, the Cyclopedia, the dust limit and maths,
--   the Store inbox). Round 4 (T+200), the Lunaris Client's forge window (deploy/ltc/fixes/forge-window.diff): the
--   client works the window as a player does and the server checks what the real requests changed.
-- The character's rows (character, items, storages, forge history) are copied before and put back by forge-run.ps1.
local NAME = "Forge Tester"
local FORGE_SQUARE = Position(32208, 32275, 7) -- in front of the Adventurers' Guild's forge (pieces 32207-32210, 32272-32274)
local AWAY_SQUARE = Position(32208, 32279, 7) -- 4 squares south of it (walkable)
local SLIVER, CORE, ROPE = 37109, 37110, 3003
local BANK = 20000000000 -- (20 billion: the class 4 prices above 2^31 are tested from it)
local SOULSHANKS, SOULSTRIDER, SOULWALKERS, FALCON_GREAVES = 34092, 34093, 34097, 28720 -- class 4: legs, legs, boots, legs
local MAGMA_LEGS, TERRA_LEGS, PLATE_LEGS = 821, 812, 3557 -- class 2, class 2, class 1

-- the round 1 items: id, tier, count, what for
local ITEMS = {
	{ SOULSHANKS, 0, 2, "Soulshanks: a class 4 fusion pair" },
	{ SOULSTRIDER, 0, 1, "Soulstrider: a class 4 convergence partner (legs)" },
	{ FALCON_GREAVES, 2, 1, "Falcon Greaves tier 2: a class 4 transfer donor (legs)" },
	{ MAGMA_LEGS, 0, 2, "Magma Legs: a class 2 fusion pair" },
	{ TERRA_LEGS, 2, 1, "Terra Legs tier 2: a class 2 transfer donor" },
	{ PLATE_LEGS, 0, 1, "Plate Legs: class 1" },
}

return function(t)
	local start
	local freeCapacity -- (the no-capacity case puts it back)
	local function player()
		return Player(NAME)
	end
	local function at(seconds, label, fn)
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), function(t)
			local p = player()
			if not p then
				t.log(string.format("T+%s %s: %s is not online", tostring(seconds), label, NAME))
				return
			end
			-- (a step returns a text when it passed, or false and what it found; nothing: a step without a check)
			local ok, err, found = pcall(fn, p)
			if not ok or err == false then
				t.check(false, string.format("T+%s %s%s", tostring(seconds), label, ok and (found and (": " .. tostring(found)) or "") or (": " .. tostring(err))))
			elseif type(err) == "string" then
				t.check(true, string.format("T+%s %s: %s", tostring(seconds), label, err))
			else
				t.log(string.format("T+%s %s", tostring(seconds), label))
			end
		end)
	end
	-- the same, a number of milliseconds after now (round 2 counts from each case's own start)
	local function later(ms, label, fn)
		t.after(ms, function(t)
			local p = player()
			if not p then
				t.log(label .. ": " .. NAME .. " is not online")
				return
			end
			local ok, err, found = pcall(fn, p)
			if not ok or err == false then
				t.check(false, label .. (ok and (found and (": " .. tostring(found)) or "") or (": " .. tostring(err))))
			elseif type(err) == "string" then
				t.check(true, label .. ": " .. err)
			end
		end)
	end

	local function backpackOf(p)
		local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
		if not backpack then
			backpack = p:addItem(2854, 1, false, 1, CONST_SLOT_BACKPACK) -- (a backpack)
		end
		return backpack
	end

	-- the backpack emptied, then these items (id, tier, count) and resources in it
	local function stock(p, entries, dust, cores, slivers)
		local backpack = backpackOf(p)
		for _, item in ipairs(backpack:getItems(false)) do
			item:remove()
		end
		for _, entry in ipairs(entries) do
			for _ = 1, entry[3] do
				local item = backpack:addItem(entry[1], 1)
				if item and entry[2] > 0 then
					item:setTier(entry[2])
				end
			end
		end
		if cores and cores > 0 then
			backpack:addItem(CORE, cores)
		end
		if slivers and slivers > 0 then
			backpack:addItem(SLIVER, slivers)
		end
		p:setForgeDusts(dust or 200)
		p:setBankBalance(BANK)
	end

	-- what the character holds: dust, gold (carried and banked), every item in the backpack (chests' contents too) by
	-- id:tier
	local function snapshot(p)
		local items = {}
		for _, item in ipairs(backpackOf(p):getItems(true)) do
			local key = item:getId() .. ":" .. item:getTier()
			items[key] = (items[key] or 0) + item:getCount()
		end
		return { dust = p:getForgeDusts(), gold = p:getMoney() + p:getBankBalance(), items = items }
	end

	-- the change between two snapshots as a sorted text: "dust -100; gold -8000000; 34092:0 -2; 34092:1 +1; 37561:0 +1"
	local function change(before, after)
		local parts = {}
		if after.dust ~= before.dust then
			parts[#parts + 1] = string.format("dust %+d", after.dust - before.dust)
		end
		if after.gold ~= before.gold then
			parts[#parts + 1] = string.format("gold %+.0f", after.gold - before.gold)
		end
		local keys = {}
		for key in pairs(before.items) do
			keys[key] = true
		end
		for key in pairs(after.items) do
			keys[key] = true
		end
		local list = {}
		for key in pairs(keys) do
			local delta = (after.items[key] or 0) - (before.items[key] or 0)
			if delta ~= 0 then
				list[#list + 1] = string.format("%s %+d", key, delta)
			end
		end
		table.sort(list)
		for _, entry in ipairs(list) do
			parts[#parts + 1] = entry
		end
		return #parts > 0 and table.concat(parts, "; ") or "nothing"
	end

	local function goTo(p, pos)
		p:teleportTo(pos)
		return p:getPosition() == pos
	end

	local function go(p, case)
		p:sendTextMessage(MESSAGE_LOOK, "[forge-suite] go " .. case)
	end

	local function round1()
		at(3, "set up at the forge", function(p)
			goTo(p, FORGE_SQUARE)
			if p:getPosition() ~= FORGE_SQUARE then
				return false, "not at the forge square"
			end
			local entries = {}
			for _, entry in ipairs(ITEMS) do
				entries[#entries + 1] = { entry[1], entry[2], entry[3] }
			end
			-- (there is no setter for the dust limit)
			local level = p:getForgeDustLevel()
			if level < 225 then
				p:addForgeDustLevel(225 - level)
			elseif level > 225 then
				p:removeForgeDustLevel(level - 225)
			end
			stock(p, entries, 200, 12, 100)
			local made = {}
			for _, item in ipairs(backpackOf(p):getItems(false)) do
				if item:getClassification() > 0 then
					made[#made + 1] = string.format("%d(t%d,c%d)", item:getId(), item:getTier(), item:getClassification())
				end
			end
			return string.format("at %d,%d,%d; items %s; dust %d/%d, bank %.0f", FORGE_SQUARE.x, FORGE_SQUARE.y, FORGE_SQUARE.z,
				table.concat(made, " "), p:getForgeDusts(), p:getForgeDustLevel(), p:getBankBalance())
		end)
		at(4, "the forge opens (as using it does)", function(p)
			p:openForge()
			return "player:openForge()"
		end)
	end

	-- Round 2: each case is { name, set up (at the forge unless it says otherwise), the expected change or a list of the
	-- possible ones (a fusion's roll), a description }. The client sends the request of the same number (forge_suite.lua)
	-- when it sees "[forge-suite] go <number>".
	local SHANKS2 = { { SOULSHANKS, 0, 2 } }
	local fusionOutcomes = {
		-- (normal fusion of two tier 0 class 4 items, no cores: 100 dust and 8,000,000 gold unless a bonus keeps them)
		["failed: the first item kept, the second consumed"] = "dust -100; gold -8000000; 34092:0 -1; 37561:0 +1",
		["success"] = "dust -100; gold -8000000; 34092:0 -2; 34092:1 +1; 37561:0 +1",
		["success, the dust kept (bonus 1)"] = "gold -8000000; 34092:0 -2; 34092:1 +1; 37561:0 +1",
		["success, the gold kept (bonus 3)"] = "dust -100; 34092:0 -2; 34092:1 +1; 37561:0 +1",
		["success, the second item kept (bonus 4 or 5)"] = "dust -100; gold -8000000; 34092:0 -1; 34092:1 +1; 37561:0 +1",
		["success, the second item a tier higher (bonus 6)"] = "dust -100; gold -8000000; 34092:0 -2; 34092:1 +2; 37561:0 +1",
		["success, two tiers (bonus 7)"] = "dust -100; gold -8000000; 34092:0 -2; 34092:2 +1; 37561:0 +1",
	}
	local cases = {
		{ "r2_no_session", function(p)
			goTo(p, FORGE_SQUARE)
			p:closeForge() -- (no forge used: the session the earlier rounds opened ends)
			stock(p, SHANKS2, 200)
		end, "nothing", "a fusion with no forge used is refused (E4)" },
		{ "r2_too_far", function(p)
			goTo(p, FORGE_SQUARE)
			stock(p, SHANKS2, 200)
			p:openForge()
			goTo(p, AWAY_SQUARE)
		end, "nothing", "a fusion 4 squares away from the forge used is refused (E4)" },
		{ "r2_conversion_anywhere", function(p)
			goTo(p, AWAY_SQUARE)
			p:closeForge()
			stock(p, {}, 200)
		end, "dust -60; 37109:0 +3", "dust into slivers away from a forge works (real Tibia since 14.10, D62)" },
		{ "r2_fusion_two_kinds", function(p)
			goTo(p, FORGE_SQUARE)
			stock(p, { { SOULSHANKS, 0, 1 }, { SOULSTRIDER, 0, 1 } }, 200)
			p:openForge()
		end, "nothing", "a normal fusion of two different items is refused (E5)" },
		{ "r2_convergence_class2", function(p)
			stock(p, { { MAGMA_LEGS, 0, 2 } }, 200)
			p:openForge()
		end, "nothing", "a convergence fusion of class 2 items is refused (E5: it cost 0 gold)" },
		{ "r2_convergence_two_slots", function(p)
			stock(p, { { SOULSHANKS, 0, 1 }, { SOULWALKERS, 0, 1 } }, 200)
			p:openForge()
		end, "nothing", "a convergence fusion of legs with boots is refused (E5)" },
		{ "r2_fusion_no_classification", function(p)
			stock(p, { { ROPE, 0, 2 } }, 200)
			p:openForge()
		end, "nothing", "a fusion of two ropes (no classification: any tier 0 item was taken) is refused (E5)" },
		{ "r2_convergence_transfer_class2", function(p)
			stock(p, { { TERRA_LEGS, 2, 1 }, { MAGMA_LEGS, 0, 1 } }, 200, 5)
			p:openForge()
		end, "nothing", "a convergence transfer of class 2 items is refused (E5: it cost 0 gold, no tier lost)" },
		{ "r2_transfer_class4_to_class1", function(p)
			stock(p, { { FALCON_GREAVES, 2, 1 }, { PLATE_LEGS, 0, 1 } }, 200, 5)
			p:openForge()
		end, "nothing", "a transfer from class 4 to class 1 is refused (#4120)" },
		{ "r2_transfer_two_slots", function(p)
			stock(p, { { FALCON_GREAVES, 2, 1 }, { SOULWALKERS, 0, 1 } }, 200, 5)
			p:openForge()
		end, "nothing", "a normal transfer from legs to boots is refused (E5: changing slots is convergence)" },
		{ "r2_fusion_past_class_max", function(p)
			stock(p, { { TERRA_LEGS, 2, 2 } }, 200)
			p:openForge()
		end, "nothing", "a fusion of class 2 items at tier 2 (their maximum) is refused (E5)" },
		{ "r2_fusion", function(p)
			stock(p, SHANKS2, 200)
			p:openForge()
		end, fusionOutcomes, "a normal fusion of two Soulshanks: both used once, a chest that holds the result (E1)" },
		{ "r2_convergence_fusion", function(p)
			stock(p, { { SOULSHANKS, 0, 1 }, { SOULSTRIDER, 0, 1 } }, 200)
			p:openForge()
		end, "dust -130; gold -55000000; 34092:0 -1; 34092:1 +1; 34093:0 -1; 37561:0 +1",
			"a convergence fusion of two different legs, one copy each: 130 dust, 55,000,000 gold, the first item tier 1" },
		{ "r2_transfer", function(p)
			stock(p, { { FALCON_GREAVES, 2, 1 }, { SOULSHANKS, 0, 1 } }, 200, 3)
			p:openForge()
		end, "dust -100; gold -20000000; 28720:2 -1; 34092:0 -1; 34092:1 +1; 37110:0 -1; 37561:0 +1",
			"a transfer from a tier 2 class 4 donor: 20,000,000 gold (the donor tier's price, #4120), 1 core, 100 dust" },
		{ "r2_convergence_transfer", function(p)
			stock(p, { { FALCON_GREAVES, 2, 1 }, { SOULWALKERS, 0, 1 } }, 200, 3)
			p:openForge()
		end, "dust -160; gold -165000000; 28720:2 -1; 34097:0 -1; 34097:2 +1; 37110:0 -2; 37561:0 +1",
			"a convergence transfer from legs to boots: 165,000,000 gold, 2 cores, 160 dust, the tier kept" },
		{ "r2_transfer_class2", function(p)
			stock(p, { { TERRA_LEGS, 2, 1 }, { MAGMA_LEGS, 0, 1 } }, 200, 3)
			p:openForge()
		end, "dust -100; gold -5000000; 37110:0 -1; 37561:0 +1; 812:2 -1; 821:0 -1; 821:1 +1",
			"a transfer from a tier 2 class 2 donor: 5,000,000 gold (TibiaWiki), 1 core, 100 dust" },
		{ "r2_conversions_no_capacity", function(p)
			stock(p, {}, 200, 0, 60)
			-- (no free capacity: the base is lowered by what is free, and put back after the check)
			freeCapacity = p:getFreeCapacity()
			p:setCapacity(p:getCapacity() - freeCapacity)
		end, "nothing", "with no free capacity, dust into slivers and slivers into a core change nothing (E9)" },
	}

	-- round 2's timeline: one case every 4 s from T+52 (the burst case last)
	local R2, STEP = 52, 4
	local function round2()
		for index, case in ipairs(cases) do
			local name, setUp, expected, what = case[1], case[2], case[3], case[4]
			at(R2 + (index - 1) * STEP, name .. ": set up", function(p)
				setUp(p)
				local before = snapshot(p)
				go(p, index)
				later(3000, string.format("T+%d %s", R2 + (index - 1) * STEP + 3, name), function(p)
					local found = change(before, snapshot(p))
					if name == "r2_conversions_no_capacity" then
						-- (and nothing on the floor; the capacity back)
						local tile = Tile(p:getPosition())
						local onFloor = tile and ((tile:getItemCountById(SLIVER) or 0) + (tile:getItemCountById(CORE) or 0)) or 0
						p:setCapacity(p:getCapacity() + (freeCapacity or 0))
						local note = string.format(" (free capacity was %d, %d again)", freeCapacity or 0, p:getFreeCapacity())
						if onFloor > 0 then
							return false, found .. "; " .. onFloor .. " on the floor" .. note
						end
						return found == expected and (what .. ": " .. found .. note), what .. ": expected " .. expected .. ", found " .. found .. note
					end
					if type(expected) == "table" then
						for outcome, text in pairs(expected) do
							if found == text then
								return what .. ": " .. outcome
							end
						end
						return false, what .. ": unexpected change " .. found
					end
					return found == expected and (what .. ": " .. found), what .. ": expected " .. expected .. ", found " .. found
				end)
			end)
		end
		-- the burst: 99 dust (one too few), the forge open again every 200 ms, the client sends a normal fusion every
		-- 260 ms for about 11 s. Before e05 a success that rolled "dust not used" skipped the dust check, so a client
		-- that resent fast enough got fusions without the dust (about 8% of the tries)
		local burstAt = R2 + #cases * STEP
		at(burstAt, "r2_burst: set up", function(p)
			goTo(p, FORGE_SQUARE)
			stock(p, SHANKS2, 99)
			local before = snapshot(p)
			for i = 0, 60 do
				later(i * 200, "r2_burst: the forge again", function(p)
					p:openForge()
				end)
			end
			go(p, #cases + 1)
			later(13000, string.format("T+%d r2_burst", burstAt + 13), function(p)
				local found = change(before, snapshot(p))
				return found == "nothing" and "about 40 fusions sent with 99 dust: none taken (the dust is checked whatever the roll, E5)", "changed: " .. found
			end)
		end)
		return burstAt + 15
	end

	-- Round 3 (T+140), the engine-wide fixes, case by case on "go <100 + n>" as round 2: speech while paralysed (#4058),
	-- the balances after a prey card and a task point (e03), one balance update after items are added (e11), the Cyclopedia's
	-- transcendence (e14), a forge list past 255 entries (e03), the dust limit up to 325 (D62), the dust maths and the
	-- Store inbox (e15)
	local R3, STEP3 = 140, 6
	local CLASS4 = { 28719, 34094, 34095, 50254, 34084, 10201, 34097, 34098, 34086, 34087, 34088, 34089, 28714, 28720, 34092,
		34093, 28716, 34091, 34082, 34083, 28717, 3389, 3246 }
	local CLASS3 = { 3397, 3339, 13997, 29424, 27647, 27649 }
	local CLASS2 = { 3381, 3386, 3388, 3567, 3302, 3328, 3079, 3556, 3322, 3333, 3348, 3356, 3385, 3387, 3391, 3382, 3295,
		13993, 10323, 3554, 4033, 13999, 16111, 3364, 812, 821 }
	local saved = {}
	local round3 = {
		{ "r3_speech_paralysed", function(p)
			goTo(p, FORGE_SQUARE)
			stock(p, {}, 200)
			p:addMana(p:getMaxMana() - p:getMana())
			saved.mana = p:getMana()
			-- (a step while paralysed sets the walk delay; the client steps south, then speaks and casts within it)
			local paralyze = Condition(CONDITION_PARALYZE)
			paralyze:setParameter(CONDITION_PARAM_TICKS, 20000)
			paralyze:setFormula(-0.9, 0, -0.9, 0)
			p:addCondition(paralyze)
		end, function(p)
			local spent = saved.mana - p:getMana()
			p:removeCondition(CONDITION_PARALYZE)
			goTo(p, FORGE_SQUARE)
			return spent >= 20 and string.format("exura ico cast right after a paralysed step: %d mana spent (#4058)", spent),
				string.format("mana spent %d (the spell said in the walk delay was dropped)", spent)
		end },
		{ "r3_balances_after_prey_card", function(p)
			stock(p, {}, 200, 5, 77)
			-- (the forge's full update gives the client 77 slivers and 5 cores; then a prey card and a hunting task point
			-- come with their own balance update, which sent 0 dust, 0 slivers and 0 cores)
			p:openForge()
			later(1000, "r3_balances_after_prey_card: a prey card and a task point", function(p)
				p:addPreyCards(1)
				p:addTaskHuntingPoints(1)
			end)
		end, function()
			return "a prey card and a hunting task point added (the client checks its dust, sliver and core balances)"
		end },
		{ "r3_item_balance_updates", function(p)
			stock(p, {}, 200)
			later(800, "r3_item_balance_updates: 1,000 gold added", function(p)
				p:addItem(3031, 1000)
			end)
		end, function(p)
			local gold = p:getItemCount(3031)
			return gold == 1000 and "1,000 gold coins added in 10 stacks (the client counts the messages)", "gold coins " .. gold
		end },
		{ "r3_cyclopedia_transcendence", function(p)
			stock(p, {}, 200)
			local legs = p:getSlotItem(CONST_SLOT_LEGS)
			if legs then
				legs:remove()
			end
			local greaves = p:addItem(FALCON_GREAVES, 1, false, 1, CONST_SLOT_LEGS)
			if greaves then
				greaves:setTier(2)
			end
		end, function(p)
			local legs = p:getSlotItem(CONST_SLOT_LEGS)
			local tier = legs and legs:getTier() or -1
			if legs then
				legs:remove()
			end
			return tier == 2 and "Falcon Greaves tier 2 worn (the client reads the Cyclopedia's misc stats), taken off again", "legs tier " .. tier
		end },
		{ "r3_dust_limit_325", function(p)
			stock(p, {}, 260)
			local level = p:getForgeDustLevel()
			if level < 300 then
				p:addForgeDustLevel(300 - level)
			elseif level > 300 then
				p:removeForgeDustLevel(level - 300)
			end
			saved.level = p:getForgeDustLevel()
			saved.dust = p:getForgeDusts()
		end, function(p)
			local raised = p:getForgeDustLevel() - saved.level
			local spent = saved.dust - p:getForgeDusts()
			-- then the maximum: refused at 325
			p:addForgeDustLevel(325 - p:getForgeDustLevel())
			return raised == 1 and spent == 225 and "the limit raised from 300 to 301 for 225 dust (forgeMaxDust 325, D62)",
				string.format("raised by %d for %d dust", raised, spent)
		end },
		{ "r3_dust_maths", function(p)
			p:setForgeDusts(50)
			p:removeForgeDusts(1000)
			local dust = p:getForgeDusts()
			local level = p:getForgeDustLevel()
			p:removeForgeDustLevel(level + 1000)
			local levelAfter = p:getForgeDustLevel()
			p:addForgeDustLevel(225)
			p:setForgeDusts(200)
			return dust == 0 and levelAfter == 0 and "removing more dust or limit than there is leaves 0, not 18 quintillion (e15)",
				string.format("dust %.0f, limit %.0f", dust, levelAfter)
		end, function(p)
			return string.format("dust %d, limit %d again", p:getForgeDusts(), p:getForgeDustLevel())
		end },
		{ "r3_store_inbox", function(p)
			stock(p, {}, 200)
			local inbox = p:getStoreInbox()
			if inbox then
				for _ = 1, 2 do
					inbox:addItem(SOULSHANKS, 1)
				end
			end
			saved.inbox = inbox and inbox:getItemCountById(SOULSHANKS) or 0
			p:openForge()
		end, function(p)
			local inbox = p:getStoreInbox()
			local left = inbox and inbox:getItemCountById(SOULSHANKS) or 0
			if inbox then
				for _, item in ipairs(inbox:getItems(false)) do
					if item:getId() == SOULSHANKS then
						item:remove()
					end
				end
			end
			return saved.inbox == 2 and left == 2 and "two Soulshanks in the Store inbox: not listed, a fusion of them refused, both still there (e15)",
				string.format("inbox had %d, %d left", saved.inbox or 0, left)
		end },
		{ "r3_big_forge_list", function(p)
			stock(p, {}, 200)
			saved.free = p:getFreeCapacity()
			p:setCapacity(p:getCapacity() + 100000000) -- (600 items: room for their weight, put back after)
			-- (20 bags in the backpack, each with a bag inside: room for 780 items, filled in order)
			local backpack = backpackOf(p)
			local bags = {}
			for _ = 1, 20 do
				local outer = backpack:addItem(2854, 1)
				if outer then
					local inner = outer:addItem(2854, 1)
					bags[#bags + 1] = inner
					bags[#bags + 1] = outer
				end
			end
			local current, pairCount = 1, 0
			local function put(id, tier)
				while bags[current] and bags[current]:getEmptySlots(false) == 0 do
					current = current + 1
				end
				local item = bags[current] and bags[current]:addItem(id, 1)
				if item and tier > 0 then
					item:setTier(tier)
				end
			end
			local function pair(id, tier)
				put(id, tier)
				put(id, tier)
				pairCount = pairCount + 1
			end
			for _, id in ipairs(CLASS4) do
				for tier = 0, 9 do
					pair(id, tier)
				end
			end
			for _, id in ipairs(CLASS3) do
				for tier = 0, 2 do
					pair(id, tier)
				end
			end
			for _, id in ipairs(CLASS2) do
				for tier = 0, 1 do
					pair(id, tier)
				end
			end
			-- (what was really made: every item of a classification in the bags, by id and tier)
			local made = {}
			for _, item in ipairs(backpack:getItems(true)) do
				if item:getClassification() > 0 then
					local key = item:getId() .. ":" .. item:getTier()
					made[key] = (made[key] or 0) + 1
				end
			end
			local fusable = 0
			for _, count in pairs(made) do
				if count >= 2 then
					fusable = fusable + 1
				end
			end
			saved.pairs = fusable
			p:openForge()
			return string.format("%d pairs made, %d fusable kinds in the bags (the client counts its fusion list)", pairCount, fusable)
		end, function(p)
			stock(p, {}, 200)
			p:setCapacity(p:getCapacity() - 100000000)
			return string.format("%d fusable pairs sent in one forge list, then taken out again", saved.pairs or 0)
		end },
	}

	local function round3Schedule()
		for index, case in ipairs(round3) do
			local name, setUp, check = case[1], case[2], case[3]
			local when = R3 + (index - 1) * STEP3
			at(when, name .. ": set up", function(p)
				local result = setUp(p)
				if name == "r3_big_forge_list" and saved.pairs then
					p:sendTextMessage(MESSAGE_LOOK, "[forge-suite] expect " .. saved.pairs)
				end
				go(p, 100 + index)
				if type(result) == "string" then
					return result
				end
			end)
			at(when + 4, name, check)
		end
		return R3 + #round3 * STEP3
	end

	-- Round 4 (T+200), the Lunaris Client's forge window (deploy/ltc/fixes/forge-window.diff): the server sets each scene
	-- and says "go <200 + n>"; the client works the window as a player does (its own select, tab and action functions,
	-- the side button) and checks what it shows; the server checks what the real requests changed. Each case is
	-- { name, set up, seconds until the next case, check (seconds after the set up, the expected change or a list) }
	local R4 = 200
	local fusionTier7 = {
		-- (a fusion of two tier 7 class 4 items, no cores: 100 dust and 2,500,000,000 gold unless a bonus keeps them; the
		-- result goes into an Exaltation Chest)
		["failed: the second item lost a tier"] = "dust -100; gold -2500000000; 34092:6 +1; 34092:7 -1; 37561:0 +1",
		["success"] = "dust -100; gold -2500000000; 34092:7 -2; 34092:8 +1; 37561:0 +1",
		["success, the dust kept (bonus 1)"] = "gold -2500000000; 34092:7 -2; 34092:8 +1; 37561:0 +1",
		["success, the gold kept (bonus 3)"] = "dust -100; 34092:7 -2; 34092:8 +1; 37561:0 +1",
		["success, the second item kept a tier lower (bonus 4)"] = "dust -100; gold -2500000000; 34092:6 +1; 34092:7 -2; 34092:8 +1; 37561:0 +1",
		["success, the second item kept (bonus 5)"] = "dust -100; gold -2500000000; 34092:7 -1; 34092:8 +1; 37561:0 +1",
		["success, the second item a tier higher (bonus 6)"] = "dust -100; gold -2500000000; 34092:7 -2; 34092:8 +2; 37561:0 +1",
		["success, two tiers (bonus 7)"] = "dust -100; gold -2500000000; 34092:7 -2; 34092:9 +1; 37561:0 +1",
	}
	local round4 = {
		{ "r4_exact_price_fusion", function(p)
			goTo(p, FORGE_SQUARE)
			stock(p, { { SOULSHANKS, 7, 2 } }, 200)
			p:openForge()
		end, 7, 5, fusionTier7, "two tier 7 Soulshanks fused through the window at 2,500,000,000 gold (C2: the price arrived cut to 32 bits)" },
		{ "r4_exact_price_convergence_transfer", function(p)
			stock(p, { { FALCON_GREAVES, 6, 1 }, { SOULWALKERS, 0, 1 } }, 200, 30)
			p:openForge()
		end, 8, 6, "dust -160; gold -5250000000; 28720:6 -1; 34097:0 -1; 34097:6 +1; 37110:0 -25; 37561:0 +1",
			"a convergence transfer from tier 6 legs to boots through the window: 5,250,000,000 gold, 25 cores, 160 dust (C2)" },
		{ "r4_remote_window", function(p)
			goTo(p, AWAY_SQUARE)
			p:closeForge()
			stock(p, {}, 60)
		end, 7, 5, "dust -60; 37109:0 +3", "the side button away from a forge: dust into slivers with exactly 60 dust (C3, D62)" },
		{ "r4_dust_full_glow", function(p)
			goTo(p, FORGE_SQUARE)
			stock(p, {}, 200)
			p:setForgeDusts(p:getForgeDustLevel())
			-- (the forge's list tells the client the limit: the Lua setters of round 3 changed it without telling)
			p:openForge()
			later(3000, "r4_dust_full_glow: one dust below the limit", function(p)
				p:setForgeDusts(p:getForgeDustLevel() - 1)
			end)
			return string.format("dust %d of %d", p:getForgeDusts(), p:getForgeDustLevel())
		end, 7 },
		{ "r4_convergence_pair", function(p)
			stock(p, { { SOULSHANKS, 0, 1 }, { SOULSTRIDER, 0, 1 }, { SOULWALKERS, 0, 1 } }, 200)
			p:openForge()
		end, 8, 6, "dust -130; gold -55000000; 34092:0 -1; 34092:1 +1; 34093:0 -1; 37561:0 +1",
			"a convergence fusion of two different legs, one copy each, through the window (C3: it asked for two copies)" },
		{ "r4_convergence_dust", function(p)
			stock(p, { { SOULSHANKS, 0, 1 }, { SOULSTRIDER, 0, 1 }, { FALCON_GREAVES, 2, 1 }, { SOULWALKERS, 0, 1 } }, 129, 5)
			p:openForge()
		end, 6, 4, "nothing", "with 129 dust the window offers no convergence fusion (130) or transfer (160)" },
		{ "r4_refusal_box", function(p)
			stock(p, { { SOULSHANKS, 0, 1 }, { SOULSTRIDER, 0, 1 } }, 200)
			p:openForge()
		end, 7, 5, "nothing", "a refused request: the forge's message box, the window closed, nothing taken" },
		{ "r4_history_pages", function()
		end, 7 },
		{ "r4_result_window", function()
		end, 10 },
		{ "r4_window_memory", function()
		end, 13 },
		{ "r4_cyclopedia_labels", function()
		end, 3 },
		-- (66 s: three window sizes, and since client chat 3, 2026-10-07, each tab's 40 description texts at each size,
		-- 0.3 s each; the client's forge_suite.lua takes about 62 s)
		{ "r4_layout", function(p)
			goTo(p, FORGE_SQUARE)
			local entries = {}
			for _, entry in ipairs(ITEMS) do
				entries[#entries + 1] = { entry[1], entry[2], entry[3] }
			end
			stock(p, entries, 200, 12, 100)
			p:openForge()
		end, 66 },
	}

	local function round4Schedule()
		local when = R4
		for index, case in ipairs(round4) do
			local name, setUp, length, checkAt, expected, what = case[1], case[2], case[3], case[4], case[5], case[6]
			local before
			at(when, name .. ": set up", function(p)
				local result = setUp(p)
				before = snapshot(p)
				go(p, 200 + index)
				if type(result) == "string" then
					return result
				end
			end)
			if checkAt then
				at(when + checkAt, name, function(p)
					local found = change(before, snapshot(p))
					if type(expected) == "table" then
						for outcome, text in pairs(expected) do
							if found == text then
								return what .. ": " .. outcome
							end
						end
						return false, what .. ": unexpected change " .. found
					end
					return found == expected and (what .. ": " .. found), what .. ": expected " .. expected .. ", found " .. found
				end)
			end
			when = when + length
		end
		at(when, "round 4 over", function(p)
			goTo(p, FORGE_SQUARE)
			p:closeForge()
			stock(p, {}, 200)
			return "the backpack emptied, 200 dust"
		end)
		return when
	end

	local function schedule()
		round1()
		local done = round2()
		-- (the dust back to a plain state: round 3 starts from here)
		at(done, "round 2 over", function(p)
			goTo(p, FORGE_SQUARE)
			stock(p, {}, 200)
			return "the backpack emptied, 200 dust"
		end)
		round3Schedule()
		done = round4Schedule()
		t.after(math.max(0, (start + done + 15) * 1000 - os.time() * 1000), function(t)
			t.done()
		end)
	end

	local waited = 0
	local function wait(t)
		if player() then
			start = os.time()
			t.log(NAME .. " logged in, starting the timeline")
			return schedule()
		end
		waited = waited + 1
		if waited > 240 then
			t.check(false, NAME .. " logged in within 120 s")
			return t.done()
		end
		t.after(500, wait)
	end
	t.after(0, wait)
end
