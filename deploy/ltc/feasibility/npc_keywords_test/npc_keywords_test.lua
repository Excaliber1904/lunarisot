-- An NPC's keywords over its head (test only: build-ltc.ps1 -TestMods, never shipped; playtest chat B, part B4,
-- 2026-10-14; deploy/ltc/cxx/c14-npc-keyword-colors.diff). CipSoft's 15.11 client draws an NPC's {keyword} over its head
-- without the braces and in the keyword blue (the owner's picture: Willard's "trade"); the Lunaris Client drew it all in
-- the NPC's cyan. Checks, with no server: StaticText's words and coloured parts for NPC lines (one keyword, several, side
-- by side, "{word, more}", a "{" left open, a ")" after a keyword) and for a player's line (no colours), then the same
-- through the console's own onTalk (g_map.addStaticText caught for the run). "<name> <value>" lines in the settings
-- folder's npc-keywords-results.txt, every check as "check <name> PASS|FAIL <detail>"; then the client closes.
NpcKeywordsTest = {}

local lines = {}
local CYAN = { r = 95, g = 247, b = 247 }
local BLUE = { r = 31, g = 159, b = 254 }

local function fact(name, value)
	lines[#lines + 1] = name .. ' ' .. tostring(value)
	g_logger.info('[NPCKW] ' .. name .. ' ' .. tostring(value))
end
local function check(name, ok, detail)
	fact('check', name .. ' ' .. (ok and 'PASS' or 'FAIL') .. ' ' .. tostring(detail or ''))
end

local function same(c, want)
	return c ~= nil and c.r == want.r and c.g == want.g and c.b == want.b
end

-- the coloured parts as a list sorted by their first letter: { {first, colour}, ... }
local function parts(staticText)
	local list = {}
	for first, color in pairs(staticText:getTextColors()) do
		list[#list + 1] = { first, color }
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end

-- the words drawn in blue: each blue part from its first letter to the next part's (letters from 0 in C++)
local function blueWords(staticText)
	local text = staticText:getText()
	local list = parts(staticText)
	local words = {}
	for i, part in ipairs(list) do
		if same(part[2], BLUE) then
			local stop = list[i + 1] and list[i + 1][1] or #text
			words[#words + 1] = (text:sub(part[1] + 1, stop):gsub('\n', ' '))
		end
	end
	return words
end

local function describe(staticText)
	local out = {}
	for _, part in ipairs(parts(staticText)) do
		out[#out + 1] = string.format('%d=%d,%d,%d', part[1], part[2].r, part[2].g, part[2].b)
	end
	return '"' .. staticText:getText():gsub('\n', '|') .. '" [' .. table.concat(out, ' ') .. ']'
end

-- one NPC line: its words without braces, the keywords blue, the rest cyan
local function npcCase(name, message, wantWords, wantKeywords)
	local st = StaticText.create()
	st:addMessage('Willard', MessageModes.NpcFrom, message)
	-- (wrapping breaks lines: the words compared with every run of spaces and line breaks as one space)
	local text = st:getText():gsub('%s+', ' ')
	local words = blueWords(st)
	local list = parts(st)
	local firstCyan = list[1] ~= nil and list[1][1] == 0 and same(list[1][2], CYAN)
	local onlyTwo = true
	for _, part in ipairs(list) do
		if not same(part[2], CYAN) and not same(part[2], BLUE) then
			onlyTwo = false
		end
	end
	check(name .. '_words', text == 'Willard says: ' .. wantWords, describe(st))
	-- (a line with no keyword keeps one colour: no coloured parts at all)
	local coloured
	if #wantKeywords == 0 then
		coloured = #list == 0
	else
		coloured = firstCyan and onlyTwo
	end
	check(name .. '_keywords_blue', table.concat(words, '|') == table.concat(wantKeywords, '|') and coloured, describe(st))
end

function NpcKeywordsTest.init()
	scheduleEvent(function()
		local ok, err = pcall(function()
			fact('api', StaticText.getTextColors and 'present' or 'missing')
			if not StaticText.getTextColors then
				check('api', false, 'StaticText.getTextColors is missing (not our exe, or one before c14)')
				return
			end
			-- the owner's picture of CipSoft's client (Willard in Edron)
			npcCase('willard', 'Greetings and Banor be with you, Knight Sample! May I interest you in a {trade} for weapons, ammunition or armor?',
				'Greetings and Banor be with you, Knight Sample! May I interest you in a trade for weapons, ammunition or armor?', { 'trade' })
			-- the owner's playtest of 2026-10-02 (Cornell): three keywords, one followed by "?"
			npcCase('cornell', 'Where can I {sail} you today, to {Grimvale} or {Edron}?', 'Where can I sail you today, to Grimvale or Edron?',
				{ 'sail', 'Grimvale', 'Edron' })
			npcCase('comma', 'Do you want to {trade, buy or sell}?', 'Do you want to trade?', { 'trade' })
			npcCase('side_by_side', 'Say {yes}{no}.', 'Say yesno.', { 'yes', 'no' })
			npcCase('bracket_after', 'Pick {A}) or {B}).', 'Pick A) or B).', { 'A', 'B' })
			npcCase('open_brace', 'A {word left open', 'A {word left open', {})
			npcCase('no_keyword', 'Hello, traveller.', 'Hello, traveller.', {})
			-- a long line wraps (275 px): the keyword's colour moves with its letters
			npcCase('wrapped', 'This is a rather long line of words that the client has to wrap twice before it reaches the {keyword} at its end.',
				'This is a rather long line of words that the client has to wrap twice before it reaches the keyword at its end.', { 'keyword' })
			-- a player's line keeps one colour
			local say = StaticText.create()
			say:addMessage('Knight Sample', MessageModes.Say, 'I want a {trade}.')
			check('player_line', #parts(say) == 0 and say:getText():find('{trade}', 1, true) ~= nil, describe(say))

			-- the console's own path (game_console onTalk): the static text it makes for the NPC's line
			local caught
			local addStaticText = g_map.addStaticText
			g_map.addStaticText = function(staticText) caught = staticText end
			local talked, talkErr = pcall(modules.game_console.onTalk, 'Willard', 0, MessageModes.NpcFrom,
				'May I interest you in a {trade} for weapons?', 0, { x = 32000, y = 32000, z = 7 })
			g_map.addStaticText = addStaticText
			check('console_path', caught ~= nil and caught:getText():gsub('%s+', ' ') == 'Willard says: May I interest you in a trade for weapons?'
				and table.concat(blueWords(caught), '|') == 'trade', caught and describe(caught) or ('no static text (' .. tostring(talkErr) .. ')'))
			fact('console_talked', tostring(talked))
		end)
		if not ok then
			check('run', false, err)
		end
		fact('done', 1)
		pcall(g_resources.writeFileContents, '/npc-keywords-results.txt', table.concat(lines, '\n') .. '\n')
		scheduleEvent(function() g_app.exit() end, 300)
	end, 3000)
end
