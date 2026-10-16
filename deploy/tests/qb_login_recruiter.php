<?php
// The quality backlog chat (2026-10-15, part C5; the quality review's (6)): the login's recruiter outfit block frees its
// result and reads the account by the player's own id. Runs deploy/tests/qb_login_recruiter.lua (LuaJIT, stubs) on the
// file as it is and on the file before the fix (1dfce59b: its "[leak]" and "[lookup]" checks fail there). No server or
// database needed.
//   tools\php\php.exe deploy\tests\qb_login_recruiter.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_login_recruiter', ['data/scripts/creaturescripts/player/login.lua' => '1dfce59b'], ['[leak]', '[lookup]']));
