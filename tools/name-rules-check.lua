-- Runs the game's copy of the name rules (data/libs/gamestore/name_rules.lua) outside the server, for
-- deploy/tests/p5_name_rules_game.php: one name per line in, one answer per line out ("-" fine, "S" a staff-like name,
-- "V" a vulgar name), so the test can compare every answer with the website's NameFilter::check().
--   luajit tools/name-rules-check.lua <name_rules.lua> <name_rules_lists.lua> <names file> <answers file>

local NameRules = dofile(arg[1]).new(dofile(arg[2]))
local out = assert(io.open(arg[4], "wb"))
for name in io.lines(arg[3]) do
	local message = NameRules:check(name)
	if message == nil then
		out:write("-\n")
	elseif message == NameRules.STAFF_MESSAGE then
		out:write("S\n")
	else
		out:write("V\n")
	end
end
out:close()
