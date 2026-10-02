-- Grimvale's five minis can be fought every 20 hours (owner 2026-10-02, Lion Sanctum follow-up finding (7); TibiaWiki
-- EN: each infobox has cooldown 20; Canary had 10): scripts/quests/grimvale/actions_portal_minis_grimvale.lua. Bot
-- Tester 1 walks onto each of the five real slabs from the square in front of it within one server tick (a teleport
-- onto a slab cannot start the slab's own teleport), lands in the boss room, the boss is removed and the bot brought
-- back at once; the cooldown must be about 72,000 seconds and a second step is refused with "You have to wait 20
-- hours...". Every cooldown is put back as it was. Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 gv1_minis_timer).
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SLABS = {
	{ name = "Bloodback", from = Position(33167, 31978, 8), dir = DIRECTION_NORTH, room = Position(33182, 32012, 8), boss = Position(33184, 32016, 8) },
	{ name = "Darkfang", from = Position(33055, 31911, 9), dir = DIRECTION_NORTH, room = Position(33055, 31889, 9), boss = Position(33062, 31890, 9) },
	{ name = "Sharpclaw", from = Position(33128, 31972, 9), dir = DIRECTION_NORTH, room = Position(33121, 31998, 9), boss = Position(33120, 32002, 9) },
	{ name = "Shadowpelt", from = Position(33403, 32097, 9), dir = DIRECTION_WEST, room = Position(33395, 32112, 9), boss = Position(33384, 32114, 9) },
	{ name = "Black Vixen", from = Position(33442, 32052, 9), dir = DIRECTION_NORTH, room = Position(33448, 32038, 9), boss = Position(33450, 32034, 9) },
}

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()

	local function removeBoss(name, pos)
		for _, creature in ipairs(Game.getSpectators(pos, false, false, 10, 10, 10, 10)) do
			if creature:isMonster() and creature:getName() == name then
				creature:remove()
				return true
			end
		end
		return false
	end

	local function run(i)
		if i > #SLABS then
			t.check(Player(botId):getPosition() == home, "Bot Tester 1 is back home")
			return t.done()
		end
		local s = SLABS[i]
		local bot = Player(botId)
		local key = "boss.cooldown." .. MonsterType(s.name):raceId()
		local old = bot:kv():get(key)
		bot:kv():set(key, 0)
		local landed, removed, left
		local msgs = AFT.captureMessages(bot)
		AFT.visit(bot, s.from, home, function(v)
			v:move(s.dir)
			landed = v:getPosition() == s.room
			removed = removeBoss(s.name, s.boss)
			left = v:getBossCooldown(s.name) - os.time()
		end)
		t.check(landed and removed and left >= 71990 and left <= 72000, string.format("%s: the slab takes the bot in (%s), the boss stands there (%s), the cooldown is %d seconds (20 hours = 72,000)", s.name, tostring(landed), tostring(removed), left))
		t.after(1500, function(t)
			local bot = Player(botId)
			msgs.clear()
			bot:teleportTo(s.from)
			bot:move(s.dir)
			local back = bot:getPosition() == s.from
			bot:teleportTo(home)
			msgs.stop()
			local text = table.concat(msgs.messages, " | ")
			t.check(back and text:find("You have to wait 20 hours to face " .. s.name .. " again!", 1, true) ~= nil, string.format("%s again at once: refused (%s)", s.name, text))
			if old == nil then
				bot:kv():remove(key)
			else
				bot:kv():set(key, old)
			end
			t.check(bot:kv():get(key) == old, string.format("%s's cooldown back as it was (%s)", s.name, tostring(old)))
			t.after(1500, function()
				run(i + 1)
			end)
		end)
	end
	run(1)
end
