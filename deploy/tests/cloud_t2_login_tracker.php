<?php
// Cloud T2 (2026-10-17; finding T2-08 of deploy/reviews/cloud/t2/FINDINGS.md): the login loads the tracked quest
// missions under pcall (an error in a mission's text, from our Quest Log catalog, refused every login of a character
// tracking it). Runs deploy/tests/cloud_t2_login_tracker.lua (LuaJIT, a tracker that throws) on the file as it is and
// on the file before the fix (1ce50bcf: its "[fault]" checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\cloud_t2_login_tracker.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_login_tracker', ['data/scripts/creaturescripts/player/login.lua' => '1ce50bcf'], ['[fault]']));
