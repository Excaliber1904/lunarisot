<?php
// G2 (chat G, the owner's D113, 2026-10-16): OTServBR's NPC lines that put several of CipSoft's messages into one are
// split as CipSoft sends them (s2ward's transcripts, one CipSoft message a line; TibiaWiki's <NPC>/Transcripts), and a
// check keeps new ones out. Two halves:
//   1. the quest audit's pitfall-joined-parts (tools/quest-audit/checks.php, or the file given as the first argument):
//      its Lua reader (a `\z` line, escapes, comments) and the check on small NPC and library files: a joined line is
//      named with its line, a table of parts, a comment, a monster's voice and an N3 spec are not;
//   2. the real NPC files (server/data-otservbr-global/npc, or G2_NPCDIR) with the real NPC library in LuaJIT: a split
//      keyword answers in its parts, in order, in one moment (the first with the NPC's place, the others as CipSoft's
//      NPC_FROM: D113), every part but the last ending " ..." as CipSoft's do: Rotem Valos' "adventuring" (eleven of
//      CipSoft's messages were one), Albinius' "messengers", Aneus' "struck", Lunch's "job", Sharon's "information", the
//      Tired Tree's "fae", Flora's greeting (three); Scott's "rumour" says one of CipSoft's 19 rumours in its parts, and
//      his table holds the transcript's rumours word for word (deploy/n3/src/scott/Scott.txt).
//   tools\php\php.exe deploy\tests\g2_joined_parts.php [<checks.php>]            (in deploy/tests/tools-suite.ps1)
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

// ------------------------------------------------------------------ 1. the check
$checks = $argv[1] ?? "$R/tools/quest-audit/checks.php";
require $checks;
$check(function_exists('qaLuaLiterals') && function_exists('qaCheckJoinedParts'), 'checks.php has qaLuaLiterals and qaCheckJoinedParts (' . basename(dirname($checks)) . '/' . basename($checks) . ')');
if (function_exists('qaLuaLiterals') && function_exists('qaCheckJoinedParts')) {
	$src = "local a = \"One. ... Two.\" -- \"In a comment. ... Never.\"\n"
		. "local b = 'It''s' .. \"Line \\z\n\t\tgoes on. ... Next.\"\n"
		. "--[[ \"Long comment. ... Not read.\" ]]\n"
		. "local c = \"tab\\tand \\\"quote\\\"\"\n";
	$texts = array_map(fn($l) => $l[2], qaLuaLiterals($src));
	$check($texts === ['One. ... Two.', 'It', 's', 'Line goes on. ... Next.', "tab\tand \"quote\""], 'the reader: literals with their escapes, a `\\z` line joined, comments left out (' . json_encode($texts) . ')');
	$server = sys_get_temp_dir() . '/g2srv' . getmypid();
	$files = [
		'data-otservbr-global/npc/joined.lua' => "keywordHandler:addKeyword({ \"job\" }, StdModule.say, { npcHandler = npcHandler, text = \"I work here. ... Ask me about it.\" })\n"
			. "keywordHandler:addKeyword({ \"work\" }, StdModule.say, { npcHandler = npcHandler, text = { \"I work here. ...\", \"Ask me about it.\" } })\n"
			. "-- text = \"Commented. ... Out.\"\n"
			. "local long = \"First line \\z\n\t\t\tof it. ... Second sentence.\"\n",
		'data-otservbr-global/lib/quests/some_lines.lua' => "Some = { done = \"Well done! ... Take this.\" }\n",
		'data-otservbr-global/monster/some_boss.lua' => "monster.voices = { { text = \"I AM BACK! ... TREMBLE!\", yell = true } }\n",
	];
	foreach ($files as $p => $code) {
		@mkdir(dirname("$server/$p"), 0777, true);
		file_put_contents("$server/$p", $code);
	}
	$P = [];
	qaCheckJoinedParts(['server' => $server, 'root' => $R, 'loaded' => array_keys($files)], $P);
	$keys = array_map(fn($x) => $x['key'] . ' @ ' . preg_replace('/^(line \d+).*$/s', '$1', $x['detail']), array_values($P));
	sort($keys);
	$want = ['data-otservbr-global/lib/quests/some_lines.lua | Well done! ... Take this. @ line 1', 'data-otservbr-global/npc/joined.lua | First line of it. ... Second sentence. @ line 4', 'data-otservbr-global/npc/joined.lua | I work here. ... Ask me about it. @ line 1'];
	$check($keys === $want, 'the check: the joined lines of an NPC file and a library with their lines; a table of parts, a comment and a monster\'s voice are not named (' . json_encode($keys) . ')');
	foreach (array_reverse(array_keys($files)) as $p) {
		@unlink("$server/$p");
	}
}

