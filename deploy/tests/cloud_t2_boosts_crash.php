<?php
// Cloud T2 (2026-10-17; finding T2-04 of deploy/reviews/cloud/t2/FINDINGS.md): the daily boosts' start-up step resets
// the boosted boss's cooldowns once per server day even across a crash (its guard was a global key, written only at the
// next hourly save). Runs deploy/tests/cloud_t2_boosts_crash.lua (LuaJIT, the key-value store's memory lost by a
// "crash", the database's rows kept) on the file as it is and on the file before the fix (1ce50bcf: its "[fault]"
// checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\cloud_t2_boosts_crash.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_boosts_crash', ['data/libs/systems/daily_boosts.lua' => '1ce50bcf'], ['[fault]']));
