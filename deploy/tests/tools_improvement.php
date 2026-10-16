<?php
// tools/improvement/: the prompt lint, the records' views, the records' dry-run split and the test map, each on fixtures
// in a temporary folder (the improvement loop chat, 2026-10-16; deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md parts C-E).
// No server, no database; the real records are only read. Each check that guards a tool is also broken on purpose
// in a copy of the tool (L31: a test must fail when its check is gone), never in the shared file (L83).
//   tools\php\php.exe deploy\tests\tools_improvement.php        (tools-suite.ps1 runs it)
//   IMPROVEMENT_TOOLS_DIR=<folder>: the tools to test (a scratch copy before its commit); default tools/improvement
declare(strict_types=1);

$R = getenv('TOOLS_IMPROVEMENT_REPO') ?: dirname(__DIR__, 2); // (a copy run from elsewhere names the repository)
$php = PHP_BINARY;
$git = "$R/tools/git/cmd/git.exe";
$dir = getenv('IMPROVEMENT_TOOLS_DIR') ?: "$R/tools/improvement";
$tmp = sys_get_temp_dir() . '/tools_improvement_' . getmypid();
$pass = 0;
$fail = 0;
function check(bool $ok, string $what): void
{
	global $pass, $fail;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	$ok ? $pass++ : $fail++;
}
function rmTree(string $d): void
{
	if (!is_dir($d)) return;
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($d, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		if ($f->isDir()) rmdir($f->getPathname()); else { @chmod($f->getPathname(), 0666); unlink($f->getPathname()); }
	}
	rmdir($d);
}
register_shutdown_function(fn() => rmTree($GLOBALS['tmp']));
function run(array $cmd, array $env = []): array
{
	$e = array_merge(getenv(), $env);
	$p = proc_open($cmd, [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, null, $e);
	$out = stream_get_contents($pipes[1]);
	$err = stream_get_contents($pipes[2]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	return [proc_close($p), $out . $err];
}
function put(string $f, string $text): void
{
	@mkdir(dirname($f), 0777, true);
	file_put_contents($f, $text);
}
// a copy of a tool with one change, for the checks that must fail without it (L31; the shared tool is never touched)
function mutant(string $tool, string $from, string $to): string
{
	global $tmp;
	$src = (string)file_get_contents($tool);
	if (substr_count($src, $from) !== 1) { echo "FAIL the mutation's text is not in " . basename($tool) . " once: $from\n"; $GLOBALS['fail']++; }
	$m = "$tmp/mutants/" . basename($tool, '.php') . '_' . substr(md5($from), 0, 6) . '.php';
	put($m, str_replace($from, $to, $src));
	return $m;
}
@mkdir($tmp, 0777, true);

// ------------------------------------------------------------------------------------------------- the prompt lint
$good = <<<'MD'
# Prompt: the fixture chat (a test)

Written 2026-10-16 for a test. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high** effort. It changes one small tool and needs no deeper reasoning.
- **Order:** it can start now, side by side with any chat that does not hold the tool.
- **Owner:** a few minutes at the start (the to-dos).
- **Estimated work:** about 1 h.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/FIXTURE-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Quality over speed.
```

---

## At the start

1. Read `CLAUDE.md`.

## The work

Prove each bug with a test that fails on the old code before the fix.

## At the end

Name the next chats (CLAUDE.md).
MD;
$root = "$tmp/prompts";
put("$root/deploy/FIXTURE-CHAT-PROMPT.md", $good);
$pc = "$dir/prompt-check.php";
[$c, $o] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md'], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 0 && strpos($o, '1 with every required part') !== false, "prompt-check: a whole prompt passes (exit $c)");
// each part removed: the lint names it and fails
$cuts = [
	'title' => ['# Prompt: the fixture chat (a test)', '# The fixture chat'],
	'model' => ['- **Model and effort:** Opus 5.5, **high** effort. It changes one small tool and needs no deeper reasoning.', ''],
	'order' => ['- **Order:** it can start now, side by side with any chat that does not hold the tool.', ''],
	'owner' => ['- **Owner:** a few minutes at the start (the to-dos).', ''],
	'kickoff' => ['```text', '```'],
	'line' => ["\n---\n", "\n\n"],
	'start' => ['## At the start', '## First'],
	'handover' => ["## At the end\n\nName the next chats (CLAUDE.md).", ''],
];
foreach ($cuts as $part => [$from, $to]) {
	put("$root/deploy/FIXTURE-CHAT-PROMPT.md", str_replace($from, $to, $good));
	[$c, $o] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md'], ['PROMPT_CHECK_ROOT' => $root]);
	check($c === 1 && preg_match('/^\s+' . $part . ': /m', $o) === 1, "prompt-check: without its $part the prompt fails and names it (exit $c)");
}
// a kickoff copied from another prompt names that prompt's file
put("$root/deploy/FIXTURE-CHAT-PROMPT.md", str_replace('deploy/FIXTURE-CHAT-PROMPT.md', 'deploy/OTHER-CHAT-PROMPT.md', $good));
[$c, $o] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md'], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 1 && strpos($o, 'does not name this file') !== false, 'prompt-check: a kickoff that names another prompt fails');
// a model line without its reason
put("$root/deploy/FIXTURE-CHAT-PROMPT.md", str_replace('**high** effort. It changes one small tool and needs no deeper reasoning.', '**high** effort.', $good));
[$c, $o] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md'], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 1 && strpos($o, 'no reason after the effort') !== false, 'prompt-check: a model line with no reason fails');
// the warnings only warn
put("$root/deploy/FIXTURE-CHAT-PROMPT.md", str_replace(['- **Estimated work:** about 1 h.', 'Prove each bug with a test that fails on the old code before the fix.'], ['', 'Fix the bug and test it.'], $good));
[$c, $o] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md'], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 0 && strpos($o, 'estimate: warn') !== false && strpos($o, 'failfirst: warn') !== false, "prompt-check: no estimate and no fail-first line only warn (exit $c)");
// the baseline: a known miss passes, a new one fails
put("$root/deploy/FIXTURE-CHAT-PROMPT.md", str_replace('- **Owner:** a few minutes at the start (the to-dos).', '', $good));
put("$tmp/baseline.txt", "# test\ndeploy/FIXTURE-CHAT-PROMPT.md\towner\n");
[$c, $o] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md', "--baseline=$tmp/baseline.txt"], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 0 && strpos($o, '(known)') !== false, "prompt-check: a miss the baseline lists is known (exit $c)");
put("$root/deploy/FIXTURE-CHAT-PROMPT.md", str_replace(['- **Owner:** a few minutes at the start (the to-dos).', '## At the start'], ['', '## First'], $good));
[$c, $o] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md', "--baseline=$tmp/baseline.txt"], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 1, "prompt-check: a miss the baseline does not list fails (exit $c)");
// a README among the prompt folders is not a prompt
put("$root/deploy/playtest-fixes/README.md", "# The plan\n");
[$c, $o] = run([$php, $pc, '--files=deploy/playtest-fixes/README.md'], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 0 && strpos($o, '0 prompt files') !== false, 'prompt-check: a README is not a prompt');
// L31: with the kickoff check gone (a copy of the tool), the kickoff test above would pass
$m = mutant($pc, "if (stripos(\$k, 'C:\\\\Users\\\\svega\\\\TibiaOT') === false)", 'if (false)');
put("$root/deploy/FIXTURE-CHAT-PROMPT.md", str_replace('C:\Users\svega\TibiaOT', 'the repo', $good));
[$c] = run([$php, $pc, '--files=deploy/FIXTURE-CHAT-PROMPT.md'], ['PROMPT_CHECK_ROOT' => $root]);
[$cm] = run([$php, $m, '--files=deploy/FIXTURE-CHAT-PROMPT.md'], ['PROMPT_CHECK_ROOT' => $root]);
check($c === 1 && $cm === 0, "prompt-check: a kickoff that names no repository fails, and passes only in a copy without that check ($c, $cm)");

// --------------------------------------------------------------------------------------------- the records' views
$plan = <<<'MD'
# Launch plan tracker

## Owner to-do (read out briefly at the start of every chat)

| What | Where it came from |
|---|---|
| **Sign up for the signing service** (about 10 minutes): a long text that goes on | The client chat, 2026-10-04 |
| ~~**Done thing**~~ done | A chat, 2026-10-01 |
| Plain words with no bold part | Another chat |

## Decisions

| # | Date | Decision | Why |
|---|---|---|---|
| D1 | 2026-10-01 | One | Because |

## Phase 6: Scale

| Task | Status | Commit | Test | Notes |
|---|---|---|---|---|
| Findings (the fixture chat, 2026-10-15) | todo: (1) chat X; (3) the owner | | | (1) **An open finding** with text. Low; chat X. ~~(2) **A struck finding** fixed~~ (2) fixed in abc. (3) **Another open one** and `a | b` in code. (4) **Done:** fixed in def. |
| Findings (another chat, 2026-10-16) | todo | | | (1) **Its only finding**. |

## Session log

| Date | Session | Done | Next |
|---|---|---|---|
| 2026-10-16 | A chat | did | next |
MD;
put("$tmp/plan/LAUNCH-PLAN.md", $plan);
$rv = "$dir/records-view.php";
[$c, $o] = run([$php, $rv, '--owner-todo', "--plan=$tmp/plan/LAUNCH-PLAN.md"]);
check($c === 0 && strpos($o, '1. Sign up for the signing service  [from: The client chat, 2026-10-04') !== false, 'records-view: an owner to-do is its bold title and its source');
check(strpos($o, 'Done thing') === false && strpos($o, '2. Plain words with no bold part') !== false, 'records-view: a struck to-do is left out, a plain one kept');
[$c, $o] = run([$php, $rv, '--owner-todo', '--all', "--plan=$tmp/plan/LAUNCH-PLAN.md"]);
check(strpos($o, 'done 2. Done thing') !== false, 'records-view: --all shows a struck to-do as done');
[$c, $o] = run([$php, $rv, '--findings', "--plan=$tmp/plan/LAUNCH-PLAN.md"]);
check($c === 0 && strpos($o, '(1) An open finding') !== false && strpos($o, '(3) Another open one') !== false, 'records-view: open findings listed by number and title');
check(strpos($o, 'A struck finding') === false && strpos($o, '(4)') === false, 'records-view: a struck finding and a "Done" one are left out');
check(strpos($o, 'owners: todo: (1) chat X; (3) the owner') !== false, "records-view: each row's owners (its status cell)");
check(strpos($o, 'findings: 5 items, 3 open') !== false, 'records-view: the count of items and open ones');
[$c, $o] = run([$php, $rv, '--row=findings the fixture chat', "--plan=$tmp/plan/LAUNCH-PLAN.md"]);
check($c === 0 && strpos($o, '| Findings (the fixture chat, 2026-10-15) |') !== false, 'records-view: a row by the words of its title');
[$c, $o] = run([$php, $rv, '--row=findings', "--plan=$tmp/plan/LAUNCH-PLAN.md"]);
check($c === 1 && strpos($o, '2 rows match') !== false, 'records-view: words that match two rows list both and exit 1');
// L31: with the strike test gone (a copy), the struck finding would be shown as open
$m = mutant($rv, "\$done = \$x[1][0] !== '' || \$x[3][0] !== '' || \$x[4][0] !== '' ||", '$done =');
[$c, $o] = run([$php, $m, '--findings', "--plan=$tmp/plan/LAUNCH-PLAN.md"]);
check(strpos($o, 'A struck finding') !== false, 'records-view: the struck-finding check is what hides it (a copy without it shows it)');

// the review queue (--stale): an old item with a vague owner or none is listed; a named chat, a later dated line that
// settles it, a young row and a struck item are not
$q = "## Phase 6\n\n| Task | Status | Commit | Test | Notes |\n|---|---|---|---|---|\n"
	. "| Findings (an old chat, 2026-09-20) | todo: (1) a review night; (2) the Lua fixes chat; (3), (4) a later chat *2026-10-16, a dated line: (4) won't fix: a note.* | | | (1) **Vague one**. (2) **Named one**. (3) **Later one**. (4) **Settled one**. (5) **No owner at all** Low; a Lua chat. ~~(6) **Struck one**~~ done. (7) **Its own owner** Medium; the passwords chat. |\n"
	. "| Findings (a young chat, 2026-10-15) | todo: (1) a review night | | | (1) **Young one**. |\n";
put("$tmp/stale/LAUNCH-PLAN.md", $q);
[$c, $o] = run([$php, $rv, '--stale', "--plan=$tmp/stale/LAUNCH-PLAN.md", '--today=2026-10-16']);
check($c === 0 && strpos($o, '(1) Vague one') !== false && strpos($o, '(3) Later one') !== false && strpos($o, '(5) No owner at all') !== false, 'records-view --stale: old items with a vague owner are listed');
check(strpos($o, 'Named one') === false && strpos($o, 'Settled one') === false && strpos($o, 'Struck one') === false && strpos($o, 'Its own owner') === false, 'records-view --stale: a named chat, a later "won\'t fix", a struck item and an item\'s own owner are not');
check(strpos($o, 'Young one') === false && strpos($o, 'review queue: 3 open findings older than 7 days') !== false, 'records-view --stale: a row younger than 7 days waits, and the count is 3');
[$c, $o] = run([$php, $rv, '--stale', '--count', "--plan=$tmp/stale/LAUNCH-PLAN.md", '--today=2026-10-16']);
check(trim($o) === 'review queue: 3 open findings older than 7 days whose tracker row names no living owner (tools\php\php.exe tools\improvement\records-view.php --stale)', 'records-view --stale --count: the count line only');
// L31: with the vague-owner test gone (a copy), nothing is listed
$m = mutant($rv, "return \$owner === '' || (bool)preg_match(", "return \$owner === '' && (bool)preg_match(");
[$c, $o] = run([$php, $m, '--stale', "--plan=$tmp/stale/LAUNCH-PLAN.md", '--today=2026-10-16']);
check(strpos($o, 'Vague one') === false, 'records-view --stale: the vague-owner test is what lists them (a copy without it misses them)');
$m = mutant($rv, '$owner = $own[$num];', "\$owner = 'the owner';");
[$c, $o] = run([$php, $m, '--stale', "--plan=$tmp/stale/LAUNCH-PLAN.md", '--today=2026-10-16']);
check(strpos($o, 'Vague one') === false, "records-view --stale: the status cell's owner is what is read (a copy that ignores it misses the vague one)");

// ------------------------------------------------------------------------------------- the records' dry-run split
$rs = "$dir/records-split.php";
$rows = '';
foreach (['2026-10-16', '2026-10-12', '2026-10-01', '2026-09-30'] as $d) $rows .= "| $d | Chat on $d | did | next |\n";
$fx = str_replace("| 2026-10-16 | A chat | did | next |", rtrim($rows), $plan);
put("$tmp/root/deploy/LAUNCH-PLAN.md", $fx);
put("$tmp/root/deploy/LESSONS.md", "# Lessons\n\n| # | Date | Area | Lesson | Prevention | Status |\n|---|---|---|---|---|---|\n| L01 | 2026-10-01 | a | b | c | d |\n\n### L01: one (2026-10-01, a)\n");
$board = "# The team board\n\n## Active\n\n| Chat (session title) | Since | Task (prompt file) | Owns: files and areas | Uses: servers, bots, times | Status |\n|---|---|---|---|---|---|\n| A chat | 2026-10-16 | t | o | u | s |\n\n## Finished (the last 7 days)\n\n| Chat | Ended | What it left (report, tracker row) |\n|---|---|---|\n| New | 2026-10-15 | x |\n| Old | 2026-10-02 | y |\n";
put("$tmp/root/deploy/TEAM-BOARD.md", $board);
$env = ['RECORDS_SPLIT_REPO' => $R];
[$c, $o] = run([$php, $rs, "--out=$tmp/split", '--today=2026-10-16', "--root=$tmp/root"], $env);
check($c === 0 && strpos($o, '2 session-log rows, 1 board rows') !== false, "records-split: rows older than 7 days move (exit $c)");
$np = (string)@file_get_contents("$tmp/split/deploy/LAUNCH-PLAN.md");
check(strpos($np, '| 2026-10-12 |') !== false && strpos($np, '| 2026-10-01 | Chat on') === false, 'records-split: the tracker keeps the last 7 days only');
check(strpos($np, '`deploy/records/SESSION-LOG-2026-10.md`') !== false, 'records-split: a stub names where the rows went');
check(strpos((string)@file_get_contents("$tmp/split/deploy/records/SESSION-LOG-2026-09.md"), '| 2026-09-30 | Chat on 2026-09-30 | did | next |') !== false, 'records-split: each row in its month, word for word');
$nb = (string)@file_get_contents("$tmp/split/deploy/TEAM-BOARD.md");
check(strpos($nb, '| New | 2026-10-15 |') !== false && strpos($nb, '| Old |') === false && strpos((string)@file_get_contents("$tmp/split/deploy/records/BOARD-FINISHED-2026-10.md"), '| Old | 2026-10-02 | y |') !== false, 'records-split: an old Finished row leaves the board for its archive');
check(file_get_contents("$tmp/root/deploy/LAUNCH-PLAN.md") === $fx, 'records-split: the input is left as it was');
[$c, $o] = run([$php, $rs, "--out=$tmp/root/inside", "--root=$tmp/root"], $env);
check($c === 2 && strpos($o, 'refused') !== false, 'records-split: an output inside the records it reads is refused');
// L31: a copy that drops a row must be caught by the no-loss check
$m = mutant($rs, "\$moved['deploy/records/SESSION-LOG-' . substr(\$m[1], 0, 7) . '.md'][] = \$l;", "if (\$m[1] !== '2026-10-01') \$moved['deploy/records/SESSION-LOG-' . substr(\$m[1], 0, 7) . '.md'][] = \$l;");
[$c, $o] = run([$php, $m, "--out=$tmp/split2", '--today=2026-10-16', "--root=$tmp/root"], $env);
check($c === 1 && strpos($o, 'LOST OR CHANGED') !== false, "records-split: a lost row is caught (a copy that drops one: exit $c)");
$m = mutant($rs, '$newPlan[] = $l;', "\$newPlan[] = \$l === '| D1 | 2026-10-01 | One | Because |' ? '| D1 | 2026-10-01 | One |' : \$l;");
[$c, $o] = run([$php, $m, "--out=$tmp/split3", '--today=2026-10-16', "--root=$tmp/root"], $env);
check($c === 1, "records-split: a changed row is caught (a copy that cuts a cell: exit $c)");

// ------------------------------------------------------------------------------------------------- the test map
$repo = "$tmp/repo";
@mkdir($repo, 0777, true);
$g = fn(array $a) => run(array_merge([$git, '-C', $repo, '-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'core.autocrlf=false'], $a));
$g(['init', '-q']);
put("$repo/deploy/tests/quest-regression.ps1", "\$Quests = [ordered]@{\n\t'zz'    = @{ Name = 'A quest'; Tests = @('zz1_walk', 'zz2_end'); Full = @(); AfterRestart = @() }\n}\n");
put("$repo/deploy/tests/systems-suite.ps1", "\$tests = @(\n\t@{ Name = 'sy1_vip' }\n)\n");
put("$repo/deploy/tests/tools-suite.ps1", "\$tests = @(\n)\n");
put("$repo/deploy/tests/zz1_walk.lua", "-- run.ps1 -Bots 1 -Seconds 30 zz1_walk\n");
put("$repo/deploy/tests/sy1_vip.ps1", "& run.ps1 sy1_vip\n");
put("$repo/deploy/tests/sy1_vip.lua", "-- the VIP test\n");
put("$repo/deploy/tests/lone_test.lua", "-- run.ps1 -Seconds 20 lone_test\n");
put("$repo/server/data-otservbr-global/lib/quests/zz.lua", "-- the quest\n");
put("$repo/deploy/server-overrides/data-otservbr-global/lib/quests/zz.lua", "-- the quest\n");
put("$repo/server/data/libs/systems/vip.lua", "-- vip\n");
put("$repo/website/pages/x.php", "<?php\n");
put("$repo/tools/quality-gate/lib.php", (string)file_get_contents("$R/tools/quality-gate/lib.php"));
// (the sources first, the tests in their own commit: an import that holds both would join every file to every test)
$g(['add', '-A', '--', 'server', 'deploy/server-overrides', 'website', 'tools']);
$g(['commit', '-q', '-m', 'base: the sources']);
$g(['add', '-A']);
$g(['commit', '-q', '-m', 'base: the tests']);
// a quest fix and its test, both copies; a VIP change with its suite's test; a lone file with a test in no runner
put("$repo/server/data-otservbr-global/lib/quests/zz.lua", "-- the quest, fixed\n");
put("$repo/deploy/server-overrides/data-otservbr-global/lib/quests/zz.lua", "-- the quest, fixed\n");
put("$repo/deploy/tests/zz1_walk.lua", "-- run.ps1 -Bots 1 -Seconds 30 zz1_walk\n-- fixed\n");
$g(['add', '-A']);
$g(['commit', '-q', '-m', 'fix the quest']);
put("$repo/server/data/libs/systems/vip.lua", "-- vip 2\n");
put("$repo/deploy/tests/sy1_vip.lua", "-- the VIP test 2\n");
$g(['add', '-A']);
$g(['commit', '-q', '-m', 'vip']);
put("$repo/website/pages/x.php", "<?php // 2\n");
put("$repo/deploy/tests/lone_test.lua", "-- run.ps1 -Seconds 20 lone_test\n-- 2\n");
$g(['add', '-A']);
$g(['commit', '-q', '-m', 'lone']);
$tm = "$dir/test-map.php";
$env = ['TEST_MAP_ROOT' => $repo, 'TEST_MAP_GIT' => $git];
[$c, $o] = run([$php, $tm, '--files=deploy/server-overrides/data-otservbr-global/lib/quests/zz.lua'], $env);
check($c === 0 && strpos($o, "test: deploy/tests/zz1_walk.lua (1 commits together) -> quest-regression.ps1 -Only zz1_walk (quest 'zz')") !== false, 'test-map: a quest file maps to its test and the quest regression row');
[$c, $o] = run([$php, $tm, '--files=server/data-otservbr-global/lib/quests/zz.lua'], $env);
check(strpos($o, 'zz1_walk.lua') !== false, "test-map: a datapack file's two copies are one (the server\\ copy finds it too)");
[$c, $o] = run([$php, $tm, '--files=server/data/libs/systems/vip.lua'], $env);
check(strpos($o, 'area: the systems libs: systems-suite.ps1') !== false && strpos($o, 'sy1_vip.lua (1 commits together) -> systems-suite.ps1') !== false, 'test-map: a systems lib gets its area rule and its suite (through the wrapper)');
[$c, $o] = run([$php, $tm, '--files=website/pages/x.php'], $env);
check(strpos($o, 'lone_test.lua (1 commits together) -> no runner; by hand: deploy\tests\run.ps1 -Seconds 20 lone_test') !== false, "test-map: a test in no runner is named with its own header's command");
put("$repo/data/new.lua", "-- never committed with a test\n");
[$c, $o] = run([$php, $tm, '--files=data/new.lua'], $env);
check(strpos($o, 'no test found') !== false, 'test-map: a file no test was ever committed with says so');
[$c, $o] = run([$php, $tm, '--coverage'], $env);
check($c === 0 && preg_match('/\d+ with a test committed beside them, \d+ without/', $o) === 1, 'test-map: --coverage reports');
check(strpos($o, "\tdeploy/tests/") === false, 'test-map: --coverage never lists a test as a source');
// L31: with the two-copies rule gone (a copy), the server\ copy finds nothing
$m = mutant($tm, "return \$m[1]; // one key for both copies", 'return $p;');
[$c, $o] = run([$php, $m, '--files=server/data-otservbr-global/lib/quests/zz.lua'], $env);
[$c2, $o2] = run([$php, $tm, '--files=server/data-otservbr-global/lib/quests/zz.lua'], $env);
check(strpos($o2, 'zz1_walk.lua') !== false && strpos($o, 'zz1_walk.lua (2') === false, "test-map: the two-copies key is what joins them (a copy without it counts each copy apart)");
$m = mutant($tm, "if (!\$commit || count(\$commit) > \$opts['max-commit'])", 'if (!$commit)');
[$c, $o] = run([$php, $m, '--files=website/pages/x.php', '--top=50'], $env);
check($c === 0, 'test-map: a copy without the commit-size limit still runs (the limit only drops sweeps)');

// --------------------------------------------------------------------- the Grep hook (the owner's D118, lesson L19)
$gg = "$dir/grep-server-guard.php";
$hook = function (array $payload, ?string $file = null) use ($php, $gg, $R): string {
	$p = proc_open([$php, $file ?? $gg], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, null, array_merge(getenv(), ['GREP_GUARD_REPO' => $R]));
	fwrite($pipes[0], json_encode($payload));
	fclose($pipes[0]);
	$o = stream_get_contents($pipes[1]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	proc_close($p);
	return $o;
};
$deny = fn(string $o) => strpos($o, '"permissionDecision":"deny"') !== false;
$at = fn(string $path) => ['tool_name' => 'Grep', 'cwd' => $R, 'tool_input' => ['pattern' => 'x', 'path' => $path]];
check($deny($hook($at("$R/server"))) && $deny($hook($at('server'))) && $deny($hook($at('server\\'))) && $deny($hook($at("$R/deploy/../server"))), 'grep-server-guard: a Grep rooted at server (absolute, relative, a trailing slash, through ..) is refused');
check(!$deny($hook($at("$R/server/data"))) && !$deny($hook($at("$R/server2"))) && !$deny($hook(['tool_name' => 'Grep', 'cwd' => $R, 'tool_input' => ['pattern' => 'x']])), 'grep-server-guard: server\\data, server2 and the repository root pass');
check(!$deny($hook(['tool_name' => 'Read', 'tool_input' => ['file_path' => "$R/server"]])), 'grep-server-guard: another tool passes');
check(strpos($hook($at('server')), 'server\\\\data and server\\\\data-otservbr-global') !== false, 'grep-server-guard: the refusal says what to search instead');
$m = mutant($gg, 'if ($p !== "$repo/server") exit(0);', 'exit(0);');
check(!$deny($hook($at('server'), $m)), 'grep-server-guard: the path test is what refuses (a copy without it passes everything)');

printf("tools_improvement: %d passed, %d failed\n", $pass, $fail);
echo $fail ? "VERDICT FAIL\n" : "VERDICT PASS\n";
exit($fail ? 1 : 0);
