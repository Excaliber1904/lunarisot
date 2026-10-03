-- "At the keyboard" (D43, D46): attacking stops after 5 minutes without keyboard or mouse, everything but training
-- after 15. Any key, click, wheel turn, touch or mouse movement counts; the Helper's own actions, logins and server
-- messages never do. OTClient hands a key or click only to the first widget that takes it (a hotkey, walking, a map
-- click never reach the root widget), so the game panels are watched first in line, and the mouse position and the
-- keys held down are also checked a few times a second (g_keyboard.isInUse is broken in OTClient 4.1: it reads an
-- undefined variable and always says no).

local POLL = 200
local lastInput = 0
local lastMouse
local pollEvent
local watched = {}
local testMode = false -- tests: real keys and mouse are ignored, only presenceTouch() counts

function presenceTouch()
	lastInput = g_clock.millis()
end

local function realInput()
	if not testMode then
		presenceTouch()
	end
end

-- for tests (the Helper suite): ignore the real keyboard and mouse, so the away times can be tested while someone uses
-- the computer
function presenceTestMode(on)
	testMode = on and true or false
end

function presenceAwayMillis()
	return g_clock.millis() - lastInput
end

local function seen()
	realInput()
	return false -- never takes the event: the game handles it as usual
end

local SIGNALS = { onKeyDown = seen, onKeyPress = seen, onKeyText = seen, onMousePress = seen, onMouseRelease = seen, onMouseWheel = seen }

local function watch(widget)
	if widget and not watched[widget] then
		watched[widget] = true
		connect(widget, SIGNALS, true)
	end
end

local function unwatch()
	for widget in pairs(watched) do
		if not widget:isDestroyed() then
			disconnect(widget, SIGNALS)
		end
	end
	watched = {}
end

local function poll()
	pollEvent = scheduleEvent(poll, POLL)
	local mouse = g_window.getMousePosition()
	if lastMouse and (mouse.x ~= lastMouse.x or mouse.y ~= lastMouse.y) then
		realInput()
	end
	lastMouse = mouse
	for key = FirstKey + 1, LastKey do
		if g_window.isKeyPressed(key) then
			realInput()
			break
		end
	end
end

function presenceWatchGame()
	watch(rootWidget)
	if modules.game_interface then
		watch(modules.game_interface.getRootPanel())
		watch(modules.game_interface.getMapPanel())
	end
end

function presenceStart()
	presenceTouch() -- starting the client is the player's own doing
	presenceWatchGame()
	if not pollEvent then
		poll()
	end
end

function presenceStop()
	if pollEvent then
		removeEvent(pollEvent)
		pollEvent = nil
	end
	unwatch()
end
