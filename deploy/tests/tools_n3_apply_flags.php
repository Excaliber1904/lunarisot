<?php
// tools/npc-audit/n3-apply.php keeps an NPC's own trade flag (quest lane 1, P0-G, 2026-10-07): it wrote "true, true,
// true" on every normal NPC's FocusModule line, so an NPC whose own code answers "trade" (Sandomo: clusters for
// inquisition gold, flag false) got the library's trade keyword, which answers first and, without a shop, says
// nothing. The test builds a small repository in the temp folder: two NPC files (trade off, trade on) in server/ and
// deploy/server-overrides/, a spec with one plain topic each; after n3-apply both files keep their trade flag, the
// greeting and farewell flags are on, and the N3 block is written.
// Usage: tools\php\php.exe deploy\tests\tools_n3_apply_flags.php [<the n3-apply.php to test>]
// Run by deploy/tests/tools-suite.ps1. Exit code 1 on a failure.
$root = dirname(__DIR__, 2);
$tool = $argv[1] ?? ($root . '/tools/npc-audit/n3-apply.php');
$php = $root . '/tools/php/php.exe';
$failed = 0;
function check(bool $ok, string $text): void {
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) { $failed++; }
}
function removeTree(string $dir): void {
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		$f->isDir() ? rmdir($f->getPathname()) : unlink($f->getPathname());
	}
	rmdir($dir);
}

$repo = sys_get_temp_dir() . '/n3-flags-' . getmypid();
foreach (['server/data-otservbr-global/npc', 'deploy/server-overrides/data-otservbr-global/npc', 'deploy/tests', 'deploy/n3/src/tibiawiki'] as $d) {
	@mkdir("$repo/$d", 0777, true);
}
// (n3-apply checks the highlights first, playtest chat A's A2: both NPCs' TibiaWiki pages looked up, none there)
file_put_contents("$repo/deploy/n3/src/tibiawiki/SOURCES.tsv", "title\tpage\trevision\ttimestamp\tsha256\n"
	. "Tradeoff/Transcripts\t\tmissing\t2026-10-14T00:00:00Z\t\nTradeon/Transcripts\t\tmissing\t2026-10-14T00:00:00Z\t\n");
$npc = fn(string $name, string $trade) => <<<LUA
local npcConfig = { name = "$name" }
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
local function creatureSayCallback(npc, creature, type, message)
	if MsgContains(message, "trade") then
		npcHandler:say("my own trade", npc, creature)
	end
	return true
end
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, $trade)

LUA;
foreach (['tradeoff' => 'false', 'tradeon' => 'true'] as $file => $trade) {
	foreach (['server', 'deploy/server-overrides'] as $base) {
		file_put_contents("$repo/$base/data-otservbr-global/npc/$file.lua", $npc($file, $trade));
	}
}
$spec = ['city' => 'Flag test', 'npcs' => [
	['name' => 'Tradeoff', 'file' => 'tradeoff.lua', 'greet' => 'Hello.', 'keywords' => [['words' => ['job'], 'text' => 'A test.']]],
	// (testAt: where the generated test's bot stands instead of beside the NPC; playtest chat A, the Lizard Tunnel Guards)
	['name' => 'Tradeon', 'file' => 'tradeon.lua', 'greet' => 'Hello.', 'keywords' => [['words' => ['job'], 'text' => 'A test.']], 'testAt' => [32000, 31000, 7]],
]];
file_put_contents("$repo/spec.json", json_encode($spec));

$out = (string)shell_exec('"' . $php . '" "' . $tool . '" "' . $repo . '" "' . $repo . '/spec.json" 2>&1');
check(str_contains($out, 'written  tradeoff.lua') && str_contains($out, 'written  tradeon.lua'), 'n3-apply wrote both NPC files (' . trim(str_replace("\n", '; ', $out)) . ')');
$off = (string)@file_get_contents("$repo/server/data-otservbr-global/npc/tradeoff.lua");
$on = (string)@file_get_contents("$repo/server/data-otservbr-global/npc/tradeon.lua");
check(str_contains($off, 'npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, false)'), 'an NPC with its own "trade" keeps the trade flag off');
check(str_contains($on, 'npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)'), 'an NPC with the trade flag on keeps it on');
check(str_contains($off, '-- N3 BEGIN') && str_contains($off, '"job"') && str_contains($off, 'MESSAGE_GREET, "Hello."'), 'the N3 block is written (its keyword, its greeting)');
check($off === (string)@file_get_contents("$repo/deploy/server-overrides/data-otservbr-global/npc/tradeoff.lua"), 'both copies the same');
$test = (string)@file_get_contents((glob("$repo/deploy/tests/n3_*.lua") ?: [''])[0]);
check(preg_match('/npc = "Tradeon".*?\}, at = Position\(32000, 31000, 7\) \},/s', $test) === 1 && preg_match('/npc = "Tradeoff", lines = \{.*?\n\t\} \},/s', $test) === 1, 'the generated test stands the bot at testAt for that NPC only');
removeTree($repo);
echo $failed ? "tools_n3_apply_flags: $failed failed\n" : "tools_n3_apply_flags: all passed\n";
exit($failed ? 1 : 0);
