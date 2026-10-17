<?php
// Cloud T2 (2026-10-17; finding T2-05 of deploy/reviews/cloud/t2/FINDINGS.md): the guild leader's !outfit dresses only
// members in an outfit of their own (it saved a member's disguise, a monster's or an item's look, as their outfit for
// good). Runs deploy/tests/cloud_t2_guild_outfit.lua (LuaJIT, stand-in members whose shown and saved outfits differ as
// in Canary) on the file as it is and on the file before the fix (1ce50bcf: its "[fault]" checks fail there). No server
// or database needed.
//   tools\php\php.exe deploy\tests\cloud_t2_guild_outfit.php
require __DIR__ . '/qb_lib.php';
exit(qbRun('cloud_t2_guild_outfit', ['data/scripts/talkactions/player/tibiaot_commands.lua' => '1ce50bcf'], ['[fault]']));
