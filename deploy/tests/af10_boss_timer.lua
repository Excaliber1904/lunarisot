-- An Ancient Feud's four beasts can be fought every 20 hours (owner 2026-10-02; TibiaWiki EN and BR; Canary had 10):
-- scripts/quests/grimvale/actions_portal_minis_ancient_feud.lua. Bot Tester 1 steps on each of the four slabs for real
-- within one server tick (it walks onto the slab from the square in front of it, as a player does: a teleport onto it
-- cannot start the slab's own teleport; the slab needs level 250: for that step the bot reads as level 250), lands in the boss room,
-- the boss is removed and the bot brought back at once; the cooldown must be about 72,000 seconds, a second step is
-- refused with "You have to wait 20 hours...". Every cooldown is put back as it was. Needs 1 bot (run.ps1 -Bots 1
-- -Seconds 30 af10_boss_timer).
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SLABS = {
	{ name = "Yirkas Blue Scales", from = Position(33123, 32240, 12), dir = DIRECTION_NORTH, slab = Position(33123, 32239, 12), room = Position(33154, 32246, 12), boss = Position(33154, 32252, 12) },
	{ name = "Srezz Yellow Eyes", from = Position(33130, 32252, 12), dir = DIRECTION_EAST, slab = Position(33131, 32252, 12), room = Position(33120, 32278, 12), boss = Position(33122, 32285, 12) },
	{ name = "Utua Stone Sting", from = Position(33123, 32264, 12), dir = DIRECTION_SOUTH, slab = Position(33123, 32265, 12), room = Position(33087, 32240, 12), boss = Position(33087, 32245, 12) },
	{ name = "Katex Blood Tongue", from = Position(33115, 32252, 12), dir = DIRECTION_WEST, slab = Position(33114, 32252, 12), room = Position(33149, 32283, 12), boss = Position(33152, 32289, 12) },
}

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()

	-- the slab reads the level; only for this bot and only during the step
	local realGetLevel = rawget(Player, "getLevel")
	local function asLevel250(fn)
		rawset(Player, "getLevel", function(self)
			if self:getId() == botId then
				return 250
			end
			return realGetLevel(self)
		end)
		local ok, err = pcall(fn)
		rawset(Player, "getLevel", realGetLevel)
		if not ok then
			error(err)
		end
	end

	local function removeBoss(name, pos)
		for _, creature in ipairs(Game.getSpectators(pos, false, false, 8, 8, 8, 8)) do
			if creature:isMonster() and creature:getName() == name then
				creature:remove()
				return true
			end
		end
		return false
	end

	local function run(i)
		if i > #SLABS then
			t.check(Player(botId):getPosition() == home and rawget(Player, "getLevel") == realGetLevel, "Bot Tester 1 is back home, the level is its own again")
			return t.done()
		end
		local s = SLABS[i]
		local bot = Player(botId)
		local key = "boss.cooldown." .. MonsterType(s.name):raceId()
		local old = bot:kv():get(key)
		bot:kv():set(key, 0)
		local landed, removed, left, message
		local msgs = AFT.captureMessages(bot)
		asLevel250(function()
			AFT.visit(bot, s.from, home, function(bot)
				bot:move(s.dir)
				landed = bot:getPosition() == s.room
				removed = removeBoss(s.name, s.boss)
				left = bot:getBossCooldown(s.name) - os.time()
			end)
		end)
		t.check(landed and removed and left >= 71990 and left <= 72000, string.format("%s: the slab takes the bot in (%s), the boss stands there (%s), the cooldown is %d seconds (20 hours = 72,000)", s.name, tostring(landed), tostring(removed), left))
		t.after(1500, function(t)
			local bot = Player(botId)
			msgs.clear()
			asLevel250(function()
				bot:teleportTo(s.from)
				bot:move(s.dir)
			end)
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
