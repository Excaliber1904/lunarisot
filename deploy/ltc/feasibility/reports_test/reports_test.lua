-- Problem reports end to end (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04;
-- modules/client_reports, deploy/ltc/cxx/c6-crash-reports.diff, the login server's /client-report).
-- deploy/ltc/feasibility/reports-run.ps1 writes the step into the client folder's reports-test-step.txt and runs the
-- client; this mod does the step at the login screen and writes "<name> <value>" lines into the settings folder's
-- reports-test-results.txt:
--   crash      a write to address 0 (our exe's crash handler records it, then the client ends)
--   answer     waits for the question a crash or a close that was not normal brings, presses Send Report, reads the
--              number from the thanks
--   decline    the same, presses Don't Send
--   none       checks that no question comes (a normal close before)
--   problem    Report a Problem with the player's words, reads the number
--   offline    the question after a crash answered Send Report while the address answers nothing: kept on the PC for
--              the next start
--   idle       waits at the login screen until the runner stops the client (a close that is not normal)
LunarisReportsTest = {}

local lines = {}
local step = 'none'
-- the run's word (reports-run.ps1 writes it after the step; client chat 3, 2026-10-07): in this session's log and the
-- problem's words, so each report the run sends carries it and the runner removes them at its end
local runWord = ''

local function fact(name, value)
	lines[#lines + 1] = name .. ' ' .. tostring(value)
	g_logger.warning('[REPORTS] ' .. name .. ' ' .. tostring(value))
end

local function finish()
	fact('done', 1)
	pcall(g_resources.writeFileContents, '/reports-test-results.txt', table.concat(lines, '\n') .. '\n')
	scheduleEvent(function() g_app.exit() end, 500)
end

-- the buttons of a message box, by their words
local function button(box, text)
	for _, child in ipairs(box:recursiveGetChildren()) do
		if child.getText and child:getText() == text and child.onClick then
			return child
		end
	end
	return nil
end

local function press(widget)
	signalcall(widget.onClick, widget)
end

-- waits (up to tries x 250 ms) until f() is true, then then()
local function waitFor(f, tries, thenDo, otherwise)
	if f() then
		thenDo()
	elseif tries <= 0 then
		otherwise()
	else
		scheduleEvent(function() waitFor(f, tries - 1, thenDo, otherwise) end, 250)
	end
end

local function boxText(box)
	local content = box and (box.content or box:recursiveGetChildById('content'))
	return content and content:getText() or ''
end

local function readNumber(after)
	waitFor(function()
		local box = LunarisReports.question()
		return box and not box:isDestroyed() and (boxText(box):find('LR%-') or boxText(box):find('not be sent'))
	end, 120, function()
		local text = boxText(LunarisReports.question())
		fact('thanks', text:match('(LR%-%w+)') or 'none')
		fact('answer', (text:gsub('%s+', ' ')))
		after()
	end, function()
		fact('thanks', 'timeout')
		after()
	end)
end

local function answerQuestion(choice)
	waitFor(function()
		local box = LunarisReports.question()
		return box and not box:isDestroyed() and button(box, choice) ~= nil
	end, 80, function()
		local box = LunarisReports.question()
		fact('question', (boxText(box):gsub('%s+', ' ')))
		press(button(box, choice))
		if choice == 'Send Report' then
			readNumber(finish)
		else
			scheduleEvent(function()
				fact('crashFilesLeft', #LunarisReports.crashes())
				finish()
			end, 1000)
		end
	end, function()
		fact('question', 'none')
		finish()
	end)
end

local function sendProblem(words)
	LunarisReports.show()
	local window = rootWidget:recursiveGetChildById('lunarisProblemWindow')
	fact('window', window ~= nil and window:isVisible())
	window:recursiveGetChildById('description'):setText(words)
	press(window:recursiveGetChildById('sendButton'))
end

local actions = {
	crash = function()
		fact('crashing', 1)
		pcall(g_resources.writeFileContents, '/reports-test-results.txt', table.concat(lines, '\n') .. '\n')
		local ffi = require('ffi')
		ffi.cast('int *', 0)[0] = 1
	end,
	answer = function() answerQuestion('Send Report') end,
	decline = function() answerQuestion('Don\'t Send') end,
	none = function()
		scheduleEvent(function()
			local box = LunarisReports.question()
			fact('question', box and not box:isDestroyed() and (boxText(box):gsub('%s+', ' ')) or 'none')
			finish()
		end, 5000)
	end,
	problem = function()
		sendProblem('The backpack window closed by itself when I opened the depot. (reports-run test ' .. runWord .. ')')
		readNumber(finish)
	end,
	offline = function()
		Services.reports = 'http://127.0.0.1:1/client-report'
		answerQuestion('Send Report')
	end,
	idle = function()
		fact('idle', 1)
		pcall(g_resources.writeFileContents, '/reports-test-results.txt', table.concat(lines, '\n') .. '\n')
	end
}

function LunarisReportsTest.init()
	local ok, text = pcall(g_resources.readFileContents, '/reports-test-step.txt')
	step = ok and text:match('^%s*(%a+)') or 'none'
	runWord = ok and text:match('^%s*%a+%s+(%w+)') or ''
	fact('step', step)
	fact('run', runWord)
	-- at the login screen (where the question comes)
	waitFor(function()
		return LunarisScreen and LunarisScreen.showing and LunarisScreen.showing('login')
	end, 120, function()
		fact('lastSessions', LunarisFS and #LunarisFS.lastSessions or -1)
		scheduleEvent(actions[step] or actions.none, 500)
	end, function()
		fact('login', 'never shown')
		finish()
	end)
end
