<?php
// Cloud T2 (2026-10-17; finding T2-03 of deploy/reviews/cloud/t2/FINDINGS.md): a hireling's row is written when it is
// placed, recalled or sent back to its lamp at the start (it was written only by a clean shutdown, so a crash lost the
// hireling or gave its lamp again). Runs deploy/tests/cloud_t2_hireling_row.lua (LuaJIT, a stand-in database of the
// rows and the owners' saved lamps) on the file as it is and on the file before the fix (1ce50bcf: its "[fault]"
// checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\cloud_t2_hireling_row.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_hireling_row', ['data/libs/systems/hireling.lua' => '1ce50bcf'], ['[fault]']));
