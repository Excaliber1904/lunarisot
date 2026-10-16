-- TibiaOT (forge chat C2, owner D62, 2026-10-04): the Exaltation Forge's exact prices for the Lunaris Client. The
-- forge's own message (0x86) carries every price in 8 bytes, but OTClient 4.1 on Windows hands them to its Lua cut to
-- 32 bits, and 13 class 4 prices are above 2,147,483,647: 8 arrived as 0 (the window then refused those fusions and
-- transfers) and 5 as wrong numbers. Our client gets the same table again as text through extended opcode 102 (Lua
-- numbers hold these prices exactly) at login and before a forge opens. The Standard Client reads 0x86 correctly and
-- never gets this (OTClient-based clients only).
--   forge-prices:1;r1=25000;r2=750000,5000000;r3=...;r4=...;cf=55000000,...;ct=65000000,...
--   r<class>: the regular price of tier 1, 2, ... of that class (a fusion into that tier; a transfer from a donor of
--   that tier); cf: a convergence fusion into tier 1..10; ct: a convergence transfer of a tier 1..10 donor
-- The prices are the ones item_tiers.lua registers (data/scripts/systems/item_tiers.lua, ForgePriceTable).
local FORGE_PRICES_OPCODE = 102

ForgePrices = ForgePrices or {}

local function price(value)
	return string.format("%.0f", value or 0)
end

function ForgePrices.text()
	if ForgePrices.cached then
		return ForgePrices.cached
	end
	local classes = ForgePriceTable
	if type(classes) ~= "table" then
		return nil
	end
	local parts = { "forge-prices:1" }
	for classId, tiers in ipairs(classes) do
		local regular = {}
		for _, entry in ipairs(tiers) do
			regular[#regular + 1] = price(entry.regular)
		end
		parts[#parts + 1] = string.format("r%d=%s", classId, table.concat(regular, ","))
	end
	local fusion, transfer = {}, {}
	for _, entry in ipairs(classes[4] or {}) do
		local convergence = entry.convergence
		fusion[#fusion + 1] = price(convergence and convergence.fusion.price)
		transfer[#transfer + 1] = price(convergence and convergence.transfer.price)
	end
	parts[#parts + 1] = "cf=" .. table.concat(fusion, ",")
	parts[#parts + 1] = "ct=" .. table.concat(transfer, ",")
	ForgePrices.cached = table.concat(parts, ";")
	return ForgePrices.cached
end

function ForgePrices.sendTo(player)
	local text = ForgePrices.text()
	if text and player:isUsingOtClient() then
		player:sendExtendedOpcode(FORGE_PRICES_OPCODE, text)
	end
end

local login = CreatureEvent("TibiaOTForgePricesLogin")

-- (the second quality backlog chat, 2026-10-15; finding (7), lesson L70: a Lua error in any login event refuses the
-- login, CreatureEvents::playerLogin; so the library is looked up when the event runs and called under pcall, and each
-- distinct failure is logged once a start or reload (at most 20), with what was left undone)
local loggedErrors, loggedCount = {}, 0

local function guardedCall(player, undone, fn, ...)
	local ok, result = false, "its library is not loaded"
	if type(fn) == "function" then
		ok, result = pcall(fn, ...)
	end
	local text = undone .. ": " .. tostring(result)
	if not ok and not loggedErrors[text] and loggedCount <= 20 then
		loggedErrors[text] = true
		loggedCount = loggedCount + 1
		if loggedCount > 20 then
			logger.error("[ForgePrices] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[ForgePrices] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

function login.onLogin(player)
	guardedCall(player, "the Forge's exact prices were not sent", ForgePrices and ForgePrices.sendTo, player)
	return true
end

login:register()
