<?php
// The quality backlog chat (2026-10-15, part D3; the quality review's (10)): /playericon's timers keep the GM's id, not
// the Player object. Runs deploy/tests/qb_icon_timers.lua (LuaJIT, stubs) on the file as it is and on the file before
// the fix (2b3cd7b6: its "[logout]" check fails there). No server or database needed.
//   tools\php\php.exe deploy\tests\qb_icon_timers.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_icon_timers', ['data/scripts/talkactions/god/icons_functions.lua' => '2b3cd7b6'], ['[logout]']));
