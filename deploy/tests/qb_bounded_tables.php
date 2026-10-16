<?php
// The quality backlog chat (2026-10-15, part D6; the quality review's (11)): !report's wait table and the stack hint's
// table stay bounded. Runs deploy/tests/qb_bounded_tables.lua (LuaJIT, stubs) on the files as they are and on the files
// before the fix (their "[bounded]" checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\qb_bounded_tables.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_bounded_tables', ['data/libs/systems/anti_bot.lua' => '373ac253', 'data/scripts/eventcallbacks/player/tibiaot_stack_hint.lua' => '48dc9a64'], ['[bounded]']));
