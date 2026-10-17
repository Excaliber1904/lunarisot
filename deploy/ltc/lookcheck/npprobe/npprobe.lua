-- chat G (2026-10-16, part G3): the NPC Dialog Window (modules/game_npc_dialog) opened offline in the state of the only
-- picture of CipSoft's window we have (TibiaWiki's Newhaven picture of 15.12: Flavius the banker's greeting, his three
-- bank buttons), then Daniel Steelsoul's five-part question with 15.13's buttons and a player's line, then a long talk
-- that scrolls. Pictures at 1280 x 800 and every part's place (lookcheck\README.md). Run by rwprobe-run.ps1 -Probe npprobe;
-- its log lines and pictures keep rwprobe's names.
NpProbe = {}
local function log(t)
	g_logger.info('[RWPROBE] ' .. t)
end

local function rectOf(w)
	local r = w:getRect()
	return string.format('%d,%d %dx%d', r.x, r.y, r.width, r.height)
end
local function window()
	return rootWidget:recursiveGetChildById('npcDialogWindow')
end
local function dump(tag)
	local ui = window()
	if not ui then
		log(tag .. ' no ui')
		return
	end
	local base = ui:getRect()
	log(string.format('%s window %s', tag, rectOf(ui)))
	local function walk(w, depth)
		for _, child in ipairs(w:getChildren()) do
			if child:isVisible() then
				local r = child:getRect()
				local col = child:getColor()
				local colText = type(col) == 'table' and string.format('%d,%d,%d,%d', col.r or 0, col.g or 0, col.b or 0, col.a or 0) or tostring(col)
				log(string.format('%s %s%s [%s] %d,%d %dx%d text="%s" color=%s img=%s', tag, string.rep('  ', depth), child:getId(),
					child:getClassName(), r.x - base.x, r.y - base.y, r.width, r.height, (child:getText():gsub('\n', '|')), colText,
					tostring(child:getImageSource())))
				walk(child, depth + 1)
			end
		end
	end
	walk(ui, 0)
end

local NPCS = {
	[0x80000001] = { name = 'Flavius', outfit = { type = 128, head = 78, body = 101, legs = 120, feet = 115, addons = 0 } },
	[0x80000002] = { name = 'Daniel Steelsoul', outfit = { type = 268, head = 59, body = 19, legs = 19, feet = 95, addons = 0 } },
}
local function fakeCreature(id)
	local npc = NPCS[id]
	if not npc then
		return nil
	end
	return {
		getName = function() return npc.name end,
		getOutfit = function() return npc.outfit end,
	}
end

