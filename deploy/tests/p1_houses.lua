-- Phase 1: houses. Weekly rent at a quarter of the houses.xml (real Tibia monthly) rent, taken from the owner's bank by
-- tibiaot_house_upkeep.lua (the engine's own rent marks houses paid without taking the gold, so houseRentPeriod is
-- "never"); 7 warnings then the house is lost; lost after 7 days without a login; 3-day auctions; no level requirement.
-- Run with deploy\tests\p1_houses.ps1: it prepares three houses before the server starts (upkeep runs at startup):
-- House Tester One last seen 8 days ago, House Tester Two 6 days ago, House Tester Three 1 day ago with 1,000,000 in
-- the bank (throwaway characters, made and removed by the wrapper).
-- (The quality backlog chat, 2026-10-15: the rent state is a row of lunaris_house_rent since the fix of engine chat J's
-- finding (45); its crash and race test is qb_rent_crash.ps1, its logic qb_house_rent.php.)
local function readIds()
	local file = io.open(os.getenv("TIBIAOT_TEST_DIR") .. "/p1_houses.ids", "r")
	if not file then
		return nil
	end
	local line = file:read("*l")
	file:close()
	local v = {}
	for n in line:gmatch("%d+") do
		v[#v + 1] = tonumber(n)
	end
	return v
end

local function xmlRents()
	local rents = {}
	local file = io.open(DATA_DIRECTORY .. "/world/otservbr-house.xml", "r")
	if not file then
		return rents
	end
	for tag in file:read("*a"):gmatch("<house [^>]+>") do
		local id, rent = tag:match('houseid="(%d+)"'), tag:match('rent="(%d+)"')
		if id and rent then
			rents[tonumber(id)] = tonumber(rent)
		end
	end
	file:close()
	return rents
end

local function balance(guid)
	local resultId = db.storeQuery("SELECT `balance` FROM `players` WHERE `id` = " .. guid)
	if not resultId then
		return nil
	end
	local value = Result.getNumber(resultId, "balance")
	Result.free(resultId)
	return value
end

local function notices(guid)
	return kv.scoped("tibiaot-house-notices"):get(tostring(guid)) or {}
end

-- a house's rent state (the row of lunaris_house_rent), or nil
local function rentState(houseId)
	local resultId = db.storeQuery("SELECT `owner`, `paid_until`, `warnings` FROM `lunaris_house_rent` WHERE `house_id` = " .. houseId)
	if not resultId then
		return nil
	end
	local state = { owner = Result.getNumber(resultId, "owner"), paidUntil = Result.getNumber(resultId, "paid_until"), warnings = Result.getNumber(resultId, "warnings") }
	Result.free(resultId)
	return state
end

local function setRentState(houseId, owner, paidUntil, warnings)
	db.query(string.format("UPDATE `lunaris_house_rent` SET `owner` = %d, `paid_until` = %d, `warnings` = %d, `warned_at` = 0 WHERE `house_id` = %d", owner, paidUntil, warnings, houseId))
end

return function(t)
	t.check(configManager.getString(configKeys.HOUSE_RENT_PERIOD) == "never", "the engine's rent is off (houseRentPeriod never)")
	t.check(configManager.getFloat(configKeys.HOUSE_RENT_RATE) == 0.25, "houseRentRate 0.25 (a month costs about the real Tibia monthly rent)")
	t.check(configManager.getNumber(configKeys.HOUSE_LOSE_AFTER_INACTIVITY) == 7, "houses are lost after 7 days without a login")
	t.check(configManager.getNumber(configKeys.DAYS_TO_CLOSE_BID) == 3, "auctions last 3 days")
	t.check(configManager.getNumber(configKeys.HOUSE_BUY_LEVEL) == 0, "no house level requirement")
	t.check(TibiaOTHouseUpkeep and TibiaOTHouseUpkeep.RENT_PERIOD_DAYS == 7 and TibiaOTHouseUpkeep.MAX_WARNINGS == 7, "upkeep: weekly rent, 7 warnings")

	local rents, wrong, count = xmlRents(), 0, 0
	for _, house in ipairs(Game.getHouses()) do
		local rent = rents[house:getId()]
		if rent then
			count = count + 1
			if house:getRent() ~= math.floor(rent * 0.25) then
				wrong = wrong + 1
			end
		end
	end
	t.check(count > 900 and wrong == 0, string.format("every house's rent is a quarter of its houses.xml rent (%d houses, %d wrong)", count, wrong))

	local v = readIds()
	if not t.check(v and #v == 6, "the wrapper prepared three houses") then
		return t.done()
	end
	local inactive, recent, payer = House(v[1]), House(v[2]), House(v[3])
	local now = os.time()
	-- (the passes below look at the test's three houses only: the server's other owners stay as they are)
	local only = { [v[1]] = true, [v[2]] = true, [v[3]] = true }

	-- at startup
	t.check(inactive:getOwnerGuid() == 0, "startup: owner last seen 8 days ago lost the house")
	local lost = notices(v[4])
	t.check(#lost == 1 and lost[1]:find("did not log in for 7 days", 1, true) ~= nil, "startup: that owner gets a login notice (" .. tostring(lost[1]) .. ")")
	t.check(recent:getOwnerGuid() == v[5], "startup: owner last seen 6 days ago keeps it")
	t.check(payer:getOwnerGuid() == v[6], "startup: the third owner keeps it")
	local state = rentState(payer:getId())
	t.check(state and state.owner == v[6] and math.abs(state.paidUntil - (now + 7 * 86400)) < 120 and state.warnings == 0, "startup: a new owner starts with a paid week")
	t.check(balance(v[6]) == 1000000, "startup: nothing was taken for that first week (engine rent is off)")

	-- rent due, enough money: one weekly rent is taken from the bank
	local rent = payer:getRent()
	setRentState(payer:getId(), v[6], now - 1, 0)
	TibiaOTHouseUpkeep.run(nil, only)
	state = rentState(payer:getId())
	t.check(balance(v[6]) == 1000000 - rent, string.format("rent due: %d taken from the bank (balance %s)", rent, tostring(balance(v[6]))))
	t.check(state.paidUntil > now + 6.9 * 86400 and state.warnings == 0, "rent due: paid for the next 7 days")

	-- rent due, empty bank: a warning and a login notice, the house stays
	db.query("UPDATE `players` SET `balance` = 0 WHERE `id` = " .. v[6])
	setRentState(payer:getId(), v[6], now - 1, 0)
	TibiaOTHouseUpkeep.run(nil, only)
	state = rentState(payer:getId())
	t.check(payer:getOwnerGuid() == v[6] and state.warnings == 1, "no money: warning 1, the house stays")
	local due = notices(v[6])
	t.check(#due == 1 and due[1]:find("is due", 1, true) ~= nil and due[1]:find("After 7 more server saves", 1, true) ~= nil, "no money: the owner is told (" .. tostring(due[1]) .. ")")

	-- 7 warnings already: the house is lost, items to the depot
	setRentState(payer:getId(), v[6], now - 1, 7)
	TibiaOTHouseUpkeep.run(nil, only)
	t.check(payer:getOwnerGuid() == 0 and rentState(payer:getId()) == nil, "8th server save without money: the house is lost")
	due = notices(v[6])
	t.check(due[#due] and due[#due]:find("rent was not paid", 1, true) ~= nil, "and the owner is told")

	-- inactivity two days later for the owner last seen 6 days ago
	TibiaOTHouseUpkeep.run(now + 2 * 86400, only)
	t.check(recent:getOwnerGuid() == 0, "2 days later the 6-days owner reaches 8 days and loses it")

	for i = 4, 6 do
		kv.scoped("tibiaot-house-notices"):remove(tostring(v[i]))
	end
	t.check(inactive:getOwnerGuid() == 0 and recent:getOwnerGuid() == 0 and payer:getOwnerGuid() == 0, "test houses are free again")
	t.done()
end
