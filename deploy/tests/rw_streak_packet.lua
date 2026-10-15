-- The Reward Wall packet's streak state, outside the server (chat D, 2026-10-15; deploy/playtest-fixes/
-- D-CLIENT-CIPSOFT-LOOK.md part D1). Loads the datapack's daily_reward.lua in LuaJIT (the Lua Canary is built with)
-- with stand-ins for the engine, sends the wall for a character in each state and reads the bytes back, as CipSoft's
-- 15.11 client reads them: after "not taken", the streak's state (its DailyRewardStreakState: 1 expired, 2 running,
-- 4 never collected), the time left, then the jokers the claim takes (its jokersNeededForCollecting; the jokers owned
-- go as the resource 0x15). Before chat D the datapack sent a fixed 2 and the jokers owned. Also: both copies of the
-- file are the same (L12). No server or database. Run by deploy\ltc\feasibility\rewardwall-run.ps1 (step 0), or:
--   luajit deploy\tests\rw_streak_packet.lua <repo root>
local root = arg[1] or '.'
local passed, failed = 0, 0
local function check(ok, text)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
	end
	print((ok and 'PASS ' or 'FAIL ') .. text)
end

local function read(path)
	local f = io.open(path, 'rb')
	if not f then
		return nil
	end
	local text = f:read('*a')
	f:close()
	return (text:gsub('\r\n', '\n'))
end
local rel = '/data/modules/scripts/daily_reward/daily_reward.lua'
local live, override = read(root .. '/server' .. rel), read(root .. '/deploy/server-overrides' .. rel)
check(live ~= nil and live == override, 'server/ and deploy/server-overrides/ hold the same daily_reward.lua')
local source = os.getenv('RW_STREAK_FILE') and read(os.getenv('RW_STREAK_FILE')) or override
if not source then
	print('FAIL no daily_reward.lua to load')
	os.exit(1)
end

-- ------------------------------------------------------------------ stand-ins for the engine
-- anything the file touches at its load and that this test does not use: a value that can be called, indexed and
-- given fields, and that returns itself
local any
any = setmetatable({}, {
	__index = function() return any end,
	__call = function() return any end,
	__newindex = function() end,
	__add = function() return 0 end,
	__sub = function() return 0 end,
	__mul = function() return 0 end,
	__concat = function() return '' end,
	__lt = function() return false end,
	__le = function() return false end,
})
local DAY = 86400
local NOW = os.time()
-- the scheduled save: 06:00 local time, the last one at or before `time`, the next one after now
local function lastSave(time)
	time = time or NOW
	local d = os.date('*t', time)
	local save = os.time({ year = d.year, month = d.month, day = d.day, hour = 6 })
	if save > time then
		local y = os.date('*t', time - DAY)
		save = os.time({ year = y.year, month = y.month, day = y.day, hour = 6 })
	end
	return save
end
local env = {
	GetScheduledLastServerSave = lastSave,
	GetScheduledNextServerSave = function() return lastSave() + DAY end,
	RetrieveGlobalStorage = function() return 0 end,
	logger = { info = function() end, error = function() end, warn = function() end },
}
setmetatable(env, { __index = function(_, k)
	local v = _G[k]
	if v ~= nil then
		return v
	end
	return any
end })

