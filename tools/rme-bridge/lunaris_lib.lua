-- Helpers for commands sent through the Lunaris Bridge (tools/rme-bridge). A command loads them with
--   local L = dofile("lunaris_bridge/lunaris_lib.lua")
-- (rme-bridge.ps1's Install-RmeBridge copies this file there).
local L = {}

-- every square of a box: "x,y: ground | item item ..." (ids; names once per id at the end)
function L.dump(x1, y1, x2, y2, z)
	local map = app.map
	local rows, names = {}, {}
	local function note(id)
		if not names[id] then
			names[id] = Items.getName(id) or "?"
		end
	end
	for y = y1, y2 do
		for x = x1, x2 do
			local t = map:getTile(x, y, z)
			if t then
				local parts = {}
				local g = t.ground
				if g then
					parts[#parts + 1] = tostring(g.id)
					note(g.id)
				else
					parts[#parts + 1] = "-"
				end
				local its = {}
				for _, it in ipairs(t.items) do
					local s = tostring(it.id)
					if it.actionId and it.actionId > 0 then s = s .. "a" .. it.actionId end
					if it.uniqueId and it.uniqueId > 0 then s = s .. "u" .. it.uniqueId end
					its[#its + 1] = s
					note(it.id)
				end
				local flags = t.mapFlags
				rows[#rows + 1] = string.format("%d,%d: %s | %s%s", x, y, parts[1], table.concat(its, " "),
					(flags and flags ~= 0) and (" #f" .. flags) or "")
			end
		end
	end
	local nameList = {}
	for id, n in pairs(names) do
		nameList[#nameList + 1] = string.format("%d=%s", id, n)
	end
	table.sort(nameList, function(a, b) return tonumber(a:match("^%d+")) < tonumber(b:match("^%d+")) end)
	return { rows = rows, names = nameList }
end

-- counts of every id in a box (ground and items), most used first
function L.census(x1, y1, x2, y2, z)
	local map = app.map
	local count = {}
	for y = y1, y2 do
		for x = x1, x2 do
			local t = map:getTile(x, y, z)
			if t then
				if t.ground then count[t.ground.id] = (count[t.ground.id] or 0) + 1 end
				for _, it in ipairs(t.items) do
					count[it.id] = (count[it.id] or 0) + 1
				end
			end
		end
	end
	local list = {}
	for id, c in pairs(count) do
		list[#list + 1] = { id = id, n = c }
	end
	table.sort(list, function(a, b) return a.n > b.n end)
	local out = {}
	for _, e in ipairs(list) do
		out[#out + 1] = string.format("%d x%d %s", e.id, e.n, Items.getName(e.id) or "?")
	end
	return out
end

-- positions of the given ids in a box (ground or item), at most `limit` per id
function L.find(ids, x1, y1, x2, y2, z1, z2, limit)
	local want = {}
	for _, id in ipairs(ids) do want[id] = {} end
	limit = limit or 20
	local map = app.map
	for z = z1, z2 do
		for y = y1, y2 do
			for x = x1, x2 do
				local t = map:getTile(x, y, z)
				if t then
					local function check(id)
						local l = want[id]
						if l and #l < limit then l[#l + 1] = string.format("%d,%d,%d", x, y, z) end
					end
					if t.ground then check(t.ground.id) end
					for _, it in ipairs(t.items) do check(it.id) end
				end
			end
		end
	end
	local out = {}
	for _, id in ipairs(ids) do
		out[#out + 1] = string.format("%d (%s): %s", id, Items.getName(id) or "?", table.concat(want[id], " "))
	end
	return out
end

return L
