-- The Almanac of the Dark Orders from start to finish in one run (design section 3; test al_full of section 11), Bot
-- Tester 1 from "never started" to the epilogue with the real objects, handlers and NPCs: Domizian's offer, the bone
-- shrine's ashes, Suhayla's reading, Antaly's scroll and Antirra's bookcase with the star key, the two hill shamans (the
-- spawner's own, their death rule called with the bot as the credited player), the reveal, the four fires with the
-- chart, the vestibule's moonlight, the Gate of Phases (invited for the beta), the moon's road walked mirror by mirror
-- to the seal, the passage into the inner hall, the lectern and Antirra's echo, Domizian's warning, Heliodor, the
-- werelions' words on the mosaic with the lion ring, the lever's own check, the fight replaced by its reward rule
-- (Almanac.onBossReward, as af8_full replaces the beasts), the lectern's almanac, Suhayla's last reading and Domizian's
-- epilogue; every mission of the Quest Log completed. The bot's level is faked to 200; it never stands among monsters
-- (the vestibule, the gate hall, the wings, the inner hall and Heliodor's room have none; the hills and the altar are
-- one-tick visits). Everything is put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 150 al_full).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local AF = AncientFeud
local S = A.STAGE
local MH = MoonHunts
local HOF = HallOfFame
local LD, LS, LH = A.LINES.domizian, A.LINES.suhayla, A.LINES.heliodor
local RING = A.ITEM.LION_RING
local WORDS = "The sun guides our hearts. The moon guards our dreams."
local LECTERN_SQUARE = Position(33081, 33102, 12) -- before the lectern, in the inner hall

local record, undoLevel, handlers, listener, messages, home, startTime
local mh, mhStorages, hadBound, kvBefore, inboxBefore, realCredited, realReach, realFight
local rings

local function first(text)
	return type(text) == "table" and text[1] or text
end

local function act(label, fn, gap)
	return { act = fn, label = label, gap = gap or 700 }
end

local function greet(text)
	return (text:gsub("|PLAYERNAME|", "Bot Tester 1"))
end

local function line(text, want)
	local start = first(text)
	return function(answers, bot)
		local ok = #answers >= 1 and answers[1]:sub(1, #start) == start and A.stage(bot) == want
		return ok, string.format("stage %d: %s", A.stage(bot), table.concat(answers, " | "):sub(1, 100))
	end
end

local function has(text)
	for _, m in ipairs(messages.messages) do
		if m == text then
			return true
		end
	end
	return false
end

local function use(aid, item, bot)
	messages.clear()
	return handlers[aid].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
end

