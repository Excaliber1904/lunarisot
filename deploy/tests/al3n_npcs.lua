-- The Almanac of the Dark Orders, step 3 (design 4.2, 4.5): the NPCs are spawned (Suhayla at the top of the palace,
-- Antaly's shade in the crypt's vestibule); Antaly's lines that depend on the quest ("mission" by stage, "gate" by the
-- Seal, "antirra" before and after the boss); the optional lines for the curious (Rhargu, a Skull at night, Omrabas,
-- Shalmar, Kazzan) and the CipSoft words beside them unchanged. Rhargu, a Skull and Omrabas stand among monsters: they
-- are moved beside the bot for the talk and back. (Suhayla's and Antaly's plain topics: n3_almanac; Domizian and
-- Suhayla's quest steps: al1-al4; Heliodor: al6.) Needs 1 bot (run.ps1 -Bots 1 -Seconds 120 al3n_npcs).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local AF = AncientFeud
local S = A.STAGE
local L = A.LINES

local saved, restoreNpcs, realNight
local home

local function stage(n)
	return { act = function(t, bot)
		A.setStage(bot, n)
	end, label = "stage " .. n, gap = 200 }
end

local function seal(n)
	return { act = function(t, bot)
		bot:setStorageValue(A.STORAGE.Seal, n)
	end, label = "seal " .. n, gap = 200 }
end

local function first(text)
	return type(text) == "table" and text[1] or text
end

return function(t)
	local bot = Player("Bot Tester 1")
	home = bot and bot:getPosition()
	local steps = {
		-- the spawns
		{ act = function(t, b)
			t.check(QW.npcNear("Suhayla", A.POS.suhayla, 1) ~= nil, "Suhayla stands in the study at the top of the caliph's palace (33221,32400,5)")
			t.check(QW.npcNear("Antaly of Drefia", Position(33013, 33054, 11), 0) ~= nil, "Antaly's shade stands in the vestibule of the Hall of Phases (33013,33054,11)")
			local o = QW.npcNear("Suhayla", A.POS.suhayla, 1)
			o = o and o:getOutfit()
			t.check(o and o.lookType == 150 and o.lookHead == 0 and o.lookBody == 88 and o.lookLegs == 0 and o.lookFeet == 114 and o.lookAddons == 1, "Suhayla wears the approved look (150, 0/88/0/114, addon 1)")
		end, label = "spawns" },
		-- Antaly, in the vestibule (a protection zone)
		stage(S.SEARCH),
		{ npc = "Antaly of Drefia", say = "hi", expect = L.antaly.greet },
		{ npc = "Antaly of Drefia", say = "mission", expect = false },
		stage(S.CHART), seal(1),
		{ npc = "Antaly of Drefia", say = "mission", expect = L.antaly.mission },
		{ npc = "Antaly of Drefia", say = "gate", expect = L.antaly.gate },
		{ npc = "Antaly of Drefia", say = "antirra", expect = L.antaly.antirra[1] },
		{ npc = "Antaly of Drefia", say = "lich", expect = L.antaly.antirra[1] },
		stage(S.ROAD), seal(2),
		{ npc = "Antaly of Drefia", say = "mission", expect = L.antaly.afterRoad },
		{ npc = "Antaly of Drefia", say = "gate", expect = L.antaly.gateKnown },
		stage(S.ECHO),
		{ npc = "Antaly of Drefia", say = "mission", expect = L.antaly.afterRoad },
		stage(S.ALTAR),
		{ npc = "Antaly of Drefia", say = "mission", expect = L.antaly.lions },
		stage(S.BINDING),
		{ npc = "Antaly of Drefia", say = "mission", expect = L.antaly.sunlight },
		stage(S.DESTROYED),
		{ npc = "Antaly of Drefia", say = "mission", expect = L.antaly.destroyed[1] },
		{ npc = "Antaly of Drefia", say = "antirra", expect = L.antaly.destroyed[1] },
		stage(S.DONE),
		{ npc = "Antaly of Drefia", say = "antirra", expect = L.antaly.destroyed[1] },
		{ npc = "Antaly of Drefia", say = "bye", expect = L.antaly.farewell },
		-- Rhargu (moved beside the bot): "dead" and "lich" by stage; her "undead" is another word
		stage(0),
		{ npc = "Rhargu", say = "hi", expect = "Grr. Intruder!" },
		{ npc = "Rhargu", say = "dead", expect = false },
		stage(S.ASHES),
		{ npc = "Rhargu", say = "dead", expect = L.rhargu.before },
		stage(S.BINDING),
		{ npc = "Rhargu", say = "lich", expect = L.rhargu.before },
		stage(S.DESTROYED),
		{ npc = "Rhargu", say = "lich", expect = L.rhargu.after },
		stage(S.DONE),
		{ npc = "Rhargu", say = "dead", expect = L.rhargu.after },
		{ npc = "Rhargu", say = "bye" },
		-- a Skull (moved beside the bot; night faked): "lich" after An Ancient Feud, "undead" as before
		{ npc = "a Skull", say = "hi", expect = "Greetings, traveller!" },
		{ npc = "a Skull", say = "lich", expect = L.skull },
		{ npc = "a Skull", say = "undead", expect = "Listen: The undead of Drefia are working together with the werehyaenas." },
		{ act = function(t, b)
			b:setStorageValue(AF.STORAGE.Questline, AF.STAGE.KILLS)
		end, label = "An Ancient Feud not done", gap = 200 },
		{ npc = "a Skull", say = "lich", expect = false },
		{ act = function(t, b)
			b:setStorageValue(AF.STORAGE.Questline, AF.STAGE.DONE)
		end, label = "An Ancient Feud done again", gap = 200 },
		{ npc = "a Skull", say = "bye" },
		-- Omrabas (moved beside the bot)
		{ npc = "Omrabas", say = "hi" },
		{ npc = "Omrabas", say = "antirra", expect = L.omrabas.antirra },
		{ npc = "Omrabas", say = "almanac", expect = L.omrabas.almanac },
		{ npc = "Omrabas", say = "bye" },
		-- Shalmar and Kazzan (the palace)
		{ npc = "Shalmar", say = "hi" },
		{ npc = "Shalmar", say = "suhayla", expect = L.shalmar },
		{ npc = "Shalmar", say = "bye" },
		{ npc = "Kazzan", say = "hi" },
		{ npc = "Kazzan", say = "suhayla", expect = L.kazzan },
		{ npc = "Kazzan", say = "bye" },
	}
	QW.run(t, {
		npcs = {
			["Antaly of Drefia"] = Position(33013, 33054, 11),
			Rhargu = home, ["a Skull"] = home, Omrabas = home,
			Shalmar = Position(33220, 32409, 7), Kazzan = Position(33231, 32389, 6),
		},
		setup = function(t, b)
			saved = AL.saveKeys(b)
			b:setStorageValue(AF.STORAGE.Questline, AF.STAGE.DONE)
			realNight = AF.isNight
			AF.isNight = function()
				return true
			end
			-- Rhargu, one of the two skulls and Omrabas beside the bot (they stand among monsters)
			local npcs = {}
			for _, found in ipairs({ AL.AFT.npcsNear(Position(33171, 32536, 12), "Rhargu", 2), AL.AFT.npcsNear(Position(33165, 32492, 11), "a Skull", 2), AL.AFT.npcsNear(Position(33020, 32454, 9), "Omrabas", 2) }) do
				if found[1] then
					npcs[#npcs + 1] = found[1]
				end
			end
			local row = AL.AFT.freeRow(b:getPosition(), 5)
			t.check(#npcs == 3 and row ~= nil, "Rhargu, a Skull and Omrabas found, and free squares beside the bot")
			restoreNpcs = AL.AFT.moveNpcs(npcs, { row[1], row[3], row[5] })
			-- a fallback in case the walkthrough stops early
			addEvent(function()
				if restoreNpcs then
					restoreNpcs()
				end
			end, 200000)
		end,
		finish = function(t, b)
			if restoreNpcs then
				restoreNpcs()
				restoreNpcs = nil
			end
			AF.isNight = realNight
			AL.resetAlmanac(b)
			AL.restoreKeys(b, saved)
			AL.forgetTracker(b)
		end,
		steps = steps,
	})
end
