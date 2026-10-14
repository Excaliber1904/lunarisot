-- run.ps1 -Server 2 -Seconds 230 up4080_respawn
-- Engine chat K (2026-10-07), `00-upstream-4080` (Canary #4080, adapted to v3.6.1): the monster spawns' delayed steps hold
-- a weak owner and a generation instead of a raw pointer and a reference into the spawn's map. Almost every monster
-- (1,653 of 1,669 OTServBR files are not "blockable") comes back through exactly that code: the spawn's check, then the
-- countdown (three 1.4-second steps with the teleport effect), then the monster. This regression test takes one of the
-- map's own wolves away (the spawn at 32312,32122,7, radius 2, 90 s) and waits for the spawn to bring one back: a removed
-- monster's spawn notices it at its next check (90 s), counts the 90 s from then, then runs the countdown: about 185 s.
-- Nothing is left behind (the map's spawn makes the wolf it lost). A failure here means monsters no longer respawn.
-- (Correction, playtest chat C, 2026-10-14: since the respawn list, owner D106, only the types real Tibia lets respawn
-- anyway still come back through the countdown, as this test's wolf does (update 10.70's list); 586 others wait while
-- a player is near and appear without it: data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua.)
local CENTER = Position(32312, 32122, 7)
local RANGE = 4

local function wolves()
	local found = {}
	for _, creature in ipairs(Game.getSpectators(CENTER, false, false, RANGE, RANGE, RANGE, RANGE) or {}) do
		local monster = creature:getMonster()
		if monster and monster:getName():lower() == "wolf" and not monster:getMaster() and monster:getPosition():getDistance(CENTER) <= RANGE then
			found[#found + 1] = monster
		end
	end
	return found
end

return function(t)
	local before = wolves()
	t.log(#before .. " wolves of the map's spawns within " .. RANGE .. " squares of " .. CENTER.x .. "," .. CENTER.y .. "," .. CENTER.z)
	if not t.check(#before >= 1, "a wolf of the map's spawn is there to take away") then
		return t.done()
	end
	local beforeIds = {}
	for _, wolf in ipairs(before) do
		beforeIds[wolf:getId()] = true
	end
	local takenId = before[1]:getId()
	before[1]:remove()
	t.check(Monster(takenId) == nil and #wolves() == #before - 1, "one wolf taken away (" .. (#before - 1) .. " left)")

	local started = os.time()
	local function waitForWolf(t)
		local now = wolves()
		local fresh = false
		for _, wolf in ipairs(now) do
			fresh = fresh or not beforeIds[wolf:getId()]
		end
		if fresh and #now >= #before then
			t.check(true, "the spawn brought a new wolf back after " .. (os.time() - started) .. " s (its check, its interval, then the countdown)")
			return t.done()
		end
		if os.time() - started > 215 then
			t.check(false, "no wolf came back within 215 s: the spawns no longer bring monsters back")
			return t.done()
		end
		t.after(5000, waitForWolf)
	end
	t.after(5000, waitForWolf)
end
