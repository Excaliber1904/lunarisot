-- run.ps1 -Server 2 -Seconds 60 em25_reflect_cap (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m25 (part F: engine chat K's finding (5); owner D110, "keep the cap, fix the hole";
-- deploy/ENGINE-NEXT-CHAT-PROMPT.md): a creature that reflects damage returns at most 1% of the attacker's maximum
-- health per hit (Game::combatBlockHit). A hit with a second element, as an elemental imbuement makes it (Scorch:
-- part of a physical hit as fire), went past that cap when the creature reflects both elements: the second element's
-- percent replaced the first's reflection, uncapped. The tester (a level-25 knight, sword skill 300 for the test) hits a
-- Force Field (The Secret Library: it reflects 20% of every element, never moves, never attacks) with a sword holding a
-- powerful Scorch (half of each hit as fire), on a square outside any protection zone:
--   F1: every hit's reflection the tester takes (its health drops; nothing else hurts it) is within the cap,
--       ceil(1% of its maximum health);
--   F2: at least three hits came back reflected (the case was really run).
-- On the engine before m25 (exe 1B9230E9, 2026-10-15) F1 fails: the reflections reach several times the cap (3, 10, 12,
-- 19, 13 and 14 against 5).
-- Everything is put back: the sword skill, the tester's health, the Force Field removed, the sword taken away.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SWORD = 3264 -- a sword: no level needed, imbuement slots
local SCORCH_POWERFUL = 3 -- the third imbuement in data/XML/imbuements.xml: "Converts 50% of the physical damage to fire damage."
local IMBUEMENT_SLOT_KEY = "500" -- Item::setImbuement's attribute: 500 + slot; its value (seconds << 8) | the imbuement's id
local SKILL = 300

-- an open square (no protection zone) near the temple: walkable, nothing on it, no creature on it or beside it, with a
-- free square east of it for the Force Field
local function openSpot(center)
	for radius = 2, 20 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local east = Position(pos.x + 1, pos.y, pos.z)
					local ok = true
					for _, p in ipairs({ pos, east }) do
						local tile = Tile(p)
						if not (tile and tile:getGround() and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and #(tile:getItems() or {}) == 0) then
							ok = false
						end
					end
					if ok and #Game.getSpectators(pos, false, false, 3, 3, 3, 3) == 0 then
						return pos, east
					end
				end
			end
		end
	end
	return nil
end

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local spot, east = openSpot(EM.CENTER)
	if not t.check(spot ~= nil, "an open square with a free one east of it near the temple") then
		return t.done()
	end
	local oldSkill = p:getSkillLevel(SKILL_SWORD)
	local back = EM.quietSpot(EM.CENTER)
	local fieldId, cap
	local drops, last = {}, nil
	local polling = true
	local pollUntil = os.time() + 40 -- (a stopped run stops polling too)

	local function poll()
		if not polling or os.time() > pollUntil then
			return
		end
		local tester = EM.tester()
		if tester then
			local health = tester:getHealth()
			if last and health < last then
				drops[#drops + 1] = last - health
				tester:addHealth(tester:getMaxHealth()) -- (back to full, so no hit can be the last)
				health = tester:getHealth()
			end
			last = health
		end
		addEvent(poll, 50)
	end

	local steps = {
		function()
			local tester = EM.tester()
			EM.clear(tester, spot)
			tester:teleportTo(spot)
			tester:setSkillLevel(SKILL_SWORD, SKILL)
			local sword = Game.createItem(SWORD, 1)
			sword:setCustomAttribute(EM.TAG, 1)
			sword:setCustomAttribute(IMBUEMENT_SLOT_KEY, 3600 * 256 + SCORCH_POWERFUL)
			t.check(tester:addItemEx(sword, false, CONST_SLOT_LEFT) == RETURNVALUE_NOERROR, "a sword with a powerful Scorch in the tester's hand")
			tester:addHealth(tester:getMaxHealth())
			cap = math.ceil(tester:getMaxHealth() * 0.01)
			local field = Game.createMonster("Force Field", east, false, true)
			if not t.check(field ~= nil, "a Force Field beside the tester") then
				return
			end
			fieldId = field:getId()
			last = tester:getHealth()
			poll()
			EM.send("modes", { fight = 1, chase = 0, secure = 1 }) -- (full attack, stand still)
			return 300
		end,
		function()
			if fieldId then
				EM.send("attack", { creature = fieldId })
			end
			return 14000 -- (about seven hits: a knight's attack comes every 2 s)
		end,
		function()
			polling = false
			local biggest = 0
			for _, d in ipairs(drops) do
				biggest = math.max(biggest, d)
			end
			t.check(#drops >= 3, string.format("F2: at least three hits came back reflected (%d)", #drops))
			t.check(#drops > 0 and biggest <= cap, string.format("F1: every reflection within the cap of %d (1%% of %d health): %s", cap or -1, EM.tester():getMaxHealth(), table.concat(drops, ", ")))
			EM.send("attack", { creature = 0 })
			return 500
		end,
		function()
			local tester = EM.tester()
			local field = fieldId and Creature(fieldId)
			if field then
				field:remove()
			end
			tester:setSkillLevel(SKILL_SWORD, oldSkill)
			tester:addHealth(tester:getMaxHealth())
			EM.clear(tester, spot)
			if back then
				tester:teleportTo(back)
			end
			t.check(tester:getSkillLevel(SKILL_SWORD) == oldSkill, "the sword skill put back (" .. oldSkill .. ")")
			t.done()
		end,
	}
	EM.run(t, steps, 500)
end
