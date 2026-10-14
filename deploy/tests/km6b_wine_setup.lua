-- Aspiring Oracle's sacramental wine through GOD's real client (P0-F, quest lane 2, 2026-10-08; lesson L66). The wine
-- has no "use with" in the client (its appearance carries no multiuse flag): a player can only use it, the engine hands
-- the Action no target, and Canary's Game::playerUseItemEx refuses a "use with" of it. So the sacrifice goes by the
-- listed statue near the player (lib/quests/kilmaresh_oracle.lua, O.onWine; TibiaWiki's spoiler: "use the Sacramental
-- Wine near each statue"). GOD, on the mission's sacrifices step with the Eye of Suon worn and the wine in his bags,
-- uses it by its hotkey ("@use 65535,0,0,36601,0"): first on a plain square of Issavi where no listed statue stands
-- (TibiaWiki BR's message, nothing counts), then beside Kematef's statue on Issavi's third floor (km6b_wine_middle):
-- that sacrifice counts (km6b_wine_check, which puts GOD back: his place, his keys, his necklace, the wine and the Eye).
-- The version that waited for a statue as the use's target counted nothing. GOD: monsters leave him alone.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Seconds 30 km6b_wine_setup "@use 65535,0,0,36601,0" km6b_wine_middle "@use 65535,0,0,36601,0" km6b_wine_check
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys and ids: the old code's run must fail in its checks, not when the test loads)
local K = Storage.Quest.U12_20.KilmareshQuest
local OK = K.Oracle or {}
local KEYS = { OK.Mission or 46949, OK.Statues or 46950, K.Questline }
local WINE, EYE = 36601, 36708
local SACRIFICES = 3 -- the mission's step: the wine and the parchment given
local PLAIN = Position(33896, 31478, 7) -- the crates' room by Issavi's harbour: no listed statue within reach

--- Puts GOD back as the setup found him (also from the fallback timer); true when he is.
local function putBack(state)
	state.stopListening()
	local god = Player(state.godId)
	if not god then
		return false
	end
	local worn = god:getSlotItem(CONST_SLOT_NECKLACE)
	if worn and worn:getId() == EYE then
		worn:remove()
	end
	if state.aside then
		state.aside:moveTo(god)
		state.aside = nil
	end
	for itemId, n in pairs({ [WINE] = state.wine, [EYE] = state.eyes }) do
		local extra = god:getItemCount(itemId) - n
		if extra > 0 then
			god:removeItem(itemId, extra)
		end
	end
	-- the bag goes only when empty (were the necklace still in it, it stays, and the check below says so)
	if state.bag then
		local ok, empty = pcall(function()
			return state.bag:getSize() == 0
		end)
		if ok and empty then
			pcall(function()
				state.bag:remove()
			end)
		end
		state.bag = nil
	end
	KM.restoreStorages(god, state.keys)
	god:teleportTo(state.home)
	local neck = god:getSlotItem(CONST_SLOT_NECKLACE)
	return god:getPosition() == state.home and (neck and neck:getId() or nil) == state.neck and god:getItemCount(WINE) == state.wine and god:getItemCount(EYE) == state.eyes
end

return function(t)
	local god = t.player
	-- a run that stopped half-way: that one's state first
	if KM6B and KM6B.godId == god:getId() then
		putBack(KM6B)
	end
	local neck = god:getSlotItem(CONST_SLOT_NECKLACE)
	local state = {
		godId = god:getId(),
		home = god:getPosition(),
		keys = KM.saveStorages(god, KEYS),
		neck = neck and neck:getId() or nil,
		wine = god:getItemCount(WINE),
		eyes = god:getItemCount(EYE),
		stopListening = KM.stopListening, -- (this file's helpers: the next steps dofile their own)
		putBack = putBack,
	}
	KM6B = state
	-- the client's flags, as the mission's code expects them: the wine is used, never used with something
	local wineType = ItemType(WINE)
	t.check(wineType ~= nil and wineType:getId() == WINE and not wineType:isMultiUse(), "the client uses the sacramental wine, never with something (no multiuse)")
	-- his necklace into a bag of his own while the Eye is worn
	local main = god:getSlotItem(CONST_SLOT_BACKPACK)
	state.bag = main and main:addItem(2854, 1)
	if neck then
		t.check(state.bag ~= nil and neck:moveTo(state.bag), "GOD's own necklace put aside in a bag of his")
		state.aside = neck
	end
	god:addItem(EYE, 1, false, 1, CONST_SLOT_NECKLACE)
	local worn = god:getSlotItem(CONST_SLOT_NECKLACE)
	t.check(worn ~= nil and worn:getId() == EYE, "GOD wears the Eye of Suon")
	local wine = god:addItem(WINE, 1, false)
	t.check(wine ~= nil and god:getItemCount(WINE) == state.wine + 1, "the sacramental wine in GOD's bags")
	god:setStorageValue(KEYS[1], SACRIFICES)
	god:setStorageValue(KEYS[2], 0)
	god:teleportTo(PLAIN)
	t.check(god:getPosition() == PLAIN, "GOD on a plain square of Issavi, no listed statue near")
	state.heard = KM.listen(god)
	-- should the run stop before the check (about 6 s in), GOD is put back 20 s after this step, while his client is still
	-- in (run.ps1 -Seconds 30 logs him out at 30 s; the minute this timer had found no GOD, lesson L62, K14's review).
	-- When he is gone, the state stays for the next setup to put back (its first lines).
	addEvent(function()
		if KM6B == state and putBack(state) then
			KM6B = nil
		end
	end, 20 * 1000)
	t.done()
end
