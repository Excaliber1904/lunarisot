<?php
// G3 (chat G, 2026-10-16; the owner's D113): who gets the NPC dialogue window's packet 0x1C. Loads
// modules/scripts/npc/npc_dialog.lua and scripts/creaturescripts/player/lunaris_npc_dialog.lua (from server/data, or the
// folder in G3_DATA) in LuaJIT with stand-ins for the engine (Player, NetworkMessage, CreatureEvent, logger). Checks:
//   - CipSoft's 15.11 client (operating system 5) never gets 0x1C: not at a greeting, not after it sends the Lunaris
//     Client's "window:1" (Canary hands every client's 0x32 to Lua);
//   - a Lunaris Client that never said "window:1" (a build before the window) gets nothing; one that said it gets the
//     window (0x1C 00, the NPC ids, the buttons) and its close (0x1C 01); Windows, Linux and Mac (10-12) alike;
//   - OTCv8 (20) and a wrong word ("window:0", "window:1x", a number) get nothing; another opcode changes nothing;
//   - the mark is dropped at a login and at a logout, and holds only for its connection (a reconnect to a character
//     still in the game runs no login event): the same character in an older client gets nothing;
//   - a talk's end that closes the window more than once sends one close, and nothing never opened is closed;
//   - a 15.13 client still gets it with no word (Canary's own rule), and "hi" to a king stays a 15.13 rule
//     (NpcDialog.isSupported is false for the Lunaris Client);
//   - a login event with the library missing still lets the player in (lesson L70).
//   tools\php\php.exe deploy\tests\g3_npc_dialog_gate.php            (in deploy/tests/tools-suite.ps1)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$luajit = "$R\\tools\\vcpkg\\packages\\luajit_x64-windows-static-release\\tools\\luajit\\luajit.exe";
$data = str_replace('\\', '/', getenv('G3_DATA') ?: "$R/server/data");
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};

$dialogFile = "$data/modules/scripts/npc/npc_dialog.lua";
$eventFile = "$data/scripts/creaturescripts/player/lunaris_npc_dialog.lua";
$check(is_file($dialogFile), 'npc_dialog.lua is there');
$check(is_file($eventFile), 'lunaris_npc_dialog.lua is there (the client\'s word reaches the library)');

