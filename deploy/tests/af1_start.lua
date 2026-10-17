-- An Ancient Feud, step 1 (deploy/LION-SANCTUM-DESIGN.md): Daniel Steelsoul's "lion" question starts the quest
-- (CipSoft's transcript, word for word); Domizian says nothing about the quest before that, then gives the
-- investigation speech (stage 2) and repeats it while the lairs are not investigated; nothing of the later steps
-- answers early (destroy, lost lion ring, trade). The Quest Log shows the step. Bot Tester 1's quest storages are
-- reset before and after. Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 af1_start).
local AF = AncientFeud
local KEYS = { AF.STORAGE.Questline, AF.STORAGE.PoolOfBlood, AF.STORAGE.Stonepile, AF.STORAGE.Pagoda, AF.STORAGE.Skull, AF.STORAGE.RhargusDemand, AF.STORAGE.Kills, AF.STORAGE.BossDoor, AF.DOOR, AF.SHORTCUT, Storage.Quest.U10_80.GrimvaleQuest.Started }

local function reset(bot)
	for _, key in ipairs(KEYS) do
		bot:setStorageValue(key, -1)
	end
end

local QUESTION = "Lately I heard rumours about the curse. That it has spread to the Darama Desert and that the lions there could also be were-creatures. Do you want to get to the bottom of it?"
local SENT = "Then please travel to Darashia and search for a man called Domizian. He lives in a house at the harbour. I know him for many years, he's a trustworthy friend. ... I'm sure, he can tell you more about the curse in the Darama Desert."
local INVESTIGATE = "So, Daniel Steelsoul sent you? He is a most respectable man and I'm honoured to know him. It is of advantage that you have already dealt with the were-sickness so you won't hurl yourself into this adventure unprepared. ... Listen, the curse has indeed spread to the Darama Desert - but not recently. It exists here since a long time but only few know about it. Here, it's not werewolves or werebears. The danger that plagues this region are the werehyaenas. ... Until now they were savage and smelly beasts who hunted down a travelling merchant now and then. But mostly they stayed in their subterranean lairs and lived off carrion. ... But a few weeks ago something changed. Suddenly they had shamans, something I never saw before. Those shamans are using bone talismans and paint their fur with runes. Runes I saw just once before ... on an artefact from Drefia. ... I'm afraid the werehyaenas have a kind of pact with the undead of Drefia but I don't have proof. Please go to their lairs and investigate. You will find the entrance north of the town, at a large standing stone. ... Be careful down there, though! Werehyaenas might not be the only danger you will have to face. I heard strange stories about blood pools, a talking skull and even liches."

local function said(text, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text
		local detail = table.concat(answers, " | ")
		if ok and extra and bot then
			local good, more = extra(bot)
			ok, detail = good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function stageIs(stage)
	return function(answers, bot)
		local now = bot and AF.stage(bot) or -1
		return #answers == 0 and now == stage, string.format("no answer (%s), stage %d", table.concat(answers, " | "), now)
	end
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	-- before Daniel: no quest talk
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "curse", stageIs(0) },
		{ "mission", stageIs(0) },
		{ "trade", stageIs(0) },
		{ "bye", "Farewell." },
	} },
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", function(answers)
			return #answers == 1 and answers[1]:find("Bot Tester 1", 1, true) ~= nil, table.concat(answers, " | ")
		end },
		{ "lion", QUESTION },
		{ "no", stageIs(0) },
		{ "lion", QUESTION },
		{ "yes", said(SENT, function(bot)
			local log = AF.questLog(bot)
			return AF.stage(bot) == AF.STAGE.SENT and log:find("Domizian", 1, true) ~= nil, "stage 1, the Quest Log names Domizian"
		end) },
		{ "bye", "PRAISE TO BANOR!" },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "were", said(INVESTIGATE, function(bot)
			local log = AF.questLog(bot)
			return AF.stage(bot) == AF.STAGE.INVESTIGATE and log:find("Pool of blood: not yet", 1, true) ~= nil, "stage 2, the Quest Log lists the places"
		end) },
		-- nothing investigated yet: the same speech
		{ "mission", said(INVESTIGATE, function(bot)
			return AF.stage(bot) == AF.STAGE.INVESTIGATE, "still stage 2"
		end) },
		{ "destroy", stageIs(2) },
		{ "lost lion ring", function(answers, bot)
			return #answers == 0 and bot:getItemCount(AF.ITEM.RING) == 0, "no answer and no ring: " .. table.concat(answers, " | ")
		end },
		{ "trade", stageIs(2) },
		{ "bye", function(answers, bot)
			-- the Quest Log entry exists with both missions
			local quest
			for _, q in pairs(Quests) do
				if q.name == "Grimvale Quest" then
					quest = q
				end
			end
			local ok = quest ~= nil and quest.missions[1].name == "An Ancient Feud" and quest.missions[2].name == "Rhargu's Demand"
			if bot then
				reset(bot)
			end
			return #answers == 1 and answers[1] == "Farewell." and ok, table.concat(answers, " | ") .. " (Quest Log: Grimvale Quest with An Ancient Feud and Rhargu's Demand: " .. tostring(ok) .. ")"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if bot then
		reset(bot)
	end
	-- his look: the Sun Priest with the first addon, in TibiaWiki's sprite's colours (owner 2026-10-02; the legs and feet
	-- the owner's pick of 2026-10-05, ab514bce, as looks2_npcs checks: this test still asked for 0/40, chat G, 2026-10-16)
	local domizian
	for _, creature in ipairs(Game.getSpectators(Position(33262, 32463, 6), false, false, 3, 3, 3, 3)) do
		if creature:isNpc() and creature:getName() == "Domizian" then
			domizian = creature
		end
	end
	local o = domizian and domizian:getOutfit()
	t.check(o and o.lookType == 1023 and o.lookAddons == 1 and o.lookHead == 95 and o.lookBody == 94 and o.lookLegs == 3 and o.lookFeet == 3, "Domizian wears the Sun Priest with its first addon (1023, addons 1, colours 95/94/3/3)")
	return dialogue(t)
end
