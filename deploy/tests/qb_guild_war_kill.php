<?php
// The quality backlog chat (2026-10-15, part D2; the quality review's (7), lessons L18 and L01): a guild war kill is
// recorded and scored. Runs deploy/tests/qb_guild_war_kill.lua (LuaJIT, a stand-in database) on death.lua as it is and
// on the file before the fix (b97d7bec: its "[war kill]" checks fail there). No server or database needed.
//   tools\php\php.exe deploy\tests\qb_guild_war_kill.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_guild_war_kill', ['data/scripts/creaturescripts/player/death.lua' => 'b97d7bec'], ['[war kill]']));
