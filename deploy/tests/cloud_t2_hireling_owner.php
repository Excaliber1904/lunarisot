<?php
// Cloud T2 (2026-10-17; finding T2-10 of deploy/reviews/cloud/t2/FINDINGS.md): at the start, a hireling whose owner
// cannot be loaded no longer stops the hirelings after it from being placed. Runs deploy/tests/cloud_t2_hireling_owner.lua
// (LuaJIT) on the file as it is and on the file before the fix (1ce50bcf: its "[fault]" checks fail there).
//   tools\php\php.exe deploy\tests\cloud_t2_hireling_owner.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_hireling_owner', ['data/libs/systems/hireling.lua' => '1ce50bcf'], ['[fault]']));
