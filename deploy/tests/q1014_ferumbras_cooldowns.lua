-- Q1-014: the archdemon levers wait 44 hours and the Ascending Ferumbras lever 13 days 20 hours.
local function leverConfig(file)
	local captured
	local original = BossLever
	BossLever = function(config)
		captured = config
		return setmetatable({}, { __index = function() return function() end end })
	end
	local ok, err = pcall(dofile, DATA_DIRECTORY .. "/scripts/quests/ferumbras_ascension/" .. file)
	BossLever = original
	return captured, err
end

return function(t)
	for _, name in ipairs({ "tarbaz", "razzagorn", "ragiaz", "zamulosh", "mazoran", "shulgrax", "plagirath" }) do
		local config, err = leverConfig("actions_" .. name .. ".lua")
		t.check(config and config.timeToFightAgain == 44 * 3600, name .. ": 44 hours (" .. tostring(config and config.timeToFightAgain or err) .. ")")
	end
	local config = leverConfig("actions_ferumbras_lever.lua")
	t.check(config and config.timeToFightAgain == (13 * 24 + 20) * 3600, "Ascending Ferumbras: 13 days 20 hours")
	t.done()
end