$lua = <<<LUA
CLIENTOS_OTCLIENT_LINUX, CLIENTOS_OTCLIENT_WINDOWS, CLIENTOS_OTCLIENT_MAC = 10, 11, 12
SPEECHBUBBLE_HIRELING = 7
local sent = {}
local players = {}
local errors = {}
logger = { error = function(fmt, ...) errors[#errors + 1] = fmt end }

local PlayerMT = {}
PlayerMT.__index = PlayerMT
function PlayerMT:getId() return self.id end
function PlayerMT:getName() return self.name end
function PlayerMT:getClient() return { version = self.version, os = self.os } end
function PlayerMT:getLastLoginSaved() return self.lastLogin end
function PlayerMT:registerEvent(name) self.events[name] = true end
function PlayerMT:kv() return { scoped = function() return { get = function() return nil end } end } end
function Player(p)
	if type(p) == "table" then return players[p.id] == p and p or nil end
	return players[p]
end
local function newPlayer(id, os, version)
	local p = setmetatable({ id = id, name = "Player " .. id, os = os, version = version or 1511, events = {}, lastLogin = 1000 + id }, PlayerMT)
	players[id] = p
	return p
end

local NpcMT = {}
NpcMT.__index = NpcMT
function NpcMT:getName() return self.name end
function NpcMT:isMerchant() return self.merchant end
function NpcMT:getSpeechBubble() return 0 end
local npcs = {}
function Npc(id) return npcs[id] end
npcs[0x80000010] = setmetatable({ name = "Flavius", merchant = false }, NpcMT)
NpcDialogProfessionByName = { flavius = "banker" }

local MsgMT = {}
MsgMT.__index = MsgMT
function NetworkMessage() return setmetatable({ bytes = {} }, MsgMT) end
function MsgMT:addByte(b) self.bytes[#self.bytes + 1] = string.format("%02X", b) end
function MsgMT:addU32(v) self.bytes[#self.bytes + 1] = string.format("u32:%X", v) end
function MsgMT:addString(s) self.bytes[#self.bytes + 1] = "'" .. s .. "'" end
function MsgMT:sendToPlayer(p) sent[#sent + 1] = { to = p.id, text = table.concat(self.bytes, " ") } end

local events = {}
local EventMT = {}
EventMT.__index = EventMT
function CreatureEvent(name) local e = setmetatable({ name = name }, EventMT) return e end
function EventMT:register() events[self.name] = self end

dofile("$dialogFile")
local haveEvents = pcall(dofile, "$eventFile")

local function packets(p)
	local out = {}
	for _, s in ipairs(sent) do
		if s.to == p.id then out[#out + 1] = s.text end
	end
	return table.concat(out, " | ")
end
local function login(p) if events.LunarisNpcDialogLogin then return events.LunarisNpcDialogLogin.onLogin(p) end return true end
local function logout(p) if events.LunarisNpcDialogLogout then return events.LunarisNpcDialogLogout.onLogout(p) end return true end
local function says(p, opcode, text)
	if p.events.LunarisNpcDialogWindow and events.LunarisNpcDialogWindow then
		events.LunarisNpcDialogWindow.onExtendedOpcode(p, opcode, text)
	end
end
local function talk(p)
	sent = {}
	NpcDialog.add(p, 0x80000010)
	NpcDialog.sendWindow(p)
	NpcDialog.remove(p, 0x80000010)
	NpcDialog.sendWindow(p)
	return packets(p)
end
local function report(key, value) print(key .. "=" .. tostring(value)) end

local WINDOW = "1C 00 01 u32:80000010 06 07 'yes' 08 'no' 09 'bye' 04 'deposit all' 05 'withdraw' 06 'balance' | 1C 01"

-- CipSoft's client
local cip = newPlayer(1, 5)
login(cip)
report("cip_plain", talk(cip) == "")
says(cip, 104, "window:1")
report("cip_after_word", talk(cip) == "")

-- the Lunaris Client: before the word, after it
local ltc = newPlayer(2, 11)
login(ltc)
report("ltc_registered", ltc.events.LunarisNpcDialogWindow == true)
report("ltc_no_word", talk(ltc) == "")
says(ltc, 104, "window:1")
local got = talk(ltc)
report("ltc_window", got == WINDOW)
report("ltc_window_text", got)
report("ltc_hail_rule", NpcDialog.isSupported(ltc) == false)

-- Linux and Mac
for _, os in ipairs({ 10, 12 }) do
	local p = newPlayer(10 + os, os)
	login(p)
	says(p, 104, "window:1")
	report("os" .. os, talk(p) == WINDOW)
end

-- OTCv8, wrong words, another opcode
local v8 = newPlayer(30, 20)
login(v8)
says(v8, 104, "window:1")
report("otcv8", talk(v8) == "")
local wrong = newPlayer(31, 11)
login(wrong)
local allWrong = true
for _, word in ipairs({ "window:0", "window:1x", "", "1" }) do
	says(wrong, 104, word)
	if talk(wrong) ~= "" then allWrong = false end
end
says(wrong, 103, "window:1")
report("wrong_words", allWrong and talk(wrong) == "")
report("number_word", pcall(says, wrong, 104, 1) and talk(wrong) == "")

-- the mark dropped at a logout and at a login
logout(ltc)
report("after_logout", talk(ltc) == "")
says(ltc, 104, "window:1")
report("again_after_word", talk(ltc) == WINDOW)
login(ltc)
report("after_login", talk(ltc) == "")

-- a reconnect to the character still in the game (no login event runs; the engine raises its login time): the mark of
-- the connection before is no good, until the new connection says the word
local again = newPlayer(41, 11)
login(again)
says(again, 104, "window:1")
local before = talk(again) == WINDOW
again.lastLogin = again.lastLogin + 1
report("reconnect", before and talk(again) == "")
says(again, 104, "window:1")
report("reconnect_word", talk(again) == WINDOW)

-- a talk's end runs more than one of the calls that close the window: one close is sent
sent = {}
NpcDialog.add(again, 0x80000010)
NpcDialog.sendWindow(again)
NpcDialog.remove(again, 0x80000010)
NpcDialog.sendWindow(again)
NpcDialog.sendWindow(again)
NpcDialog.clear(again)
NpcDialog.sendWindow(again)
report("one_close", packets(again) == WINDOW)
-- and nothing is closed that was never opened
sent = {}
NpcDialog.sendWindow(again)
report("no_close_unopened", packets(again) == "")

-- a 15.13 client: Canary's own rule, no word needed
local new = newPlayer(40, 5, 1513)
login(new)
report("v1513", talk(new) == WINDOW)

-- a login with the library gone still lets the player in (L70), and logs once
local saved = NpcDialog
NpcDialog = nil
local p = newPlayer(50, 11)
report("login_without_library", login(p) == true and logout(p) == true)
NpcDialog = saved
report("login_without_library_logged", #errors >= 1)
report("have_events", haveEvents)
LUA;

$tmp = tempnam(sys_get_temp_dir(), 'g3gate') . '.lua';
file_put_contents($tmp, $lua);
$out = [];
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
$result = [];
foreach ($out as $line) {
	if (preg_match('/^(\w+)=(.*)$/', $line, $m)) {
		$result[$m[1]] = $m[2];
	} else {
		echo "  lua: $line\n";
	}
}
$is = fn(string $key): bool => ($result[$key] ?? '') === 'true';
$check($code === 0, 'the Lua ran (exit ' . $code . ')');
$check($is('have_events'), 'the creature events load');
$check($is('cip_plain'), 'CipSoft\'s client gets no 0x1C at a greeting and a farewell');
$check($is('cip_after_word'), 'CipSoft\'s client gets no 0x1C even after a 0x32 with "window:1"');
$check($is('ltc_registered'), 'the login registers the opcode event');
$check($is('ltc_no_word'), 'a Lunaris Client that never said "window:1" (a build before the window) gets no 0x1C');
$check($is('ltc_window'), 'after "window:1" the window and its close: ' . ($result['ltc_window_text'] ?? '?'));
$check($is('ltc_hail_rule'), '"hi" to a king stays a 15.13 rule (isSupported false for the Lunaris Client)');
$check($is('os10') && $is('os12'), 'Linux (10) and Mac (12) OTClient builds get it too');
$check($is('otcv8'), 'OTCv8 (20) gets nothing');
$check($is('wrong_words'), 'wrong words and another opcode change nothing');
$check($is('number_word'), 'a buffer that is not text changes nothing and raises nothing');
$check($is('after_logout'), 'the mark is dropped at a logout');
$check($is('again_after_word'), 'the word again gives the window again');
$check($is('after_login'), 'the mark is dropped at a login (the same character in an older client gets nothing)');
$check($is('reconnect'), 'a reconnect (a new connection, no login event): no window on the old connection\'s word');
$check($is('reconnect_word'), '... until the new connection says it');
$check($is('one_close'), 'a talk\'s end that closes twice (or clears, then closes) sends one close');
$check($is('no_close_unopened'), 'no close for a window never opened');
$check($is('v1513'), 'a 15.13 client still gets the window with no word');
$check($is('login_without_library'), 'the login and logout go through with the library missing (L70)');
$check($is('login_without_library_logged'), '... and the error is logged');

echo $fail === 0 ? "g3_npc_dialog_gate: all passed\n" : "g3_npc_dialog_gate: $fail failed\n";
exit($fail === 0 ? 0 : 1);
