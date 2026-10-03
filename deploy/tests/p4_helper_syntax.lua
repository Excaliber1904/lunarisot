-- Lunaris Client Helper: every Lua file of the module, the suite's client timeline and the window's text all compile in
-- the server's LuaJIT (the client's Lua is LuaJIT too). Catches a syntax error before a client build and a 7-minute
-- suite run. No bots.
--   run.ps1 p4_helper_syntax
local DEPLOY = (os.getenv("TIBIAOT_TEST_DIR"):gsub("/[^/]+$", ""))
local FILES = {
	"ltc/client/modules/game_lunaris_helpers/helper_data.lua",
	"ltc/client/modules/game_lunaris_helpers/settings.lua",
	"ltc/client/modules/game_lunaris_helpers/presence.lua",
	"ltc/client/modules/game_lunaris_helpers/engine.lua",
	"ltc/client/modules/game_lunaris_helpers/window.lua",
	"ltc/feasibility/helper_suite.lua",
	"tests/p4_helper_suite.lua",
}

return function(t)
	for _, rel in ipairs(FILES) do
		local chunk, err = loadfile(DEPLOY .. "/" .. rel)
		t.check(chunk ~= nil, rel .. (chunk and " compiles" or (": " .. tostring(err))))
	end
	t.done()
end
