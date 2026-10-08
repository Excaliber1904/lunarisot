<?php
// Whose kill it is, by the damage (quest lane 2, P0-F, 2026-10-08; lesson L61 seen again, tracker finding (114)):
// Kilmaresh.mostDamagePlayer (server/data-otservbr-global/lib/quests/kilmaresh.lua) sums a dying creature's damage map
// per player, a summon's damage for its master, as Enusat's kill (the Aspiring Oracle) and the Fafnar cultists' count
// use it. The engine's mostDamageKiller is not that: while a party shares experience it names the party's leader. The
// function's own text is run outside the server with LuaJIT (the Lua Canary is built with) and stand-ins for the
// creatures, on the cases a test with one bot cannot reach: two players, a player and his summon against another, a
// tie, damage older than the in-fight time, a monster's summon, a master who logged out, a master who died (his
// summon stays in the world, he is out of the players' list). Also: both copies of the file are the same.
//   tools\php\php.exe deploy\tests\km_most_damage.php [<another kilmaresh.lua, e.g. an old version>]
$root = dirname(__DIR__, 2);
$file = $argv[1] ?? "$root/server/data-otservbr-global/lib/quests/kilmaresh.lua";
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

if (!isset($argv[1])) {
	$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/data-otservbr-global/lib/quests/kilmaresh.lua"));
	$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/data-otservbr-global/lib/quests/kilmaresh.lua"));
	check($a !== '' && $a === $b, 'server/ and deploy/server-overrides/ hold the same lib/quests/kilmaresh.lua');
}
$text = str_replace("\r\n", "\n", (string)@file_get_contents($file));
if (!preg_match('/^function Kilmaresh\.mostDamagePlayer\(creature\)\n.*?^end\n/ms', $text, $m)) {
	check(false, "Kilmaresh.mostDamagePlayer found in $file");
	echo "km_most_damage: FAILED\n";
	exit(1);
}
$function = $m[0];

// the stand-ins: creatures by id (Creature(id): whatever is in the world), players by id (Player(id): only those in the
// game), the clock and the in-fight time; each case sets them, runs the function on a creature with a damage map and
// prints the id it answered (or "nil")
$lua = <<<'LUA'
Kilmaresh = {}
local NOW, IN_FIGHT = 10000000, 60000
function systemTime() return NOW end
configKeys = { PZ_LOCKED = "pzLocked" }
configManager = { getNumber = function(key) return key == "pzLocked" and IN_FIGHT or 0 end }
local world, players = {}, {}
local function creature(id, isPlayer, master)
	local c = { id = id, master = master }
	function c:getId() return self.id end
	function c:isPlayer() return isPlayer end
	function c:getMaster() return self.master end
	world[id] = c
	return c
end
local function player(id) local p = creature(id, true) players[id] = p return p end
function Creature(id) return world[id] end
function Player(x) if type(x) == "table" then x = x.id end return players[x] end
%FUNCTION%
local function run(name, map)
	local p = Kilmaresh.mostDamagePlayer({ getDamageMap = function() return map end })
	print(name .. "|" .. (p and tostring(p:getId()) or "nil"))
	world, players = {}, {}
end
local A, B, D = 0x10000001, 0x10000002, 0x10000003
local M1, M2 = 0x50000001, 0x50000002
local recent, old = NOW - 1000, NOW - IN_FIGHT - 1
player(A) run("one player", { [A] = { total = 300, ticks = recent } })
player(A) player(B) run("two players: the larger damage", { [A] = { total = 300, ticks = recent }, [B] = { total = 500, ticks = recent } })
player(A) player(B) creature(M1, false, world[A]) run("a player and his summon together", { [A] = { total = 400, ticks = recent }, [M1] = { total = 300, ticks = recent }, [B] = { total = 500, ticks = recent } })
player(A) player(B) run("a tie: the lower creature id", { [B] = { total = 500, ticks = recent }, [A] = { total = 500, ticks = recent } })
player(A) player(B) run("damage older than the in-fight time left out", { [A] = { total = 100, ticks = recent }, [B] = { total = 900, ticks = old } })
player(A) run("an entry without a time left out", { [A] = { total = 100, ticks = 0 } })
player(A) creature(M2, false) creature(M1, false, world[M2]) run("a monster's summon counts for nobody", { [M1] = { total = 900, ticks = recent }, [A] = { total = 100, ticks = recent } })
player(B) run("a player who logged out (gone with his summons) left out", { [A] = { total = 900, ticks = recent }, [B] = { total = 100, ticks = recent } })
player(B) local dead = { id = D } function dead:getId() return D end function dead:isPlayer() return true end
creature(M1, false, dead) run("a master who died: his summon stays, he does not count", { [M1] = { total = 400, ticks = recent }, [D] = { total = 50, ticks = recent }, [B] = { total = 300, ticks = recent } })
run("no damage at all", {})
print("no creature|" .. tostring(Kilmaresh.mostDamagePlayer(nil)))
LUA;
$lua = str_replace('%FUNCTION%', $function, $lua);
$tmp = tempnam(sys_get_temp_dir(), 'kmd') . '.lua';
file_put_contents($tmp, $lua);
$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
check($code === 0, 'the function runs under LuaJIT with stand-ins' . ($code === 0 ? '' : ': ' . implode(' ', $out)));
$got = [];
foreach ($out as $line) {
	[$name, $id] = array_pad(explode('|', $line, 2), 2, '');
	$got[$name] = $id;
}
$A = (string)0x10000001;
$B = (string)0x10000002;
$want = [
	'one player' => $A,
	'two players: the larger damage' => $B,
	'a player and his summon together' => $A,
	'a tie: the lower creature id' => $A,
	'damage older than the in-fight time left out' => $A,
	'an entry without a time left out' => 'nil',
	"a monster's summon counts for nobody" => $A,
	'a player who logged out (gone with his summons) left out' => $B,
	'a master who died: his summon stays, he does not count' => $B,
	'no damage at all' => 'nil',
	'no creature' => 'nil',
];
foreach ($want as $name => $id) {
	check(($got[$name] ?? '(missing)') === $id, "$name: " . ($got[$name] ?? '(missing)') . ($id === ($got[$name] ?? '') ? '' : " (want $id)"));
}
echo 'km_most_damage: ' . ($failed ? "$failed FAILED" : 'all passed') . PHP_EOL;
exit($failed ? 1 : 0);