function NpProbe.run()
	local realGetCreature = g_map.getCreatureById
	local gameInterface = modules.game_interface
	local realFind = gameInterface.findContentPanelAvailable
	g_map.getCreatureById = function(id)
		return fakeCreature(id) or realGetCreature(id)
	end
	gameInterface.findContentPanelAvailable = function()
		return rootWidget
	end
	local console = modules.game_console
	local function say(name, parts)
		console.npcTalkLine(name, 0, MessageModes.NpcFromStartBlock, parts[1], nil)
		for i = 2, #parts do
			console.npcTalkLine(name, 0, MessageModes.NpcFrom, parts[i], nil)
		end
	end
	local shot = function(name)
		return function()
			dump(name)
			g_app.doScreenshot('rwprobe_' .. name .. '.png')
		end
	end
	local steps = {
		function() g_window.resize({ width = 1280, height = 800 }) end,
		function()
			signalcall(g_game.onNpcChatWindow, { npcIds = { 0x80000001 }, buttons = { { id = 5, text = 'withdraw' }, { id = 4, text = 'deposit all' }, { id = 6, text = 'balance' } } })
			local w = window()
			if w then
				w:setPosition({ x = 1020, y = 58 })
				w:setHeight(334)
			end
		end,
		function()
			say('Flavius', { 'Welcome to the Tibian {bank}, young adventurer! {Deposit} your gold or {withdraw} your money from your bank account. Remember to {deposit all} of your gold before you leave here. I can also explain the {functions} of your bank account to you.' })
		end,
		shot('flavius'),
		function() signalcall(g_game.onNpcChatWindowClose) end,
		function()
			signalcall(g_game.onNpcChatWindow, { npcIds = { 0x80000002 }, buttons = { { id = 7, text = 'yes' }, { id = 8, text = 'no' }, { id = 9, text = 'bye' }, { id = 3, text = 'sail' } } })
			say('Daniel Steelsoul', { 'Greetings and {Banor} with you, Talk Tester!' })
		end,
		function()
			-- (the player's line as the console sends it: offline, a stand-in for the player and the send)
			local realPlayer, realTalk, realName = g_game.getLocalPlayer, g_game.talkPrivate, g_game.getCharacterName
			g_game.getLocalPlayer = function()
				return { getLevel = function() return 8 end, getPosition = function() return nil end }
			end
			g_game.talkPrivate = function() end
			g_game.getCharacterName = function() return 'Talk Tester' end
			pcall(console.sendMessage, 'curse', console.consoleTabBar:getTab('NPCs'))
			g_game.getLocalPlayer, g_game.talkPrivate, g_game.getCharacterName = realPlayer, realTalk, realName
			say('Daniel Steelsoul', {
				'Lately I heard rumours about the {curse}.',
				'That it has spread to the Darama Desert and that the lions there could also be were-creatures.',
				'Many travellers have seen strange things at night, howling and shadows near the oasis.',
				'I fear it is only a matter of time until it reaches our {cities}.',
				'Do you want to get to the bottom of it?',
			})
		end,
		shot('daniel'),
		function()
			for i = 1, 6 do
				say('Daniel Steelsoul', { 'Line ' .. i .. ' of a long talk, so the history scrolls and its newest line stays at the bottom.' })
			end
		end,
		shot('scrolled'),
		-- a short window with two rows of buttons (G3's live run of 19:16: a side panel with about 120 pixels left): the
		-- portrait must not cover the newest lines
		function()
			signalcall(g_game.onNpcChatWindow, { npcIds = { 0x80000001 }, buttons = { { id = 7, text = 'yes' }, { id = 8, text = 'no' }, { id = 9, text = 'bye' }, { id = 4, text = 'deposit all' }, { id = 5, text = 'withdraw' }, { id = 6, text = 'balance' } } })
			local w = window()
			if w then
				w:setHeight(160)
			end
		end,
		function()
			local contents = window() and window():getChildById('contentsPanel')
			local portrait = contents and contents:getChildById('portrait')
			local history = contents and contents:getChildById('history')
			if portrait and history then
				log(string.format('short portrait visible=%s history=%dpx', tostring(portrait:isVisible()), history:getHeight()))
			end
		end,
		shot('short'),
		function()
			local w = window()
			if w then
				w:setHeight(334)
			end
		end,
		function()
			local contents = window() and window():getChildById('contentsPanel')
			local portrait = contents and contents:getChildById('portrait')
			local history = contents and contents:getChildById('history')
			if portrait and history then
				log(string.format('tall portrait visible=%s history=%dpx', tostring(portrait:isVisible()), history:getHeight()))
			end
		end,
		function()
			signalcall(g_game.onNpcChatWindowClose)
			g_map.getCreatureById = realGetCreature
			gameInterface.findContentPanelAvailable = realFind
		end,
	}
	local i = 0
	local function nextStep()
		i = i + 1
		if i > #steps then
			log('DONE')
			return
		end
		local ok, err = pcall(steps[i])
		if not ok then
			log('step ' .. i .. ' failed: ' .. tostring(err))
		end
		scheduleEvent(nextStep, 900)
	end
	nextStep()
end

function NpProbe.init()
	scheduleEvent(NpProbe.run, 5000)
end
