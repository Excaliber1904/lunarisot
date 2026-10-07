-- Which buttons Enter and Escape press in a server's dialog (client chat 3, 2026-10-07; deploy/CLIENT-BETA-CHAT-PROMPT.md
-- part G; client chat 2's finding "Escape on the welcome presses Help"): resolveModalButtons in a built client's
-- modules/game_modaldialog/modaldialog.lua (deploy/ltc/fixes/modaldialog-escape.diff), taken from the file as it is and
-- run here with LuaJIT. The owner's choice: Escape closes the welcome like "Let's go!", the button the server names for
-- both keys. Run by deploy/ltc/build-ltc.ps1 (step 4e, on every build):
--   luajit modal_buttons_test.lua <client folder>\modules\game_modaldialog\modaldialog.lua
-- Prints "PASS ..." or "FAIL ..." per case and "DONE <passed> passed, <failed> failed"; exit code 1 on a failure.
local path = arg[1] or ''
local file = io.open(path, 'rb')
if not file then
	print('FAIL no modaldialog.lua at ' .. path)
	os.exit(1)
end
local text = file:read('*a'):gsub('\r\n', '\n')
file:close()
local source = text:match('\n(local function resolveModalButtons%(buttons, enterButton, escapeButton%)\n.-\nend)\n')
if not source then
	print('FAIL this client has no resolveModalButtons')
	print('DONE 0 passed, 1 failed')
	os.exit(1)
end
local resolveModalButtons = assert(loadstring(source .. '\nreturn resolveModalButtons', 'resolveModalButtons'))()

local passed, failed = 0, 0
local function case(what, buttons, enter, escape, wantEnter, wantEscape)
	local gotEnter, gotEscape = resolveModalButtons(buttons, enter, escape)
	if gotEnter == wantEnter and gotEscape == wantEscape then
		passed = passed + 1
		print(string.format('PASS %s: Enter %s, Escape %s', what, tostring(gotEnter), tostring(gotEscape)))
	else
		failed = failed + 1
		print(string.format('FAIL %s: Enter %s, Escape %s (wanted %s, %s)', what, tostring(gotEnter), tostring(gotEscape),
			tostring(wantEnter), tostring(wantEscape)))
	end
end

-- LunarisOT's welcome: "Let's go!" (1) for both keys, "Help" (2) beside it
local welcome = { { 1, "Let's go!" }, { 2, 'Help' } }
case('the welcome: the server names "Let\'s go!" for Enter and Escape', welcome, 1, 1, 1, 1)
case('two buttons, a different one for each key', welcome, 1, 2, 1, 2)
case('two buttons, Escape names none of them: the last one', welcome, 1, 255, 1, 2)
case('two buttons, Escape names none and Enter is the last: Escape the other one', welcome, 2, 255, 2, 1)
case('two buttons, Enter names none: the first one', welcome, 255, 2, 1, 2)
case('one button, Escape names none: that button', { { 7, 'Ok' } }, 7, 255, 7, 7)
case('one button for both keys', { { 7, 'Ok' } }, 7, 7, 7, 7)
case('three buttons, the server names the middle one for both', { { 1, 'Yes' }, { 2, 'Maybe' }, { 3, 'No' } }, 2, 2, 2, 2)
case('no buttons: as the server sent them', {}, 4, 5, 4, 5)

print(string.format('DONE %d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
