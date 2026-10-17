-- How the Lunaris Client shows an NPC's answer (chat G, part G3, 2026-10-16; the owner's D113): the NPC talk block of a
-- built client's modules/game_console/console.lua (deploy/ltc/fixes/talk-npc-window.diff), taken from the file as it is
-- and run here with LuaJIT, with stand-ins for the client and a clock of its own. Since D113 the server sends every part
-- of an answer in one moment (the first as NpcFromStartBlock with the NPC's square, the others as NpcFrom). Checks:
--   - no reveal (as in Tibia): every part in the console at once; over the NPC's head the first at once and each next
--     one 1 s + 3 s + 4 s per 256 letters after the one before (CipSoft's client, OpenTibia-Unity's MessageBlock), while
--     the player stays within 3 squares; out of reach the head shows no more; the NPC's next answer, or another NPC's,
--     ends the last one's queue; a part of no answer begun goes to the console only;
--   - the reveal (2 s, 3 s, by length): the console, the dialog window's listener and the head get each part at the same
--     moment, at that pace; the player's line or the talk's end shows the rest at once, in order; out of reach: the rest
--     at once; an event message held for the reveal shows right after the last part, and at once when nothing is held;
--   - no text is ever lost or doubled; a listener that fails stops nothing; "Show speech" off draws no head.
-- Run by deploy/ltc/build-ltc.ps1 (step 4e, on every build):
--   luajit npc_talk_pacing_test.lua <client folder>\modules\game_console\console.lua
-- Prints "PASS ..." or "FAIL ..." per check and "DONE <passed> passed, <failed> failed"; exit code 1 on a failure.
local path = arg[1] or ''
local file = io.open(path, 'rb')
if not file then
	print('FAIL no console.lua at ' .. path)
	os.exit(1)
end
local text = file:read('*a'):gsub('\r\n', '\n')
file:close()
local source = text:match('\n(%-%- Lunaris Client %(talk%-npc%-window%.diff, chat G.-)\nfunction sendMessage%(')
if not source then
	print('FAIL this client has no NPC talk block (talk-npc-window.diff): every part of an answer is drawn as it comes')
	print('DONE 0 passed, 1 failed')
	os.exit(1)
end

local passed, failed = 0, 0
local function check(ok, what)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
	end
	print((ok and 'PASS ' or 'FAIL ') .. what)
	return ok
end

-- ---------------------------------------------------------------- the stand-ins
local now = 0
local events, nextEvent = {}, 0
function scheduleEvent(fn, delay)
	nextEvent = nextEvent + 1
	events[nextEvent] = { at = now + math.max(0, delay or 0), fn = fn }
	return nextEvent
end
function removeEvent(id)
	if id then
		events[id] = nil
	end
end
local function advance(to)
	while true do
		local bestId, best
		for id, ev in pairs(events) do
			if ev.at <= to and (not best or ev.at < best.at or (ev.at == best.at and id < bestId)) then
				bestId, best = id, ev
			end
		end
		if not best then
			break
		end
		events[bestId] = nil
		now = best.at
		best.fn()
	end
	now = to
end

MessageModes = { NpcFromStartBlock = 51, NpcFrom = 10, NpcTo = 11, Game = 18 }
SpeakTypesSettings = {
	none = {},
	privatePlayerToNpc = { color = '#9F9DFD', private = true, npcChat = true },
	privateNpcToPlayer = { color = '#5FF7F7', private = true, npcChat = true },
}
SpeakTypes = {
	[MessageModes.NpcTo] = SpeakTypesSettings.privatePlayerToNpc,
	[MessageModes.NpcFrom] = SpeakTypesSettings.privateNpcToPlayer,
	[MessageModes.NpcFromStartBlock] = SpeakTypesSettings.privateNpcToPlayer,
}
local console, heads, errors, heard = {}, {}, {}, {}
function addPrivateText(text, speaktype, name)
	console[#console + 1] = { at = now, text = text }
end
function applyMessagePrefixies(name, level, message)
	return name .. ': ' .. message
end
function perror(text)
	errors[#errors + 1] = text
end
local opts = { npcRevealPace = 0 }
modules = { client_options = { getOption = function(key) return opts[key] end } }
local playerPos = { x = 100, y = 100, z = 7 }
local world = {}
local function npcAt(name, x, y, z)
	world[name] = { name = name, pos = { x = x, y = y, z = z } }
end
g_game = { getLocalPlayer = function() return { getPosition = function() return playerPos end } end }
g_map = {
	getSpectatorsInRange = function(pos, multiFloor, rx, ry)
		local list = {}
		for _, c in pairs(world) do
			if c.pos.z == pos.z and math.abs(c.pos.x - pos.x) <= rx and math.abs(c.pos.y - pos.y) <= ry then
				list[#list + 1] = {
					isNpc = function() return true end,
					getName = function() return c.name end,
					getPosition = function() return c.pos end,
				}
			end
		end
		return list
	end,
	addStaticText = function(staticText, pos)
		heads[#heads + 1] = { at = now, name = staticText.name, mode = staticText.mode, text = staticText.text, pos = pos }
	end,
}
local drawing = true
g_app = { isDrawingTexts = function() return drawing end }
g_clock = { millis = function() return now end }
StaticText = {
	create = function()
		return {
			setColor = function() end,
			addMessage = function(self, name, mode, message)
				self.name, self.mode, self.text = name, mode, message
			end,
		}
	end,
	getTextColors = function() end,
}

local chunk, err = loadstring(source, 'npc talk block')
if not chunk then
	print('FAIL the NPC talk block does not load: ' .. tostring(err))
	print('DONE 0 passed, 1 failed')
	os.exit(1)
end
chunk()

-- ---------------------------------------------------------------- helpers
local function partTime(t)
	return 4000 + math.floor(4000 * #t / 256)
end
local DANIEL = 'Daniel Steelsoul'
-- Daniel Steelsoul's five-part question to "curse" (the real file's lengths matter for the pace)
local PARTS = {
	'Lately I heard rumours about the {curse}.',
	'That it has spread to the Darama Desert and that the lions there could also be were-creatures.',
	'Many travellers have seen strange things at night, howling and shadows near the oasis.',
	'I fear it is only a matter of time until it reaches our {cities}.',
	'Do you want to get to the bottom of it?',
}
local function reset()
	console, heads, errors, heard = {}, {}, {}, {}
	events = {}
	now = 0
	world = {}
	playerPos = { x = 100, y = 100, z = 7 }
	drawing = true
	npcAt(DANIEL, 101, 100, 7)
	showNpcRevealRest()
	-- a fresh block: another NPC's answer far away ends whatever is left, then its own queue empties
	console, heads = {}, {}
end
local function answer(speaker, parts, pos)
	npcTalkLine(speaker, 0, MessageModes.NpcFromStartBlock, parts[1], pos)
	for i = 2, #parts do
		npcTalkLine(speaker, 0, MessageModes.NpcFrom, parts[i], nil)
	end
end
local function times(list, from)
	local out = {}
	for _, e in ipairs(list) do
		if e.at >= (from or 0) then
			out[#out + 1] = tostring(e.at)
		end
	end
	return table.concat(out, ',')
end
local function texts(list)
	local out = {}
	for _, e in ipairs(list) do
		out[#out + 1] = e.text
	end
	return table.concat(out, '|')
end
local function want(parts, prefix)
	local out = {}
	for _, p in ipairs(parts) do
		out[#out + 1] = (prefix or '') .. p
	end
	return table.concat(out, '|')
end
local listener = function(name, mode, text)
	heard[#heard + 1] = { at = now, name = name, mode = mode, text = text }
end
addNpcLineListener(listener)

-- ---------------------------------------------------------------- no reveal (as in Tibia)
reset()
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
check(times(console) == '1000,1000,1000,1000,1000' and texts(console) == want(PARTS, DANIEL .. ': '),
	'no reveal: every part in the console at once, in order (' .. times(console) .. ')')
check(#heard == 5 and times(heard) == '1000,1000,1000,1000,1000', 'no reveal: the dialog window hears every part at once')
check(not isNpcRevealPending(), 'no reveal: nothing held')
local waiting = 0
for _ in pairs(events) do
	waiting = waiting + 1
end
check(waiting == 1, 'no reveal: one timer waits for the next part over the head, whatever the number of parts (' .. waiting .. ')')
local t = 1000
local expect = { tostring(t) }
for i = 1, 4 do
	t = t + partTime(PARTS[i])
	expect[#expect + 1] = tostring(t)
end
advance(60000)
check(times(heads) == table.concat(expect, ','), 'no reveal: over the head one part after another at CipSoft\'s pace (' .. times(heads) .. ', wanted ' .. table.concat(expect, ',') .. ')')
check(texts(heads) == want(PARTS) and heads[1].mode == MessageModes.NpcFromStartBlock and heads[5].mode == MessageModes.NpcFromStartBlock,
	'no reveal: the five texts over the head in order, each with the first part\'s mode (one text above him)')
check(heads[3] and heads[3].pos and heads[3].pos.x == 101, 'no reveal: a later part over the NPC where he stands')
local held = 0
check(holdUntilNpcRevealed(function() held = held + 1 end) == false and held == 0, 'no reveal: an event message is not held')

-- out of reach: the head stops, the console has everything
reset()
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
advance(1000 + partTime(PARTS[1]))
playerPos = { x = 110, y = 100, z = 7 }
advance(60000)
check(#heads == 2 and #console == 5, 'no reveal, the player walks off after the second part: no more over the head, the console has all five (' .. #heads .. ' heads)')

-- the NPC's next answer ends the last one's queue
reset()
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
advance(2000)
now = 2000
answer(DANIEL, { 'Farewell, {traveller}.' }, { x = 101, y = 100, z = 7 })
advance(60000)
check(#heads == 2 and heads[2].text == 'Farewell, {traveller}.' and heads[2].at == 2000 and #console == 6,
	'no reveal: his next answer shows at once and ends the last one\'s queue (' .. texts(heads) .. ')')

-- another NPC's answer
reset()
npcAt('Milos', 99, 100, 7)
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
now = 1500
answer('Milos', { 'Hello there.' }, { x = 99, y = 100, z = 7 })
advance(60000)
check(#heads == 2 and heads[2].name == 'Milos' and #console == 6, 'no reveal: another NPC\'s answer ends the first one\'s queue')

-- a part of no answer begun (its first part was not for us), and the fallback square
reset()
now = 1000
npcTalkLine('Nobody', 0, MessageModes.NpcFrom, 'A lost part.', nil)
check(#console == 1 and #heads == 0 and console[1].text == 'Nobody: A lost part.', 'a part of no answer begun: the console only')
reset()
world = {}
now = 1000
answer('Unseen', { 'One.', 'Two.' }, { x = 102, y = 102, z = 7 })
advance(60000)
check(#heads == 2, 'an NPC this client does not know by name: drawn at the square it spoke from, within 4 squares')
reset()
world = {}
now = 1000
answer('Unseen', { 'One.', 'Two.' }, { x = 105, y = 100, z = 7 })
advance(60000)
check(#heads == 1 and heads[1].text == 'One.' and #console == 2, '... 5 squares away: the first part over its head (where it was said), no more; the console has both')
reset()
npcAt(DANIEL, 104, 100, 7)
now = 1000
answer(DANIEL, PARTS, { x = 104, y = 100, z = 7 })
advance(60000)
check(#heads == 5, 'the NPC 4 squares away (Canary answers within 4): all five over his head')
reset()
drawing = false
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
advance(60000)
check(#heads == 0 and #console == 5, '"Show speech" off: nothing over a head, the console has all five')

-- ---------------------------------------------------------------- the reveal
for _, pace in ipairs({ 2, 3, 1 }) do
	reset()
	opts.npcRevealPace = pace
	now = 1000
	answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
	check(#console == 1 and isNpcRevealPending(), 'reveal ' .. pace .. ': the first part at once, the rest held')
	held = 0
	local order = {}
	check(holdUntilNpcRevealed(function()
		held = held + 1
		order[#order + 1] = #console
	end) == true, 'reveal ' .. pace .. ': an event message is held')
	advance(60000)
	local at, wantTimes = 1000, { '1000' }
	for i = 1, 4 do
		at = at + (pace == 1 and partTime(PARTS[i]) or pace * 1000)
		wantTimes[#wantTimes + 1] = tostring(at)
	end
	local w = table.concat(wantTimes, ',')
	check(times(console) == w and texts(console) == want(PARTS, DANIEL .. ': '), 'reveal ' .. pace .. ': the console part by part (' .. times(console) .. ', wanted ' .. w .. ')')
	check(times(heads) == w, 'reveal ' .. pace .. ': the head at the same moments (' .. times(heads) .. ')')
	check(times(heard) == w, 'reveal ' .. pace .. ': the dialog window at the same moments (' .. times(heard) .. ')')
	check(held == 1 and order[1] == 5, 'reveal ' .. pace .. ': the held message right after the last part')
	check(not isNpcRevealPending(), 'reveal ' .. pace .. ': nothing held at the end')
end

-- the player's line (or the talk's end): the rest at once
reset()
opts.npcRevealPace = 2
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
held = 0
holdUntilNpcRevealed(function() held = held + 1 end)
advance(3500)
check(#console == 2, 'reveal 2: two parts by 3.5 s')
showNpcRevealRest()
check(#console == 5 and times(console) == '1000,3000,3500,3500,3500' and texts(console) == want(PARTS, DANIEL .. ': '),
	'reveal 2, the player speaks: the rest at once, in order (' .. times(console) .. ')')
check(held == 1 and #heard == 5, 'reveal 2, the player speaks: the held message and the window\'s lines too')
advance(60000)
check(#heads == 2 and #console == 5, 'reveal 2, the player speaks: nothing more over the head, nothing twice in the console')

-- out of reach while revealing: the rest at once
reset()
opts.npcRevealPace = 2
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
advance(3500)
playerPos = { x = 120, y = 100, z = 7 }
advance(5000)
check(#console == 5 and times(console) == '1000,3000,5000,5000,5000', 'reveal 2, the player walks off: the rest at once when the next part is due (' .. times(console) .. ')')

-- a new answer during a reveal: the old rest first, then the new one
reset()
opts.npcRevealPace = 3
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
now = 2000
answer(DANIEL, { 'Bye then.' }, { x = 101, y = 100, z = 7 })
check(#console == 6 and console[6].text == DANIEL .. ': Bye then.' and texts(console):find(PARTS[5], 1, true) ~= nil,
	'reveal 3, his next answer: the old rest, then the new answer, nothing lost')

-- the reveal switched on in the middle of an answer the console has whole already: nothing written twice (G3's review)
reset()
opts.npcRevealPace = 0
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
advance(2000)
opts.npcRevealPace = 2
advance(60000)
check(#console == 5 and #heard == 5 and #heads == 5 and not isNpcRevealPending(), 'the reveal switched on mid-answer: the console and the window keep their five, the head goes on (' .. #console .. ', ' .. #heard .. ', ' .. #heads .. ')')
opts.npcRevealPace = 0

-- a listener that fails stops nothing
reset()
opts.npcRevealPace = 0
local bad = function() error('broken window') end
addNpcLineListener(bad)
now = 1000
answer(DANIEL, PARTS, { x = 101, y = 100, z = 7 })
removeNpcLineListener(bad)
check(#console == 5 and #heard == 5 and #errors == 5, 'a listener that fails: the console and the other listeners still get every part')

print(string.format('DONE %d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
