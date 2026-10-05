-- The playtest guide's GM shortcuts (deploy/QUESTS-PLAYTEST.md, game content chat, 2026-10-04): every key in its tables
-- resolves under the section's "All paths start with `...`" path to the number the table shows, so each
-- `/setstorage <path>, <value>, <name>` in the guide works. Reads the guide itself; needs no bot.
return function(t)
	local file = io.open(os.getenv("TIBIAOT_TEST_DIR") .. "/../QUESTS-PLAYTEST.md", "r")
	t.check(file ~= nil, "the guide opens")
	if not file then
		return t.done()
	end
	local function resolve(path)
		local node = _G
		for part in path:gmatch("[^%.]+") do
			if type(node) ~= "table" then
				return nil
			end
			node = node[part]
		end
		return node
	end
	local function trim(s)
		return (s:gsub("^%s+", ""):gsub("%s+$", ""))
	end
	local prefix, checked, sections = nil, 0, 0
	for line in file:lines() do
		if line:match("^## ") then
			prefix = nil
		end
		local p = line:match("^All paths start with `([%w_%.]+)%.`")
		if p then
			prefix = p
			sections = sections + 1
			t.check(type(resolve(p)) == "table", p .. " is a storage table")
		elseif prefix and line:match("^| ") and line:find("`") then
			local cells = {}
			for cell in line:sub(2):gmatch("([^|]*)|") do
				cells[#cells + 1] = trim(cell)
			end
			local keyCell, numCell
			for _, cell in ipairs(cells) do
				if not keyCell and cell:find("`") then
					keyCell = cell
				elseif keyCell and not numCell and cell:match("^[%d%s/%-]+$") and cell:find("%d") then
					numCell = cell
				end
			end
			if keyCell and numCell then
				local keys, nums = {}, {}
				for k in (keyCell .. " / "):gmatch("(.-) / ") do
					keys[#keys + 1] = k:match("^`([%w_%.]+)`") or "-"
				end
				local a, b = numCell:match("^(%d+)%-(%d+)$")
				if a and tonumber(b) - tonumber(a) + 1 == #keys then
					for n = tonumber(a), tonumber(b) do
						nums[#nums + 1] = tostring(n)
					end
				else
					for n in (numCell .. " / "):gmatch("(.-) / ") do
						nums[#nums + 1] = n
					end
				end
				t.check(#keys == #nums, string.format("%s: %d keys, %d numbers", keyCell, #keys, #nums))
				for i, key in ipairs(keys) do
					if key ~= "-" then
						local want = tonumber(nums[i])
						local got = resolve(prefix .. "." .. key)
						t.check(got == want, string.format("%s.%s = %s%s", prefix, key, tostring(want), got == want and "" or (" (is " .. tostring(got) .. ")")))
						checked = checked + 1
					end
				end
			end
		end
	end
	file:close()
	-- at least the first five quests' sections (P0-E added In Service of Yalahar and The Ancient Tombs: 7 on 2026-10-05)
	t.check(sections >= 5 and checked >= 40, string.format("%d quests' tables read, %d keys checked", sections, checked))
	t.done()
end
