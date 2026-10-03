-- Lunaris Client phone test (test only, never shipped: deploy/ltc/build-ltc.ps1 -TestMods, refused for deploy\out).
-- Driven over adb by deploy/ltc/feasibility/phone-run.ps1 on the Android emulator:
--   * creds.txt beside this file (account, password, character; pushed by the runner and deleted after, never in the
--     APK): it logs in like a player and picks the character, as the PC suites do;
--   * cmd.txt beside this file: Lua the runner wants run (each new file once); results as "[PHONE] ..." lines in the
--     client's log, which the runner reads back. `geo(name, widget)` writes a part's place on the screen so the
--     runner's taps hit it at any size and scale; `shot(name)` takes the client's own picture.
LunarisPhoneTest = {}

local DIR = '/mods/lunaris_phone_test/'
local polling, lastCmd

local function log(text)
	g_logger.warning('[PHONE] ' .. text)
end

-- for the runner's Lua: a part's rectangle in UI pixels, and the scale to device pixels
function LunarisPhoneTest.geo(name, widget)
	if not widget or widget:isDestroyed() then
		log('geo ' .. name .. ' missing')
		return
	end
	local r = widget:getRect()
	log(string.format('geo %s %d %d %d %d %s', name, r.x, r.y, r.width, r.height, widget:isVisible() and 'shown' or 'hidden'))
end

function LunarisPhoneTest.screen()
	local root, win = rootWidget:getSize(), g_window.getSize()
	log(string.format('screen ui %d %d window %d %d', root.width, root.height, win.width, win.height))
end

function LunarisPhoneTest.shot(name)
	pcall(g_app.doScreenshot, 'phone_' .. name .. '.png')
	log('shot ' .. name)
end

local function runCommands()
	local text = g_resources.fileExists(DIR .. 'cmd.txt') and g_resources.readFileContents(DIR .. 'cmd.txt') or ''
	if text ~= '' and text ~= lastCmd then
		lastCmd = text
		local fn, err = loadstring(text, 'cmd')
		if not fn then
			log('cmd error ' .. tostring(err))
		else
			setfenv(fn, setmetatable({ geo = LunarisPhoneTest.geo, shot = LunarisPhoneTest.shot, screen = LunarisPhoneTest.screen, log = log }, { __index = _G }))
			local ok, res = pcall(fn)
			log(ok and ('cmd done ' .. tostring(res)) or ('cmd error ' .. tostring(res)))
		end
	end
	if polling then
		scheduleEvent(runCommands, 500)
	end
end

local function pickCharacter(name, tries)
	local list = rootWidget:recursiveGetChildById('characters')
	if list and list:isVisible() and list:getChildCount() > 0 then
		for _, child in ipairs(list:getChildren()) do
			if child.characterName == name then
				list:focusChild(child)
				scheduleEvent(function()
					_G.CharacterList.doLogin()
				end, 1500)
				log('character picked')
				return
			end
		end
		log('character not in the list')
		return
	end
	if tries < 60 then
		scheduleEvent(function()
			pickCharacter(name, tries + 1)
		end, 500)
	else
		log('character list never shown')
	end
end

function LunarisPhoneTest.init()
	polling = true
	log('start')
	connect(g_game, { onGameStart = function()
		log('entered the world')
	end })
	local text = g_resources.fileExists(DIR .. 'creds.txt') and g_resources.readFileContents(DIR .. 'creds.txt') or ''
	if text ~= '' then
		local lines = {}
		for line in text:gmatch('[^\r\n]+') do
			lines[#lines + 1] = line
		end
		scheduleEvent(function()
			rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(lines[1])
			rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(lines[2])
			_G.EnterGame.doLogin()
			pickCharacter(lines[3], 0)
		end, 6000)
	end
	scheduleEvent(runCommands, 1000)
end

function LunarisPhoneTest.terminate()
	polling = false
end
