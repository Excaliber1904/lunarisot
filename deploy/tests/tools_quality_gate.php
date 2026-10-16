<?php
// The quality gate's own test (the quality gate chat, 2026-10-15; lesson L31: break each check on purpose and see it
// fail): for every check of tools/quality-gate/gate.php, a failure seeded in a scratch file or folder the gate is
// pointed at, the gate's exit code and the message that names the check and the seed; then the seed taken out and the
// check passing. Also the known-failures file (a known line passes, an unseen one is "gone", a key is a line's text
// not its number), a test named only in a comment, the server tier's list. No server, no bot; writes only in its own
// temporary folder. In deploy/tests/tools-suite.ps1.
//   tools\php\php.exe deploy\tests\tools_quality_gate.php
// Prints PASS and FAIL lines, exit 1 on a failure. About 20 s (the quest audit's seeded run is 7 s).

declare(strict_types=1);
// (QUALITY_GATE_ROOT: the repository, when a copy of this test runs from elsewhere, as the gate's own variable)
$ROOT = str_replace('\\', '/', getenv('QUALITY_GATE_ROOT') ?: dirname(__DIR__, 2));
$PHP = PHP_BINARY;
// (QUALITY_GATE_DIR: a copy of tools/quality-gate to test instead, the mutation check's; the shared files stay as they are)
$GATEDIR = str_replace('\\', '/', getenv('QUALITY_GATE_DIR') ?: "$ROOT/tools/quality-gate");
$GATE = "$GATEDIR/gate.php";
$GIT = "$ROOT/tools/git/cmd/git.exe";
// (IMPROVEMENT_TOOLS_DIR: a copy of tools/improvement to test the gate's checks of it with, before its commit)
$IMPROVE = str_replace('\\', '/', getenv('IMPROVEMENT_TOOLS_DIR') ?: "$ROOT/tools/improvement");
require "$GATEDIR/lib.php";

$TMP = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_quality_gate_' . getmypid();
@mkdir($TMP, 0777, true);
register_shutdown_function(function () use ($TMP) { rmTree($TMP); });

$fails = 0;
$passes = 0;
function check(bool $ok, string $what): void
{
	global $fails, $passes;
	if ($ok) { $passes++; echo "PASS $what\n"; } else { $fails++; echo "FAIL $what\n"; }
}

