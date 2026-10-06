-- The Lunaris Client's deep check, the server's part (client chat, 2026-10-05; deploy/ltc/feasibility/deep-run.ps1
-- -Part game starts it through run.ps1 while the client plays "Keys Tester"). It stands in for the other player: when
-- Keys Tester invites Bot Tester 7 to a party (a right-click in the client), Bot Tester 7 joins, as a player clicking
-- "Join Party" would; it keeps Bot Tester 7 next to Keys Tester (at most one teleport in 10 s: the engine's teleport
-- guard), and ends once the tester has left that party again (or after 5 minutes: the runner gives GOD 320 s), taking
-- Bot Tester 7 out of any party and out of the game. Nothing else is touched.
local TESTER = "Keys Tester"
local OTHER = "Bot Tester 7"

return function(t)
	local seconds = 300
	local started = os.time()
	local joined, lastMove = false, 0
	local function near(a, b)
		return a.z == b.z and math.abs(a.x - b.x) <= 2 and math.abs(a.y - b.y) <= 2
	end
	local function free(pos)
		local tile = Tile(pos)
		return tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and tile:getCreatureCount() == 0
	end
	local function tick(t)
		local tester, other = Player(TESTER), Player(OTHER)
		if tester and other then
			-- Bot Tester 7 stays beside the tester (the client right-clicks it on the map)
			local tp, op = tester:getPosition(), other:getPosition()
			if not near(tp, op) and os.time() - lastMove >= 10 then
				for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 } }) do
					local spot = Position(tp.x + d[1], tp.y + d[2], tp.z)
					if free(spot) then
						other:teleportTo(spot)
						lastMove = os.time()
						t.log(string.format("%s moved beside %s (%d,%d,%d)", OTHER, TESTER, spot.x, spot.y, spot.z))
						break
					end
				end
			end
			-- an invitation from the tester: joined, as "Join Party" would
			local party = tester:getParty()
			if party and not other:getParty() then
				for _, invitee in ipairs(party:getInvitees() or {}) do
					if invitee:getName() == OTHER then
						local ok = party:addMember(other)
						t.check(ok == true, string.format("%s invited %s; it joined the party", TESTER, OTHER))
						joined = joined or ok == true
						break
					end
				end
			end
		end
		-- (done once the tester left the party it made, or the time is up)
		local left = joined and (not tester or not tester:getParty())
		if not left and os.time() - started < seconds then
			t.after(500, tick)
			return
		end
		-- the end: out of any party, and out of the game (saved now: the runner puts its place back once it is out)
		local o = Player(OTHER)
		local p = o and o:getParty()
		if p then
			p:removeMember(o)
		end
		t.log(string.format("the scene ends (%s joined a party: %s)", OTHER, tostring(joined)))
		if o then
			o:remove()
		end
		t.done()
	end
	t.log(string.format("the scene runs %d s: %s joins when %s invites it", seconds, OTHER, TESTER))
	tick(t)
end
