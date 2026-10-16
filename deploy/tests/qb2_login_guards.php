<?php
// The second quality backlog chat (2026-10-15, part A; finding (7) of "Findings (the quality backlog chat, 2026-10-15)",
// lesson L70): the login and logout events outside the quest folders let the login or the logout through when their
// library is missing or throws, log each distinct error once a start and say what was left undone.
// deploy/tests/qb2_login_guards.lua runs them with LuaJIT and stubs; this runs it on the files as they are (every check
// passes) and on the files before the fix (the "[fault]" checks fail there: a refused login or logout, or an error not
// logged), and checks that server/ and deploy/server-overrides/ agree. No server or database needed.
//   tools\php\php.exe deploy\tests\qb2_login_guards.php
declare(strict_types=1);
require __DIR__ . '/qb_lib.php';

// the files, in the order qb2_login_guards.lua takes them, and the commit before the fix
$before = '21589f9c';
exit(qbRun('qb2_login_guards', [
	'data/scripts/creaturescripts/player/adventure_blessing.lua' => $before,
	'data/scripts/creaturescripts/player/login.lua' => $before,
	'data/scripts/creaturescripts/player/lunaris_autoloot_option.lua' => $before,
	'data/scripts/creaturescripts/player/tibiaot_forge_prices.lua' => $before,
	'data/scripts/creaturescripts/player/tibiaot_hall_of_fame.lua' => $before,
	'data/scripts/creaturescripts/player/tibiaot_level_stats.lua' => $before,
	'data/scripts/creaturescripts/player/tibiaot_moon_hunts.lua' => $before,
	'data/scripts/creaturescripts/player/tibiaot_welcome.lua' => $before,
	'data/scripts/systems/concoctions.lua' => $before,
	'data/scripts/systems/phase_regalia.lua' => $before,
	'data-otservbr-global/scripts/creaturescripts/customs/reward_exercise.lua' => $before,
	'data-otservbr-global/scripts/creaturescripts/others/login.lua' => $before,
	'data/scripts/creaturescripts/familiar/on_logout.lua' => $before,
	'data/scripts/creaturescripts/familiar/on_login.lua' => $before,
	'data/scripts/creaturescripts/player/tibiaot_gm_digest.lua' => $before,
], ['[fault]']));
