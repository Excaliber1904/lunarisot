<?php
// The quality backlog chat (2026-10-15, part D4; finding (108), lesson L60): the fields three quest scripts make start
// their decay. Runs deploy/tests/qb_field_decay.lua (LuaJIT, stubs) on the files as they are and on the files before the
// fix (their "[decay]" checks fail there); on the server, qb_field_decay_server.lua checks the engine's half. No server
// or database needed.
//   tools\php\php.exe deploy\tests\qb_field_decay.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('qb_field_decay', [
	'data-otservbr-global/scripts/quests/others/actions_fire_bug.lua' => 'dd566bd7',
	'data-otservbr-global/scripts/quests/the_outlaw_camp/actions_power_burn.lua' => '2b3cd7b6',
	'data-otservbr-global/scripts/quests/the_paradox_tower/movement_sacrifice_skulls.lua' => '2d09f9d0',
], ['[decay]']));
