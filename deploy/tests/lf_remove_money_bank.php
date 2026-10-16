<?php
// The Lua fixes chat (2026-10-16, part B1; engine chat M's finding (172)): Player.removeMoneyBank pays with the engine's
// own payment (coins, then the bank, in one step) and answers with its answer; no absolute bank write. Runs
// deploy/tests/lf_remove_money_bank.lua (LuaJIT, a stand-in player modelled on engine m02's Game::removeMoney) on the
// file as it is and on the file before the fix (1c7ffa96: its "[race]", "[answer]" and "[round]" checks fail there). No server or
// database needed.
//   tools\php\php.exe deploy\tests\lf_remove_money_bank.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('lf_remove_money_bank', ['data/libs/functions/player.lua' => '1c7ffa96'], ['[race]', '[answer]', '[round]']));
