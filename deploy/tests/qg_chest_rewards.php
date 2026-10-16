<?php
// The quest chests' table (data-otservbr-global/startup/tables/chest.lua, ChestUnique) read the way
// scripts/actions/system/quest_reward_common.lua uses it (the quality gate chat, 2026-10-15; found by the gate's luacheck,
// W113 'keyAction'): every chest with a reward has its storage (or keeps its state in the quest's KV), because
// playerAddItem gives the reward FIRST and only then refuses a chest whose storage is nil ("Storage key is nil"), so such
// a chest gives its reward again at every use; and keyAction (the action id of a key inside a container) only with a
// container. Chest 6093 (the silver key 3002) had "storage = keyAction": a global nobody sets, so nil.
// LuaJIT, the real storages.lua and chest.lua of both datapack copies; no server.
//   tools\php\php.exe deploy\tests\qg_chest_rewards.php        (in deploy/tests/tools-suite.ps1)
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
};

foreach (['deploy/server-overrides/data-otservbr-global', 'server/data-otservbr-global'] as $dp) {
	$lua = 'dofile(' . json_encode("$R/$dp/lib/core/storages.lua", JSON_UNESCAPED_SLASHES) . ")\n"
		. 'dofile(' . json_encode("$R/$dp/startup/tables/chest.lua", JSON_UNESCAPED_SLASHES) . ")\n" . <<<'LUA'
local ids = {}
for id in pairs(ChestUnique) do ids[#ids + 1] = id end
table.sort(ids)
local withReward = 0
for _, id in ipairs(ids) do
	local c = ChestUnique[id]
	if c.reward then
		withReward = withReward + 1
		if c.storage == nil and not c.useKV then print("NOSTORAGE " .. id) end
	end
	if c.keyAction ~= nil and not c.container then print("KEYNOCONTAINER " .. id) end
	if c.reward and c.storage ~= nil and type(c.storage) ~= "number" then print("BADSTORAGE " .. id .. " " .. type(c.storage)) end
end
print("CHESTS " .. #ids .. " " .. withReward)
print("C6093 " .. tostring(ChestUnique[6093] and ChestUnique[6093].storage) .. " " .. tostring(ChestUnique[6093] and ChestUnique[6093].isKey))
LUA;
	$tmp = tempnam(sys_get_temp_dir(), 'qgchest');
	file_put_contents($tmp, $lua);
	$out = [];
	exec('"' . str_replace('/', '\\', $luajit) . '" "' . $tmp . '" 2>&1', $out, $rc);
	@unlink($tmp);
	$text = implode("\n", $out);
	$m = [0, 0, 0];
	$check($rc === 0 && preg_match('/^CHESTS (\d+) (\d+)$/m', $text, $m) === 1 && (int)$m[2] > 100, "$dp: chest.lua loads with the real storages ({$m[1]} chests, {$m[2]} with a reward)" . ($rc === 0 ? '' : ": $text"));
	preg_match_all('/^NOSTORAGE (\d+)$/m', $text, $ns);
	$check(!$ns[1], "$dp: every chest with a reward has a storage or its quest's KV (a nil storage gives the reward at every use)" . ($ns[1] ? ': ' . implode(', ', $ns[1]) : ''));
	preg_match_all('/^KEYNOCONTAINER (\d+)$/m', $text, $kn);
	$check(!$kn[1], "$dp: keyAction only with a container (a key reward on its own takes the key's action id as its storage)" . ($kn[1] ? ': ' . implode(', ', $kn[1]) : ''));
	preg_match_all('/^BADSTORAGE (.+)$/m', $text, $bs);
	$check(!$bs[1], "$dp: every storage is a number" . ($bs[1] ? ': ' . implode(', ', $bs[1]) : ''));
	$check(str_contains($text, 'C6093 3002 true'), "$dp: chest 6093 gives the silver key with action id 3002 once (storage Storage.Quest.Key.ID3002, isKey)");
}

echo $fail ? "qg_chest_rewards: $fail failed\n" : "qg_chest_rewards: all passed\n";
exit($fail ? 1 : 0);
