-- Phase 3 #5 (D27): /moonhunts (data/scripts/talkactions/gm/tibiaot_moonhunts.lua), called through the script's own
-- handler: finish completes the running hunts (Quest Log slot shows it done, the missing kills counted with base
-- experience), marks adds and takes Moon Marks (never below 0; a new rank told; a "gm" line in the log), both syntaxes
-- ("marks 60" and "marks, 30"), wrong use changes nothing. Bot Tester 1's Moon Hunts rows are wiped. Needs 1 bot.
return function(t)
	local MH = MoonHunts
	local a = Player("Bot Tester 1")
	if not t.check(a ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local aId = a:getGuid()
	local expBefore = a:getExperience() -- the claim gives real experience: taken back
	local function wipe()
		db.query("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` = " .. aId)
		db.query("DELETE FROM `lunaris_hunts_players` WHERE `player_id` = " .. aId)
		db.query("DELETE FROM `lunaris_hunts_log` WHERE `player_id` = " .. aId)
		MH.players[aId] = nil
	end
	wipe()
	MH.load(a)
	local s = MH.state(a)
	local command = t.capture("data/scripts/talkactions/gm/tibiaot_moonhunts.lua")[1]
	local function say(param)
		command.onSay(t.player, "/moonhunts", param)
	end

	say("Bot Tester 1, finish")
	t.check(next(s.slots) == nil, "finish without a running hunt changes nothing")
	MH.take(a, "rotworms")
	MH.take(a, "trolls")
	s.hunts["trolls"].kills = 100
	say("Bot Tester 1, finish")
	local rot, tro = s.hunts["rotworms"], s.hunts["trolls"]
	t.check(rot.kills == 250 and rot.exp == 250 * MonsterType("rotworm"):experience() and tro.kills == 250 and a:getStorageValue(MH.STORAGE_SLOTS[1]) == 2, "finish: both running hunts done, the missing kills at the first creature's base experience")
	local ok = MH.claim(a, "rotworms")
	t.check(ok and s.marks == 2, "a finished hunt is claimed as usual")

	say("Bot Tester 1, marks 60")
	t.check(s.marks == 62 and s.earned == 62 and MH.rankIndex(s.earned) == 2, "marks 60: 62 to spend, 62 earned, rank Tracker")
	say("Bot Tester 1, marks, 30")
	t.check(s.marks == 92 and s.earned == 92, "marks, 30 (the other syntax): 92")
	say("Bot Tester 1, marks -500")
	t.check(s.marks == 0 and s.earned == 0, "marks -500 takes only what there is: 0")
	say("Bot Tester 1, dance")
	say("Nobody Here At All, marks 5")
	say("")
	t.check(s.marks == 0 and s.earned == 0, "wrong use and an offline name change nothing")

	t.after(1200, function(t)
		local resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n`, COALESCE(SUM(`marks`), 0) AS `s` FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'gm'", aId))
		local n, sum = 0, -1
		if resultId then
			n, sum = Result.getNumber(resultId, "n"), Result.getNumber(resultId, "s")
			Result.free(resultId)
		end
		t.check(n == 3 and sum == 60 + 30 - 92, string.format("3 GM lines in the log (%d), adding up to %d", n, sum))
		local p = Player("Bot Tester 1")
		local extra = p:getExperience() - expBefore
		if extra > 0 then
			p:removeExperience(extra, false)
		end
		wipe()
		for _, key in ipairs({ MH.STORAGE_STARTED, MH.STORAGE_SLOTS[1], MH.STORAGE_SLOTS[2], MH.STORAGE_SLOTS[3] }) do
			p:setStorageValue(key, -1)
		end
		MH.load(p)
		t.check(p:getExperience() == expBefore, "the bot is back at its experience")
		t.done()
	end)
end
