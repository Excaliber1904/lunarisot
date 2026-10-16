<?php
// The Lua fixes chat (2026-10-16, part C1; engine chat M's finding (213), Astra 03's (2)): a rule-violation report's
// target must be a character name before any file path is made, and the "already reported" check reads the file the
// report writes. Runs deploy/tests/lf_report_path.lua (LuaJIT, io.open and FS stand-ins) on the file as it is and on the
// file before the fix (ed43cd55: its "[dup]", "[path]" and "[output]" checks fail there). No server needed.
//   tools\php\php.exe deploy\tests\lf_report_path.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('lf_report_path', ['data/events/scripts/player.lua' => 'ed43cd55'], ['[dup]', '[path]', '[output]']));
