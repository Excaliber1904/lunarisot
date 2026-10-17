-- LunarisOT (chat G, part G3; the owner's D113 and answers of 2026-10-16, "Window and reveal"): CipSoft's NPC dialog
-- window in the Lunaris Client on our 15.11. CipSoft's client has it since 15.12, and its Yes, No and Bye buttons since
-- 15.13 (TibiaWiki, Updates/15.12 and Updates/15.13). The server sends its packet 0x1C (the NPCs in the talk, then the
-- last one's buttons) only to a client that said "window:1" with extended opcode 104 at its login
-- (modules/scripts/npc/npc_dialog.lua, scripts/creaturescripts/player/lunaris_npc_dialog.lua): CipSoft's client and the
-- Lunaris builds before this window never get it.
-- - A greeting opens it in a side panel, "HH:MM Talking to <NPC>" on top; another NPC greeted adds its own such line.
--   The talk's end (bye, walking away: 0x1C with no NPC) closes it and empties it; its close button hides it until the
--   next greeting.
-- - The talk: every NPC line and every line the player says to the NPCs, as the console shows them (game_console's
--   addNpcLineListener, so Options > Console > Reveal NPC Answers paces both alike), "HH:MM Name: text"; the NPC's words
--   in blue, a click says the word.
-- - The NPC's buttons with CipSoft's pictures (OTClient's game_npctrade art); a click says the button's word.
-- - Typing stays in the console's NPCs tab, as on 15.11 (CipSoft's window has a line of its own: OTClient's side panels
--   take no keyboard, and making them take it lost the game's typing in seven ways, G3's review).
-- - Options > Console > NPC Dialog Window (on) switches it off. A trade keeps its own window (the owner chose today's
--   trade window; game_npctrade no longer opens it at a greeting).
local WINDOW_OPCODE = 104
-- a button's picture in the strip (game_npctrade's icons-npcdialog), by the button id the server sends (game_npctrade's
-- IconSpriteIndex)
local ICON_INDEX = { [0] = 1, [1] = 2, [2] = 3, [3] = 0, [4] = 5, [5] = 6, [6] = 4, [7] = 7, [8] = 8, [9] = 9 }
local HEADER_COLOR = '#f0f0f0'
local NPC_COLOR = '#5ff7f7'
local PLAYER_COLOR = '#9f9dfd'
local KEYWORD_COLOR = '#1f9ffe'
local MAX_LINES = 200

local window, history, buttonsPanel, portrait, outfit, title
local talkNpcId -- the NPC whose buttons show (the last in the server's list), nil while closed
local talkNames = {} -- the names of the NPCs in the talk: their lines go into the window
-- the rows of the talk that must show below the portrait for it to show
local PORTRAIT_ROWS = 3
local ROW_HEIGHT = 14

local function enabled()
    local options = modules.client_options
    return not options or options.getOption('showNpcDialogWindow') ~= false
end

function isShown()
    return window ~= nil and talkNpcId ~= nil and window:isVisible()
end

local function titleCase(text)
    return (text:gsub("(%a)([%w']*)", function(first, rest)
        return first:upper() .. rest
    end))
end

-- a word said to the NPCs as the console's NPCs tab says it (the console's own keyword click does the same)
local function say(text)
    local console = modules.game_console
    if not g_game.isOnline() or not console or not console.consoleTabBar or type(text) ~= 'string' or text == '' then
        return
    end
    local tab = console.consoleTabBar:getTab('NPCs')
    if not tab then
        tab = console.addTab('NPCs', false)
        tab.npcChat = true
    end
    console.sendMessage(text, tab)
end

-- A line's words in lines no wider than the talk's box. OTClient's own wrap let words run past the edge, out of sight
-- ("lions" in Daniel Steelsoul's question, the probe of 2026-10-16; memory otclient-ltc, the label wrap), so each line is
-- wrapped here: its words measured as the line draws them (a keyword without its braces), never broken inside a
-- keyword's braces (as client_bottommenu's wrapWords).
local FONT = 'verdana-11px-antialised'
local INDENT = '   '
local measureLabel
local function textWidth(text)
    if not measureLabel or measureLabel:isDestroyed() then
        measureLabel = g_ui.createWidget('Label', rootWidget)
        measureLabel:setTextAutoResize(true)
        measureLabel:setFont(FONT)
        measureLabel:hide()
    end
    measureLabel:setText(text)
    return measureLabel:getWidth()
end

local function shownText(text)
    return (text:gsub('{([^}]*)}', function(content)
        return ((content:match('([^,]+)') or content):match('^%s*(.-)%s*$'))
    end))
end

local function wrapLine(text, width)
    local words, word, depth = {}, {}, 0
    for ch in text:gmatch('.') do
        if ch == '{' then
            depth = depth + 1
        elseif ch == '}' and depth > 0 then
            depth = depth - 1
        end
        if ch == ' ' and depth == 0 then
            if #word > 0 then
                words[#words + 1] = table.concat(word)
                word = {}
            end
        else
            word[#word + 1] = ch
        end
    end
    if #word > 0 then
        words[#words + 1] = table.concat(word)
    end
    -- (CipSoft's window sets a line's further rows in a little, under its first: TibiaWiki's picture of 15.12)
    local lines, line = {}, nil
    for _, w in ipairs(words) do
        if line and textWidth(shownText(line .. ' ' .. w)) <= width then
            line = line .. ' ' .. w
        else
            lines[#lines + 1] = line
            line = (line and INDENT or '') .. w
        end
    end
    lines[#lines + 1] = line
    return table.concat(lines, '\n')
end

local function addLine(text, color, keywords)
    local line = g_ui.createWidget('NpcDialogLine', history)
    -- (a window not laid out yet has no width: the side panel's, less the frame, the box's padding and its scrollbar)
    local width = history:getPaddingRect().width - 2
    if width < 100 then
        width = window:getWidth() - 31
    end
    text = wrapLine(text, width)
    local console = modules.game_console
    if keywords and console and console.getHighlightedText then
        line:setColoredText(console.getHighlightedText(text, color, KEYWORD_COLOR))
        line:setEventListener(EVENT_TEXT_CLICK)
        connect(line, {
            onTextClick = function(_, word)
                say(word)
            end
        })
    else
        line:setText(text)
    end
    line:setColor(color)
    while history:getChildCount() > MAX_LINES do
        local first = history:getFirstChild()
        if not first then
            break
        end
        first:destroy()
    end
    return line
end

-- CipSoft's portrait sits over the talk's top left corner, over the older lines. A short window (a side panel with
-- little room left, or two rows of buttons: G3's live test, 2026-10-16) put it over the newest ones: it shows only while
-- the talk has room for three rows below it
local function fitPortrait()
    if not portrait or not history then
        return
    end
    local room = history:getHeight() - history:getPaddingBottom() - portrait:getHeight()
    portrait:setVisible(room >= PORTRAIT_ROWS * ROW_HEIGHT)
end

local function addHeader(name)
    addLine(os.date('%H:%M') .. ' Talking to ' .. name, HEADER_COLOR, false)
end

-- game_console: a line the console shows (an NPC's, or the player's to the NPCs)
local function onNpcLine(name, mode, text)
    if not isShown() then
        return
    end
    local stamp = os.date('%H:%M') .. ' '
    if mode == MessageModes.NpcTo then
        addLine(stamp .. name .. ': ' .. text, PLAYER_COLOR, false)
    elseif talkNames[name] then
        addLine(stamp .. name .. ': ' .. text, NPC_COLOR, true)
    end
end

local function listen()
    local console = modules.game_console
    if console and console.addNpcLineListener then
        console.addNpcLineListener(onNpcLine)
    end
end

local function setButtons(buttons)
    buttonsPanel:destroyChildren()
    for _, button in ipairs(type(buttons) == 'table' and buttons or {}) do
        local word = type(button.text) == 'string' and button.text or ''
        if word ~= '' then
            local widget = g_ui.createWidget('NpcDialogButton', buttonsPanel)
            widget:setId('button' .. buttonsPanel:getChildCount())
            widget:setIconClip({ x = (ICON_INDEX[button.id] or 0) * 32, y = 0, width = 32, height = 32 })
            widget:setTooltip(titleCase(word))
            widget.word = word
            widget.onClick = function()
                say(word)
            end
        end
    end
    buttonsPanel:setVisible(buttonsPanel:getChildCount() > 0)
end

local function clearTalk()
    talkNpcId = nil
    talkNames = {}
    if history then
        history:destroyChildren()
    end
    if buttonsPanel then
        buttonsPanel:destroyChildren()
    end
end

function hide()
    clearTalk()
    if window then
        window:close(true)
    end
end

local function onNpcChatWindow(data)
    if not enabled() or not window or type(data) ~= 'table' or type(data.npcIds) ~= 'table' or #data.npcIds == 0 then
        return
    end
    local npcId = data.npcIds[#data.npcIds]
    local creature = g_map.getCreatureById(npcId)
    if not creature then
        return
    end
    local name = creature:getName()
    local opening = not isShown()
    if opening then
        clearTalk()
        if not window:getParent() then
            local panel = modules.game_interface.findContentPanelAvailable(window, window:getMinimumHeight())
            if not panel then
                return
            end
            panel:addChild(window)
        end
    end
    -- the NPCs in the talk: the window takes their lines
    for _, id in ipairs(data.npcIds) do
        local npc = g_map.getCreatureById(id)
        if npc then
            talkNames[npc:getName()] = true
        end
    end
    if npcId ~= talkNpcId then
        talkNpcId = npcId
        title:setText(name)
        outfit:setOutfit(creature:getOutfit())
        addHeader(name)
    end
    setButtons(data.buttons)
    if opening then
        window:open(true)
        window:raise()
    end
    fitPortrait()
end

local function onNpcChatWindowClose()
    -- the talk's end shows a revealed answer's rest in the console at once (the farewell itself comes after it)
    local console = modules.game_console
    if console and console.showNpcRevealRest then
        console.showNpcRevealRest()
    end
    hide()
end

local function onGameStart()
    window:setupOnStart()
    hide()
    -- (again at each game: a console reloaded since drops its listeners)
    listen()
    local protocol = g_game.getProtocolGame()
    if protocol then
        protocol:sendExtendedOpcode(WINDOW_OPCODE, 'window:1')
    end
end

local function onGameEnd()
    hide()
end

-- the close button: hidden until the next greeting, the talk goes on in the console
function onWindowClose()
    talkNpcId = nil
    talkNames = {}
end

function init()
    window = g_ui.loadUI('npc_dialog')
    window:setup()
    -- CipSoft's window has a close button only: the minimize button stays (as every side window), the rest go
    for _, id in ipairs({ 'toggleFilterButton', 'contextMenuButton', 'newWindowButton', 'lockButton' }) do
        local button = window:getChildById(id)
        if button then
            button:setVisible(false)
            button:setWidth(0)
        end
    end
    window:setContentMinimumHeight(120)
    -- (the talk scrolls in its own box: the side window's scrollbar, which this OTClient always shows, goes; maximize
    -- shows it again)
    local windowScrollBar = window:getChildById('miniwindowScrollBar')
    windowScrollBar:hide()
    window.onMaximize = function()
        windowScrollBar:hide()
    end
    title = window:getChildById('miniwindowTitle')
    local contents = window:getChildById('contentsPanel')
    history = contents:getChildById('history')
    buttonsPanel = contents:getChildById('buttons')
    portrait = contents:getChildById('portrait')
    outfit = portrait:getChildById('outfit')
    connect(history, {
        onGeometryChange = fitPortrait
    })
    window:close(true)
    connect(g_game, {
        onGameStart = onGameStart,
        onGameEnd = onGameEnd,
        onNpcChatWindow = onNpcChatWindow,
        onNpcChatWindowClose = onNpcChatWindowClose
    })
    listen()
    if g_game.isOnline() then
        onGameStart()
    end
end

function terminate()
    disconnect(g_game, {
        onGameStart = onGameStart,
        onGameEnd = onGameEnd,
        onNpcChatWindow = onNpcChatWindow,
        onNpcChatWindowClose = onNpcChatWindowClose
    })
    local console = modules.game_console
    if console and console.removeNpcLineListener then
        console.removeNpcLineListener(onNpcLine)
    end
    if window then
        window:destroy()
        window = nil
    end
    if measureLabel and not measureLabel:isDestroyed() then
        measureLabel:destroy()
    end
    measureLabel = nil
end
