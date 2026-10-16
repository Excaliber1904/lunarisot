<?php
// The Lua fixes chat (2026-10-16; the quality gate chat's (4)): the potions', Jean Pierre's dishes' and Mentor Other's buffs
// set their sub-ids by the engine's names (AttrSubId_*), one per skill; the bare names were nil (sub-id 0 for all).
// Runs deploy/tests/lf_condition_subids.lua (LuaJIT, stand-ins) on the files as they are and on the files before the fix
// (92d4c5ab: its "[subid]" checks fail there). No server needed.
//   tools\php\php.exe deploy\tests\lf_condition_subids.php
require __DIR__ . '/qb_lib.php';
$files = [];
foreach (['actions/items/potions', 'actions/items/carrot_cake', 'actions/items/demonic_candy_ball', 'actions/items/northern_fishburger', 'actions/items/roasted_dragon_wings', 'actions/items/tropical_fried_terrorbird', 'actions/items/veggie_casserole', 'spells/support/mentor_other'] as $f) {
	$files["data/scripts/$f.lua"] = '92d4c5ab';
}
exit(qbRun('lf_condition_subids', $files, ['[subid]']));
