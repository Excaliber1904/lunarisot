<?php
// Cloud T2 (2026-10-17; finding T2-07 of deploy/reviews/cloud/t2/FINDINGS.md): the Kraknaknork fight's 5-minute end
// moves only a player still in the throne room (it took a rookie who had died there from the temple back into the orc
// fortress). Runs deploy/tests/cloud_t2_rookie_boss_timer.lua (LuaJIT, the room's block alone with stand-ins) on the
// file as it is and on the file before the fix (1ce50bcf: its "[fault]" check fails there). No server needed.
//   tools\php\php.exe deploy\tests\cloud_t2_rookie_boss_timer.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_rookie_boss_timer', ['data-otservbr-global/scripts/quests/the_rookie_guard/mission12_into_fortress.lua' => '1ce50bcf'], ['[fault]']));