// ------------------------------------------------------------------ 2. the real NPC files
$npcDir = str_replace('\\', '/', getenv('G2_NPCDIR') ?: "$R/server/data-otservbr-global/npc");
$lib = str_replace('\\', '/', "$R/server/data/npclib");
$dp = str_replace('\\', '/', "$R/server/data-otservbr-global");
$head = sprintf("local LIB, NPCDIR, DP = %s, %s, %s\n", json_encode($lib, JSON_UNESCAPED_SLASHES), json_encode($npcDir, JSON_UNESCAPED_SLASHES), json_encode($dp, JSON_UNESCAPED_SLASHES));
$lua = $head . <<<'LUA'
local now, pending, nextId = 0, {}, 0
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	pending[nextId] = { at = now + math.max(100, delay or 0), fn = fn, args = { ... }, n = select("#", ...) }
	return nextId
end
function stopEvent(id) if id then pending[id] = nil end end
local function advance(to)
	while true do
		local bestId, best
		for id, ev in pairs(pending) do
			if ev.at <= to and (not best or ev.at < best.at or (ev.at == best.at and id > bestId)) then
				bestId, best = id, ev
			end
		end
		if not best then break end
		pending[bestId] = nil
		now = best.at
		best.fn(unpack(best.args, 1, best.n))
	end
	now = to
end
function systemTime() return now end
logger = { error = function(...) print("LOGGER_ERROR " .. tostring(select(1, ...))) end, warn = function() end, info = function() end, debug = function() end }
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 12, 10
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
getFormattedWorldTime = function() return "12:00" end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }
SPEECHBUBBLE_SAILOR, SPEECHBUBBLE_BANKER, SPEECHBUBBLE_TRADE, SPEECHBUBBLE_QUEST, SPEECHBUBBLE_QUESTTRADER, SPEECHBUBBLE_NONE = 1, 2, 3, 4, 5, 0
table.contains = table.contains or function(list, value)
	for _, v in pairs(list) do if v == value then return true end end
	return false
end
configKeys = setmetatable({}, { __index = function(_, k) return k end })
configManager = { getBoolean = function() return false end, getNumber = function() return 0 end, getString = function() return "" end }
IsTravelFree = function() return false end

local said = {}
local players = {}
local function newPlayer(id, name)
	local p = { uid = id, storage = {} }
	function p:getId() return id end
	function p:getName() return name end
	function p:getLevel() return 100 end
	function p:getSex() return PLAYERSEX_MALE end
	function p:getPosition() return { x = 100, y = 100, z = 7 } end
	function p:getClient() return { version = 1511, os = 11 } end
	function p:getStorageValue(k) return self.storage[k] or -1 end
	function p:setStorageValue(k, v) self.storage[k] = v end
	function p:isPremium() return true end
	function p:getVocation() return { getId = function() return 4 end, getBaseId = function() return 4 end, getName = function() return "Knight" end } end
	players[id] = p
	return p
