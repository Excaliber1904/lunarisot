-- MON-009: every COMBAT_*/CONDITION_*/CONST_* name used by the monster files and monster spells is defined (an
-- undefined one is nil, i.e. 0: the wrong damage type, parameter or effect).
local function listFiles(dir)
	local command = package.config:sub(1, 1) == "\\" and ('dir /s /b "' .. dir:gsub("/", "\\") .. '\\*.lua"') or ('find "' .. dir .. '" -name "*.lua"')
	local files = {}
	local pipe = io.popen(command)
	for line in pipe:lines() do
		files[#files + 1] = line
	end
	pipe:close()
	return files
end

return function(t)
	local undefined, count, used = {}, 0, {}
	for _, dir in ipairs({ DATA_DIRECTORY .. "/monster", DATA_DIRECTORY .. "/scripts/spells/monster" }) do
		for _, path in ipairs(listFiles(dir)) do
			count = count + 1
			local file = io.open(path, "r")
			local text = file:read("*a")
			file:close()
			text = text:gsub("%-%-[^\n]*", "")
			for name in text:gmatch("%f[%w_](COMBAT_[%u_]+)%f[^%w_]") do
				used[name] = used[name] or path
			end
			for name in text:gmatch("%f[%w_](CONDITION_[%u_]+)%f[^%w_]") do
				used[name] = used[name] or path
			end
			for name in text:gmatch("%f[%w_](CONST_[%u_%d]+)%f[^%w_]") do
				used[name] = used[name] or path
			end
		end
	end
	for name, path in pairs(used) do
		if _G[name] == nil then
			undefined[#undefined + 1] = name .. " (" .. path:match("[^/\\]+$") .. ")"
		end
	end
	t.check(count > 1500, count .. " files read")
	t.check(#undefined == 0, "all constants defined: " .. table.concat(undefined, ", "))
	t.done()
end
