-- Grave Danger's twelve graves through their own handlers (P0-F, quest lane 2, 2026-10-14; truth sheet
-- deploy/quests/truth/grave-danger-quest.md). With gd2_jack (Jack Springer from "late" to the outfit, the graves set
-- there by key) the walkthrough of the quest. Bot Tester 1, the quest started as Jack's "late" leaves it (the graves and
-- their count at 0):
--   * the seven graves of the holy water (actions_grave_sanctify.lua): the Dark Cathedral, the Cobra Bastion's basement
--     and Kilmaresh's crypt (sanctified), the Femor Hills, Vengoth, the Orclands and Folda (defiled): each grave's
--     sarcophagus, tombstone or coffin stands on our map where the script looks, and the Vial of Potent Holy Water used
--     on it (the vial's "use with", as the engine calls the Action) counts it once, with its message;
--   * the five lich knights' graves: each boss carries the kill event, and its death (the event called as the engine
--     calls it, with a damage map of the bot) counts its grave once;
--   * then the state gd2_jack's report starts from: every grave done, "Graves explored: 12/12" in the Quest Log;
--   * King Zelos carries the kill event and his death is recorded (gd2_jack's reward step starts from that key).
-- The bosses are made outside the Thais temple for one tick, far from the bot, and removed (a removal is no death:
-- their death events never run). Everything is put back (storages, the vial). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 40 gd4_graves
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys, squares and lines: an old version must fail in its checks, not when the test
-- loads; lesson L31)
local GD = Storage.Quest.U12_20.GraveDanger
local VIAL = 31612
local SANCTIFIED = "This grave now been sanctified and is safe!"
local DEFILED = "This grave is already defiled and the lich knight has left! There is nothing you can do here."
local HOLY = {
	{ grave = "DarkCathedral", pos = Position(32644, 32394, 8), id = 31112, msg = SANCTIFIED },
	{ grave = "FemorHills", pos = Position(32542, 31846, 6), id = 31104, msg = DEFILED },
	{ grave = "Ankrahmun", pos = Position(33376, 32806, 8), id = 31112, msg = SANCTIFIED },
	{ grave = "Vengoth", pos = Position(32959, 31534, 7), id = 31100, msg = DEFILED },
	{ grave = "Orclands", pos = Position(32776, 31817, 8), id = 31116, msg = DEFILED },
	{ grave = "IceIslands", pos = Position(32012, 31558, 7), id = 31116, msg = DEFILED },
	{ grave = "Kilmaresh", pos = Position(33813, 31624, 9), id = 31104, msg = SANCTIFIED },
}
local BOSSES = {
	{ name = "Count Vlarkorth", grave = "Edron", killed = GD.Bosses.CountVlarkorth.Killed },
	{ name = "Lord Azaram", grave = "Ghostlands", killed = GD.Bosses.LordAzaram.Killed },
	{ name = "Earl Osam", grave = "Cormaya", killed = GD.Bosses.EarlOsam.Killed },
	{ name = "Sir Baeloc", grave = "Darashia", killed = GD.Bosses.BaelocNictros.Killed },
	{ name = "Duke Krule", grave = "Thais", killed = GD.Bosses.DukeKrule.Killed },
}
local GRAVES = { "Edron", "DarkCathedral", "Ghostlands", "Cormaya", "FemorHills", "Ankrahmun", "Kilmaresh", "Vengoth", "Darashia", "Thais", "Orclands", "IceIslands" }
local KEYS = { GD.Questline, GD.Stage, GD.Graves.Progress }
for _, g in ipairs(GRAVES) do
	KEYS[#KEYS + 1] = GD.Graves[g]
end
for _, b in ipairs(BOSSES) do
	KEYS[#KEYS + 1] = b.killed
end
KEYS[#KEYS + 1] = GD.Bosses.KingZelos.Killed
local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/047_grave_danger.lua")
local OUTSIDE = Position(32312, 32122, 7) -- the bosses are made there for one tick, far from the bot

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local saved = KM.saveStorages(bot, KEYS)
	local hadVials = bot:getItemCount(VIAL)
	local made = {}
	local heard = KM.listen(bot)

	local function capture(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
	end
	local function progress()
		return bot:getStorageValue(GD.Graves.Progress)
	end

	local ok, err = pcall(function()
		-- the quest as "late" leaves it (gd2_jack: "late": the quest starts, the graves at 0)
		bot:setStorageValue(GD.Questline, 1)
		bot:setStorageValue(GD.Stage, -1)
		bot:setStorageValue(GD.Graves.Progress, 0)
		for _, g in ipairs(GRAVES) do
			bot:setStorageValue(GD.Graves[g], 0)
		end
		for _, b in ipairs(BOSSES) do
			bot:setStorageValue(b.killed, -1)
		end

		-- ------------------------------------------------ the holy water's seven graves
		local action = KM.captured(capture("data-otservbr-global/scripts/quests/grave_danger_quest/actions_grave_sanctify.lua"), "Action", "id", VIAL)
		t.check(action ~= nil, "the Vial of Potent Holy Water's Action (31612)")
		local vial = bot:addItem(VIAL, 1)
		t.check(vial ~= nil, "a vial in the bot's bags")
		local count = 0
		for _, h in ipairs(HOLY) do
			local tile = Tile(h.pos)
			local grave = tile and tile:getItemById(h.id)
			if t.check(grave ~= nil, string.format("the %s grave (%d) stands at %s", h.grave, h.id, h.pos:toString())) then
				local before = #heard
				local result = KM.onUse(t, action, bot, vial, grave)
				count = count + 1
				t.check(result == true and bot:getStorageValue(GD.Graves[h.grave]) == 1 and progress() == count and heard[before + 1] == h.msg, string.format("holy water on the %s grave: it counts (%d of 12), \"%s\"", h.grave, progress(), tostring(heard[before + 1])))
			end
		end
		local again = HOLY[1]
		local grave = Tile(again.pos) and Tile(again.pos):getItemById(again.id)
		local before = #heard
		KM.onUse(t, action, bot, vial, grave)
		t.check(progress() == count and heard[before + 1] == again.msg, "the same grave again: its message, no second count")
		t.check(bot:getItemCount(VIAL) == hadVials + 1, "the vial is not used up (OTServBR's: one vial for every grave)")

		-- ------------------------------------------------ the lich knights' five graves
		for _, b in ipairs(BOSSES) do
			local m = Game.createMonster(b.name, OUTSIDE, false, true)
			local has = false
			if m then
				local id = m:getId()
				made[#made + 1] = id
				for _, e in ipairs(m:getEvents(CREATURE_EVENT_DEATH)) do
					if e == "grave_danger_death" then
						has = true
					end
				end
				m:remove()
				if _G.GlobalBosses then
					_G.GlobalBosses[id] = nil -- (a reward boss gets an entry when it appears)
				end
			end
			t.check(has, b.name .. " carries the kill event that counts its grave (grave_danger_death)")
		end
		local kill
		for _, o in ipairs(capture("data-otservbr-global/scripts/quests/grave_danger_quest/creaturescripts_boss_kill.lua")) do
			if o.kind == "CreatureEvent" and o.args[1] == "grave_danger_death" then
				kill = o
			end
		end
		t.check(kill ~= nil, "the kill event grave_danger_death")
		local function dies(name)
			return kill ~= nil and pcall(kill.onDeath, {
				getName = function()
					return name
				end,
				getDamageMap = function()
					return { [botId] = { total = 100, ticks = 1 } }
				end,
			})
		end
		for _, b in ipairs(BOSSES) do
			count = count + 1
			t.check(dies(b.name) and bot:getStorageValue(GD.Graves[b.grave]) == 1 and bot:getStorageValue(b.killed) == 1 and progress() == count, string.format("%s's death: the %s grave counts (%d of 12)", b.name, b.grave, progress()))
		end
		t.check(dies(BOSSES[1].name) and progress() == count, "a second death of the same boss: no second count")

		-- ------------------------------------------------ King Zelos (gd2_jack's "King Zelos killed" step sets this key)
		local zelos = Game.createMonster("King Zelos", OUTSIDE, false, true)
		local zelosEvent = false
		if zelos then
			local id = zelos:getId()
			made[#made + 1] = id
			for _, e in ipairs(zelos:getEvents(CREATURE_EVENT_DEATH)) do
				if e == "grave_danger_death" then
					zelosEvent = true
				end
			end
			zelos:remove()
			if _G.GlobalBosses then
				_G.GlobalBosses[id] = nil
			end
		end
		t.check(zelosEvent and dies("King Zelos") and bot:getStorageValue(GD.Bosses.KingZelos.Killed) == 1 and progress() == count, "King Zelos carries the kill event, and his death is recorded for Jack's report (no grave)")

		-- ------------------------------------------------ the state Jack's report starts from
		local all = true
		for _, g in ipairs(GRAVES) do
			if bot:getStorageValue(GD.Graves[g]) ~= 1 then
				all = false
				t.log("grave not done: " .. g)
			end
		end
		t.check(all and progress() == 12, "all twelve graves done, the count at 12 (gd2_jack's report step starts here)")
		local main = KM.questLog(bot, CATALOG, "* Grave Danger - The Lich Knights")
		t.check(main ~= nil and main:find("Graves explored: 12/12", 1, true) ~= nil, "the Quest Log: \"Graves explored: 12/12\": " .. tostring(main and main:sub(-24)))
		local _, edronDone = KM.questLog(bot, CATALOG, "01 The grave in Edron")
		local _, foldaDone = KM.questLog(bot, CATALOG, "12 The grave on the southern ice islands")
		t.check(edronDone == true and foldaDone == true, "the graves' missions completed (the first, Edron, and the last, Folda)")
	end)
	for _, id in ipairs(made) do
		local m = Creature(id)
		if m then
			m:remove()
		end
	end
	KM.stopListening()
	local extra = bot:getItemCount(VIAL) - hadVials
	if extra > 0 then
		bot:removeItem(VIAL, extra)
	end
	KM.restoreStorages(bot, saved)
	t.check(ok, "no Lua error" .. (ok and "" or (" (" .. tostring(err) .. ")")))
	t.check(bot:getItemCount(VIAL) == hadVials and bot:getStorageValue(GD.Graves.Progress) == saved[3][2], "the bot as before (its vials, the quest's keys)")
	t.done()
end
