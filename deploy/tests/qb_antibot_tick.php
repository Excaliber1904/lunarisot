<?php
// The quality backlog chat (2026-10-15, part C4; the quality review's (8)): the anti-bot minute's pass goes on past a
// character whose part throws, and a party without a leader for a moment raises no error. Runs
// deploy/tests/qb_antibot_tick.lua (LuaJIT, stubs) on the file as it is and on the file before the fix (373ac253: its
// fault checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\qb_antibot_tick.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_antibot_tick', ['data/libs/systems/anti_bot.lua' => '373ac253'], ['[one bad character]', '[no leader]']));
