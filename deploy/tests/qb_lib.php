<?php
// The quality backlog chat's (2026-10-15) runner for its standalone LuaJIT checks: a check (<name>.lua) runs on the
// files as they are, where every check must pass, and on the files from the commits before the fix, where the checks
// whose text starts with one of the fault tags must fail and every other must pass; both copies of each file
// (server/ and deploy/server-overrides/) must agree. Used by qb_economy_order.php, qb_players_online.php and the
// others of part C and D. No server or database needed.
declare(strict_types=1);

function qbRun(string $test, array $files, array $faultTags): int
{
	$root = str_replace('\\', '/', dirname(__DIR__, 2));
	$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
	$git = "$root/tools/git/cmd/git.exe";
	$passed = $failed = 0;
	$check = function (bool $ok, string $what) use (&$passed, &$failed): void {
		$ok ? $passed++ : $failed++;
		echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	};
	$run = function (array $paths) use ($luajit, $test): array {
		$cmd = '"' . $luajit . '" "' . __DIR__ . '/' . $test . '.lua"';
		foreach ($paths as $p) {
			$cmd .= ' "' . $p . '"';
		}
		exec($cmd . ' 2>&1', $out);
		$results = [];
		foreach ($out as $line) {
			if (preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
				$results[] = [$m[1] === 'PASS', $m[2]];
			}
		}
		return [$results, in_array('DONE', $out, true), $out];
	};
	$isFault = function (string $what) use ($faultTags): bool {
		foreach ($faultTags as $tag) {
			if (str_starts_with($what, $tag)) {
				return true;
			}
		}
		return false;
	};

	foreach (array_keys($files) as $f) {
		$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$f"));
		$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$f"));
		$check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $f");
	}

	[$now, $done, $out] = $run(array_map(fn($f) => "$root/server/$f", array_keys($files)));
	$check($done && count($now) > 0, "$test ran to its end on the files as they are (" . count($now) . ' checks)' . ($done ? '' : ': ' . implode(' | ', array_slice($out, -3))));
	foreach ($now as [$ok, $what]) {
		$check($ok, "now: $what");
	}

	$old = [];
	$gitOk = true;
	foreach ($files as $f => $commit) {
		$path = sys_get_temp_dir() . '/' . $test . '_before_' . getmypid() . '_' . count($old) . '.lua';
		$lines = [];
		exec('"' . $git . '" -C "' . $root . '" show ' . $commit . ':server/' . $f, $lines, $code);
		$gitOk = $gitOk && $code === 0;
		file_put_contents($path, implode("\n", $lines) . "\n");
		$old[] = $path;
	}
	[$then, $doneThen] = $run($old);
	foreach ($old as $path) {
		@unlink($path);
	}
	$check($gitOk && $doneThen && count($then) === count($now), "$test ran to its end on the files before the fix (" . implode(', ', $files) . ', ' . count($then) . ' checks)');
	$faults = 0;
	foreach ($then as [$ok, $what]) {
		if ($isFault($what)) {
			$faults++;
			$check(!$ok, "before the fix this fails: $what");
		} else {
			$check($ok, "before the fix this passes too: $what");
		}
	}
	$check($faults > 0, "the faults' checks ran on the files before the fix ($faults)");

	echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
	echo $failed === 0 ? 'VERDICT PASS' . PHP_EOL : 'VERDICT FAIL' . PHP_EOL;
	return $failed === 0 ? 0 : 1;
}
