-- The Helper's preset names (client chat, 2026-10-06; the wheel review's finding (5)): savePreset must refuse a name the
-- settings file can't keep. A preset's name is a tag in OTClient's settings file (OTML): a tag ends at its first ":", a
-- line starting with "-" is a list item and one starting with "#" or "//" a comment, so such a name broke the whole file
-- at the next start. Runs settings.lua alone in LuaJIT with stand-ins for the client (no client, no server):
--   tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe deploy\ltc\feasibility\preset_name_test.lua
--     [path of settings.lua]   (default: deploy\ltc\client\modules\game_lunaris_helpers\settings.lua)
-- Exit 0 when every name is saved or refused as it should be. The code before 2026-10-06 saved "#1" and "[x]".
local file = arg[1] or 'deploy/ltc/client/modules/game_lunaris_helpers/settings.lua'
local store = {}
g_settings = {
	getNode = function(key) return store[key] end,
	setNode = function(key, value) store[key] = value end,
	save = function() end,
	getString = function() return '' end,
	set = function() end,
	exists = function() return false end,
}
g_game = { getCharacterName = function() return 'Keys Tester' end, getWorldName = function() return 'LunarisOT' end, isOnline = function() return true end }
g_logger = { warning = function() end, info = function() end, error = function() end }
modules = {}
tr = function(s, ...) return select('#', ...) > 0 and string.format(s, ...) or s end
local ok, err = pcall(dofile, file)
if not ok then
	print('LOAD FAIL ' .. tostring(err))
	os.exit(2)
end
settings = { heal = {}, version = 1 }
local results = {}
local function try(name, want)
	local saved = savePreset(name)
	local good = (saved and true or false) == want
	results[#results + 1] = string.format('%s %q saved=%s (want %s)', good and 'PASS' or 'FAIL', name, tostring(saved), tostring(want))
	return good
end
local all = true
all = try('Hunt', true) and all
all = try('Hunt:Rats', false) and all
all = try('-list', false) and all
all = try('//note', false) and all
all = try('#1', false) and all
all = try('[x]', false) and all
all = try('Hunt #2', true) and all
all = try('7 Rats', true) and all
all = try(string.char(201) .. 'lite', true) and all -- "Elite" with an accented E (Latin-1, as the client's text is)
for _, line in ipairs(results) do
	print(line)
end
os.exit(all and 0 or 1)
