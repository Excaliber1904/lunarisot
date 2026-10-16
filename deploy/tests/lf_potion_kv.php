<?php
// The Lua fixes chat (2026-10-16, part C2; engine chat K's finding (2), L14): a potion reads the "!flask" setting once
// per login, not from the key-value store at every potion (a database read each time for a key never set). Runs
// deploy/tests/lf_potion_kv.lua (LuaJIT, stand-ins that count the store's reads) on the files as they are and on the files
// before the fix (1d6e3441: its "[query]" checks fail there). No server needed.
//   tools\php\php.exe deploy\tests\lf_potion_kv.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('lf_potion_kv', [
	'data/scripts/actions/items/potions.lua' => '1d6e3441',
	'data/scripts/talkactions/player/flask.lua' => '1d6e3441',
	'data/scripts/creaturescripts/player/logout.lua' => '1d6e3441',
], ['[query]']));
