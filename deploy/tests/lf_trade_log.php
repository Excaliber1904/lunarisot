<?php
// The Lua fixes chat (2026-10-16, part B3; engine chat M's finding (182)): the Economy trade log writes its rows after
// the transfer, only for a trade that happened. Runs deploy/tests/lf_trade_log.lua (LuaJIT, stand-in players, items,
// events and database) on the file as it is and on the file before the fix (1f5d17e8: its "[outcome]" checks fail
// there). No server or database needed.
//   tools\php\php.exe deploy\tests\lf_trade_log.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('lf_trade_log', ['data/libs/systems/economy.lua' => '1f5d17e8'], ['[outcome]']));