local function moonAlmanacs(bot)
	local list = {}
	local inbox = bot:getStoreInbox()
	for _, item in ipairs(inbox and inbox:getItems(true) or {}) do
		if item:getActionId() == A.ITEMS.moonAlmanac.aid then
			list[#list + 1] = item
		end
	end
	return list
end

-- a mirror of wing 1 turned by its Use
local function turn(letter)
	return act("mirror " .. letter, function(t, bot)
		local m = A.itemsOn(A.wingPos(1, A.WING.mirrors[letter]), { A.ITEM.MIRROR_BACKSLASH, A.ITEM.MIRROR_SLASH })[1]
		t.check(m ~= nil and use(A.AID.MIRROR, m, bot) ~= nil and has(A.MSG.TURN), "mirror " .. letter .. " turned")
	end, 400)
end

return function(t)
	QW.run(t, {
		npcs = { Domizian = A.POS.domizian, Suhayla = A.POS.suhayla, Heliodor = Position(33135, 32326, 12) },
		setup = function(t, bot)
			if bot:getSlotItem(CONST_SLOT_RING) ~= nil then
				error("the bot's ring slot is not free")
			end
			record = AL.begin(bot)
			home = bot:getPosition()
			startTime = os.time()
			undoLevel = AL.fake(bot, "getLevel", 200)
			handlers = AL.handlers(t, "data-otservbr-global/scripts/quests/almanac/almanac_items.lua")
			for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/grimvale/ancient_feud_events.lua")) do
				if object.kind == "TalkAction" then
					listener = object
				end
			end
			messages = AL.captureMessages(bot)
			rings = AL.AFT.snapshot(bot, { RING })
			A.hillPaused = true
			realCredited = MH.creditedPlayers
			realReach = HOF.reach
			HOF.reach = function()
				return nil
			end
			realFight = A.fight
			hadBound = bot:hasAchievement(A.ACHIEVEMENT.BOUND)
			kvBefore = { kills = A.kv(bot):get("kills") }
			local s = MH.state(bot) or MH.load(bot)
			mh = { marks = s.marks, earned = s.earned }
			mhStorages = { [MH.STORAGE_STARTED] = bot:getStorageValue(MH.STORAGE_STARTED) }
			for _, key in ipairs(MH.STORAGE_SLOTS) do
				mhStorages[key] = bot:getStorageValue(key)
			end
			inboxBefore = #moonAlmanacs(bot)
		end,
		finish = function(t, bot)
			if undoLevel then
				undoLevel()
			end
			if messages then
				messages.stop()
			end
			A.hillPaused = false
			MH.creditedPlayers = realCredited
			HOF.reach = realReach
			A.fight = realFight
			for w = 1, 3 do
				A.wingReset(w)
			end
			local list = moonAlmanacs(bot)
			for i = #list, inboxBefore + 1, -1 do
				list[i]:remove()
			end
			local s = MH.state(bot)
			if s then
				s.marks, s.earned = mh.marks, mh.earned
				MH.savePlayer(bot:getGuid())
			end
			db.query(string.format("DELETE FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'quest' AND `subject` = 'almanac' AND `created_at` >= %d", bot:getGuid(), startTime))
			for key, value in pairs(mhStorages) do
				if bot:getStorageValue(key) ~= value then
					bot:setStorageValue(key, value)
				end
			end
			if not hadBound and bot:hasAchievement(A.ACHIEVEMENT.BOUND) then
				bot:removeAchievement(A.ACHIEVEMENT.BOUND)
			end
			if kvBefore.kills == nil then
				A.kv(bot):remove("kills")
			else
				A.kv(bot):set("kills", kvBefore.kills)
			end
			local fixedRings = AL.AFT.restoreItems(bot, rings)
			local fixed = AL.finish(bot, record)
			t.log("put back: rings " .. (fixedRings == "" and "unchanged" or fixedRings) .. "; " .. (fixed == "" and "nothing else to fix" or fixed))
			t.check(bot:getSlotItem(CONST_SLOT_RING) == nil and A.stage(bot) == math.max(record.keys[A.STORAGE.Questline], 0), "the bot's ring slot and quest storages as before")
		end,
		steps = {
			-- mission 1: Domizian and the ashes
			{ npc = "Domizian", say = "hi", expect = "Greetings, traveller!" },
			{ npc = "Domizian", say = "mission", expect = line(LD.offer, 0) },
			{ npc = "Domizian", say = "yes", expect = line(LD.yes, S.ASHES) },
			{ npc = "Domizian", say = "bye" },
			act("the bone shrine's ashes", function(t, bot)
				local item = A.itemsOn(Position(33200, 32440, 11), AF.SHRINE.items)[1] or A.itemsOn(Position(33201, 32441, 11), AF.SHRINE.items)[1]
				t.check(item ~= nil and use(A.AID.SHRINE, item, bot) == true and has(A.MSG.ASHES_PAGE) and A.stage(bot) == S.PAGE and A.carries(bot, A.ITEMS.page.aid),
					"the ashes: the scorched page, stage 2")
			end),
			-- mission 2: Suhayla's reading
			{ npc = "Suhayla", say = "hi", expect = greet(LS.greetPage) },
			{ npc = "Suhayla", say = "page", expect = line(LS.reading, S.SEARCH) },
			{ npc = "Suhayla", say = "bye" },
			-- mission 3: the libraries with the star key
			act("Antaly's scroll and Antirra's bookcase", function(t, bot)
				local scroll = A.itemsOn(A.POS.scroll, { 639 })[1]
				local bookcase = A.itemsOn(A.POS.bookcase, { 6367 })[1]
				use(A.AID.SCROLL, scroll, bot)
				local slip = has(A.MSG.SCROLL_SLIP)
				use(A.AID.BOOKCASE, bookcase, bot)
				t.check(A.carries(bot, A.ITEMS.key.aid) and slip and has(A.MSG.BOOKCASE_FOUND) and A.value(bot, "Library") == 3, "with the star key: the slip, the treatise's empty binding (Library 3)")
			end),
			-- mission 4: the hill shamans (the spawner's own; their death rule with the bot credited)
			act("the two hill shamans", function(t, bot)
				MH.creditedPlayers = function()
					return { bot }
				end
				local given = 0
				for i, hill in ipairs({ "north", "south" }) do
					local slot = A.HILL_SLOTS[i == 1 and 2 or 4]
					local m = A.spawnOnHill({ pos = slot.pos, hill = hill }, "werehyaena shaman")
					if m then
						given = given + A.onHillShamanDeath(m)
						m:remove()
					end
				end
				MH.creditedPlayers = realCredited
				t.check(given == 2 and A.hasPiece(bot, "north") and A.hasPiece(bot, "south"), "a piece from each hill's shaman")
			end),
			-- the story turn
			{ npc = "Suhayla", say = "hi" },
			{ npc = "Suhayla", say = "mission", expect = line(LS.reveal, S.CHART) },
			{ npc = "Suhayla", say = "bye" },
			-- mission 5: the four fires, the moonlight, the gate, the road
			act("the four fires with the chart", function(t, bot)
				local fire = A.POS.fires[1]
				local item = A.itemsOn(fire.from, A.ITEM.BASINS)[1]
				t.check(item ~= nil and use(A.AID.FIRES, item, bot) == true and has(A.MSG.FIRES_CHART), "the fires flare (the chart held)")
			end, 2000),
			act("in the vestibule", function(t, bot)
				t.check(bot:getPosition() == A.POS.vestibule and A.seal(bot) == 1, "the vestibule, Seal 1")
				bot:teleportTo(A.POS.moonlightDown)
			end, 1000),
			act("the Gate of Phases", function(t, bot)
				t.check(bot:getPosition() == A.POS.gateHall, "the vestibule's moonlight: the gate hall")
				bot:setStorageValue(A.STORAGE.BetaInvite, 1)
				bot:teleportTo(A.POS.gateStones[3])
				local gate = A.itemsOn(A.POS.gate, { 12191 })[1]
				use(A.AID.GATE, gate, bot)
				t.check(A.wings[1].team ~= nil and A.wingAt(bot:getPosition()) == 1, "invited, on a stone: into wing 1")
			end),
			turn("b"), turn("d"), turn("e"), turn("f"), turn("g"), turn("h"), turn("j"), turn("k"),
			act("the light runs to the seal", function(t, bot)
				t.check(has(A.MSG.SUCCESS) and A.wings[1].solved, "the moon's road is walked: \"The light runs along the moon's road...\"")
			end, 4500),
			act("the seal open", function(t, bot)
				t.check(A.stage(bot) == S.ROAD and A.seal(bot) == 2, "the seal of the inner hall slides aside: stage 5, Seal 2")
				bot:teleportTo(A.wingPos(1, A.WING.oneWay))
			end, 1000),
			act("the lectern", function(t, bot)
				t.check(bot:getPosition() == A.POS.innerHall, "the passage's moonlight: the inner hall")
				bot:teleportTo(LECTERN_SQUARE)
				local lectern = A.itemsOn(A.POS.lectern, { 3522, 11440 })
				use(A.AID.LECTERN, lectern[#lectern], bot)
				t.check(has(A.MSG.LECTERN_FROST) and A.stage(bot) == S.ECHO, "the almanac in the frost, Antirra's echo: stage 6")
			end),
			-- Domizian's warning, Heliodor
			{ npc = "Domizian", say = "hi", expect = "Greetings, traveller!" },
			{ npc = "Domizian", say = "lich", expect = line(LD.warning, S.HELIODOR) },
			{ npc = "Domizian", say = "bye" },
			{ npc = "Heliodor", say = "hi", expect = "Greetings!" },
			{ npc = "Heliodor", say = "domizian", expect = line(LH.almanac, S.ALTAR) },
			{ npc = "Heliodor", say = "bye" },
			-- mission 6: the werelions' words on the mosaic
			act("the altar of the sun and the moon", function(t, bot)
				bot:addItem(RING, 1, false, 1, CONST_SLOT_RING)
				messages.clear()
				AL.visit(bot, AF.POS.altar, home, function(v)
					listener.onSay(v, WORDS, "", TALKTYPE_SAY)
				end)
				t.check(has(A.MSG.ALTAR_BLESSED) and A.stage(bot) == S.BINDING and bot:getStorageValue(A.STORAGE.Ring) == 1, "the werelions' words with the lion ring: the sun answers, stage 9")
			end),
			-- mission 7: the lever's own check, then the fight replaced by its reward rule
			act("the binding circle", function(t, bot)
				t.check(A.leverAllows(bot, { { creature = bot } }) == true, "the lever lets the bot in (stage 9, invited)")
				A.fight = { full = false, called = 0, freed = 0, killed = 0, adds = {}, credited = {}, ring = {}, packs = {}, over = true, bossId = 0 }
				A.onBossReward(MonsterType(A.BOSS.name), bot, {}, 1)
				A.fight = realFight
				t.check(A.stage(bot) == S.DESTROYED, "Antirra destroyed (the reward rule): stage 10")
				bot:teleportTo(LECTERN_SQUARE)
				local lectern = A.itemsOn(A.POS.lectern, { 3522, 11440 })
				use(A.AID.LECTERN, lectern[#lectern], bot)
				t.check(has(A.MSG.LECTERN_TAKE) and A.carries(bot, A.ITEMS.darkAlmanac.aid), "the frost is gone: the almanac of the Dark Orders")
			end),
			{ npc = "Suhayla", say = "hi" },
			{ npc = "Suhayla", say = "almanac", expect = function(answers, bot)
				local ok = line(LS.lastReading, S.COPY)(answers, bot)
				return ok and #moonAlmanacs(bot) == inboxBefore + 1 and bot:hasAchievement(A.ACHIEVEMENT.BOUND), "the last reading: stage 11, the almanac of the moon, \"Bound to Fail\""
			end },
			{ npc = "Suhayla", say = "bye" },
			{ npc = "Domizian", say = "hi", expect = "Greetings, traveller!" },
			{ npc = "Domizian", say = "news", expect = line(LD.epilogue, S.DONE) },
			{ npc = "Domizian", say = "bye" },
			act("the Quest Log", function(t, bot)
				local questId = Game.getQuestIdByName("The Almanac of the Dark Orders")
				local done = 0
				for n = 1, 7 do
					if questId and bot:missionIsCompleted(questId, n) then
						done = done + 1
					end
				end
				t.check(done == 7, "the Quest Log: all seven missions completed (" .. done .. ")")
			end),
		},
	})
end
