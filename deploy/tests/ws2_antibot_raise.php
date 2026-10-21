<?php
// The website stability 2 chat (2026-10-21; S-01): AntiBot.raise leaves a GM's review saved between its read and its
// write alone. Runs deploy/tests/ws2_antibot_raise.lua (LuaJIT and stubs) on the file as it is and on the file before
// the change (1c7ffa96: its "[raise]" checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\ws2_antibot_raise.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('ws2_antibot_raise', ['data/libs/systems/anti_bot.lua' => '1c7ffa96'], ['[raise]']));
