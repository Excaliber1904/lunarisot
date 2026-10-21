<?php
// Cloud T2 (2026-10-17; finding T2-01 of deploy/reviews/cloud/t2/FINDINGS.md): the keys our code left missing in
// Canary's key-value store (the daily reward streak, the Store inbox's allowance, the VIP flag, the monk's attack bonus)
// are kept now, so the hot paths that read them (the food regeneration every second, the inbox tick every 2 s, the VIP
// sync every minute, every basic attack of a monk) no longer read the database each time. Runs
// deploy/tests/cloud_t2_kv_misses.lua (LuaJIT, a stand-in key-value store that loads as KVStore::get does) on the files
// as they are and on the files before the fix (1ce50bcf: its "[fault]" checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\cloud_t2_kv_misses.php
require __DIR__ . '/qb_lib.php';
$before = '1ce50bcf';
exit(qbRun('cloud_t2_kv_misses', [
	'data/scripts/creaturescripts/player/login.lua' => $before,
	'data/libs/functions/player.lua' => $before,
	'data/libs/systems/vip.lua' => $before,
	'data-otservbr-global/lib/quests/the_way_of_the_monk.lua' => $before,
], ['[fault]']));
