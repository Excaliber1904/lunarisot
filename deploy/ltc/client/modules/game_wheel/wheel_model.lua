-- Lunaris Client: the Wheel of Destiny's rules, worked out in the client from our server's own data (wheel_data.lua)
-- and its last wheel message. Pure Lua (no widgets), so the tests can run it in the server's LuaJIT too.
--
-- The server checks a save as a whole (player_wheel.cpp, deploy/canary/fixes/a02-save-check.diff): every slice within
-- its capacity, the total within the points, and every slice that has points needs a FULL neighbour from the server's own
-- list (and the minimum total), linked back to one of the four 50-point slices. The client follows the server's lists
-- (since b08-slot-3-neighbour.diff they match the official planner's). The window never lets a player make a wheel the
-- server refuses.

WheelModel = {}
local M = WheelModel

local D -- WheelData (set by M.setData; the module loads wheel_data.lua first)

function M.setData(data)
	D = data
end

function M.data()
	return D
end

-- ------------------------------------------------------------------------------------------- a wheel state
-- state: { vocation = 1-5, points (levels), extraPoints (scrolls + monk quest), gradeIV (mods at grade IV: the
-- server adds them to the points but does not send them), options (0/1/2), slots[1..36], vessels[0..3] = gem index }
function M.newState(w)
	local s = {
		vocation = w.vocation or 1,
		points = w.points or 0,
		extraPoints = w.extraPoints or 0,
		options = w.options or 0,
		slots = {},
		vessels = {},
		gradeIV = 0,
	}
	for i = 1, 36 do
		s.slots[i] = (w.slots and w.slots[i]) or 0
	end
	-- grade IV mods (grade 3 in the server's lists) each add a point
	for _, grades in ipairs({ w.basicGrades or {}, w.supremeGrades or {} }) do
		for _, grade in pairs(grades) do
			if grade >= 3 then
				s.gradeIV = s.gradeIV + 1
			end
		end
	end
	return s
end

function M.copy(s)
	local c = {}
	for k, v in pairs(s) do
		c[k] = v
	end
	c.slots = {}
	for i = 1, 36 do
		c.slots[i] = s.slots[i]
	end
	c.vessels = {}
	for k, v in pairs(s.vessels or {}) do
		c.vessels[k] = v
	end
	return c
end

-- the points the wheel can hold for this character (the server: levels + extra + grade IV mods)
function M.available(s)
	return s.points + s.extraPoints + s.gradeIV
end

-- the total the server compares with a slice's minimum (levels + extra, without grade IV mods)
function M.minimumTotal(s)
	return s.points + s.extraPoints
end

function M.spent(s)
	local sum = 0
	for i = 1, 36 do
		sum = sum + s.slots[i]
	end
	return sum
end

function M.unused(s)
	return M.available(s) - M.spent(s)
end

-- after a level loss the slices can hold more points than the character has: the server's wheel then gives nothing
-- until points are taken out (a03-points-level-change.diff, as real Tibia)
function M.overLimit(s)
	return M.unused(s) < 0
end

function M.isFull(s, id)
	return s.slots[id] >= D.slots[id].max
end

-- is the slice open (may take points)? and if not, why: "points" (the total is too low), "path" (no full neighbour)
function M.isOpen(s, id)
	local slot = D.slots[id]
	if slot.alwaysOpen then
		return true
	end
	if M.minimumTotal(s) < slot.minTotal then
		return false, "points"
	end
	for _, n in ipairs(slot.openedBy) do
		if M.isFull(s, n) then
			return true
		end
	end
	return false, "path"
end

-- the slices connected to the centre: from the 50-point slices out, through full slices only (the server's rule: a
-- slice with points needs a full neighbour from its list, and that neighbour must itself be connected)
function M.connected(s)
	local reached = {}
	local changed = true
	while changed do
		changed = false
		for id = 1, 36 do
			if not reached[id] then
				local slot = D.slots[id]
				local ok = slot.alwaysOpen
				if not ok and M.minimumTotal(s) >= slot.minTotal then
					for _, n in ipairs(slot.openedBy) do
						if reached[n] and M.isFull(s, n) then
							ok = true
							break
						end
					end
				end
				if ok then
					reached[id] = true
					changed = true
				end
			end
		end
	end
	return reached
end

-- a wheel the server takes as it is: capacities, total, every slice with points connected
function M.problems(s)
	local list = {}
	for id = 1, 36 do
		if s.slots[id] > D.slots[id].max then
			list[#list + 1] = { kind = "over", slot = id }
		end
	end
	if M.unused(s) < 0 then
		list[#list + 1] = { kind = "total", over = -M.unused(s) }
	end
	local reached = M.connected(s)
	for id = 1, 36 do
		if s.slots[id] > 0 and not reached[id] then
			list[#list + 1] = { kind = "cut", slot = id }
		end
	end
	return list
end

-- may points be taken out of this slice? not while another slice with points depends on it alone
function M.canRemove(s, id, amount)
	if s.slots[id] <= 0 then
		return false, "empty"
	end
	local test = M.copy(s)
	test.slots[id] = math.max(0, s.slots[id] - (amount or 1))
	for _, p in ipairs(M.problems(test)) do
		if p.kind == "cut" then
			return false, "needed", p.slot
		end
	end
	return true
end

-- how many points can go into a slice now (0 and the reason when none)
function M.room(s, id)
	if M.isFull(s, id) then
		return 0, "full"
	end
	local open, why = M.isOpen(s, id)
	if not open then
		return 0, why
	end
	local unused = M.unused(s)
	if unused <= 0 then
		return 0, "nopoints"
	end
	return math.min(unused, D.slots[id].max - s.slots[id])
end

-- the cheapest way to open a slice and fill it: the slices to fill (in order, centre first) and the points it costs.
-- Dijkstra over the server's neighbour lists; a slice's cost is what it still lacks to be full
function M.pathTo(s, target)
	local cost, prev, done = {}, {}, {}
	local function lack(id)
		return math.max(0, D.slots[id].max - s.slots[id])
	end
	for id = 1, 36 do
		cost[id] = math.huge
		if D.slots[id].alwaysOpen then
			cost[id] = lack(id)
		end
	end
	-- the slices each slice opens (the reverse of "opened by")
	local opens = {}
	for id = 1, 36 do
		for _, n in ipairs(D.slots[id].openedBy or {}) do
			opens[n] = opens[n] or {}
			table.insert(opens[n], id)
		end
	end
	while true do
		local best, bestCost = nil, math.huge
		for id = 1, 36 do
			if not done[id] and cost[id] < bestCost then
				best, bestCost = id, cost[id]
			end
		end
		if not best or best == target then
			break
		end
		done[best] = true
		for _, next in ipairs(opens[best] or {}) do
			local c = bestCost + lack(next)
			if not done[next] and c < cost[next] then
				cost[next] = c
				prev[next] = best
			end
		end
	end
	if cost[target] == math.huge then
		return nil
	end
	local path, id = {}, target
	while id do
		table.insert(path, 1, id)
		id = prev[id]
	end
	-- the minimum totals along the way (a slice may need more points in total than the path costs)
	local needTotal = 0
	for _, p in ipairs(path) do
		needTotal = math.max(needTotal, D.slots[p].minTotal or 0)
	end
	return path, cost[target], needTotal
end

-- ------------------------------------------------------------------------------------------- what the wheel gives
-- dedication: the per-point values of every slice with points (partly filled slices count too)
function M.dedication(s)
	local totals = { health = 0, mana = 0, capacity = 0, mitigation = 0 }
	for id = 1, 36 do
		local points = s.slots[id]
		if points > 0 then
			for stat, per in pairs(D.slots[id].perPoint[s.vocation] or {}) do
				totals[stat] = totals[stat] + per * points
			end
		end
	end
	return totals
end

-- conviction: the perks of the full slices; spells by grade (one full slice: I, both: II)
function M.conviction(s)
	local out = { leech = { mana = 0, life = 0 }, skills = {}, instant = {}, spells = {}, resonance = { [0] = 0, 0, 0, 0 } }
	for id = 1, 36 do
		if M.isFull(s, id) then
			local perk = D.slots[id].full[s.vocation] or {}
			if perk.manaLeech then
				out.leech.mana = out.leech.mana + perk.manaLeech
			end
			if perk.lifeLeech then
				out.leech.life = out.leech.life + perk.lifeLeech
			end
			if perk.skill then
				out.skills[perk.skill] = (out.skills[perk.skill] or 0) + perk.skillValue
			end
			if perk.instant then
				out.instant[#out.instant + 1] = perk.instant
			end
			if perk.vessel then
				out.resonance[perk.vessel] = out.resonance[perk.vessel] + 1
			end
		end
	end
	for index, spell in ipairs(D.spells[s.vocation] or {}) do
		local full = 0
		for _, id in ipairs(spell.slots) do
			if M.isFull(s, id) then
				full = full + 1
			end
		end
		if full > 0 then
			out.spells[#out.spells + 1] = { index = index, name = spell.name, grade = full }
		end
	end
	return out
end

-- revelation: each domain's points (its nine slices, partly filled ones too, plus revelation mastery from active gems;
-- a grade IV mod only adds a point to spend, b04-grade-four-revelation.diff), its stage and the points to the next one
function M.revelation(s, extras)
	local out = {}
	for domain = 0, 3 do
		local total = 0
		for id = 1, 36 do
			if D.slots[id].domain == domain then
				total = total + s.slots[id]
			end
		end
		total = total + ((extras and extras[domain]) or 0)
		local stage = 0
		for i, threshold in ipairs(D.thresholds) do
			if total >= threshold then
				stage = i
			end
		end
		local nextAt = D.thresholds[stage + 1]
		out[domain] = { total = total, stage = stage, nextAt = nextAt, perk = (D.revelation[domain] or {})[s.vocation] }
	end
	return out
end

-- a gem's mods at the grades they work at: a mod works at most at the grade of the mods before it on the gem
-- (c05-grade-cap.diff, as real Tibia). basicGrades / supremeGrades: the server's lists { [modId] = grade 0-3 }.
-- Returns { [i] = { own, works, capped } } in the gem's mod order (basic 1, basic 2, supreme)
function M.gemGrades(gem, basicGrades, supremeGrades)
	local out, cap = {}, 3
	for i, modId in ipairs(gem.mods or {}) do
		local own = ((i == 3 and supremeGrades or basicGrades) or {})[modId] or 0
		local works = math.min(own, cap)
		out[i] = { own = own, works = works, capped = works < own }
		cap = works
	end
	return out
end

-- a gem in its vessel at the resonance that matches its size adds damage and healing (c04-vessel-bonus.diff, as real
-- Tibia): the data's vesselMatch, by quality { resonance, bonus }, made from the server's source; 0 while the data has
-- none. quality: 0-2; resonance: 0-3
function M.vesselBonus(quality, resonance)
	local match = D and type(D.vesselMatch) == "table" and D.vesselMatch[quality]
	if type(match) == "table" and match.resonance == resonance then
		return tonumber(match.bonus) or 0
	end
	return 0
end

-- the changes between the server's wheel and the draft: { slot, from, to }
function M.changes(server, draft)
	local list = {}
	for id = 1, 36 do
		if server.slots[id] ~= draft.slots[id] then
			list[#list + 1] = { slot = id, from = server.slots[id], to = draft.slots[id] }
		end
	end
	for domain = 0, 3 do
		if server.vessels[domain] ~= draft.vessels[domain] then
			list[#list + 1] = { vessel = domain, from = server.vessels[domain], to = draft.vessels[domain] }
		end
	end
	return list
end

-- does the draft take points out anywhere, or change a vessel (both need a protection zone)?
function M.removes(server, draft)
	for _, c in ipairs(M.changes(server, draft)) do
		if c.vessel or c.to < c.from then
			return true
		end
	end
	return false
end
