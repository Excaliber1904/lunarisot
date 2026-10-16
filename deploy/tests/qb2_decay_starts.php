<?php
// The second quality backlog chat (2026-10-15, part B; finding (108)'s rest, lesson L60): items scripts make start the
// decay real Tibia gives them (the Dawnport shovel's broken shells, Grimvale's vial of liquid silver, Chayenne's
// enchanted dracoyle statue, the lion's mane flower), Lion's Rock's bush grows back by its square, and the moonlight
// crystals make the enchanted werewolf helmet chosen at Maeryn in its resting form, whose items.xml entries carry
// CipSoft's skills, vocations and the head slot's equip event. deploy/tests/qb2_decay_starts.lua runs them with LuaJIT
// and stubs; this runs it on the files as they are (every check passes) and on the files before the fix (the "[fault]"
// checks fail there), and checks that server/ and deploy/server-overrides/ agree. No server or database needed; that a
// started decay and a worn helmet's change run in the engine is qb2_decay_server.lua's (server 2).
//   tools\php\php.exe deploy\tests\qb2_decay_starts.php
declare(strict_types=1);
require __DIR__ . '/qb_lib.php';

// the files, in the order qb2_decay_starts.lua takes them, and the commit before the fix
$before = '21589f9c';
exit(qbRun('qb2_decay_starts', [
	'data-otservbr-global/scripts/actions/object/moonlight_crystals.lua' => $before,
	'data-otservbr-global/scripts/lib/register_actions.lua' => $before,
	'data-otservbr-global/scripts/quests/chayenne_realm/actions_reward.lua' => $before,
	'data-otservbr-global/scripts/quests/lions_rock/actions_lions_rock.lua' => $before,
	'data/items/items.xml' => $before,
], ['[fault]']));
