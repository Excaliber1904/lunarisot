<?php
// The second quality backlog chat (2026-10-15, part C3; finding (8) of "Findings (the quality backlog chat,
// 2026-10-15)"): Soul War's Ebb and Flow keeps the pools' pending changes through a save and drops them at the shutdown.
// deploy/tests/qb2_soulwar_save.lua runs the file with LuaJIT and stubs; this runs it on the file as it is (every check
// passes) and on the file before the fix (the "[fault]" checks fail there), and checks that server/ and
// deploy/server-overrides/ agree. No server or database needed.
//   tools\php\php.exe deploy\tests\qb2_soulwar_save.php
declare(strict_types=1);
require __DIR__ . '/qb_lib.php';

exit(qbRun('qb2_soulwar_save', [
	'data-otservbr-global/scripts/quests/soul_war/globalevent-ebb_and_flow_change_maps.lua' => '21589f9c',
], ['[fault]']));
