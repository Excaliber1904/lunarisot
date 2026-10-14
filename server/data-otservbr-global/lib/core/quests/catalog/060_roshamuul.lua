-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): the Roshamuul Quest's Upper Roshamuul tasks in the Quest Log, real Tibia's
-- entry "Roshamuul" (TibiaWiki "Quest Log", rev 1114335; it never reads "completed": QuestLogNeverCompleted). Real Tibia's
-- mission texts are recorded nowhere: the names are TibiaWiki's spoiler headings (A Cup of Tea is listed as "Private
-- Investeagator": TibiaWiki BR), the texts ours, short and in the present tense (owner to confirm), written by the task
-- libraries (lib/quests/roshamuul_morax.lua, roshamuul_tea.lua, roshamuul_waters.lua, roshamuul_butterfly.lua,
-- roshamuul_mend.lua, roshamuul_soothe.lua). Mission ids 59101-59108, module 060 (plan 6.3), in that order. A repeatable
-- task reads "(completed)" once turned in and active again when taken again.
local K = Storage.Quest.U10_30.RoshamuulQuest

local quest = {
	name = "Roshamuul",
	startStorageId = K.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "Ancient Dreams",
			storageId = K.AncientDreams,
			missionId = 59101,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return Roshamuul.Morax.ancientLog(player)
			end,
		},
		[2] = {
			name = "Private Investeagator", -- A Cup of Tea (TibiaWiki BR: so listed when started at Morax)
			storageId = K.CupOfTea,
			missionId = 59102,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return Roshamuul.Tea.questLog(player)
			end,
		},
		[3] = {
			name = "Not Afraid of the Dark",
			storageId = K.NotAfraid,
			missionId = 59103,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return Roshamuul.Morax.terrorsLog(player)
			end,
		},
		[4] = {
			name = "Waters of Life",
			storageId = K.WatersOfLife,
			missionId = 59104,
			startValue = 1,
			endValue = 3,
			description = function(player)
				return Roshamuul.Waters.questLog(player)
			end,
		},
		[5] = {
			name = "A Retched Beginning",
			storageId = K.RetchedBeginning,
			missionId = 59105,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return Roshamuul.Butterfly.killLog(player, "horrors")
			end,
		},
		[6] = {
			name = "Face Your Fears",
			storageId = K.FaceYourFears,
			missionId = 59106,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return Roshamuul.Butterfly.killLog(player, "fears")
			end,
		},
		[7] = {
			name = "Mend What's Broken",
			storageId = K.MendWhatsBroken,
			missionId = 59107,
			startValue = 1,
			endValue = 3,
			description = function(player)
				return Roshamuul.Mend.questLog(player)
			end,
		},
		[8] = {
			name = "Soothing Bad Dreams",
			storageId = K.SoothingBadDreams,
			missionId = 59108,
			startValue = 1,
			endValue = 3,
			description = function(player)
				return Roshamuul.Soothe.questLog(player)
			end,
		},
	},
}

return quest
