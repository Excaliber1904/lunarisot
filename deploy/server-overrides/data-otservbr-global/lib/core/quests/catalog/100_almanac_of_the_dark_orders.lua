-- LunarisOT (2026-10-05): The Almanac of the Dark Orders in the Quest Log (data-otservbr-global/lib/quests/almanac.lua;
-- the design deploy/quests/almanac-of-the-dark-orders.md 10.3). Module 100 = Track B's first; mission ids by the
-- 16-bit-safe rule 59000 + (100 - 59) x 100 + n (deploy/QUESTS-AND-CONTENT-PLAN.md 6.3). Every text is ours
-- (Almanac.questLog: the step's text, or the done text once the stage has passed the mission's end).
local AS = Storage.LunarisOT.Almanac

local function mission(n, name, id, from, to)
	return {
		name = name,
		storageId = AS.Questline,
		missionId = id,
		startValue = from,
		endValue = to,
		ignoreendvalue = true,
		description = function(player)
			return Almanac.questLog(player, n)
		end,
	}
end

return {
	name = "The Almanac of the Dark Orders",
	startStorageId = AS.Questline,
	startStorageValue = 1,
	endStorageId = AS.Questline,
	endStorageValue = 12,
	missions = {
		[1] = mission(1, "Ashes and Ink", 63101, 1, 2),
		[2] = mission(2, "Borrowed Eyes", 63102, 2, 3),
		[3] = mission(3, "Where the Dead Keep Their Books", 63103, 3, 4),
		[4] = mission(4, "Night Hunters", 63104, 3, 4),
		[5] = mission(5, "The Hall of Phases", 63105, 4, 7),
		[6] = mission(6, "Sun Guides, Moon Guards", 63106, 7, 9),
		[7] = mission(7, "The Binding Night", 63107, 9, 12),
	},
}
