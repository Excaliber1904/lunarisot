<?php
// The Curse Spreads' rules outside the server (playtest chat A, part A4; the truth sheet
// deploy/quests/truth/grimvale-quest.md): data-otservbr-global/lib/quests/curse_spreads.lua run with LuaJIT (the Lua
// Canary is built with) and stand-ins for the player, the NPC handler and the map, on the cases the bot tests
// (cs1-cs8) reach only one at a time:
//   - the golden symbol of Suon by the player's square: 2 squares or fewer from a totem on its floor, stage 8, once a
//     totem; 3 squares, another floor, another stage, a second use: nothing; the stone tablet within 4 squares;
//   - Maeryn's "spread"/"spreads": her question before the mission, "yes" and "no", another word drops it, her pointer
//     once the mission runs; Milos: his word before the mission, the four notes answered for "curse" and "notes" (the
//     notes stay), his brewing line; Yoem before Daniel sends the player, for all three of CipSoft's words;
//   - "Your questlog has been updated." when the mission's Quest Log text changes, after the object's line, never for
//     the same text (a leader again, the ritual again, grinding), never to a player not online; the brewing step's
//     ingredient lines (no, yes, added).
//   tools\php\php.exe deploy\tests\pa4_cs_logic.php [<another curse_spreads.lua, e.g. the old one>]
declare(strict_types=1);

$root = dirname(__DIR__, 2);
$file = str_replace('\\', '/', $argv[1] ?? "$root/server/data-otservbr-global/lib/quests/curse_spreads.lua");
$luajit = "$root\\tools\\vcpkg\\packages\\luajit_x64-windows-static-release\\tools\\luajit\\luajit.exe";
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

if (!isset($argv[1])) {
	$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/data-otservbr-global/lib/quests/curse_spreads.lua"));
	$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/data-otservbr-global/lib/quests/curse_spreads.lua"));
	check($a !== '' && $a === $b, 'server/ and deploy/server-overrides/ hold the same lib/quests/curse_spreads.lua');
}

$lua = <<<'LUA'
-- the stand-ins
MESSAGE_EVENT_ADVANCE, RETURNVALUE_NOTPOSSIBLE, TAG_PLAYERNAME = 19, 1, "|PLAYERNAME|"
CONST_ME_HOLYDAMAGE, CONST_ME_HITAREA, CONST_ME_MAGIC_GREEN, CONST_ME_HOLYAREA, CONST_ME_TELEPORT = 1, 2, 3, 4, 5
TALKTYPE_MONSTER_SAY, ITEM_ATTRIBUTE_UNIQUEID = 1, 1
logger = { warn = function() end, error = function(...) print("LOGGER_ERROR " .. tostring(select(1, ...))) end }
Storage = { Quest = { U10_80 = { GrimvaleQuest = { Started = 45163, CurseSpreads = { Questline = 45164, Distillate = 45165, Ritual = 45166, Totems = 45167, Alphas = 45168 } } } } }
local effects = 0
local PosMeta = {}
PosMeta.__index = PosMeta
function PosMeta:sendMagicEffect() effects = effects + 1 end
function PosMeta:toString() return self.x .. "," .. self.y .. "," .. self.z end
function Position(x, y, z)
	if type(x) == "table" then
		x, y, z = x.x, x.y, x.z
	end
	return setmetatable({ x = x, y = y, z = z }, PosMeta)
end
function Tile() return nil end
Game = { createItem = function() return nil end }
-- MsgContains as data/npclib/npc.lua has it (whole words)
function MsgContains(message, keyword)
	local msg = " " .. message:lower() .. " "
	local kw = keyword:lower():gsub("(%W)", "%%%1")
	return msg:find("%W" .. kw .. "%W") ~= nil
end

