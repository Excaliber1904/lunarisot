-- LunarisOT: right-click another player, "Report Player": the reason and a short note go to the team with the game's
-- own `!report <name>, <reason>` (D22: only the team sees reports, Admin > Anti-Bot; the player is never told).
-- OTClient's report window is for staff, and Canary v3.6.1 ignores the official client's report message
-- (deploy/LAUNCH-PLAN.md, Blocked table), so this is how a player reports from the Lunaris Client.

local REASONS = {
	{ id = 'bot', text = 'Bot or cheating' },
	{ id = 'name', text = 'Offensive name' },
	{ id = 'insult', text = 'Insults or harassment' },
	{ id = 'other', text = 'Something else' },
}
local MENU_CATEGORY, MENU_NAME = 'lunarisReport', 'Report Player'
local NOTE_LENGTH = 80

local window, reasonGroup
local target

local function isOtherPlayer(menuPosition, lookThing, useThing, creatureThing)
	return creatureThing ~= nil and creatureThing:isPlayer() and not creatureThing:isLocalPlayer()
end

function hide()
	if window then
		window:hide()
	end
end

function show(name)
	if not g_game.isOnline() or not name or name == '' then
		return
	end
	target = name
	if not window then
		window = g_ui.displayUI('report')
		reasonGroup = UIRadioGroup.create()
		for _, reason in ipairs(REASONS) do
			local box = window:recursiveGetChildById('reason_' .. reason.id)
			box:setText(reason.text)
			box.reasonText = reason.text
			reasonGroup:addWidget(box)
		end
	end
	window:recursiveGetChildById('targetName'):setText(name)
	window:recursiveGetChildById('note'):setText('')
	reasonGroup:selectWidget(reasonGroup:getFirstWidget())
	window:show()
	window:raise()
	window:focus()
end

function send()
	if not window or not target then
		return
	end
	local selected = reasonGroup:getSelectedWidget()
	local reason = selected and selected.reasonText or REASONS[#REASONS].text
	local note = window:recursiveGetChildById('note'):getText():gsub('[\r\n]+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
	if #note > NOTE_LENGTH then
		note = note:sub(1, NOTE_LENGTH)
	end
	g_game.talk('!report ' .. target .. ', ' .. reason .. (note ~= '' and (': ' .. note) or ''))
	hide()
end

-- for tests: the words the window would send now
function preview()
	local selected = reasonGroup and reasonGroup:getSelectedWidget()
	return target, selected and selected.reasonText
end

function init()
	modules.game_interface.addMenuHook(MENU_CATEGORY, tr(MENU_NAME), function(menuPosition, lookThing, useThing, creatureThing)
		show(creatureThing:getName())
	end, isOtherPlayer)
	connect(g_game, { onGameEnd = hide })
end

function terminate()
	disconnect(g_game, { onGameEnd = hide })
	if modules.game_interface then
		modules.game_interface.removeMenuHook(MENU_CATEGORY)
	end
	if reasonGroup then
		reasonGroup:destroy()
		reasonGroup = nil
	end
	if window then
		window:destroy()
		window = nil
	end
end
