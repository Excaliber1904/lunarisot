-- The character list's Latest News card (client chat 2, 2026-10-07; the owner chose "fill it"): how S.newsFill shares
-- the card's room between the newest post's words and the older headlines. Runs screen.lua alone in LuaJIT with
-- stand-ins for the client (no client, no server):
--   tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe deploy\ltc\feasibility\news_fill_test.lua
--     [path of screen.lua]   (default: deploy\ltc\client\modules\client_lunaris_screen\screen.lua)
-- Exit 0 when every case shares the room as it should: two lines of words first, then older headlines as many as fit,
-- then the words the rest; with one post only the words take all the room; nothing past the room; no empty band of a
-- line or more while there is still something to show. The code before 2026-10-07 had no S.newsFill (the card held the
-- newest headline only).
local file = arg[1] or 'deploy/ltc/client/modules/client_lunaris_screen/screen.lua'
LunarisUi = {}
LunarisUiShadow = { left = 0, top = 0, right = 0, bottom = 0 }
tr = function(s, ...) return select('#', ...) > 0 and string.format(s, ...) or s end
modules = {}
g_ui = {}
g_logger = { info = function() end, warning = function() end, error = function() end }
local ok, err = pcall(dofile, file)
if not ok then
	print('LOAD FAIL ' .. tostring(err))
	os.exit(2)
end
local fill = LunarisScreen and LunarisScreen.newsFill
if type(fill) ~= 'function' then
	print('FAIL screen.lua has no LunarisScreen.newsFill (the card fills nothing)')
	os.exit(1)
end

local results, all = {}, true
local function case(text, room, lineH, rowH, gap, words, older, natural, wantLines, wantRows)
	local lines, rows = fill(room, lineH, rowH, gap, words, older, natural)
	local good = lines == wantLines and rows == wantRows
	all = all and good
	results[#results + 1] = string.format('%s %s: %d lines of words, %d older headlines (want %d, %d)', good and 'PASS' or 'FAIL', text, lines, rows, wantLines, wantRows)
end
-- (lines of 15 px, rows of 21 px, a 10 px gap before the older headlines, two lines of words at least)
case('one post, a short text: all of it', 400, 15, 21, 10, 12, 0, 2, 12, 0)
case('one post, a long text: the words fill the room', 400, 15, 21, 10, 40, 0, 2, 26, 0)
case('six posts: two lines, five older headlines, the rest words', 300, 15, 21, 10, 20, 5, 2, 12, 5)
case('a low card: no room for a headline row, the words take it', 60, 15, 21, 10, 20, 3, 2, 4, 0)
case('more posts than room: the rows that fit, then a line of words in what is left', 120, 15, 21, 10, 20, 9, 2, 3, 3)
case('a post with no words: older headlines only', 100, 15, 21, 10, 0, 3, 2, 0, 3)
case('a one-line post', 100, 15, 21, 10, 1, 0, 2, 1, 0)
case('a card lower than its natural height: the natural lines, nothing more', 10, 15, 21, 10, 20, 4, 2, 2, 0)

-- the rule on many sizes: never past the room (beyond the natural lines), and no empty band of a full line or a full
-- row while words or headlines are left over
local bad = 0
for room = 0, 600, 7 do
	for words = 0, 40, 3 do
		for older = 0, 6 do
			local lines, rows = fill(room, 15, 21, 10, words, older, 2)
			local used = lines * 15 + (rows > 0 and (10 + rows * 21) or 0)
			local natural = math.min(2, words) * 15
			local left = room - used
			local wordsLeft, rowsLeft = lines < words, rows < older
			local over = used > math.max(room, natural)
			local band = left >= 15 and wordsLeft or (left >= (rows > 0 and 21 or 31) and rowsLeft)
			if over or band or lines < math.min(2, words) or rows < 0 or rows > older or lines > words then
				bad = bad + 1
				if bad <= 5 then
					results[#results + 1] = string.format('FAIL room %d, %d lines of words, %d older: %d lines, %d rows (used %d)', room, words, older, lines, rows, used)
				end
			end
		end
	end
end
results[#results + 1] = string.format('%s the rule on %d sizes: never past the room, no empty band while something is left (%d wrong)', bad == 0 and 'PASS' or 'FAIL', 86 * 14 * 7, bad)
all = all and bad == 0
for _, line in ipairs(results) do
	print(line)
end
os.exit(all and 0 or 1)
