-- The Curse Spreads' golden symbol of Suon and stone tablet through GOD's real client (playtest chat A, A4; lesson L66;
-- tracker finding (117)). Neither item has "use with" in the client (no multiuse flag): a player can only use them,
-- and the engine hands the Action no target. The symbol cleansed a totem only as the use's target, so no player could
-- finish the mission; now it counts where the player stands (lib/quests/curse_spreads.lua, CS.onSymbol: 2 squares or
-- fewer from a totem on its floor). GOD, on the totems step with the symbol and the tablet in his bags, uses the
-- symbol by its hotkey ("@use 65535,0,0,27499,0") 3 squares from the Krailos totem: nothing counts (cs9_symbol_middle);
-- then 2 squares from it: TibiaWiki's line, then "Your questlog has been updated.", the totem's bit; then the tablet
-- ("@use 65535,0,0,27464,0"): its line (cs9_symbol_check, which puts GOD back: his place, his keys, the items).
-- The version that waited for a target counted nothing. GOD: monsters leave him alone.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 30 cs9_symbol_setup "@use 65535,0,0,27499,0" cs9_symbol_middle "@use 65535,0,0,27499,0" "@use 65535,0,0,27464,0" cs9_symbol_check
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys and ids: the old code's run must fail in its checks, not when the test loads)
local G = Storage.Quest.U10_80.GrimvaleQuest
local KEYS = { G.Started, G.CurseSpreads.Questline, G.CurseSpreads.Totems }
local SYMBOL, TABLET = 27499, 27464
local TOTEMS_STEP = 8
local KRAILOS = Position(33675, 31627, 7)

-- a free square exactly `distance` squares from `pos` on its floor (no house square)
local function squareAt(pos, distance)
	for dy = -distance, distance do
		for dx = -distance, distance do
			if math.max(math.abs(dx), math.abs(dy)) == distance then
				local square = Position(pos.x + dx, pos.y + dy, pos.z)
				local tile = Tile(square)
				if tile and tile:getGround() and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() then
					return square
				end
			end
		end
	end
	return nil
end

--- Puts GOD back as the setup found him (also from the fallback timer); true when he is.
local function putBack(state)
	state.stopListening()
	local god = Player(state.godId)
	if not god then
		return false
	end
	for itemId, n in pairs({ [SYMBOL] = state.symbols, [TABLET] = state.tablets }) do
		local extra = god:getItemCount(itemId) - n
		if extra > 0 then
			god:removeItem(itemId, extra)
		end
	end
	KM.restoreStorages(god, state.keys)
	god:teleportTo(state.home)
	return god:getPosition() == state.home and god:getItemCount(SYMBOL) == state.symbols and god:getItemCount(TABLET) == state.tablets
end

return function(t)
	local god = t.player
	-- a run that stopped half-way: that one's state first
	if CS9 and CS9.godId == god:getId() then
		putBack(CS9)
	end
	local state = {
		godId = god:getId(),
		home = god:getPosition(),
		keys = KM.saveStorages(god, KEYS),
		symbols = god:getItemCount(SYMBOL),
		tablets = god:getItemCount(TABLET),
		stopListening = KM.stopListening, -- (this file's helpers: the next steps dofile their own)
		putBack = putBack,
		squareAt = squareAt,
		krailos = KRAILOS,
	}
	CS9 = state
	-- the client's flags, as the mission's code expects them: both items are used, never used with something
	for _, id in ipairs({ SYMBOL, TABLET }) do
		local itemType = ItemType(id)
		t.check(itemType ~= nil and itemType:getId() == id and not itemType:isMultiUse(), "the client uses item " .. id .. ", never with something (no multiuse)")
	end
	t.check(CurseSpreads and CurseSpreads.POS.totems[1] == KRAILOS, "the Krailos totem's square is " .. KRAILOS:toString())
	god:addItem(SYMBOL, 1, false)
	god:addItem(TABLET, 1, false)
	t.check(god:getItemCount(SYMBOL) == state.symbols + 1 and god:getItemCount(TABLET) == state.tablets + 1, "the symbol and the tablet in GOD's bags")
	god:setStorageValue(KEYS[1], 1)
	god:setStorageValue(KEYS[2], TOTEMS_STEP)
	god:setStorageValue(KEYS[3], 0)
	local far = squareAt(KRAILOS, 3)
	t.check(far ~= nil, "a free square 3 squares from the Krailos totem")
	if far then
		god:teleportTo(far)
		t.check(god:getPosition() == far, "GOD 3 squares from the Krailos totem (" .. far:toString() .. ")")
	end
	state.heard = KM.listen(god)
	-- should the run stop before the check (about 8 s in), GOD is put back 20 s after this step, while his client is still
	-- in (run.ps1 -Seconds 30 logs him out at 30 s, lesson L62). When he is gone, the state stays for the next setup.
	addEvent(function()
		if CS9 == state and putBack(state) then
			CS9 = nil
		end
	end, 20 * 1000)
	t.done()
end
