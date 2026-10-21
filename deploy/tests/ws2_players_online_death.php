<?php
// The website stability 2 chat (2026-10-21; the owner's choice of that day, D119): a death leaves the character on
// `players_online`, which the website's guild deletion reads as "a member is online". Runs
// deploy/tests/ws2_players_online_death.lua (LuaJIT and stubs) on the file as it is and on the file before the change
// (9b7917de: its "[death]" check fails there). No server or database needed.
//   tools\php\php.exe deploy\tests\ws2_players_online_death.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('ws2_players_online_death', ['data-otservbr-global/scripts/creaturescripts/customs/tibiaot_players_online.lua' => '9b7917de'], ['[death]']));