end
Player = function(x) if type(x) == "table" then return x end return players[x] end
NetworkMessage = function()
	local m = { s = {} }
	function m:addByte() end
	function m:addU16() end
	function m:addU32() end
	function m:addString(v) self.s[#self.s + 1] = v end
	function m:sendToPlayer(p) said[#said + 1] = { at = now, to = p:getId(), mode = 11, text = self.s[#self.s] } end
	return m
end
local npcs, npcByName, npcIds = {}, {}, 1000
Npc = {}
local function newNpc(name)
	npcIds = npcIds + 1
	local id = npcIds
	local n = setmetatable({ uid = id, interacting = {} }, { __index = Npc })
	function n:getId() return id end
	function n:getName() return name end
	function n:getPosition() return { x = 101, y = 100, z = 7 } end
	function n:isInteractingWithPlayer(p) return self.interacting[p:getId()] ~= nil end
	function n:removePlayerInteraction(p) self.interacting[p:getId()] = nil end
	function n:setPlayerInteraction(p, topic) self.interacting[p:getId()] = topic or 0 end
	function n:turnToCreature() return true end
	function n:isMerchant() return false end
	function n:closeShopWindow() end
	function n:isInTalkRange() return true end
	function n:getSpeechBubble() return 0 end
	function n:say(text, kind, ghost, target)
		local who = type(target) == "table" and target:getId() or (type(target) == "number" and players[target] and target) or nil
		if type(text) == "string" and text ~= "" then
			said[#said + 1] = { at = now, to = who, mode = kind or 10, text = text }
		end
		return true
	end
	npcs[id], npcByName[name] = n, n
	return n
end
setmetatable(Npc, { __call = function(_, x)
	if type(x) == "table" then return x end
	return type(x) == "string" and npcByName[x] or npcs[x]
end })
Game = { createNpcType = function(name) return { name = name, register = function() end } end }

dofile(DP .. "/lib/core/storages.lua")
dofile(LIB .. "/npc.lua")
dofile(LIB .. "/npc_system/keyword_handler.lua")
dofile(LIB .. "/npc_system/npc_handler.lua")
dofile(LIB .. "/npc_system/modules.lua")
dofile(LIB .. "/npc_system/custom_modules.lua")

local loaded = {}
local function loadNpc(file, name)
	if loaded[file] then return loaded[file][1], loaded[file][2] end
	local caught
	local realCreate = Game.createNpcType
	Game.createNpcType = function(n) caught = realCreate(n) return caught end
	dofile(NPCDIR .. "/" .. file)
	Game.createNpcType = realCreate
	loaded[file] = { newNpc(name), caught }
	return loaded[file][1], loaded[file][2]
end
local nextPlayer = 300
local function out(name, value) print(name .. "=" .. tostring(value)) end
-- the parts the player got from the word on: "<count>#<modes>#<times>#<texts joined by |>"
local function ask(file, name, words)
	local ok, result = pcall(function()
		local n, t = loadNpc(file, name)
		nextPlayer = nextPlayer + 1
		local p = newPlayer(nextPlayer, "Bot " .. nextPlayer)
		local from, start
		for i, w in ipairs(words) do
			if i == #words then from, start = #said, now end
			t.onSay(n, p, i == 1 and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN, w)
			advance(now + 3000)
		end
		local modes, times, texts = {}, {}, {}
		for i = from + 1, #said do
			local s = said[i]
			if s.to == p:getId() then
				modes[#modes + 1] = tostring(s.mode)
				times[#times + 1] = tostring(s.at - start)
				texts[#texts + 1] = s.text
			end
		end
		return #texts .. "#" .. table.concat(modes, ",") .. "#" .. table.concat(times, ",") .. "#" .. table.concat(texts, "|")
	end)
	return ok and result or ("ERROR " .. tostring(result):gsub("\n", " "))
end
out("ROTEM", ask("rotem_valos.lua", "Rotem Valos", { "hi", "adventuring" }))
out("ALBINIUS", ask("albinius.lua", "Albinius", { "hi", "messengers" }))
out("ANEUS", ask("aneus.lua", "Aneus", { "hi", "struck" }))
out("LUNCH", ask("lunch.lua", "Lunch", { "hi", "job" }))
out("SHARON", ask("sharon.lua", "Sharon", { "hi", "information" }))
out("TREE", ask("tired_tree.lua", "Tired Tree", { "hi", "fae" }))
out("FLORA", ask("flora.lua", "Flora", { "hi" }))
math.randomseed(7)
for i = 1, 6 do
	out("SCOTT" .. i, ask("scott.lua", "Scott", { "hi", "rumour" }))
end
LUA;
$tmp = tempnam(sys_get_temp_dir(), 'g2j');
file_put_contents("$tmp.lua", $lua);
exec('"' . $luajit . '" "' . $tmp . '.lua" 2>&1', $out, $code);
@unlink("$tmp.lua");
@unlink($tmp);
$check($code === 0, 'the real NPC files load under LuaJIT with the real library' . ($code === 0 ? '' : ': ' . substr(implode("\n", $out), 0, 600)));
$got = [];
foreach ($out as $l) {
	if (preg_match('/^([A-Z0-9_]+)=(.*)$/', $l, $m)) {
		$got[$m[1]] = $m[2];
	}
}
// an answer: its parts at once, the first by Npc.say (10) and the others as NPC_FROM (11), each but the last ending " ..."
$answer = function (string $key, int $parts, string $first, string $last) use ($got, $check): void {
	$row = $got[$key] ?? '(none)';
	$f = explode('#', $row, 4);
	$texts = isset($f[3]) ? explode('|', $f[3]) : [];
	$ok = (int)$f[0] === $parts && ($f[1] ?? '') === implode(',', array_merge(['10'], array_fill(0, max(0, $parts - 1), '11')))
		&& count(array_unique(explode(',', $f[2] ?? 'x'))) === 1 && str_starts_with($texts[0] ?? '', $first) && str_ends_with(end($texts) ?: '', $last);
	for ($i = 0; $i < count($texts) - 1; $i++) {
		$ok = $ok && str_ends_with($texts[$i], ' ...');
	}
	$check($ok, "$key: $parts parts in one moment, in order, each but the last ending \" ...\" (" . ($f[0] ?? '?') . ' parts, modes ' . ($f[1] ?? '?') . ', starts "' . substr($texts[0] ?? '', 0, 40) . '")');
};
$answer('ROTEM', 11, 'Much of your adventuring life', 'prepared to see more of the world!');
$answer('ALBINIUS', 2, 'We were created to communicate', '');
$answer('ANEUS', 2, 'The soldiers of the Red Legion', 'walked back to the castle.');
$answer('LUNCH', 2, 'I am many, many things.', '');
$answer('SHARON', 2, 'I can tell you about the requirements', '');
$answer('TREE', 2, 'Some call us nature spirits', '');
$answer('FLORA', 3, 'Greetings, Bot ', 'face the {Glooth Fairy}.');
// Scott: the transcript's rumours, and his table holds them word for word
$transcript = (string)@file_get_contents("$R/deploy/n3/src/scott/Scott.txt");
$rumours = [];
$lines = preg_split('/\r?\n/', $transcript);
for ($i = 0; $i < count($lines); $i++) {
	if (!preg_match('/^Player: rumou?r\s*$/', rtrim($lines[$i]))) continue;
	$parts = [];
	for ($j = $i + 1; $j < count($lines) && !str_starts_with($lines[$j], 'Player:'); $j++) {
		if (preg_match('/^Scott: (.*?)\s*$/', $lines[$j], $m)) $parts[] = $m[1];
	}
	if ($parts) $rumours[] = implode('|', $parts);
}
$check(count($rumours) === 19, 'the transcript has 19 rumours (deploy/n3/src/scott/Scott.txt: ' . count($rumours) . ')');
$scottOk = true;
$seen = [];
for ($i = 1; $i <= 6; $i++) {
	$f = explode('#', $got["SCOTT$i"] ?? '', 4);
	$text = $f[3] ?? '';
	$scottOk = $scottOk && in_array($text, $rumours, true) && ($f[1] ?? '') === implode(',', array_merge(['10'], array_fill(0, max(0, (int)$f[0] - 1), '11')));
	$seen[$text] = true;
}
$check($scottOk && count($seen) > 1, 'Scott\'s "rumour": one of CipSoft\'s rumours a time, word for word, in its parts (six asks, ' . count($seen) . ' different)');
$scottSrc = (string)@file_get_contents("$npcDir/scott.lua");
$inFile = 0;
foreach ($rumours as $r) {
	$lit = '{ ' . implode(', ', array_map(fn($s) => '"' . strtr($s, ['\\' => '\\\\', '"' => '\\"']) . '"', explode('|', $r))) . ' }';
	$inFile += str_contains($scottSrc, $lit) ? 1 : 0;
}
$check($inFile === 19, 'scott.lua holds the 19 rumours as the transcript has them (' . $inFile . ' found)');
echo $fail === 0 ? "g2_joined_parts: PASS\n" : "g2_joined_parts: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
