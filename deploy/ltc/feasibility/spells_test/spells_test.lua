-- The Lunaris Client's spell list against the server's spells (chat D, 2026-10-15; deploy/playtest-fixes/
-- D-CLIENT-CIPSOFT-LOOK.md part D3, finding (2) of "Findings (B: Helper and Reward Wall)"). OTClient's own list
-- (modules/gamelib/spells.lua, SpellInfo['Default']) feeds the action bar's spell choice, the spell list, the cooldown
-- bar and the Cyclopedia's Magical Archives; it lacked Lesser Ethereal Spear and Lesser Front Sweep. Loads a build's
-- spells.lua in LuaJIT and checks each of the two: in the list with the server's id, words, level, mana and
-- vocations (read from the server's spell files), its picture (159, 160: the Helper's since B1), its id held by no
-- other spell of the list, found by its id and its words, offered to its vocations. Run by spells-test.ps1.
--   luajit spells_test.lua <client folder> <repo root>
local client, root = arg[1], arg[2]
local passed, failed = 0, 0
local function check(ok, text)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
	end
	print((ok and 'PASS ' or 'FAIL ') .. text)
end
local function read(path)
	local f = io.open(path, 'rb')
	if not f then
		return nil
	end
	local text = f:read('*a')
	f:close()
	return text
end

-- OTClient's own additions the list's functions use (corelib: string.trim, table.contains)
function string.trim(s)
	return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end
function table.contains(t, value)
	for _, v in pairs(t or {}) do
		if v == value then
			return true
		end
	end
	return false
end

local chunk, err = loadfile(client .. '/modules/gamelib/spells.lua')
if not chunk then
	print('FAIL the client\'s spells.lua does not load: ' .. tostring(err))
	os.exit(1)
end
chunk()
local list = SpellInfo and SpellInfo['Default']
if not list then
	print('FAIL no SpellInfo.Default in the client\'s spells.lua')
	os.exit(1)
end

-- the server's definition of a spell, from its file (in deploy/server-overrides when there is one: what the VPS gets)
local VOCATIONS = { paladin = 3, ['royal paladin'] = 7, knight = 4, ['elite knight'] = 8 }
local function server(file)
	local text = read(root .. '/deploy/server-overrides/data/scripts/spells/attack/' .. file)
		or read(root .. '/server/data/scripts/spells/attack/' .. file)
	if not text then
		return nil
	end
	local s = {
		id = tonumber(text:match('spell:id%((%d+)%)')),
		name = text:match('spell:name%("([^"]+)"%)'),
		words = text:match('spell:words%("([^"]+)"%)'),
		level = tonumber(text:match('spell:level%((%d+)%)')),
		mana = tonumber(text:match('spell:mana%((%d+)%)')),
		vocations = {},
	}
	for name in (text:match('spell:vocation%(([^\n]+)%)') or ''):gmatch('"([^";]+);?[^"]*"') do
		s.vocations[#s.vocations + 1] = VOCATIONS[name]
	end
	table.sort(s.vocations)
	return s
end

for _, want in ipairs({ { file = 'lesser_ethereal_spear.lua', icon = 159 }, { file = 'lesser_front_sweep.lua', icon = 160 } }) do
	local s = server(want.file)
	local live = read(root .. '/server/data/scripts/spells/attack/' .. want.file)
	local override = read(root .. '/deploy/server-overrides/data/scripts/spells/attack/' .. want.file)
	check(live ~= nil and override ~= nil and live:gsub('\r\n', '\n') == override:gsub('\r\n', '\n'),
		want.file .. ': server/ and deploy/server-overrides/ hold the same file')
	if not s or not s.name then
		check(false, want.file .. ': the server\'s spell file is read')
	else
		local entry = list[s.name]
		check(entry ~= nil, s.name .. ': in the client\'s spell list')
		if entry then
			local vocs = {}
			for _, v in ipairs(entry.vocations or {}) do
				vocs[#vocs + 1] = v
			end
			table.sort(vocs)
			check(entry.id == s.id and entry.words == s.words and entry.level == s.level and entry.mana == s.mana
				and table.concat(vocs, ',') == table.concat(s.vocations, ','),
				string.format('%s: the server\'s id %d, words "%s", level %d, mana %d, vocations %s (the list: %s, "%s", %s, %s, %s)', s.name,
					s.id, s.words, s.level, s.mana, table.concat(s.vocations, ','), tostring(entry.id), tostring(entry.words), tostring(entry.level),
					tostring(entry.mana), table.concat(vocs, ',')))
			check(entry.clientId == want.icon, string.format('%s: picture %d of the icon sheets (%s)', s.name, want.icon, tostring(entry.clientId)))
			local others = {}
			for name, info in pairs(list) do
				if info.id == entry.id and name ~= s.name then
					others[#others + 1] = name
				end
			end
			check(#others == 0, string.format('%s: no other spell of the list has its id %d (%s)', s.name, entry.id,
				#others > 0 and table.concat(others, ', ') or 'none'))
			local byId = Spells.getSpellDataById and Spells.getSpellDataById(entry.id)
			local byWords = Spells.getSpellDataByWords and Spells.getSpellDataByWords(s.words)
			check(byId == entry and byWords == entry, s.name .. ': found by its id and by its words')
			local offered = true
			for _, voc in ipairs(s.vocations) do
				local found = false
				for _, spell in ipairs(Spells.getSpellsByVocationId(voc) or {}) do
					if spell == entry or spell == s.name or (type(spell) == 'table' and spell.name == s.name) then
						found = true
					end
				end
				offered = offered and found
			end
			check(offered, s.name .. ': offered to ' .. table.concat(s.vocations, ', ') .. ' (Spells.getSpellsByVocationId)')
		end
	end
end

print(string.format('DONE %d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
