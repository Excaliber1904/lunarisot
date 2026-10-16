<?php
// The Lua fixes chat (2026-10-16; the quality backlog chat's (5), part D1): the pronoun helpers answer for every pronoun
// (the unset one, the database's default, raised an error), the wrappers pass their arguments in the helpers' order, and
// the marriage line knows who looks. Runs deploy/tests/lf_pronouns.lua (LuaJIT) on the files as they are and on the files
// before the fix (e1e72a22: its "[pronoun]" and "[marriage]" checks fail there). No server needed.
//   tools\php\php.exe deploy\tests\lf_pronouns.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('lf_pronouns', [
	'data/libs/functions/pronouns.lua' => 'e1e72a22',
	'data/libs/functions/player.lua' => 'e1e72a22',
], ['[pronoun]', '[marriage]']));
