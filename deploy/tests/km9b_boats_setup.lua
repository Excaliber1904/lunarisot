-- The Nykri River shortcuts through GOD's real client (P0-F, quest lane 2, 2026-10-14; lib/quests/kilmaresh_shortcuts.lua;
-- km9_shortcuts tests the rule and the map). The engine's own way: the client uses a boat part by its square and stack
-- place, Canary finds the Action by the action id startup put on it, and only from a square beside the boat. GOD, with
-- every mission done, stands on the Nykri Delta's bridge and uses the boat's bow (a part of our map, its bridge's lip
-- under it): he comes out on the Ruins of Nuur's bridge (km9b_boats_nuur). There he goes to the Salt Caves' new bridge
-- (placed at startup) with Wanted short of done, and uses the sail of the boat startup placed there: nothing happens
-- (km9b_boats_closed); then with Wanted done again: he comes out on the new bridge south of Issavi (km9b_boats_check,
-- which puts GOD back: his place and his keys). GOD: monsters leave him alone.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Seconds 40 km9b_boats_setup "@use 33809,31506,7,1760,2" km9b_boats_nuur "@use 33916,31654,7,1765,2" km9b_boats_closed "@use 33916,31654,7,1765,2" km9b_boats_check
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys and squares: the old code's run must fail in its checks, not when the test loads)
local K = Storage.Quest.U12_20.KilmareshQuest
local DONE = {
	{ K.First.Title, 2 },
	{ K.Rituals.Mission, 3 },
	{ K.Boards.Mission, 3 },
	{ K.Ogres.Mission, 3 },
	{ K.Shark.Mission, 2 },
	{ K.Oracle and K.Oracle.Mission or 46949, 7 },
	{ K.Wanted and K.Wanted.Mission or 46951, 5 },
}
local KEYS = { K.Sixth.Favor, K.Questline }
for _, kv in ipairs(DONE) do
	KEYS[#KEYS + 1] = kv[1]
end
local DELTA_BRIDGE = Position(33809, 31505, 7)

--- Puts GOD back as the setup found him (also from the fallback timer); true when he is.
local function putBack(state)
	local god = Player(state.godId)
	if not god then
		return false
	end
	KM.restoreStorages(god, state.keys)
	god:teleportTo(state.home)
	return god:getPosition() == state.home
end

return function(t)
	local god = t.player
	-- a run that stopped half-way: that one's state first
	if KM9B and KM9B.godId == god:getId() then
		KM9B.putBack(KM9B)
	end
	local state = {
		godId = god:getId(),
		home = god:getPosition(),
		keys = KM.saveStorages(god, KEYS),
		putBack = putBack,
		wanted = DONE[7][1],
	}
	KM9B = state
	god:setStorageValue(K.Sixth.Favor, -1)
	for _, kv in ipairs(DONE) do
		god:setStorageValue(kv[1], kv[2])
	end
	t.check(Kilmaresh and Kilmaresh.Shortcuts and Kilmaresh.Shortcuts.open(god) == true, "GOD has every mission of the Kilmaresh Quest done")
	god:teleportTo(DELTA_BRIDGE)
	t.check(god:getPosition() == DELTA_BRIDGE, "GOD on the Nykri Delta's bridge, beside the boat's bow")
	-- should the run stop before the check (about 8 s in), GOD is put back 25 s after this step, while his client is still
	-- in (run.ps1 -Seconds 40 logs him out at 40 s; a timer after that finds no GOD, lesson L62). When he is gone, the
	-- state stays for the next setup to put back (its first lines).
	addEvent(function()
		if KM9B == state and putBack(state) then
			KM9B = nil
		end
	end, 25 * 1000)
	t.done()
end