-- the packet: every value written, in order, with its kind
local sent
env.NetworkMessage = function()
	local m = { values = {} }
	local function add(kind)
		return function(self, v)
			self.values[#self.values + 1] = { kind = kind, value = v }
		end
	end
	m.addByte, m.addU16, m.addU32, m.addU64, m.addString = add('u8'), add('u16'), add('u32'), add('u64'), add('string')
	m.sendToPlayer = function(self)
		sent = self.values
	end
	return m
end

-- the engine's Player class: the file adds its methods; Player(id) gives the character under test
env.Player = setmetatable({}, { __call = function() return env.current end })

local chunk, err = loadstring(source, '=daily_reward.lua')
if not chunk then
	print('FAIL the file does not compile: ' .. tostring(err))
	os.exit(1)
end
setfenv(chunk, env)
local ok, loadErr = pcall(chunk)
check(ok, 'the file loads with the stand-ins (' .. tostring(loadErr) .. ')')
local DailyReward = rawget(env, 'DailyReward')
local Player = rawget(env, 'Player')
if not (DailyReward and Player and Player.sendOpenRewardWall) then
	print('FAIL DailyReward or Player.sendOpenRewardWall missing after the load')
	os.exit(1)
end
DailyReward.forgiven = {}

-- a character: its storages, its jokers, its streak
local function character(avoidDouble, jokers, streak)
	local storages = { [DailyReward.storages.avoidDouble] = avoidDouble, [DailyReward.storages.jokerTokens] = jokers }
	local p = setmetatable({}, { __index = Player })
	p.getClient = function() return { version = 1511 } end
	p.getId = function() return 1 end
	p.getStorageValue = function(_, key) return storages[key] or -1 end
	p.getJokerTokens = function() return jokers end
	p.getDayStreak = function() return 2 end
	p.getStreakLevel = function() return streak or 3 end
	return p
end

-- the bytes after "not taken" (or the message for a taken reward), as CipSoft's client reads them
local function wall(p)
	env.current = p
	sent = nil
	local okSend, e = pcall(Player.sendOpenRewardWall, p, 0)
	if not okSend then
		return nil, e
	end
	return sent
end

local save = lastSave()
-- a claim n cycles before this one: noon of the day the save n days earlier fell on (after its 06:00, whatever a change
-- of daylight saving time did to the hours between)
local function claimed(n)
	local d = os.date('*t', save)
	return os.time({ year = d.year, month = d.month, day = d.day - n, hour = 12 })
end
local states = {
	{ word = 'never claimed, no joker', mark = -1, jokers = 0, streak = 0, state = 4, needed = 0 },
	{ word = 'no claim mark but a streak of 3 (marks of the old code)', mark = -1, jokers = 0, streak = 3, state = 2, needed = 0 },
	{ word = 'claimed in the last cycle, 2 jokers', mark = claimed(1), jokers = 2, state = 2, needed = 0 },
	{ word = 'one cycle missed, 1 joker', mark = claimed(2), jokers = 1, state = 2, needed = 1 },
	{ word = 'one cycle missed, 2 jokers', mark = claimed(2), jokers = 2, state = 2, needed = 1 },
	{ word = 'one cycle missed, no joker', mark = claimed(2), jokers = 0, state = 1, needed = 1 },
	{ word = 'two cycles missed, 1 joker', mark = claimed(3), jokers = 1, state = 1, needed = 2 },
	{ word = 'three cycles missed, 3 jokers', mark = claimed(4), jokers = 3, state = 2, needed = 3 },
}
for _, s in ipairs(states) do
	local values, e = wall(character(s.mark, s.jokers, s.streak))
	if not values then
		check(false, s.word .. ': the wall was sent (' .. tostring(e) .. ')')
	else
		-- 1 u8 opcode, 2 u8 shrine, 3 u32 next reward, 4 u8 lane day, 5 u8 taken, 6 u8 state, 7 u32 time left, 8 u16 needed,
		-- 9 u16 streak
		local shape = {}
		for _, v in ipairs(values) do
			shape[#shape + 1] = v.kind
		end
		local function at(i)
			return values[i] and values[i].value
		end
		check(table.concat(shape, ' ') == 'u8 u8 u32 u8 u8 u8 u32 u16 u16' and at(5) == 0 and at(6) == s.state and at(8) == s.needed,
			string.format('%s: not taken, state %d, %d joker(s) needed (sent: %s; taken %s, state %s, needed %s)', s.word, s.state, s.needed,
				table.concat(shape, ' '), tostring(at(5)), tostring(at(6)), tostring(at(8))))
	end
end
-- a reward taken in this cycle: the message branch, no state byte (CipSoft's client: already collected)
local values = wall(character(save + 60, 1, 3))
local shape = {}
for _, v in ipairs(values or {}) do
	shape[#shape + 1] = v.kind
end
check(table.concat(shape, ' ') == 'u8 u8 u32 u8 u8 string u8 u16 u16' and values[5].value == 1,
	'a reward taken this cycle: the taken branch with its message and jokers (' .. table.concat(shape, ' ') .. ')')

print(string.format('DONE %d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