local online = {}
local function newPlayer(id)
	local p = { id = id, storage = {}, items = {}, messages = {}, pos = Position(0, 0, 7) }
	function p:getId() return self.id end
	function p:getName() return "Anna" end
	function p:getStorageValue(k) return self.storage[k] or -1 end
	function p:setStorageValue(k, v) self.storage[k] = v end
	function p:getItemCount(id) return self.items[id] or 0 end
	function p:addItem(id, n) self.items[id] = (self.items[id] or 0) + (n or 1) return true end
	function p:removeItem(id, n)
		n = n or 1
		if (self.items[id] or 0) < n then return false end
		self.items[id] = self.items[id] - n
		return true
	end
	function p:sendTextMessage(_, text) self.messages[#self.messages + 1] = text end
	function p:sendCancelMessage() end
	function p:getPosition() return self.pos end
	function p:addAchievement() end
	function p:sendQuestLogUpdate() self.messages[#self.messages + 1] = "QUESTLOG" end
	return p
end
function Player(x)
	if type(x) == "table" then
		return online[x.id] and x or nil
	end
	return online[x]
end

dofile("%FILE%")
local CS = CurseSpreads
local function show(v) return type(v) == "table" and table.concat(v, " ") or tostring(v) end
local function out(name, value) print(name .. "=" .. show(value)) end
-- each case on its own (on the old file a missing function fails only its cases)
local function try(name, fn)
	local ok, value = pcall(fn)
	out(name, ok and value or ("ERROR " .. tostring(value)))
end
local function said(p)
	local s = table.concat(p.messages, "|")
	p.messages = {}
	return s
end

-- an NPC handler: what it says, its topics
local function handler()
	local h = { lines = {}, topics = {} }
	function h:say(text) self.lines[#self.lines + 1] = show(text) end
	function h:getTopic(id) return self.topics[id] end
	function h:setTopic(id, t) self.topics[id] = t end
	function h:parseMessage(text, info) return (text:gsub("|PLAYERNAME|", info[TAG_PLAYERNAME])) end
	function h:take()
		local s = table.concat(self.lines, "#")
		self.lines = {}
		return s
	end
	return h
end
local function at(p, pos, dx, dy, dz) p.pos = Position(pos.x + dx, pos.y + dy, pos.z + (dz or 0)) end

-- 1. the symbol and the tablet, by the player's square
local p = newPlayer(1)
online[1] = p
CS.setStage(p, CS.STAGE.TOTEMS)
p.items[CS.ITEM.SYMBOL] = 1
said(p)
local t1 = CS.POS.totems[1]
at(p, t1, 3, 0)
try("SYMBOL_FAR", function() return tostring(CS.onSymbol(p)) .. ":" .. said(p) end)
at(p, t1, 2, -2, 1)
try("SYMBOL_FLOOR", function() return tostring(CS.onSymbol(p)) .. ":" .. said(p) end)
CS.setStage(p, CS.STAGE.ASK_MILOS)
said(p)
at(p, t1, 2, -2)
try("SYMBOL_STAGE", function() return tostring(CS.onSymbol(p)) .. ":" .. said(p) end)
CS.setStage(p, CS.STAGE.TOTEMS)
said(p)
try("SYMBOL_NEAR", function() return tostring(CS.onSymbol(p)) .. ":" .. said(p) .. ":" .. p:getStorageValue(CS.STORAGE.Totems) end)
try("SYMBOL_AGAIN", function() return tostring(CS.onSymbol(p)) .. ":" .. said(p) end)
at(p, CS.POS.totems[2], -1, 1)
try("SYMBOL_SECOND", function() return tostring(CS.onSymbol(p)) .. ":" .. said(p) .. ":" .. p:getStorageValue(CS.STORAGE.Totems) end)
at(p, CS.POS.totems[3], 4, 4)
try("TABLET_NEAR", function() return tostring(CS.onTablet(p)) .. ":" .. said(p) end)
at(p, CS.POS.totems[3], 5, 0)
try("TABLET_FAR", function() return tostring(CS.onTablet(p)) .. ":" .. said(p) end)

-- 2. Maeryn, Milos, Yoem
local q = newPlayer(2)
online[2] = q
local h = handler()
local function talk(fn, word) local r = fn(h, {}, q, word) return tostring(r) .. ":" .. h:take() end
try("MAERYN_ASK", function() return talk(CS.onMaeryn, "spread") .. ":" .. tostring(h:getTopic(2)) end)
try("MAERYN_NO", function() return talk(CS.onMaeryn, "no") .. ":" .. tostring(h:getTopic(2)) end)
try("MAERYN_SPREADS", function() return talk(CS.onMaeryn, "The Curse Spreads") end)
try("MAERYN_OTHER", function() return talk(CS.onMaeryn, "grimvale") .. ":" .. tostring(h:getTopic(2)) end)
try("MAERYN_YES_LATE", function() return talk(CS.onMaeryn, "yes") end)
pcall(talk, CS.onMaeryn, "spread")
try("MAERYN_YES", function() return talk(CS.onMaeryn, "yes") .. ":" .. CS.stage(q) end)
try("MILOS_0", function() return talk(CS.onMilos, "curse") end)
try("YOEM_0", function() return talk(CS.onYoem, "lycanthropy") .. "/" .. talk(CS.onYoem, "were") .. "/" .. talk(CS.onYoem, "curse") end)
CS.setStage(q, CS.STAGE.MILOS)
try("MAERYN_POINT", function() return talk(CS.onMaeryn, "spread") end)
CS.setStage(q, CS.STAGE.NOTES)
try("MILOS_NOTES_MISSING", function() return talk(CS.onMilos, "curse") .. ":" .. CS.stage(q) end)
for _, id in ipairs({ CS.ITEM.NOTE_GOLD, CS.ITEM.NOTE_SILVER, CS.ITEM.NOTE_SHADOW, CS.ITEM.NOTE_HASTY }) do
	q.items[id] = 1
end
try("MILOS_CURSE_FOUR", function() return talk(CS.onMilos, "curse") .. ":" .. CS.stage(q) .. ":" .. q:getItemCount(CS.ITEM.CRIMSON) .. q:getItemCount(CS.ITEM.TABLET) .. ":" .. tostring(CS.hasAllNotes(q)) end)
try("MILOS_BREW", function() return talk(CS.onMilos, "moon") end)
try("MILOS_NOTES_LATE", function() return talk(CS.onMilos, "notes") end)

-- 3. the questlog message by the Quest Log's text
local r = newPlayer(3)
online[3] = r
CS.setStage(r, CS.STAGE.MILOS)
said(r)
local gold = { isItem = function() return true end, getId = function() return CS.ITEM.GOLD_NUGGET end }
try("MINE_STAGE1", function() return tostring(CS.onMine(r, gold, CS.POS.goldVeins[1])) .. ":" .. said(r) end)
CS.setStage(r, CS.STAGE.BREW)
r.items[CS.ITEM.CRIMSON] = 1
said(r)
local silver = { isItem = function() return true end, getId = function() return CS.ITEM.SILVER_NUGGET end }
try("MINE_STAGE3", function() return tostring(CS.onMine(r, silver, CS.POS.silverVeins[1])) .. ":" .. said(r) end)
local grinder = { isItem = function() return true end, getId = function() return CS.ITEM.GRINDER end }
local nuggets = { getId = function() return CS.ITEM.SILVER_NUGGETS end, remove = function() r:removeItem(CS.ITEM.SILVER_NUGGETS, 1) end }
try("GRIND", function() return tostring(CS.onGrind(r, nuggets, grinder)) .. ":" .. said(r) end)
try("LOG_BREW", function() return (CS.questLog(r):gsub("\n", "/")) end)
local device = { isItem = function() return true end, getId = function() return CS.ITEM.DEVICE end }
local crimson = { getId = function() return CS.ITEM.CRIMSON end, remove = function() r:removeItem(CS.ITEM.CRIMSON, 1) end }
try("ALCHEMY1", function() return tostring(CS.onAlchemy(r, crimson, device, CS.POS.device)) .. ":" .. said(r) .. ":" .. tostring(CS.questLog(r):find("Crimson nightshade blossoms: added", 1, true) ~= nil) end)
CS.setStage(r, CS.STAGE.ALPHAS)
said(r)
local function mtype(name) return { name = function() return name end } end
CS.onAlphaKill(mtype("Bloodback"), r)
try("ALPHA_FIRST", function() return said(r) end)
CS.onAlphaKill(mtype("Bloodback"), r)
try("ALPHA_AGAIN", function() return said(r) end)
local away = newPlayer(4)
away.storage[CS.STORAGE.Questline] = CS.STAGE.ALPHAS
function away:getId() return 0 end
CS.onAlphaKill(mtype("Darkfang"), away)
try("ALPHA_OFFLINE", function() return away:getStorageValue(CS.STORAGE.Alphas) .. ":" .. said(away) end)
LUA;
$lua = str_replace('%FILE%', $file, $lua);
$tmp = sys_get_temp_dir() . '/pa4-' . getmypid() . '.lua';
file_put_contents($tmp, $lua);
$output = (string)shell_exec('"' . $luajit . '" "' . $tmp . '" 2>&1');
@unlink($tmp);
$v = [];
foreach (explode("\n", $output) as $line) {
	if (preg_match('/^([A-Z0-9_]+)=(.*)$/', trim($line), $m)) {
		$v[$m[1]] = $m[2];
	}
}
$get = fn(string $k): string => $v[$k] ?? '(missing)';
check(isset($v['SYMBOL_FAR']), 'the file loaded and the cases ran' . (isset($v['SYMBOL_FAR']) ? '' : ': ' . trim(substr($output, 0, 500))));

// the lines the file holds, read back from it (no line typed twice)
$text = (string)file_get_contents($file);
$t = function (string $key) use ($text): string {
	return preg_match('/\["' . preg_quote($key, '/') . '"\] = "((?:[^"\\\\]|\\\\.)*)"/', $text, $m) ? stripcslashes($m[1]) : "(no $key)";
};
$totem = $t('TW:totem');
check($get('SYMBOL_FAR') === 'false:', 'the symbol 3 squares from a totem: nothing (' . $get('SYMBOL_FAR') . ')');
check($get('SYMBOL_FLOOR') === 'false:', 'the symbol beside a totem but a floor up: nothing (' . $get('SYMBOL_FLOOR') . ')');
check($get('SYMBOL_STAGE') === 'false:', 'the symbol beside a totem before Milos gives it (stage 7): nothing (' . $get('SYMBOL_STAGE') . ')');
check($get('SYMBOL_NEAR') === "true:$totem|QUESTLOG:1", 'the symbol 2 squares from the first totem: the line, then the questlog message, bit 1 (' . $get('SYMBOL_NEAR') . ')');
check($get('SYMBOL_AGAIN') === 'false:', 'the same totem again: nothing (' . $get('SYMBOL_AGAIN') . ')');
check($get('SYMBOL_SECOND') === "true:$totem|QUESTLOG:3", 'beside the second totem (in water: a square beside the pool): bits 1 and 2 (' . $get('SYMBOL_SECOND') . ')');
check($get('TABLET_NEAR') === 'true:' . $t('S:tablet'), 'the tablet 4 squares from a totem: its line (' . $get('TABLET_NEAR') . ')');
check($get('TABLET_FAR') === 'false:', 'the tablet 5 squares away: refused (' . $get('TABLET_FAR') . ')');

$maerynAsk = $t('MaerynC:72') . ' ' . $t('MaerynC:86');
check($get('MAERYN_ASK') === "true:$maerynAsk:41", 'Maeryn "spread" before the mission: her question, topic 41 (' . $get('MAERYN_ASK') . ')');
check($get('MAERYN_NO') === 'true:' . $t('MaerynC:88') . ':0', '"no": her line, the question closed (' . $get('MAERYN_NO') . ')');
check($get('MAERYN_SPREADS') === "true:$maerynAsk", '"The Curse Spreads" (spreads) asks again (' . $get('MAERYN_SPREADS') . ')');
check($get('MAERYN_OTHER') === 'false::0', 'another word drops the question and is hers to answer (' . $get('MAERYN_OTHER') . ')');
check($get('MAERYN_YES_LATE') === 'false:', 'a "yes" after that: not hers to take (' . $get('MAERYN_YES_LATE') . ')');
check($get('MAERYN_YES') === 'true:' . $t('MaerynC:90') . ':0', '"yes" to her question: her thanks, the mission not started (' . $get('MAERYN_YES') . ')');
check($get('MILOS_0') === 'true:' . $t('MilosBR:86'), 'Milos "curse" before the mission: his word on the were-sickness (' . $get('MILOS_0') . ')');
$y0 = 'true:' . $t('YoemC:12');
check($get('YOEM_0') === "$y0/$y0/$y0", 'Yoem before Daniel sends the player: "lycanthropy", "were", "curse" send the player to Daniel (' . $get('YOEM_0') . ')');
check($get('MAERYN_POINT') === 'true:' . $t('MaerynC:72') . ' ' . $t('MaerynC:73'), 'Maeryn once the mission runs: her pointer (' . $get('MAERYN_POINT') . ')');
check($get('MILOS_NOTES_MISSING') === 'true:' . $t('MilosTW:456') . ':2', 'Milos with notes missing: "find my notes", stage 2 (' . $get('MILOS_NOTES_MISSING') . ')');
check($get('MILOS_CURSE_FOUR') === 'true:' . $t('MilosTW:463') . ' ' . $t('MilosTW:464') . ' ' . $t('MilosTW:465') . ':3:11:true', 'Milos "curse" with the four notes: the ingredients, stage 3, the blossoms and the tablet, the notes kept (' . $get('MILOS_CURSE_FOUR') . ')');
check($get('MILOS_BREW') === 'true:' . $t('MilosBRQ:384') . ' ' . $t('MilosBRQ:385'), 'Milos "moon" while brewing: his brewing line (' . $get('MILOS_BREW') . ')');
check($get('MILOS_NOTES_LATE') === 'false:', '"notes" once he gave the ingredients: not his to answer again (' . $get('MILOS_NOTES_LATE') . ')');

$our = function (string $key) use ($text): string {
	return preg_match('/\b' . preg_quote($key, '/') . ' = "((?:[^"\\\\]|\\\\.)*)"/', $text, $m) ? stripcslashes($m[1]) : "(no $key)";
};
check($get('MINE_STAGE1') === 'true:' . $our('mineGold'), 'gold on stage 1: the line, no questlog message (the Quest Log does not list it there) (' . $get('MINE_STAGE1') . ')');
check($get('MINE_STAGE3') === 'true:' . $t('S:quarrySilver') . '|QUESTLOG', 'silver on the brewing step: CipSoft\'s line, then the questlog message (' . $get('MINE_STAGE3') . ')');
check($get('GRIND') === 'true:' . $t('S:grindSilver'), 'grinding: the line, no questlog message (nuggets or dust: the same line) (' . $get('GRIND') . ')');
check(str_contains($get('LOG_BREW'), 'Crimson nightshade blossoms: yes/Silver nuggets or dust: yes/Gold nuggets or dust: yes/Shadow bite berries: no'), 'the brewing step\'s Quest Log lists the ingredients (' . $get('LOG_BREW') . ')');
check($get('ALCHEMY1') === 'true:' . $t('S:alchemy1') . '|QUESTLOG:true', 'the blossoms on the device: the line, then the questlog message, "added" (' . $get('ALCHEMY1') . ')');
check($get('ALPHA_FIRST') === 'QUESTLOG', 'a leader: one questlog message (' . $get('ALPHA_FIRST') . ')');
check($get('ALPHA_AGAIN') === '', 'the same leader again: none (' . $get('ALPHA_AGAIN') . ')');
check($get('ALPHA_OFFLINE') === '2:', 'a participant not online: the leader counts, no message (' . $get('ALPHA_OFFLINE') . ')');
check(!str_contains($output, 'LOGGER_ERROR') && !preg_match('/^.*(error|attempt to).*$/mi', preg_replace('/^[A-Z0-9_]+=.*$/m', '', $output)), 'no Lua error' . (preg_match('/^(.*(error|attempt to).*)$/mi', preg_replace('/^[A-Z0-9_]+=.*$/m', '', $output), $e) ? ': ' . trim($e[1]) : ''));

echo $failed === 0 ? "pa4_cs_logic: all $passed passed\n" : "pa4_cs_logic: $failed failed, $passed passed\n";
exit($failed === 0 ? 0 : 1);
