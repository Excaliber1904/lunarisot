-- Bot Tester 3's daily reward state for rw_expiry_relog_a/b (the reward wall chat, 2026-10-08): saved in a file before
-- the first half changes anything (it outlives a restart or a run of one half alone), put back by the second (or by the
-- first on a failure, or by the next first half if an earlier run was cut short), and the file removed only after the
-- put-back. Needs rw_crash_lib.lua (RwCrash).
RwExpiryRelogLib = {
	FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/server2/rw_expiry_relog_state.lua",
}

-- (a state as Lua source: numbers exactly, as doubles; strings quoted)
local function serialize(value)
	if type(value) == "table" then
		local parts = {}
		for k, v in pairs(value) do
			parts[#parts + 1] = "[" .. serialize(k) .. "]=" .. serialize(v)
		end
		return "{" .. table.concat(parts, ",") .. "}"
	elseif type(value) == "string" then
		return string.format("%q", value)
	elseif type(value) == "number" then
		return string.format("%.17g", value)
	end
	return tostring(value)
end

function RwExpiryRelogLib.write(state)
	local f = io.open(RwExpiryRelogLib.FILE, "wb")
	if not f then
		return false
	end
	f:write("return " .. serialize(state) .. "\n")
	f:close()
	return true
end

-- the state in the file, or nil (none: no run of the pair is left to put back)
function RwExpiryRelogLib.read()
	local chunk = loadfile(RwExpiryRelogLib.FILE)
	if not chunk then
		return nil
	end
	local ok, state = pcall(chunk)
	return ok and type(state) == "table" and state or nil
end

function RwExpiryRelogLib.save(p)
	local S = DailyReward.storages
	local pos = p:getPosition()
	local state = {
		since = systemTime(),
		pos = { x = pos.x, y = pos.y, z = pos.z },
		avoidDouble = p:getStorageValue(S.avoidDouble),
		day = p:getStorageValue(S.currentDayStreak),
		next = p:getStorageValue(S.nextRewardTime),
		notify = p:getStorageValue(S.notifyReset),
		jokerMonth = p:getStorageValue(S.avoidDoubleJoker),
		jokers = p:getStorageValue(S.jokerTokens),
		streak = p:kv():scoped("daily-reward"):get("streak") or false,
		boostTime = p:getXpBoostTime(),
		boostPercent = p:getXpBoostPercent(),
		boostLeft = p:kv():get("daily-reward-xp-boost") or false,
		boostUntil = p:kv():get("daily-reward-xp-boost-expires") or false,
		prey = p:getPreyCards(),
		historyId = 0,
		five = {},
	}
	local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
	if rid then
		state.historyId = Result.getNumber(rid, "id")
		Result.free(rid)
	end
	return state
end

-- the items delivered since the save, the history rows, the storages, the KV, the boost; then the file goes
function RwExpiryRelogLib.putBack(p, state)
	local S = DailyReward.storages
	for _, item in ipairs(RwCrash.inboxSince(p, state.since)) do
		item:remove()
	end
	db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. state.historyId .. " AND `player_id` = " .. p:getGuid())
	p:setStorageValue(S.avoidDouble, state.avoidDouble)
	p:setStorageValue(S.currentDayStreak, state.day)
	p:setStorageValue(S.nextRewardTime, state.next)
	p:setStorageValue(S.notifyReset, state.notify)
	p:setStorageValue(S.avoidDoubleJoker, state.jokerMonth)
	p:setStorageValue(S.jokerTokens, state.jokers)
	if state.streak == false then
		p:kv():scoped("daily-reward"):remove("streak")
	else
		p:kv():scoped("daily-reward"):set("streak", state.streak)
	end
	p:setXpBoostTime(state.boostTime)
	p:setXpBoostPercent(state.boostPercent)
	for name, value in pairs({ ["daily-reward-xp-boost"] = state.boostLeft, ["daily-reward-xp-boost-expires"] = state.boostUntil }) do
		if value == false then
			p:kv():remove(name)
		else
			p:kv():set(name, value)
		end
	end
	RwCrash.syncCollected(p)
	os.remove(RwExpiryRelogLib.FILE)
end

-- back where it was: a protection zone, or its temple (after a moment for the teleport limit)
function RwExpiryRelogLib.home(state)
	local p = Player("Bot Tester 3")
	if not p then
		return false
	end
	local pos = Position(state.pos.x, state.pos.y, state.pos.z)
	local tile = Tile(pos)
	local home = (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and pos or p:getTown():getTemplePosition()
	p:teleportTo(home)
	return p:getPosition() == home
end
