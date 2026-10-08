-- Bot Tester 3's state around a real death for kt_corpse_death_a/b (the reward wall chat, 2026-10-08): kept in a file
-- before the death (it outlives a restart or one part run alone), put back by part 2 (or by the next part 1 if a run
-- was cut short), and the file removed only after the put-back.
KtDeath = {
	FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/server2/kt_corpse_death_state.lua",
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
	elseif type(value) == "userdata" and value.x then -- a Position
		return serialize({ x = value.x, y = value.y, z = value.z })
	end
	return tostring(value)
end

function KtDeath.write(state)
	local f = io.open(KtDeath.FILE, "wb")
	if not f then
		return false
	end
	f:write("return " .. serialize(state) .. "\n")
	f:close()
	return true
end

function KtDeath.read()
	local chunk = loadfile(KtDeath.FILE)
	if not chunk then
		return nil
	end
	local ok, state = pcall(chunk)
	return ok and type(state) == "table" and state or nil
end

function KtDeath.clear()
	os.remove(KtDeath.FILE)
end

function KtDeath.snapshot(bot)
	local pos = bot:getPosition()
	local snap = {
		guid = bot:getGuid(),
		time = os.time(),
		exp = bot:getExperience(),
		level = bot:getLevel(),
		home = { x = pos.x, y = pos.y, z = pos.z },
		skills = {},
		magic = { level = bot:getBaseMagicLevel(), spent = bot:getManaSpent() },
		stamina = bot:getStamina(),
		soul = bot:getSoul(),
		health = bot:getMaxHealth(),
		mana = bot:getMaxMana(),
		familiarLook = bot:getFamiliarLooktype(),
	}
	local familiar = FAMILIAR_ID and FAMILIAR_ID[bot:getVocation():getBaseId()]
	if familiar then
		snap.familiarId = familiar.id
		snap.hadFamiliar = bot:hasFamiliar(familiar.id)
	end
	for skill = SKILL_FIST, SKILL_FISHING do
		snap.skills[skill] = { level = bot:getSkillLevel(skill), tries = bot:getSkillTries(skill) }
	end
	snap.blessings = {}
	for id = 1, 8 do
		snap.blessings[id] = bot:getBlessingCount(id)
	end
	-- (the familiar's clock: its two KV keys and the two storages the code before kept its message events in)
	snap.familiarKeys = { untilTime = bot:kv():get("familiar-summon-time") or false, left = bot:kv():get("familiar-time-left") or false }
	snap.familiarStorages = {}
	for _, timer in ipairs(FAMILIAR_TIMER or {}) do
		snap.familiarStorages[timer.storage] = bot:getStorageValue(timer.storage)
	end
	return snap
end

local function free(pos, bot)
	local tile = Tile(pos)
	return tile and tile:getGround() and not tile:getHouse() and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and tile:getCreatureCount() == 0
		and tile:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR
end

-- a free square outside the protection zone near the bot's temple, with a free one beside it (for the creature)
function KtDeath.openSquare(bot)
	local temple = bot:getTown():getTemplePosition()
	for r = 3, 14 do
		for dx = -r, r do
			for dy = -r, r do
				local pos = Position(temple.x + dx, temple.y + dy, temple.z)
				if (math.abs(dx) == r or math.abs(dy) == r) and free(pos, bot) and KtDeath.besides(pos, bot) then
					return pos
				end
			end
		end
	end
	return nil
end

function KtDeath.besides(pos, bot)
	bot = bot or Player("Bot Tester 3")
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local p = Position(pos.x + d[1], pos.y + d[2], pos.z)
		if bot and free(p, bot) then
			return p
		end
	end
	return nil
end

-- the newest death row of the test: "killed_by|is_player|mostdamage_by|mostdamage_is_player|killed_by_summon|mostdamage_by_summon"
function KtDeath.deathRow(snap)
	local rid = db.storeQuery("SELECT `killed_by`, `is_player`, `mostdamage_by`, `mostdamage_is_player`, `killed_by_summon`, `mostdamage_by_summon` FROM `player_deaths` WHERE `player_id` = "
		.. snap.guid .. " AND `time` >= " .. string.format("%d", snap.time) .. " ORDER BY `time` DESC LIMIT 1")
	if not rid then
		return nil
	end
	local row = table.concat({ Result.getString(rid, "killed_by"), Result.getNumber(rid, "is_player"), Result.getString(rid, "mostdamage_by"),
		Result.getNumber(rid, "mostdamage_is_player"), Result.getString(rid, "killed_by_summon"), Result.getString(rid, "mostdamage_by_summon") }, "|")
	Result.free(rid)
	return row
end

-- everything back as the snapshot says (experience, skills, magic level, stamina, soul, blessings, place, the death
-- rows), checked; then the file goes
function KtDeath.putBack(t, bot, snap)
	if bot:getExperience() ~= snap.exp then
		bot:addExperience(snap.exp - bot:getExperience(), false)
	end
	-- (the death's level 8 to 7 and this level 8 are advances: upstream's familiar advance event,
	-- data/scripts/creaturescripts/familiar/on_advance.lua, unlocks a familiar for a premium bot below level 200 at any
	-- advance, and advance events fire for every player whatever registerEvent says: its look and unlock put back)
	bot:setFamiliarLooktype(snap.familiarLook)
	if snap.familiarId and not snap.hadFamiliar and bot:hasFamiliar(snap.familiarId) then
		bot:removeFamiliar(snap.familiarId)
	end
	for skill, s in pairs(snap.skills) do
		bot:setSkillLevel(skill, s.level, s.tries)
	end
	bot:setMagicLevel(snap.magic.level, snap.magic.spent)
	bot:setStamina(snap.stamina)
	bot:addSoul(snap.soul - bot:getSoul())
	-- (the familiar's clock as before; a state from before these keys were kept has none)
	if snap.familiarKeys then
		for key, value in pairs({ ["familiar-summon-time"] = snap.familiarKeys.untilTime, ["familiar-time-left"] = snap.familiarKeys.left }) do
			if value == false or value == nil then
				bot:kv():remove(key)
			else
				bot:kv():set(key, value)
			end
		end
	end
	for storage, value in pairs(snap.familiarStorages or {}) do
		bot:setStorageValue(storage, value)
	end
	-- (the blessings: a death below the adventurer's blessing level keeps them, any other uses them up)
	local blessingsOk = true
	for id, count in pairs(snap.blessings or {}) do
		local now = bot:getBlessingCount(id)
		if now < count then
			bot:addBlessing(id, count - now)
		elseif now > count then
			bot:removeBlessing(id, now - count)
		end
		blessingsOk = blessingsOk and bot:getBlessingCount(id) == count
	end
	local home = Position(snap.home.x, snap.home.y, snap.home.z)
	local tile = Tile(home)
	bot:teleportTo((tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and home or bot:getTown():getTemplePosition())
	db.query("DELETE FROM `player_deaths` WHERE `player_id` = " .. snap.guid .. " AND `time` >= " .. string.format("%d", snap.time))
	local skillsOk = true
	for skill, s in pairs(snap.skills) do
		skillsOk = skillsOk and bot:getSkillLevel(skill) == s.level and bot:getSkillTries(skill) == s.tries
	end
	t.check(bot:getLevel() == snap.level and bot:getExperience() == snap.exp and bot:getMaxHealth() == snap.health and bot:getMaxMana() == snap.mana,
		string.format("Bot Tester 3's level, experience and health/mana back (%d, %d, %d/%d)", bot:getLevel(), bot:getExperience(), bot:getMaxHealth(), bot:getMaxMana()))
	t.check(skillsOk and bot:getBaseMagicLevel() == snap.magic.level and bot:getManaSpent() == snap.magic.spent and bot:getStamina() == snap.stamina and bot:getSoul() == snap.soul,
		"its skills, magic level, stamina and soul back")
	t.check(blessingsOk, "its blessings as before")
	t.check(bot:getFamiliarLooktype() == snap.familiarLook and (not snap.familiarId or bot:hasFamiliar(snap.familiarId) == (snap.hadFamiliar == true)),
		"its familiar look and unlock as before (" .. bot:getFamiliarLooktype() .. ")")
	t.check(KtDeath.deathRow(snap) == nil, "the test's death row is gone")
	bot:save()
	KtDeath.clear()
end
