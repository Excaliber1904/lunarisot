<?php
// Cloud T2 (2026-10-17; finding T2-09 of deploy/reviews/cloud/t2/FINDINGS.md): the magic gold converter runs one loop
// per player (turning it off and on piled up 300 ms loops, each searching everything the player carries). Runs
// deploy/tests/cloud_t2_gold_converter.lua (LuaJIT, an event queue and a stand-in player) on the file as it is and on
// the file before the fix (1ce50bcf: its "[fault]" checks fail there). No server needed.
//   tools\php\php.exe deploy\tests\cloud_t2_gold_converter.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_gold_converter', ['data/scripts/actions/items/magic_gold_converter.lua' => '1ce50bcf'], ['[fault]']));
