-- The daily reward's lane as real Tibia (the reward wall chat, 2026-10-07; owner D98 (2); TibiaWiki "Daily Reward
-- System", "Temple Teleport Scroll"; tibia.com news 5739): day 3 gives premium three Prey Wildcards (two before, the
-- count CipSoft raised in 2020); day 5 a temporary gold converter of 100 charges, and for premium a temple teleport
-- scroll too (it gave Prey Wildcards again, a copy of day 3); the rune and potion lists hold what the vocation can drink
-- by our potions (data/scripts/actions/items/potions.lua: great mana for paladins and monks, strong mana for knights
-- were missing); the seventh bonus is "Soul Point Regeneration". Checks what the Reward Wall is sent for each day
-- (Player.readDailyReward into a recording message, for a premium and a free account and each vocation), and the
-- claims of days 3 and 5 through the real handler beside a shrine (the Prey Wildcards are counted by a stand-in for
-- addPreyCards: a script can't take them back). The module is loaded from disk (dofile), so an old copy can be tested
-- without a restart. Bot Tester 3 on server 2; its state, inbox, place and history rows are put back.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 25 rw_lane
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

-- a NetworkMessage stand-in that keeps what is written, in order
local function recorder()
	local r = { out = {} }
	local function put(kind)
		return function(self, value)
			self.out[#self.out + 1] = { kind, value }
		end
	end
	r.addByte, r.addU16, r.addU32, r.addString = put("u8"), put("u16"), put("u32"), put("str")
	return r
end

-- what the wall gets for one day: a readable line ("2 | 1x prey 3", "2 | item 25719 temporary gold converter x1 | ...")
local function dayLine(day, premium, vocationId)
	local fake = {
		getVocation = function()
			return {
				getBaseId = function()
					return vocationId
				end,
			}
		end,
	}
	local msg = recorder()
	Player.readDailyReward(fake, msg, day, premium and 1 or 0)
	local o, i = msg.out, 1
	local function take()
		local v = o[i]
		i = i + 1
		return v and v[2]
	end
	local systemType = take()
	if systemType == 1 then
		local pick = take()
		local n = take()
		local ids = {}
		for _ = 1, n or 0 do
			ids[#ids + 1] = take()
			take() -- name
			take() -- weight
		end
		return { kind = "pick", count = pick, ids = ids }
	end
	local entries = {}
	for _ = 1, take() or 0 do
		local entryType = take()
		if entryType == 1 then
			local id, name, count = take(), take(), take()
			entries[#entries + 1] = string.format("item %s %s x%s", tostring(id), tostring(name), tostring(count))
		elseif entryType == 2 then
			entries[#entries + 1] = "prey " .. tostring(take())
		elseif entryType == 3 then
			entries[#entries + 1] = "xp " .. tostring(take())
		else
			entries[#entries + 1] = "type " .. tostring(entryType)
		end
	end
	return { kind = "bundle", text = table.concat(entries, " | ") }
end

local function has(list, id)
	for _, v in ipairs(list) do
		if v == id then
			return true
		end
	end
	return false
end

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	dofile("data/libs/systems/daily_reward.lua")
	dofile("data/modules/scripts/daily_reward/daily_reward.lua")
	local S = DailyReward.storages
	local V = VOCATION.BASE_ID

	-- what the wall is sent
	local ok, err = pcall(function()
		local d3 = dayLine(3, true, V.SORCERER)
		t.check(d3.text == "prey 3", "day 3 for premium: three Prey Wildcards (" .. tostring(d3.text) .. ")")
		t.check(dayLine(3, false, V.SORCERER).text == "prey 1", "day 3 for a free account: one Prey Wildcard")
		local d5p, d5f = dayLine(5, true, V.SORCERER), dayLine(5, false, V.SORCERER)
		t.check(d5p.text == "item 25719 temporary gold converter x1 | item 25718 temple teleport scroll x1",
			"day 5 for premium: a temporary gold converter and a temple teleport scroll (" .. tostring(d5p.text) .. ")")
		t.check(d5f.text == "item 25719 temporary gold converter x1", "day 5 for a free account: a temporary gold converter (" .. tostring(d5f.text) .. ")")
		t.check(dayLine(7, true, V.SORCERER).text == "xp 30" and dayLine(7, false, V.SORCERER).text == "xp 10", "day 7: 30 / 10 minutes of XP boost (as before)")
		local d1 = dayLine(1, true, V.SORCERER)
		t.check(d1.kind == "pick" and d1.count == 10 and dayLine(4, true, V.SORCERER).count == 20, "days 1 and 4 for premium: pick 10 and 20 (as before)")
		-- the lists: what each vocation can drink (our potions.lua)
		local lists = {
			{ V.PALADIN, "paladin", { 238, 237, 236, 7642, 23374 }, { 239, 23373, 7643 } },
			{ V.MONK, "monk", { 238, 237, 236, 7642, 23374 }, { 239, 23373, 7643 } },
			{ V.KNIGHT, "knight", { 237, 236, 239, 7643, 23375 }, { 238, 23373, 7642 } },
			{ V.DRUID, "druid", { 237, 238, 23373 }, { 236, 239, 7642 } },
			{ V.SORCERER, "sorcerer", { 237, 238, 23373 }, { 236, 239, 7642 } },
		}
		for _, l in ipairs(lists) do
			local ids = dayLine(1, true, l[1]).ids or {}
			local missing, wrong = {}, {}
			for _, id in ipairs(l[3]) do
				if not has(ids, id) then
					missing[#missing + 1] = id
				end
			end
			for _, id in ipairs(l[4]) do
				if has(ids, id) then
					wrong[#wrong + 1] = id
				end
			end
			t.check(#missing == 0 and #wrong == 0, string.format("the %s's list: every potion it can drink, none it can't (missing {%s}, wrong {%s})", l[2], table.concat(missing, ","), table.concat(wrong, ",")))
		end
		t.check(DailyReward.strikeBonuses[7].text == "Soul Point Regeneration", "the seventh bonus is \"Soul Point Regeneration\" (" .. DailyReward.strikeBonuses[7].text .. ")")
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end

	-- the claims of days 3 and 5
	local saved = {
		avoidDouble = p:getStorageValue(S.avoidDouble),
		day = p:getStorageValue(S.currentDayStreak),
		next = p:getStorageValue(S.nextRewardTime),
		streak = p:kv():scoped("daily-reward"):get("streak") or false,
		prey = p:getPreyCards(),
		pos = p:getPosition(),
	}
	local historyId = 0
	local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
	if rid then
		historyId = Result.getNumber(rid, "id")
		Result.free(rid)
	end
	-- (the test's items: those its claims delivered from now on, RwCrash.inboxSince; never told apart by their userdata)
	local since = systemTime()
	local function newItems()
		return RwCrash.inboxSince(p, since)
	end
	-- an open day at the given lane index (the claim of yesterday's cycle)
	local function open(index)
		p:setStorageValue(S.avoidDouble, GetScheduledLastServerSave() - 86400)
		p:setStorageValue(S.currentDayStreak, index)
	end
	-- a bundle's claim as the client sends it: the target byte (0, the shrine) and nothing to pick
	local function claim()
		local values = { 0 }
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i] or 0
		end
		return p:selectDailyReward({ getByte = nextValue, getU16 = nextValue })
	end
	local realAddPrey = rawget(Player, "addPreyCards")
	local preyAdded = 0
	local spot = RwCrash.besideShrine(p)
	ok, err = pcall(function()
		if not t.check(spot ~= nil, "a free square beside a reward shrine") then
			return
		end
		p:teleportTo(spot)
		rawset(Player, "addPreyCards", function(self, n)
			if self:getId() == p:getId() then
				preyAdded = preyAdded + n
				return true
			end
			return realAddPrey(self, n)
		end)
		t.check(p:isPremium(), "Bot Tester 3 is premium (as every account: freePremium)")
		open(2)
		claim()
		t.check(preyAdded == 3 and DailyReward.isRewardTaken(p:getId()), "the claim of day 3: three Prey Wildcards (" .. preyAdded .. ")")

		preyAdded = 0
		open(4)
		claim()
		t.check(preyAdded == 0, "the claim of day 5 gives no Prey Wildcards (" .. preyAdded .. ")")
		local got = newItems()
		local converter, scroll, other = nil, nil, 0
		for _, item in ipairs(got) do
			if item:getId() == 25719 then
				converter = item
			elseif item:getId() == 25718 then
				scroll = item
			else
				other = other + 1
			end
		end
		t.check(converter ~= nil and scroll ~= nil and other == 0 and #got == 2, "the claim of day 5: a temporary gold converter and a temple teleport scroll in the Store inbox (" .. #got .. " items)")
		t.check(converter ~= nil and converter:getCharges() == 100, "the gold converter has 100 charges (" .. tostring(converter and converter:getCharges()) .. ")")
		local text = ""
		local hid = db.storeQuery("SELECT `description` FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid() .. " ORDER BY `id` DESC LIMIT 1")
		if hid then
			text = Result.getString(hid, "description")
			Result.free(hid)
		end
		t.check(text == "Claimed reward no. 5. Received items: 1x temporary gold converter (100 charges), 1x temple teleport scroll.", "its history line says what came (" .. text .. ")")
		t.check(DailyReward.isRewardTaken(p:getId()) and p:getDayStreak() == 5, "the day is taken and the lane at day 6 (" .. p:getDayStreak() .. ")")
	end)
	rawset(Player, "addPreyCards", realAddPrey)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	-- put back: the inbox, the history rows, the state, the place (a moment for the teleport limit)
	for _, item in ipairs(newItems()) do
		item:remove()
	end
	db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid())
	p:setStorageValue(S.avoidDouble, saved.avoidDouble)
	p:setStorageValue(S.currentDayStreak, saved.day)
	p:setStorageValue(S.nextRewardTime, saved.next)
	if saved.streak == false then
		p:kv():scoped("daily-reward"):remove("streak")
	else
		p:kv():scoped("daily-reward"):set("streak", saved.streak)
	end
	RwCrash.syncCollected(p)
	t.check(p:getPreyCards() == saved.prey, "no Prey Wildcards added (" .. saved.prey .. " -> " .. p:getPreyCards() .. ")")
	t.after(1600, function(t)
		local p2 = Player("Bot Tester 3")
		local tile = Tile(saved.pos)
		local home = (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and saved.pos or (p2 and p2:getTown():getTemplePosition())
		if p2 then
			p2:teleportTo(home)
		end
		t.check(p2 and p2:getPosition() == home, "Bot Tester 3 is back in a protection zone")
		t.done()
	end)
end
