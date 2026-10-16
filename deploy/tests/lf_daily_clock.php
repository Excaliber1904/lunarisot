<?php
// The Lua fixes chat (2026-10-16, part A; engine chat M's finding (205)): the datapack's Lua copies of the daily-save
// arithmetic keep each day's own daylight-saving time. Runs deploy/tests/lf_daily_clock.lua (LuaJIT, the clock stubbed
// in US Eastern) on the files as they are and on the files before the fix (f1be9fae: its "[dst]" checks fail there).
// No server or database needed.
//   tools\php\php.exe deploy\tests\lf_daily_clock.php
require __DIR__ . '/qb_lib.php';
// the VPS's zone (America/New_York); the C runtime takes TZ's US rules, and the test's first checks prove the zone
putenv('TZ=EST5EDT');
exit(qbRun('lf_daily_clock', [
	'data/libs/functions/functions.lua' => 'f1be9fae',
	'data-otservbr-global/lib/quests/grimvale.lua' => 'f1be9fae',
	'data/libs/systems/anti_bot.lua' => 'f1be9fae',
], ['[dst]']));
