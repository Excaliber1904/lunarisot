<?php
// The Lua fixes chat (2026-10-16; the quality backlog chat's (1), L17): the Store's name change asks the players table
// whether a name is taken, instead of loading an offline player (an [error] for every free name). Runs
// deploy/tests/lf_store_name_check.lua (LuaJIT, stand-ins) on the file as it is and on the file before the fix (1991a5e4:
// its "[log]" checks fail there). No server needed.
//   tools\php\php.exe deploy\tests\lf_store_name_check.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('lf_store_name_check', ['data/libs/gamestore/purchases.lua' => '1991a5e4'], ['[log]']));
