<?php
// The quality backlog chat (2026-10-15, part C2; the quality review's (1c), lesson L01): Who is Online keeps a character
// that logs out and in again quickly. Runs deploy/tests/qb_players_online.lua (LuaJIT, a stand-in database that runs
// queued statements newest first) on the file as it is and on the file before the fix (2b3cd7b6: its "[order]" checks
// fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\qb_players_online.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_players_online', ['data-otservbr-global/scripts/creaturescripts/customs/tibiaot_players_online.lua' => '2b3cd7b6'], ['[order]']));
