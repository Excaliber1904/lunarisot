<?php
// The quality backlog chat (2026-10-15, part C3; the quality review's (4), lesson L14): the minute's VIP sync reads the
// online accounts in one query, a failed read takes no VIP away, the cache stays bounded and one bad character does not
// stop the pass. Runs deploy/tests/qb_vip_sync.lua (LuaJIT, a stand-in database that counts its queries) on the files
// as they are and on the files before the fix (their fault checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\qb_vip_sync.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_vip_sync', ['data/libs/systems/vip.lua' => 'e68f2196', 'data/scripts/globalevents/tibiaot_vip_sync.lua' => 'fe13b680'], ['[queries]', '[failed read]', '[bounded]', '[one bad character]']));
