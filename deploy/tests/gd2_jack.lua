-- Grave Danger's way through Jack Springer, the Quest Log and the graves' count (P0-F, quest lane 2, 2026-10-14; truth
-- sheet deploy/quests/truth/grave-danger-quest.md). Bot Tester 1 (its level read as 300 for the test: the quest needs 250):
--   * Jack Springer in CipSoft's lines (github.com/s2ward/tibia Thais/Jack_Springer.txt; the reward from TibiaWiki BR):
--     his greeting before and on the quest, "discuss" (OTServBR said the "mission" line there) and "mission", "late"
--     (the quest starts: the graves at 0), "report" at any time on the quest (OTServBR only right after "late"): no
--     news before the twelve graves, then the ultimate plan and the threat (King Zelos), the isle of the kings before
--     Zelos falls, the outfit and Inquisition's Hand after, his thanks again; his farewell;
--   * the Quest Log: the twelve graves show from "late" and are completed when done (OTServBR's states 1 and 2 never
--     matched the 0 and 1 the code writes), the count in the first mission is the graves done (it showed -12 to 0);
--   * Lord Azaram and Sir Baeloc carry the kill event that counts their graves (they had none: the Ghostlands and
--     Darashia graves never counted, so no player could reach twelve);
--   * the Order of the Cobra in the Quest Log: started by Gaffir's death, done by Scarlett Etzel's (the kill handler
--     called as the engine calls it, with a damage map of the bot).
-- Everything is put back (storages, the outfit and the achievement, the stubs, the creatures made). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 150 gd2_jack
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys and lines: the old code's run must fail in its steps, not when the test loads)
local GD = Storage.Quest.U12_20.GraveDanger
local HI = Storage.Quest.U12_20.HandOfTheInquisitionOutfits
local GRAVES = { "Edron", "DarkCathedral", "Ghostlands", "Cormaya", "FemorHills", "Ankrahmun", "Kilmaresh", "Vengoth", "Darashia", "Thais", "Orclands", "IceIslands" }
local KEYS = { GD.Questline, GD.Stage, GD.Graves.Progress, GD.ScarlettKilled, GD.GaffirKilled, GD.Cobra, GD.Bosses.KingZelos.Killed, GD.Bosses.LordAzaram.Killed, HI.Outfits, HI.Addon1, HI.Addon2 }
for _, g in ipairs(GRAVES) do
	KEYS[#KEYS + 1] = GD.Graves[g]
end
local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/047_grave_danger.lua")
local OUTFIT = { MALE = 1243, FEMALE = 1244 }
local NPCS = { ["Jack Springer"] = Position(32326, 32261, 9) }
local OUTSIDE = Position(32312, 32122, 7) -- the bosses are made there for one tick, far from the bot
local REWARD = "Incredible! You averted a crisis that would have utterly crippeled our defenses against any other threat that is arising."

local function saysAll(lines)
	return function(answers)
		local text = table.concat(answers, " ")
		for _, l in ipairs(lines) do
			if not text:find(l, 1, true) then
				return false, "missing: " .. l:sub(1, 60) .. " | got: " .. text:sub(1, 140)
			end
		end
		return true, text:sub(1, 140)
	end
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local saved
	local hadAchievement, hadOutfit, hadScarlett = false, false, false
	local stubbed, realGetLevel, realAddOutfit = false, nil, nil
	local otherGrants = {}
	local made = {}

	local function isBot(self)
		local ok, yes = pcall(function()
			return self:getId() == botId
		end)
		return ok and yes
	end
	-- the bot's level read as 300 (Jack asks 250), the other sex's outfit recorded instead of given (Canary's hasOutfit
	-- answers for the player's own sex only, so the test could not put it back)
	local function stub(b)
		local other = b:getSex() == PLAYERSEX_FEMALE and OUTFIT.MALE or OUTFIT.FEMALE
		realGetLevel, realAddOutfit = rawget(Player, "getLevel"), rawget(Player, "addOutfit")
		local getLevel, addOutfit = Player.getLevel, Player.addOutfit
		rawset(Player, "getLevel", function(self, ...)
			if isBot(self) then
				return 300
			end
			return getLevel(self, ...)
		end)
		rawset(Player, "addOutfit", function(self, look, ...)
			if look == other and isBot(self) then
				otherGrants[#otherGrants + 1] = look
				return true
			end
			return addOutfit(self, look, ...)
		end)
		stubbed = true
	end
	local function unstub()
		if stubbed then
			rawset(Player, "getLevel", realGetLevel)
			rawset(Player, "addOutfit", realAddOutfit)
			stubbed = false
		end
	end
	local function own(b)
		return b:getSex() == PLAYERSEX_FEMALE and OUTFIT.FEMALE or OUTFIT.MALE
	end
	local function setGraves(b, value)
		for _, g in ipairs(GRAVES) do
			b:setStorageValue(GD.Graves[g], value)
		end
	end
	local function captureOr(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
	end

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, b)
			saved = KM.saveStorages(b, KEYS)
			hadAchievement = b:hasAchievement("Inquisition's Hand")
			hadScarlett = b:hasAchievement("A Study in Scarlett")
			hadOutfit = b:hasOutfit(own(b))
			if hadOutfit or hadAchievement then
				error("Bot Tester 1 has the Hand of the Inquisition outfit or Inquisition's Hand: the test cannot put that back")
			end
			for _, key in ipairs(KEYS) do
				b:setStorageValue(key, -1)
			end
			stub(b)
			b:teleportTo(KM.quietSpot(Position(32369, 32241, 7)) or b:getPosition())
		end,
		steps = {
			{ npc = "Jack Springer", say = "hi", expect = "Welcome, Bot Tester 1! There is much we have to {discuss}." },
			{ npc = "Jack Springer", say = "discuss", expect = "I have a {mission} of great urgency, that will need all of your skills." },
			{ npc = "Jack Springer", say = "mission", expect = "I need your help in a matter of utmost {urgency}." },
			{ npc = "Jack Springer", say = "late", expect = saysAll({ "While you travel and fight the threat where it arises", "Don't forget that you'll need very potent holy water for your task." }) },
			{
				label = "the quest started",
				act = function(t, b)
					t.check(b:getStorageValue(GD.Questline) == 1 and b:getStorageValue(GD.Graves.Edron) == 0 and b:getStorageValue(GD.Graves.Progress) == 0, "\"late\": the quest starts, the graves at 0")
					local text, done = KM.questLog(b, CATALOG, "01 The grave in Edron")
					t.check(text == "Find the grave in Edron's north." and not done, "the Quest Log shows the Edron grave to find: " .. tostring(text))
					local main = KM.questLog(b, CATALOG, "* Grave Danger - The Lich Knights")
					t.check(main ~= nil and main:find("Graves explored: 0/12", 1, true) ~= nil, "the first mission counts 0 of 12 graves: " .. tostring(main and main:sub(-24)))
				end,
			},
			{ npc = "Jack Springer", say = "bye", expect = "Good bye" },
			{ npc = "Jack Springer", say = "hi", expect = "Welcome, Bot Tester 1! Is there anything to {report}?" },
			{ npc = "Jack Springer", say = "report", expect = "Sadly, I have no news yet." },
			{
				label = "the twelve graves",
				act = function(t, b)
					b:setStorageValue(GD.Graves.Edron, 1)
					b:setStorageValue(GD.Graves.Progress, 5)
					local text, done = KM.questLog(b, CATALOG, "01 The grave in Edron")
					t.check(text == "The Edron grave was visited." and done, "a grave done: its mission completed: " .. tostring(text))
					local main = KM.questLog(b, CATALOG, "* Grave Danger - The Lich Knights")
					t.check(main ~= nil and main:find("Graves explored: 5/12", 1, true) ~= nil, "the first mission counts the graves done: " .. tostring(main and main:sub(-24)))
					setGraves(b, 1)
					b:setStorageValue(GD.Graves.Progress, 12)
				end,
			},
			{ npc = "Jack Springer", say = "report", expect = "By now the cultists of the Shiron'Fal seem to have abandoned their search." },
			{ npc = "Jack Springer", say = "ultimate", expect = saysAll({ "It became obvious that their goal is to raise an ancient and fallen king", "With each lich-knight being able to raise and control lesser undead" }) },
			{ npc = "Jack Springer", say = "threat", expect = saysAll({ "You have to travel to the isle of the kings.", "All I can do right now is to wish you good luck and may the gods bless you." }) },
			{
				label = "King Zelos next",
				act = function(t, b)
					t.check(b:getStorageValue(GD.Stage) == 1 and b:getStorageValue(GD.Questline) == 2, "the threat told: King Zelos is next (Stage 1, the quest's second state)")
				end,
			},
			{ npc = "Jack Springer", say = "report", expect = "You need to travel to the isle of the kings and end this threat before they raise king Zelos!" },
			{
				label = "King Zelos killed",
				act = function(t, b)
					b:setStorageValue(GD.Bosses.KingZelos.Killed, 1)
				end,
			},
			{ npc = "Jack Springer", say = "report", expect = REWARD },
			{
				label = "the reward",
				act = function(t, b)
					t.check(b:hasOutfit(own(b)) and #otherGrants == 1 and b:hasAchievement("Inquisition's Hand") and b:getStorageValue(GD.Questline) == 3 and b:getStorageValue(HI.Outfits) == 1, "the Hand of the Inquisition outfit (both sexes), Inquisition's Hand, the quest done")
				end,
			},
			{ npc = "Jack Springer", say = "report", expect = "Indeed you averted us a great danger!" },
			{ npc = "Jack Springer", say = "hi", expect = "Welcome, Bot Tester 1! Is there anything to {report}?" },
			{
				label = "the bosses' kill event, the Order of the Cobra",
				act = function(t, b)
					for _, name in ipairs({ "Lord Azaram", "Sir Baeloc" }) do
						local m = Game.createMonster(name, OUTSIDE, false, true)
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
						t.check(has, name .. " carries the kill event that counts its grave (grave_danger_death)")
					end
					local kill
					for _, o in ipairs(captureOr("data-otservbr-global/scripts/quests/grave_danger_quest/creaturescripts_boss_kill.lua")) do
						if o.kind == "CreatureEvent" and o.args[1] == "grave_danger_death" then
							kill = o
						end
					end
					local function dies(name)
						return kill and pcall(kill.onDeath, {
							getName = function()
								return name
							end,
							getDamageMap = function()
								return { [botId] = { total = 100, ticks = 1 } }
							end,
						})
					end
					t.check(dies("Gaffir") and b:getStorageValue(GD.Cobra) == 1, "Gaffir's death starts the Order of the Cobra in the Quest Log")
					local text = KM.questLog(b, CATALOG, "The Order of the Cobra")
					t.check(text ~= nil and text ~= "", "its first state has a text: " .. tostring(text))
					t.check(dies("Scarlett Etzel") and b:getStorageValue(GD.Cobra) == 2, "Scarlett Etzel's death completes it")
				end,
			},
		},
		finish = function(t, b)
			unstub()
			for _, id in ipairs(made) do
				local m = Creature(id)
				if m then
					m:remove()
				end
			end
			-- (removeOutfitsForever: should a save have run during the test, the engine's saved outfit keys would bring a
			-- plain removeOutfit's outfit back at the next login; the GD3 review, 2026-10-14)
			if not hadOutfit then
				b:removeOutfitsForever({ own(b) })
			end
			if not hadAchievement and b:hasAchievement("Inquisition's Hand") then
				b:removeAchievement("Inquisition's Hand")
			end
			-- (Scarlett's death in the kill handler gives A Study in Scarlett: taken back unless the bot had it)
			if not hadScarlett and b:hasAchievement("A Study in Scarlett") then
				b:removeAchievement("A Study in Scarlett")
			end
			if saved then
				KM.restoreStorages(b, saved)
			end
		end,
	})
end