function rmTree(string $d): void
{
	if (!is_dir($d)) return;
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($d, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
	foreach ($it as $f) $f->isDir() ? @rmdir($f->getPathname()) : @unlink($f->getPathname());
	@rmdir($d);
}

function put(string $path, string $text): string
{
	if (!is_dir(dirname($path))) mkdir(dirname($path), 0777, true);
	file_put_contents($path, $text);
	return $path;
}

// runs the gate with these options; returns [exit code, output]
$runN = 0;
function gate(array $args): array
{
	global $PHP, $GATE, $TMP, $runN;
	$runN++;
	$out = "$TMP/run$runN";
	$log = "$TMP/run$runN.txt";
	$p = proc_open(array_merge([$PHP, $GATE, "--out=$out"], $args), [0 => ['pipe', 'r'], 1 => ['file', $log, 'w'], 2 => ['redirect', 1]], $pipes);
	fclose($pipes[0]);
	$rc = proc_close($p);
	return [$rc, (string)file_get_contents($log)];
}

// "FAIL <id>" (or WARN/PASS/SKIP) is the check's own result line
function line(string $out, string $id): string
{
	return preg_match('/^(PASS|FAIL|WARN|SKIP) +' . preg_quote($id, '/') . ' .*$/m', $out, $m) ? $m[0] : '';
}

function expectFail(array $r, string $id, string $seed, string $what): void
{
	[$rc, $out] = $r;
	$l = line($out, $id);
	check($rc === 1 && str_starts_with($l, "FAIL $id") && preg_match('/^ +new: .*' . preg_quote($seed, '/') . '/m', $out) === 1,
		"$what: the gate exits 1, \"FAIL $id\", and names the seed ($seed)" . ($rc === 1 ? '' : " [exit $rc]") . ($l === '' ? ' [no result line]' : ''));
}

function expectPass(array $r, string $id, string $what): void
{
	[$rc, $out] = $r;
	check($rc === 0 && str_starts_with(line($out, $id), "PASS $id"), "$what: the seed taken out, \"PASS $id\"" . ($rc === 0 ? '' : " [exit $rc: " . trim(line($out, $id)) . ']'));
}

$empty = put("$TMP/known-empty.txt", "# nothing known\n");
$realKnown = "$ROOT/deploy/tests/quality-gate-known.txt";

// ---- 1. records: a decision number used twice
$plan = file_get_contents("$ROOT/deploy/LAUNCH-PLAN.md");
check(preg_match('/^\| D1 \|.*$/m', $plan, $d1) === 1, 'records: the tracker has a D1 row to copy');
$seeded = put("$TMP/plan-seeded.md", str_replace($d1[0], $d1[0] . "\n" . $d1[0], $plan));
expectFail(gate(['--only=records', "--known=$empty", "--plan=$seeded"]), 'records', 'D1', 'records (L25)');
expectPass(gate(['--only=records', "--known=$empty", '--plan=' . put("$TMP/plan-clean.md", $plan)]), 'records', 'records');

// ---- 2. storage: a reference to a storage path that does not exist
$sdir = "$TMP/storage-seeded";
put("$sdir/seed.lua", "local v = Storage.QualityGateSeedMissing\nreturn v\n");
expectFail(gate(['--only=storage', "--known=$empty", "--storage-dirs=$sdir"]), 'storage', 'Storage.QualityGateSeedMissing', 'storage');
put("$TMP/storage-clean/ok.lua", "local v = 1\nreturn v\n");
expectPass(gate(['--only=storage', "--known=$empty", "--storage-dirs=$TMP/storage-clean"]), 'storage', 'storage');

// ---- 3. quest-audit: against an empty baseline every known problem is new; and the mapaudit rebuild guard
$r = gate(['--only=quest-audit', "--known=$empty", '--quest-audit-baseline=' . put("$TMP/qa-baseline.tsv", "check\tkey\tpointer\n")]);
expectFail($r, 'quest-audit', '[', 'quest-audit (an empty baseline)');
put("$TMP/mapaudit/mapaudit.exe", 'old');
touch("$TMP/mapaudit/mapaudit.exe", time() - 3600);
put("$TMP/mapaudit/main.go", 'package main');
[$rc, $out] = gate(['--only=quest-audit', "--known=$empty", "--mapaudit-dir=$TMP/mapaudit"]);
check($rc === 1 && str_contains($out, 'would rebuild it'), 'quest-audit: a mapaudit.exe older than its source stops the check before quest-audit writes into tools\\mapaudit');

// ---- 4. Lua syntax
$bad = put("$TMP/lua/seed_bad.lua", "local x = = 1\n");
$good = put("$TMP/lua/seed_good.lua", "local x = 1\nreturn x\n");
expectFail(gate(['--only=lua-syntax', "--known=$empty", "--files=$bad;$good"]), 'lua-syntax', 'seed_bad.lua', 'lua-syntax');
expectPass(gate(['--only=lua-syntax', "--known=$empty", "--files=$good"]), 'lua-syntax', 'lua-syntax');

// ---- 5. PHP syntax
$bad = put("$TMP/php/seed_bad.php", "<?php\n\$x = ;\n");
$good = put("$TMP/php/seed_good.php", "<?php\n\$x = 1;\n");
expectFail(gate(['--only=php-syntax', "--known=$empty", "--files=$bad,$good"]), 'php-syntax', 'seed_bad.php', 'php-syntax');
expectPass(gate(['--only=php-syntax', "--known=$empty", "--files=$good"]), 'php-syntax', 'php-syntax');

// ---- 6. luacheck: a new warning; known by its line's text, also after a line is added above it; an unseen known line
$lc = put("$TMP/lc/seed_lc.lua", "local a, b = 1, 2\nif not (a == b) then print(a) end\n");
$r = gate(['--only=luacheck', "--known=$empty", '--luacheck-any', "--files=$lc"]);
expectFail($r, 'luacheck', 'W581', 'luacheck (a new warning)');
$key = 'W581 :: if not (a == b) then print(a) end';
check(str_contains($r[1], $key), 'luacheck: the key is the file, the code and the line\'s text');
$knownLc = put("$TMP/known-lc.txt", "luacheck " . qgRel2($lc) . " :: $key | seeded\nluacheck nowhere.lua :: W511 :: return true | an old one\n");
put($lc, "-- a line added above it\nlocal a, b = 1, 2\nif not (a == b) then print(a) end\n");
[$rc, $out] = gate(['--only=luacheck', "--known=$knownLc", '--luacheck-any', "--files=$lc"]);
check($rc === 0 && str_contains(line($out, 'luacheck'), '1 known'), 'luacheck: a known warning passes as known after a line was added above it (the key is not a line number)');
check(!str_contains($out, 'gone (no longer seen'), 'luacheck: a check of some files only reports nothing "gone" (it did not look at the rest)');
put($lc, "local a, b = 1, 2\nif a ~= b then print(a) end\n");
expectPass(gate(['--only=luacheck', "--known=$empty", '--luacheck-any', "--files=$lc"]), 'luacheck', 'luacheck');

// ---- 6b. part B: our config (Canary's and the datapack's globals), the baseline, the lessons' three rules
$cfgSeeds = [
	'an undefined global (a typo of Game)' => ["local n = Gaem.getPlayerCount()\nreturn n\n", 'W113 :: local n = Gaem.getPlayerCount()'],
	'a key twice in one table (W314)' => ["local t = { a = 1, a = 2 }\nreturn t\n", 'W314 :: local t = { a = 1, a = 2 }'],
	'L16: "and nil or"' => ["local function f(c, x) return c and nil or x end\nreturn f\n", 'L16 :: local function f(c, x) return c and nil or x end'],
	'finding (141): a field assigned twice at the top' => ["O = {}\nO.ENUSAT = 1\nO.ENUSAT = \"Enusat\"\nreturn O\n", 'F141 :: O.ENUSAT = "Enusat"'],
];
foreach ($cfgSeeds as $what => [$src, $seed]) {
	$p = put("$TMP/lc2/" . substr(md5($what), 0, 8) . '.lua', $src);
	expectFail(gate(['--only=luacheck', "--known=$empty", '--luacheck-any', "--files=$p"]), 'luacheck', $seed, "luacheck ($what)");
}
$fine = put("$TMP/lc2/fine.lua", "local n = Game.getPlayerCount()\nlocal p = Player(1)\nif p then p:addItem(ITEM_GOLD_COIN, 1) end\nif table.contains({ 1 }, n) then addEvent(function() end, 1) end\nreturn n\n");
expectPass(gate(['--only=luacheck', "--known=$empty", '--luacheck-any', "--files=$fine"]), 'luacheck', "luacheck (Canary's classes, constants, global functions and the datapack's table.contains are known)");
$bl = put("$TMP/lc2-baseline.txt", "# a baseline\n" . qgRel2("$TMP/lc2/" . substr(md5('an undefined global (a typo of Game)'), 0, 8) . '.lua') . " :: W113 :: local n = Gaem.getPlayerCount()\n");
expectPass(gate(['--only=luacheck', "--known=$empty", '--luacheck-any', "--luacheck-baseline=$bl", '--files=' . "$TMP/lc2/" . substr(md5('an undefined global (a typo of Game)'), 0, 8) . '.lua']), 'luacheck', 'luacheck (a warning in the baseline is known)');
// L41: a keyword without the whole-word matcher, in an NPC file, on an added line (a file git does not track: all added)
$npc = put("$TMP/npc/seed_npc.lua", "keywordHandler:addKeyword({ \"job\", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = \"I am a seed.\" })\nkeywordHandler:addKeyword({ \"rat\" }, StdModule.say, { npcHandler = npcHandler, text = \"Squeak.\" })\n");
$r = gate(['--only=luacheck', "--known=$empty", '--luacheck-any', "--files=$npc"]);
expectFail($r, 'luacheck', 'L41 :: keywordHandler:addKeyword({ "rat" }', 'luacheck (L41: a plain keyword in an NPC file)');
check(!str_contains($r[1], 'L41 :: keywordHandler:addKeyword({ "job"'), 'luacheck (L41): a keyword with the whole-word matcher passes');
// which lines a diff adds (L41 asks only those)
$added = qgAddedLines("diff --git a/x b/x\n@@ -3 +3,2 @@\n-old\n+new\n+new2\n@@ -10,2 +12 @@\n-a\n-b\n+c\n@@ -20 +20,0 @@\n-gone\n");
check(array_keys($added) === [3, 4, 12], 'qgAddedLines: the lines a -U0 diff adds (3, 4, 12; a pure removal adds none)');

function qgRel2(string $p): string
{
	global $ROOT;
	$p = str_replace('\\', '/', $p);
	return stripos($p, "$ROOT/") === 0 ? substr($p, strlen($ROOT) + 1) : $p;
}

// ---- 7. shellcheck: a new warning beside the tracked scripts' known ones
$sh = put("$TMP/sh/seed.sh", "#!/bin/bash\nUNUSED_SEED=1\n");
expectFail(gate(['--only=shellcheck', "--known=$realKnown", "--files=$sh"]), 'shellcheck', 'SC2034 :: UNUSED_SEED=1', 'shellcheck');
put($sh, "#!/bin/bash\necho ok\n");
expectPass(gate(['--only=shellcheck', "--known=$realKnown", "--files=$sh"]), 'shellcheck', 'shellcheck');

// ---- 8. overrides: on disk (a differing and a missing copy), and in git's index while the disk is equal (L12's case)
$ov = "$TMP/ov/deploy/server-overrides";
$sv = "$TMP/ov/server";
put("$ov/data/a.lua", "same\n");
put("$sv/data/a.lua", "same\n");
put("$ov/data/b.lua", "ours\n");
put("$sv/data/b.lua", "older\n");
put("$ov/data/c.lua", "only here\n");
$r = gate(['--only=overrides', "--known=$empty", '--all', '--no-index', "--overrides=$ov", "--server=$sv"]);
expectFail($r, 'overrides', 'data/b.lua :: differs on disk', 'overrides (a copy that differs)');
check(str_contains($r[1], 'data/c.lua :: missing on disk'), 'overrides: a copy that is missing is named');
// with a file scope, a pair outside it that differs is another chat's edit in progress: noted, not failed
expectFail(gate(['--only=overrides', "--known=$empty", "--files=$ov/data/b.lua", '--no-index', "--overrides=$ov", "--server=$sv"]), 'overrides', 'data/b.lua :: differs on disk', 'overrides (the differing file in the scope)');
[$rc, $out] = gate(['--only=overrides', "--known=$empty", "--files=$ov/data/a.lua", '--no-index', "--overrides=$ov", "--server=$sv"]);
check($rc === 0 && str_contains($out, 'note: outside the scope, not failed') && str_contains($out, 'data/b.lua :: differs on disk'), 'overrides: a differing pair outside the file scope is a note, not a failure');
unlink("$ov/data/c.lua");
put("$sv/data/b.lua", "ours\n");
expectPass(gate(['--only=overrides', "--known=$empty", '--all', '--no-index', "--overrides=$ov", "--server=$sv"]), 'overrides', 'overrides (disk)');
// a scratch repository: both copies staged as "v1", then both changed on disk to "v2" and only the override staged
$repo = "$TMP/repo";
put("$repo/deploy/server-overrides/data/x.lua", "v1\n");
put("$repo/server/data/x.lua", "v1\n");
$g = fn(array $a) => proc_close(proc_open(array_merge([$GIT, '-C', $repo], $a), [0 => ['pipe', 'r'], 1 => ['file', "$TMP/git.txt", 'a'], 2 => ['file', "$TMP/git.txt", 'a']], $pp));
$g(['init', '-q']);
$g(['add', 'deploy/server-overrides/data/x.lua', 'server/data/x.lua']);
put("$repo/deploy/server-overrides/data/x.lua", "v2\n");
put("$repo/server/data/x.lua", "v2\n");
$g(['add', 'deploy/server-overrides/data/x.lua']);
expectFail(gate(['--only=overrides', "--known=$empty", "--repo=$repo", "--overrides=$repo/deploy/server-overrides", "--server=$repo/server"]),
	'overrides', "data/x.lua :: differs in git's index", "overrides (L12: the commit would take one copy, the disk is equal)");
$g(['add', 'server/data/x.lua']);
expectPass(gate(['--only=overrides', "--known=$empty", "--repo=$repo", "--overrides=$repo/deploy/server-overrides", "--server=$repo/server"]), 'overrides', 'overrides (index)');

// ---- 9. orphans: a test named only in a comment is in no runner; a run line's second test, a glob and a path count
$td = "$TMP/tests";
put("$td/run.ps1", "# the runner\n");
put("$td/tools-suite.ps1", "<#\nseed_block_only, in a block comment\n#>\n\$tests = @(\n\t# seed_comment_only is mentioned here only\n\t'deploy\\tests\\seed_named.php'\n)\n");
put("$td/quest-regression.ps1", "\$Quests = @{ 'x' = @{ Tests = @('seed_setup') } }\n");
put("$td/npc-regression.ps1", "foreach (\$t in Get-ChildItem \"\$PSScriptRoot\\seed_glob_*.lua\") { }\n");
foreach (['website-suite.ps1', 'engine-suite.ps1', 'systems-suite.ps1', 'login-suite.ps1', 'release-suite.ps1'] as $f) put("$td/$f", "# empty\n");
put("$td/seed_named.php", "<?php\n// a test that names seed_php_comment in a comment only\n/* and seed_php_block in a block */\necho 'ok';\n");
put("$td/seed_comment_only.lua", "-- a test\n");
put("$td/seed_block_only.lua", "-- a test\n");
put("$td/seed_php_comment.lua", "-- a test\n");
put("$td/seed_php_block.lua", "-- a test\n");
put("$td/seed_setup.lua", "-- run.ps1 -Bots 1 -Seconds 20 seed_setup \"@say hi\" seed_check\n");
put("$td/seed_check.lua", "-- the check half\n");
put("$td/seed_glob_1.lua", "-- by the glob\n");
$orph = put("$TMP/orphans-empty.txt", "# none\n");
[$rc, $out] = gate(['--only=orphans', "--known=$empty", "--tests-dir=$td", "--orphans-known=$orph"]);
check($rc === 1 && str_starts_with(line($out, 'orphans'), 'FAIL orphans'), 'orphans: a new test in no runner fails (the owner\'s D118), "FAIL orphans"');
foreach (['seed_comment_only' => "a PowerShell # comment", 'seed_block_only' => 'a PowerShell <# #> block', 'seed_php_comment' => 'a PHP // comment', 'seed_php_block' => 'a PHP /* */ block'] as $seed => $where) {
	check(preg_match('/^ +new: ' . $seed . '\.lua$/m', $out) === 1, "orphans: a test named only in $where is in no runner");
}
check(!preg_match('/new: seed_(named|setup|check|glob_1)/', $out), "orphans: a runner's name, a run line's second test, a glob reach their tests");
// a tool says so in its first lines and is not listed; the same words further down count for nothing (R1, 2026-10-16)
put("$td/seed_tool.lua", "-- Tool: a rescue script, run by hand\n");
put("$td/seed_tool_php.php", "<?php\n// Tool: a generator, run by hand\n");
put("$td/seed_tool_late.lua", "-- a test\n--\n--\n--\n--\n--\n-- Tool: (on its seventh line)\n");
[$rc, $out] = gate(['--only=orphans', "--known=$empty", "--tests-dir=$td", "--orphans-known=$orph"]);
check(!str_contains($out, 'new: seed_tool.lua') && !str_contains($out, 'new: seed_tool_php.php'), 'orphans: a file whose first lines say "Tool:" is not listed (a Lua and a PHP comment)');
check(str_contains($out, 'new: seed_tool_late.lua'), '... and one that says it only on its seventh line is');
// a runner outside the tests folder (the Lunaris Client's *-run.ps1, its deep-test scenes) reaches the tests it names
put("$td/seed_client_side.lua", "-- a server half of a client test\n");
put("$TMP/ext/seed-run.ps1", "& run.ps1 -Bots 1 seed_client_side\n");
[$rc, $out] = gate(['--only=orphans', "--known=$empty", "--tests-dir=$td", "--orphans-known=$orph", "--extra-runners=$TMP/ext/*-run.ps1"]);
check(!str_contains($out, 'new: seed_client_side.lua'), 'orphans: a test a client runner names (outside the tests folder) is in a runner');
[$rc, $out] = gate(['--only=orphans', "--known=$empty", "--tests-dir=$td", "--orphans-known=$orph", "--extra-runners=$TMP/none/*-run.ps1"]);
check(str_contains($out, 'new: seed_client_side.lua'), '... and without that runner it is not');
expectPass(gate(['--only=orphans', "--known=$empty", "--tests-dir=$td", '--orphans-known=' . put("$TMP/orphans-known.txt", "# R1\nseed_comment_only.lua | test\nseed_block_only.lua | test\nseed_php_comment.lua | test\nseed_php_block.lua | test\nseed_client_side.lua | test\nseed_tool_late.lua | test\n")]), 'orphans', 'orphans (listed as known)');

// a test file git does not know yet (another chat's, not staged) is only noted; a tracked one fails (D118)
$repoO = "$TMP/orepo";
put("$repoO/deploy/tests/tools-suite.ps1", "\$tests = @(\n)\n");
put("$repoO/deploy/tests/seed_tracked_orphan.lua", "-- a test\n");
put("$repoO/deploy/tests/seed_untracked_orphan.lua", "-- a test\n");
$gitO = fn(array $a) => proc_close(proc_open(array_merge([$GIT, '-C', $repoO, '-c', 'user.name=t', '-c', 'user.email=t@t'], $a), [0 => ['pipe', 'r'], 1 => ['file', "$TMP/git.txt", 'a'], 2 => ['file', "$TMP/git.txt", 'a']], $pp));
$gitO(['init', '-q']);
$gitO(['add', 'deploy/tests/tools-suite.ps1', 'deploy/tests/seed_tracked_orphan.lua']);
$gitO(['commit', '-q', '-m', 'seed']);
[$rc, $out] = gate(['--only=orphans', "--known=$empty", "--tests-dir=$repoO/deploy/tests", "--orphans-known=$orph", "--extra-runners=$TMP/none/*-run.ps1"]);
check($rc === 1 && preg_match('/^ +new: seed_tracked_orphan\.lua$/m', $out) === 1, 'orphans: a tracked test in no runner fails');
check(!preg_match('/new: seed_untracked_orphan/', $out) && preg_match('/note: not in git yet.*seed_untracked_orphan\.lua/', $out) === 1, '... and one git does not know yet is only noted');
// ---- 10. tables: a missing cell and two rows on one line; pipes in code spans and escaped pipes do not split
$md = "# t\n\n| A | B | C |\n|---|---|---|\n| ok | `a|b` | x \\| y |\n| short | one |\n| r1 | b | c | | r2 | b | c |\n";
$r = gate(['--only=tables', "--known=$empty", '--tables=' . put("$TMP/t.md", $md)]);
expectFail($r, 'tables', 'short :: 2 of 3 cells', 'tables (a missing cell)');
check(str_contains($r[1], 'r1 :: 7 of 3 cells'), 'tables (L22: two rows merged into one line)');
check(!str_contains($r[1], ':: ok ::'), 'tables: a pipe in a code span or escaped is no separator');
expectPass(gate(['--only=tables', "--known=$empty", '--tables=' . put("$TMP/t2.md", "| A | B |\n|---|---|\n| a | `x|y` |\n")]), 'tables', 'tables');

// ---- 11. tools-suite (a stand-in suite that reports a failing test)
$ts = put("$TMP/ts-bad.ps1", "Write-Host 'FAIL deploy\\tests\\seed_suite_test.php'\nWrite-Host 'tools-suite: 1 failed'\nexit 1\n");
expectFail(gate(['--only=tools-suite', "--known=$empty", "--tools-suite=$ts"]), 'tools-suite', 'deploy/tests/seed_suite_test.php', 'tools-suite');
expectPass(gate(['--only=tools-suite', "--known=$empty", '--tools-suite=' . put("$TMP/ts-ok.ps1", "Write-Host 'tools-suite: all passed'\nexit 0\n")]), 'tools-suite', 'tools-suite');

// ---- 12. the offline tests (stand-ins with the real names, one failing)
$names = ['p5_name_corpus', 'p5_name_rules_game', 'p3_daily_boosts_rules', 'qs_scan_fixes', 'p5_password_mails', 'release_datapack_test'];
foreach ($names as $n) put("$TMP/off/$n.php", "<?php echo \"ok\\n\";\n");
$ssNone = put("$TMP/ss-none.ps1", "\$standalone = @(
)
");
put("$TMP/off/p5_name_rules_game.php", "<?php echo \"FAIL seeded\\n\"; exit(1);\n");
expectFail(gate(['--only=offline-tests', "--known=$empty", "--offline-tests-dir=$TMP/off", "--systems-suite=$ssNone"]), 'offline-tests', 'p5_name_rules_game', 'offline-tests');
put("$TMP/off/p5_name_rules_game.php", "<?php echo \"ok\\n\";\n");
expectPass(gate(['--only=offline-tests', "--known=$empty", "--offline-tests-dir=$TMP/off", "--systems-suite=$ssNone"]), 'offline-tests', 'offline-tests');

// systems-suite.ps1's stand-alone PHP tests run too (the owner's D118); a commented entry does not
put("$TMP/off/seed_standalone.php", "<?php echo \"FAIL seeded\\n\"; exit(1);\n");
$ssSeed = put("$TMP/ss-seed.ps1", "\$standalone = @(\n\t@{ Name = 'seed_standalone'; File = 'seed_standalone.php' },\n\t# @{ Name = 'seed_commented'; File = 'seed_commented.php' },\n\t@{ Name = 'seed_ps1'; File = 'seed_ps1.ps1' }\n)\n");
expectFail(gate(['--only=offline-tests', "--known=$empty", "--offline-tests-dir=$TMP/off", "--systems-suite=$ssSeed"]), 'offline-tests', 'seed_standalone', "offline-tests (systems-suite's stand-alone PHP tests)");
put("$TMP/off/seed_standalone.php", "<?php echo \"ok\\n\";\n");
[$rc, $out] = gate(['--only=offline-tests', "--known=$empty", "--offline-tests-dir=$TMP/off", "--systems-suite=$ssSeed"]);
check($rc === 0 && str_contains($out, '7 tests'), "offline-tests: the six and the suite's one PHP entry, not its commented or .ps1 ones (7 tests)");
// ---- 13. the client's checks: skipped without a client copy; a stand-in check that fails
[$rc, $out] = gate(['--only=client', "--known=$empty", "--client-copy=$TMP/no-client"]);
check($rc === 0 && str_starts_with(line($out, 'client'), 'SKIP client'), 'client: no client copy, "SKIP client"');
@mkdir("$TMP/client-copy", 0777, true);
put("$TMP/ltc/check-lua.ps1", "Write-Host 'seeded: a name nothing defines'\nexit 1\n");
put("$TMP/ltc/check-styles.ps1", "exit 0\n");
put("$TMP/ltc/feasibility/spells-test.ps1", "exit 0\n");
put("$TMP/ltc/feasibility/preset_name_test.lua", "os.exit(0)\n");
expectFail(gate(['--only=client', "--known=$empty", "--client-copy=$TMP/client-copy", "--client-dir=$TMP/ltc"]), 'client', 'check-lua.ps1', 'client');
put("$TMP/ltc/check-lua.ps1", "exit 0\n");
expectPass(gate(['--only=client', "--known=$empty", "--client-copy=$TMP/client-copy", "--client-dir=$TMP/ltc"]), 'client', 'client');

// ---- 14. the marketing facts (a stand-in that fails one fact)
expectFail(gate(['--only=facts', "--known=$empty", '--facts=' . put("$TMP/facts-bad.php", "<?php echo \"FAIL  seeded fact\\n\"; exit(1);\n")]), 'facts', 'seeded fact', 'facts');
expectPass(gate(['--only=facts', "--known=$empty", '--facts=' . put("$TMP/facts-ok.php", "<?php echo \"OK    a fact\\n\";\n")]), 'facts', 'facts');

// ---- 15. Go (a module of its own with a failing test; offline, in a copy)
put("$TMP/gomod/go.mod", "module seed\n\ngo 1.21\n");
put("$TMP/gomod/seed_test.go", "package seed\n\nimport \"testing\"\n\nfunc TestSeed(t *testing.T) { t.Fatal(\"seeded\") }\n");
expectFail(gate(['--only=go', "--known=$empty", "--go-module=$TMP/gomod"]), 'go', 'module', 'go');
put("$TMP/gomod/seed_test.go", "package seed\n\nimport \"testing\"\n\nfunc TestSeed(t *testing.T) {}\n");
expectPass(gate(['--only=go', "--known=$empty", "--go-module=$TMP/gomod"]), 'go', 'go');

// ---- 16. prompts: a prompt file without its "**Owner:**" line (the improvement loop chat, 2026-10-16)
$pr = "$TMP/prompts";
$prompt = "# Prompt: a seed\n\n- **Model and effort:** Opus 5.5, **high** effort. A small tool change with a clear map.\n- **Order:** now.\n"
	. "- **Owner:** nothing.\n\n**To start the chat, paste this** (Opus 5.5, high):\n\n```text\nYou are continuing LunarisOT (local repo C:\\Users\\svega\\TibiaOT). Read deploy/SEED-CHAT-PROMPT.md: everything below the \"---\" line is your prompt.\n```\n\n---\n\n## At the start\n\nRead.\n\n## At the end\n\nThe next chats.\n";
put("$pr/deploy/SEED-CHAT-PROMPT.md", str_replace("- **Owner:** nothing.\n", '', $prompt));
$pbase = put("$TMP/prompt-baseline.txt", "# none\n");
$pargs = ['--only=prompts', "--known=$empty", "--prompt-check=$IMPROVE/prompt-check.php", "--prompt-root=$pr", "--prompt-baseline=$pbase", '--files=deploy/SEED-CHAT-PROMPT.md'];
expectFail(gate($pargs), 'prompts', 'deploy/SEED-CHAT-PROMPT.md :: owner', 'prompts');
put($pbase, "deploy/SEED-CHAT-PROMPT.md :: owner\n");
expectPass(gate($pargs), 'prompts', 'prompts (a miss its baseline lists is known)');
put($pbase, "# none\n");
put("$pr/deploy/SEED-CHAT-PROMPT.md", $prompt);
expectPass(gate($pargs), 'prompts', 'prompts');

// ---- 17. the review queue: a count in the summary, never a failure; a broken view is an error
$rq = put("$TMP/rq-plan.md", "## Phase 6\n\n| Task | Status | Commit | Test | Notes |\n|---|---|---|---|---|\n| Findings (a seed, 2026-09-01) | todo: (1) a review night | | | (1) **An old seeded finding** Low; a review night. |\n");
[$rc, $out] = gate(['--only=review-queue', "--known=$empty", "--records-view=$IMPROVE/records-view.php", "--plan=$rq"]);
check($rc === 0 && str_starts_with(line($out, 'review-queue'), 'PASS review-queue') && str_contains($out, '1 findings older than 7 days whose row names no living owner'), 'review-queue: the seeded old finding is counted, and the gate passes');
[$rc, $out] = gate(['--only=review-queue', "--known=$empty", "--records-view=$IMPROVE/records-view.php", '--plan=' . put("$TMP/rq-none.md", "## Phase 6\n")]);
check($rc === 0 && str_contains($out, '0 findings older than 7 days'), 'review-queue: none counted in a tracker without them');
[$rc, $out] = gate(['--only=review-queue', "--known=$empty", '--records-view=' . put("$TMP/rv-broken.php", "<?php exit(2);\n")]);
check($rc === 1 && str_contains($out, 'the check could not run'), 'review-queue: a view that cannot run fails the check');

// ---- 18. -Suggest: the files in scope go to the test map, whose answer is printed; -All is refused; no check runs
$tmStub = put("$TMP/tm-stub.php", "<?php echo 'STUB ', implode(' ', array_slice(\$argv, 1)), \"\\n\";\n");
[$rc, $out] = gate(['--suggest', '--files=a.lua;b.php', "--test-map=$tmStub"]);
check($rc === 0 && str_contains($out, 'STUB --files=a.lua;b.php') && !preg_match('/^(PASS|FAIL) /m', $out), '-Suggest: the files go to the test map, its answer is printed, and no check runs');
[$rc, $out] = gate(['--suggest', '--all', "--test-map=$tmStub"]);
check($rc === 2 && !str_contains($out, 'STUB'), '-Suggest: -All is refused (exit 2)');

// ---- the known list over a whole check: an unseen line is reported "gone"
[$rc, $out] = gate(['--only=tables', '--known=' . put("$TMP/known-gone.txt", "tables nowhere.md :: x :: 1 of 2 cells | fixed long ago\n"), '--tables=' . put("$TMP/t3.md", "| A |\n|---|\n| a |\n")]);
check($rc === 0 && str_contains($out, 'gone (no longer seen; take it out of the known list): nowhere.md'), 'known list: a known line the whole check no longer sees is reported "gone"');

// ---- the server tier is listed, never run
[$rc, $out] = (function () use ($PHP, $GATE, $TMP, $realKnown) {
	$log = "$TMP/tier.txt";
	$p = proc_open([$PHP, $GATE, '--list-server-tier', "--known=$realKnown"], [0 => ['pipe', 'r'], 1 => ['file', $log, 'w'], 2 => ['redirect', 1]], $pp);
	fclose($pp[0]);
	return [proc_close($p), (string)file_get_contents($log)];
})();
check($rc === 0 && str_contains($out, 'release-suite -Live') && str_contains($out, "the owner's OK first") && str_contains($out, 'quest-regression') && str_contains($out, 'install-nginx-check.ps1'), '-ListServerTier: the server tier with its commands and announcements');
check(str_contains($out, 'qp1_guide_keys |'), "-ListServerTier: the server tier's known failures");

echo "tools_quality_gate: $passes passed, $fails failed\n";
exit($fails ? 1 : 0);
