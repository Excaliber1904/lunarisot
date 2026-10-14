-- A player's own items on the Kilmaresh crates' squares (P0-F, quest lane 2, 2026-10-08; lesson L63). An Action
-- registered by square makes Canary find no Action for the items a player standing there carries: Actions::getAction
-- (src/lua/creature/actions.cpp) looks the used item's square up first, a carried item stands on its carrier's square,
-- and for a carried item it answers "no Action". So their potions, runes and food do nothing there ("You cannot use
-- this object."). Midnight Rituals' bark peeler went by the three crates' squares in the small house by Issavi's
-- harbour, which players can stand on; it goes by the top crates' unique ids now (actions_peeler.lua,
-- startup/tables/item.lua). Through GOD's real client, a ham in his bags used by its hotkey ("@use 65535,0,0,..."):
-- eaten on a plain square of the room first (the setup works), then on a crate's square (km3b_carried_middle); the old
-- code leaves that ham uneaten. km3b_carried_check checks it and puts GOD back (his place, his hams, his food time).
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Seconds 30 km3b_carried_setup "@use 65535,0,0,3582,0" km3b_carried_middle "@use 65535,0,0,3582,0" km3b_carried_check
local HAM = 3582
local PLAIN = Position(33896, 31478, 7) -- a square of the room with no Action on it

--- Puts GOD back as the setup found him (also from the fallback timer); true when he is.
local function putBack(state)
	local god = Player(state.godId)
	if not god then
		return false
	end
	local now = god:getItemCount(HAM)
	if now > state.hams then
		god:removeItem(HAM, now - state.hams)
	end
	god:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	if state.food >= 1000 then
		god:feed(math.floor(state.food / 1000))
	end
	god:teleportTo(state.home)
	return god:getItemCount(HAM) == state.hams and god:getPosition() == state.home
end

return function(t)
	local god = t.player
	-- a run that stopped half-way: that one's state first
	if KM3B and KM3B.godId == god:getId() then
		putBack(KM3B)
	end
	local regen = god:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	local state = {
		godId = god:getId(),
		home = god:getPosition(),
		food = regen and regen:getTicks() or 0,
		hams = god:getItemCount(HAM),
		putBack = putBack,
	}
	KM3B = state
	-- (not hungry, he would be "full"; the regeneration comes back in the check)
	god:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	god:teleportTo(PLAIN)
	local ham = god:addItem(HAM, 1, false)
	t.check(god:getPosition() == PLAIN, "GOD stands on a plain square of the crates' room")
	t.check(ham ~= nil and god:getItemCount(HAM) == state.hams + 1, "a ham in GOD's bags")
	-- should the run stop before the check (about 6 s in), GOD is put back 20 s after this step, while his client is still
	-- in (run.ps1 -Seconds 30 logs him out at 30 s; the minute this timer had found no GOD, lesson L62, K14's review).
	-- When he is gone, the state stays for the next setup to put back (its first lines).
	addEvent(function()
		if KM3B == state and putBack(state) then
			KM3B = nil
		end
	end, 20 * 1000)
	t.done()
end
