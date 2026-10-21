<?php
// Cloud T2 (2026-10-17; finding T2-06 of deploy/reviews/cloud/t2/FINDINGS.md): Game.getExistingPlayerName takes the
// name's spelling from the database row instead of loading the whole offline character (!transfer, the bank NPCs).
// Runs deploy/tests/cloud_t2_existing_name.lua (LuaJIT, stand-ins that count the full loads) on the file as it is and
// on the file before the fix (1ce50bcf: its "[fault]" check fails there). No server or database needed.
//   tools\php\php.exe deploy\tests\cloud_t2_existing_name.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_existing_name', ['data/libs/functions/game.lua' => '1ce50bcf'], ['[fault]']));
