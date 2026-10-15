-- The Curse Spreads, right after a restart (deploy/quests/the-curse-spreads.md, cs7): the wooden grinder two floors below
-- Milos, the shadow bite plant of the Edron Earth Elemental cave, the box near Puffels with its unique id, the three dark
-- stone totems exist (created at startup: our map lacks them; the plant, the box's square and the Krailos totem's square
-- since playtest chat A, A4); the Last Sanctum's flame and both death portals lead nowhere (destination 0,0,0: their
-- step-ins decide); the five alpha leaders' creature types exist. Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 cs7_startup).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")

return function(t)
	t.check(CST.itemAt(CS.POS.grinder, CS.ITEM.GRINDER) ~= nil, "the wooden grinder at " .. CS.POS.grinder:toString())
	t.check(CS.POS.plant == Position(33156, 31715, 9) and CST.itemAt(CS.POS.plant, CS.ITEM.PLANT) ~= nil, "the shadow bite plant of the Earth Elemental cave at " .. CS.POS.plant:toString())
	t.check(CS.POS.box == Position(33269, 31844, 8) and CS.POS.totems[1] == Position(33675, 31627, 7), "the box and the Krailos totem on CipSoft's squares")
	local box = CST.itemAt(CS.POS.box, CS.ITEM.BOX)
	t.check(box ~= nil and box:getAttribute(ITEM_ATTRIBUTE_UNIQUEID) == CS.ITEM.BOX_UID, "the box at " .. CS.POS.box:toString() .. " with unique id " .. CS.ITEM.BOX_UID)
	for i, pos in ipairs(CS.POS.totems) do
		t.check(CST.itemAt(pos, { CS.ITEM.TOTEM, CS.ITEM.TOTEM_2 }) ~= nil, "the dark stone totem of " .. CS.TOTEM_NAMES[i])
	end
	for _, gate in ipairs({ { CS.POS.flame, CS.ITEM.FLAME, "the Last Sanctum's flame" }, { CS.POS.edronPortal, CS.ITEM.EDRON_PORTAL, "the Edron death portal" }, { CS.POS.cormayaPortal, CS.ITEM.CORMAYA_PORTAL, "the Cormaya death portal" } }) do
		local teleport = CST.itemAt(gate[1], gate[2])
		local to = teleport and teleport.getDestination and teleport:getDestination()
		t.check(to ~= nil and to.x == 0 and to.y == 0 and to.z == 0, gate[3] .. " leads nowhere (its step-in decides)")
	end
	for _, alpha in ipairs(CS.ALPHAS) do
		t.check(MonsterType(alpha.name) ~= nil, "the creature type " .. alpha.name)
	end
	t.check(#CS.POS.bookcasesGold == 25 and #CS.POS.bookcasesSilver == 28, "25 bookcases on floor +4, 28 on floor +3")
	local missing = 0
	for _, list in ipairs({ CS.POS.bookcasesGold, CS.POS.bookcasesSilver }) do
		for _, pos in ipairs(list) do
			if not CST.itemAt(pos, CST.BOOKCASES) then
				missing = missing + 1
			end
		end
	end
	t.check(missing == 0, "every listed square holds a bookcase (" .. missing .. " missing)")
	t.done()
end
