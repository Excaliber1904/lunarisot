-- A familiar's clock stands while its master is offline (the reward wall chat, 2026-10-08; owner D98 (4); TibiaWiki
-- "Familiars"; FamiliarTimer in data/libs/systems/familiar.lua, the logout event familiar/on_logout.lua, the login
-- familiar/on_login.lua); the first half, through a real logout and login. Bot Tester 3 gets its vocation's familiar for
-- 2 minutes; run.ps1 then logs the bot out, whose logout keeps the seconds left (KV "familiar-time-left", saved with the
-- character), and sz_familiar_offline_b logs it in again: the row of the seconds kept is in the database, and the login
-- dropped them from the character, a level 8 character having no familiar (familiars from level 200; the login of a
-- premium master of level 200 starts from the seconds kept: sz_familiar_pause, part 6). Seconds kept from before are
-- removed and saved first, so the row can only come from this logout; the KV keys before are kept for the second half
-- in a file (logs/server2/sz_familiar_offline_state.lua). Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 15 sz_familiar_offline_a, then the same with sz_familiar_offline_b
local FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/server2/sz_familiar_offline_state.lua"

local function keptRow(guid)
	local rid = db.storeQuery("SELECT 1 FROM `kv_store` WHERE `key_name` = " .. db.escapeString("player." .. guid .. ".familiar-time-left"))
	if rid then
		Result.free(rid)
		return true
	end
	return false
end

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil and p:getFamiliarName() ~= nil, "Bot Tester 3 is online, and its vocation has a familiar") then
		return t.done()
	end
	local kv = p:kv()
	local untilTime, left = kv:get("familiar-summon-time"), kv:get("familiar-time-left")
	-- (the state to put back first, with the two storages the code before kept the familiar's message events in; the
	-- summons' ids are added below)
	local storages = {}
	for _, timer in ipairs(FAMILIAR_TIMER or {}) do
		storages[#storages + 1] = string.format("[%d] = %d", timer.storage, p:getStorageValue(timer.storage))
	end
	local function writeState(ratId, familiarId)
		local f = io.open(FILE, "wb")
		if not f then
			return false
		end
		f:write(string.format("return { untilTime = %s, left = %s, storages = { %s }, ratId = %d, familiarId = %d }\n", untilTime and string.format("%.17g", untilTime) or "false",
			left and string.format("%.17g", left) or "false", table.concat(storages, ", "), ratId or 0, familiarId or 0))
		f:close()
		return true
	end
	if not t.check(writeState(), "the state file") then
		return t.done()
	end
	if left ~= nil then
		kv:remove("familiar-time-left")
	end
	p:save()
	t.check(not keptRow(p:getGuid()), "no seconds kept in the database before the logout")
	t.check(p:createFamiliar(p:getFamiliarName(), 120), "its familiar for 2 minutes; the bot logs out at the end of this run")
	-- (and a summon, as utevo res makes one, on a square near its master outside any protection zone: it goes with its
	-- master's logout, as in real Tibia)
	local rat
	local here = p:getPosition()
	for r = 1, 14 do
		for dx = -r, r do
			for dy = -r, r do
				local pos = Position(here.x + dx, here.y + dy, here.z)
				local tile = Tile(pos)
				if not rat and (math.abs(dx) == r or math.abs(dy) == r) and tile and tile:getGround() and not tile:getHouse() and not tile:hasFlag(TILESTATE_PROTECTIONZONE)
					and tile:getCreatureCount() == 0 and tile:queryAdd(p, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR then
					rat = Game.createMonster("Rat", pos, false, true, p)
				end
			end
		end
	end
	local familiar
	for _, summon in ipairs(p:getSummons()) do
		if summon:getName():lower() == p:getFamiliarName():lower() then
			familiar = summon
		end
	end
	t.check(rat ~= nil and familiar ~= nil and writeState(rat:getId(), familiar:getId()), "a rat as its summon too; their ids in the state file")
	t.done()
end
