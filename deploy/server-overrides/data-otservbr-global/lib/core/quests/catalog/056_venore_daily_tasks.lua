-- LunarisOT (2026-10-04): the Venore Daily Tasks in the Quest Log (data-otservbr-global/lib/quests/venore_daily_tasks.lua,
-- deploy/quests/norman-the-foreman.md): real Tibia's quest name; CipSoft's log texts are not known: our own plain words
-- (VenoreDailyTasks.questLog / bonusLog, D-VD11). A job reads "(completed)" once Norman paid; the Bonus mission and the
-- quest never complete (as in real Tibia).
local VDTS = Storage.Quest.U9_80.VenoreDailyTasks

local function job(name, key, id)
	return {
		name = name,
		storageId = VDTS[key],
		missionId = id,
		startValue = 1,
		endValue = 3,
		description = function(player)
			return VenoreDailyTasks.questLog(player, key)
		end,
	}
end

local quest = {
	name = "Venore Daily Tasks",
	startStorageId = VDTS.Questline,
	startStorageValue = 1,
	-- Questline stays 1: the quest never reads "completed" (Player.questIsCompleted)
	endStorageId = VDTS.Questline,
	endStorageValue = 2,
	missions = {
		[1] = job("Sabotage", "Sabotage", 56001),
		[2] = job("Maintenance", "Maintenance", 56002),
		[3] = job("Pathfinder", "Pathfinder", 56003),
		[4] = {
			name = "Bonus",
			storageId = VDTS.Questline, -- stays 1: never "completed"
			missionId = 56004,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return VenoreDailyTasks.bonusLog(player)
			end,
		},
	},
}

return quest
