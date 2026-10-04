-- Lunaris Client Exaltation Forge suite, server side (the forge chat, deploy/FORGE-CHAT-PROMPT.md). Runs while a test
-- build of the Lunaris Client plays "Forge Tester" with the client timeline deploy/ltc/feasibility/forge_suite.lua (same
-- seconds, counted from the character's login), via deploy/ltc/feasibility/forge-run.ps1.
--
-- Round 1 (T+3), the crash the owner hit (C1): the character stands in front of the Adventurers' Guild's forge with
--   items for every tab (two Soulshanks, a Soulstrider, a tier 2 Falcon Greaves, two Magma Legs, a tier 2 Terra Legs,
--   Plate Legs), dust, slivers, cores and gold in the bank; the forge opens as using it does (player:openForge()). The
--   client clicks every item picture in every tab in every control mode: nothing here but the setup.
-- The character's rows (character, items, storages, forge history) are copied before and put back by forge-run.ps1.
local NAME = "Forge Tester"
local FORGE_SQUARE = Position(32208, 32275, 7) -- in front of the Adventurers' Guild's forge (pieces 32207-32210, 32272-32274)
local SLIVER, CORE = 37109, 37110
local BANK = 20000000000 -- (20 billion: the class 4 prices above 2^31 are tested from it)

-- the test items: id, tier, count, what for
local ITEMS = {
	{ 34092, 0, 2, "Soulshanks: a class 4 fusion pair" },
	{ 34093, 0, 1, "Soulstrider: a class 4 convergence partner (legs)" },
	{ 28720, 2, 1, "Falcon Greaves tier 2: a class 4 transfer donor (legs)" },
	{ 821, 0, 2, "Magma Legs: a class 2 fusion pair" },
	{ 812, 2, 1, "Terra Legs tier 2: a class 2 transfer donor" },
	{ 3557, 0, 1, "Plate Legs: class 1" },
}

return function(t)
	local start
	local function player()
		return Player(NAME)
	end
	local function at(seconds, label, fn)
		t.after(math.max(0, (start + seconds) * 1000 - os.time() * 1000), function(t)
			local p = player()
			if not p then
				t.log(string.format("T+%d %s: %s is not online", seconds, label, NAME))
				return
			end
			-- (a step returns a text when it passed, or false and what it found; nothing: a step without a check)
			local ok, err, found = pcall(fn, p)
			if not ok or err == false then
				t.check(false, string.format("T+%d %s%s", seconds, label, ok and (found and (": " .. tostring(found)) or "") or (": " .. tostring(err))))
			elseif type(err) == "string" then
				t.check(true, string.format("T+%d %s: %s", seconds, label, err))
			else
				t.log(string.format("T+%d %s", seconds, label))
			end
		end)
	end

	-- every item of these ids anywhere the forge looks (the backpack's contents), with tiers
	local function carried(p, ids)
		local found = {}
		local want = {}
		for _, id in ipairs(ids) do
			want[id] = true
		end
		local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
		local function walk(container)
			for i = 0, container:getSize() - 1 do
				local item = container:getItem(i)
				if item then
					if want[item:getId()] then
						found[#found + 1] = { id = item:getId(), tier = item:getTier(), count = item:getCount() }
					end
					if item:isContainer() then
						walk(item)
					end
				end
			end
		end
		if backpack then
			walk(backpack)
		end
		return found
	end

	local function round1()
		at(3, "set up at the forge", function(p)
			p:teleportTo(FORGE_SQUARE)
			if p:getPosition() ~= FORGE_SQUARE then
				return false, "not at the forge square"
			end
			-- a fresh backpack with the test items (the runner put the character's own items back afterwards)
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			if not backpack then
				backpack = p:addItem(2854, 1, false, 1, CONST_SLOT_BACKPACK) -- (a backpack)
			end
			local made = {}
			for _, entry in ipairs(ITEMS) do
				for _ = 1, entry[3] do
					local item = backpack:addItem(entry[1], 1)
					if item then
						if entry[2] > 0 then
							item:setTier(entry[2])
						end
						made[#made + 1] = string.format("%d(t%d,c%d)", entry[1], item:getTier(), item:getClassification())
					end
				end
			end
			backpack:addItem(SLIVER, 100)
			backpack:addItem(CORE, 12)
			-- (there is no setter for the dust limit)
			local level = p:getForgeDustLevel()
			if level < 225 then
				p:addForgeDustLevel(225 - level)
			elseif level > 225 then
				p:removeForgeDustLevel(level - 225)
			end
			p:setForgeDusts(200)
			p:setBankBalance(BANK)
			return string.format("at %d,%d,%d; items %s; dust %d/%d, bank %d", FORGE_SQUARE.x, FORGE_SQUARE.y, FORGE_SQUARE.z,
				table.concat(made, " "), p:getForgeDusts(), p:getForgeDustLevel(), p:getBankBalance())
		end)
		at(4, "the forge opens (as using it does)", function(p)
			p:openForge()
			return "player:openForge()"
		end)
	end

	local function schedule()
		round1()
		t.after(math.max(0, (start + 75) * 1000 - os.time() * 1000), function(t)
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
