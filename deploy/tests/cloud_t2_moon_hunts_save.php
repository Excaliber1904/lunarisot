<?php
// Cloud T2 (2026-10-17; finding T2-02 of deploy/reviews/cloud/t2/FINDINGS.md): a Moon Hunts purchase and a claim save
// the player after what they give (the Marks were in the database at once, the goods and the experience only in memory
// until the next save). Runs deploy/tests/cloud_t2_moon_hunts_save.lua (LuaJIT, a stand-in player that counts what it
// was given since its last save) on the file as it is and on the file before the fix (1ce50bcf: its "[fault]" checks
// fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\cloud_t2_moon_hunts_save.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_moon_hunts_save', ['data/libs/systems/moon_hunts.lua' => '1ce50bcf'], ['[fault]']));
