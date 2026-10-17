<?php
// An NPC's lines at the end of a talk (the farewell, the walk-away line) are never said when given as a table of lines
// (quest lane 2, P0-F, 2026-10-08; lesson L64). NpcHandler:unGreet says the farewell, then ends the talk
// (removeInteraction), and the end cancels the delayed lines of a table (eventDelayedSay; a single line goes through
// eventSay and is said). onWalkAway hands its line to npc:say as it is: a table is no line. A greeting given as a table
// is said (the talk goes on). Loads Canary's own npclib (server/data/npclib) in LuaJIT with stand-ins for the engine (no
// server) and records what the NPC says. The quest audit's pitfall-npc-table-end (tools/quest-audit) rests on this.
//   tools\php\php.exe deploy\tests\tools_npc_end_lines.php
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$luajit = "$R\\tools\\vcpkg\\packages\\luajit_x64-windows-static-release\\tools\\luajit\\luajit.exe";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};

$lib = str_replace('\\', '/', "$R/server/data/npclib");
$lua = <<<LUA
local pending, nextId = {}, 0
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	pending[nextId] = { fn = fn, args = { ... } }
	return nextId
end
function stopEvent(id)
	if id then
		pending[id] = nil
	end
end
logger = { error = function() end, warn = function() end, info = function() end, debug = function() end }
-- the engine's clock (the library reads it when it says a line: chat G, 2026-10-16)
function systemTime() return 0 end
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 4, 5
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
getFormattedWorldTime = function() return "12:00" end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }

local interacting, said = false, {}
local player = { uid = 100 }
function player:getId() return 100 end
function player:getName() return "Tester" end
function player:getLevel() return 100 end
function player:getSex() return PLAYERSEX_MALE end
Player = function() return player end
Npc = {}
local npc = setmetatable({ uid = 200 }, { __index = Npc })
function npc:getId() return 200 end
function npc:getName() return "Tester's NPC" end
function npc:getPosition() return {} end
function npc:isInteractingWithPlayer() return interacting end
function npc:removePlayerInteraction() interacting = false end
function npc:setPlayerInteraction() interacting = true end
function npc:turnToCreature() return true end
function npc:isMerchant() return false end
function npc:say(text) said[#said + 1] = type(text) == "string" and text or ("<" .. type(text) .. ">") end

dofile("$lib/npc.lua")
dofile("$lib/npc_system/keyword_handler.lua")
dofile("$lib/npc_system/npc_handler.lua")
NpcDialog.remove = NpcDialog.remove or function() end
NpcDialog.sendWindow = NpcDialog.sendWindow or function() end
-- npc.lua finds the NPC again by its id when a delayed line is due
setmetatable(Npc, { __call = function() return npc end })

-- what the NPC says once every timer still set has run
local function said_after(setup, act)
	pending, said = {}, {}
	local handler = NpcHandler:new(KeywordHandler:new())
	setup(handler)
	act(handler)
	for _, ev in pairs(pending) do
		ev.fn(unpack(ev.args))
	end
	return table.concat(said, " | ")
end
local function line(name, text)
	print(name .. "=" .. (text ~= "" and text or "(nothing)"))
end

interacting = false
line("GREET_TABLE", said_after(function(h) h:setMessage(MESSAGE_GREET, { "Welcome, |PLAYERNAME|." }) end, function(h) h:greet(npc, player, "hi") end))
interacting = true
line("FAREWELL_TEXT", said_after(function(h) h:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|.") end, function(h) h:unGreet(npc, player) end))
interacting = true
line("FAREWELL_TABLE", said_after(function(h) h:setMessage(MESSAGE_FAREWELL, { "Good bye, |PLAYERNAME|." }) end, function(h) h:unGreet(npc, player) end))
interacting = true
line("WALKAWAY_TEXT", said_after(function(h) h:setMessage(MESSAGE_WALKAWAY, "Well, bye then.") end, function(h) h:onWalkAway(npc, player) end))
interacting = true
line("WALKAWAY_TABLE", said_after(function(h) h:setMessage(MESSAGE_WALKAWAY, { "Well, bye then." }) end, function(h) h:onWalkAway(npc, player) end))
LUA;
$tmp = tempnam(sys_get_temp_dir(), 'nl') . '.lua';
file_put_contents($tmp, $lua);
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
$text = implode("\n", $out);
$check($code === 0, 'the npclib loads under LuaJIT with stand-ins' . ($code === 0 ? '' : ': ' . substr($text, 0, 400)));
$got = [];
foreach ($out as $l) {
	if (preg_match('/^([A-Z_]+)=(.*)$/', $l, $m)) {
		$got[$m[1]] = $m[2];
	}
}
$show = fn(string $k): string => $got[$k] ?? '(no answer)';
$check(($got['GREET_TABLE'] ?? '') === 'Welcome, Tester.', 'a greeting given as a table is said: ' . $show('GREET_TABLE'));
$check(($got['FAREWELL_TEXT'] ?? '') === 'Good bye, Tester.', 'a farewell given as text is said: ' . $show('FAREWELL_TEXT'));
$check(($got['FAREWELL_TABLE'] ?? '') === '(nothing)', 'a farewell given as a table is never said (the talk\'s end cancels its lines): ' . $show('FAREWELL_TABLE'));
$check(($got['WALKAWAY_TEXT'] ?? '') === 'Well, bye then.', 'a walk-away line given as text is said: ' . $show('WALKAWAY_TEXT'));
$check(($got['WALKAWAY_TABLE'] ?? '') !== 'Well, bye then.', 'a walk-away line given as a table is not said as its line: ' . $show('WALKAWAY_TABLE'));
echo $fail === 0 ? "tools_npc_end_lines: PASS\n" : "tools_npc_end_lines: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
