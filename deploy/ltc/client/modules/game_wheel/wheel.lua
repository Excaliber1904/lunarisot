-- Lunaris Client: stands in for OTClient's Wheel of Destiny window, which comes under a separate proprietary licence
-- (modules/game_wheel/LICENSE, "JP CLIENT EULA") that forbids sharing it, so the Lunaris Client cannot ship it.
-- Same module name, so the buttons that open the wheel (Cyclopedia, inspect) keep working: they explain where to set it.
-- The wheel is saved on the character by the server, so choices made in the Standard Client (CipSoft's 15.11 client;
-- the owner's name for it since 2026-10-03, the Lunaris Client being our official client) apply in both clients.

local MESSAGE = "The Wheel of Destiny window is not in the Lunaris Client yet.\n\n" ..
	"Set your wheel in the Standard Client: your choices are saved\n" ..
	"on your character and work in both clients."

local box

function show()
	if box then
		return
	end
	box = displayInfoBox(tr("Wheel of Destiny"), tr(MESSAGE))
	box.onOk = function()
		box = nil
	end
end

function hide()
	if box then
		box:destroy()
		box = nil
	end
end

-- for the feasibility test: is the note on screen?
function isShown()
	return box ~= nil
end

function toggle()
	if box then
		hide()
	else
		show()
	end
end

local function onDestinyWheel()
	show()
end

function init()
	connect(g_game, { onDestinyWheel = onDestinyWheel })
end

function terminate()
	disconnect(g_game, { onDestinyWheel = onDestinyWheel })
	hide()
end
