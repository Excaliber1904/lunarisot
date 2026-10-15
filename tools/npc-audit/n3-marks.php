<?php
// N3 keyword highlights (playtest chat A, part A2; owner D108, 2026-10-14). CipSoft's NPCs highlight the words they
// answer ({word} in a saved log; the clients draw them blue and clickable). Our N3 lines came from s2ward's CipSoft
// transcripts, client logs with the braces removed, so almost none had them. TibiaWiki records CipSoft's highlights in
// its NPC transcripts (the shared code and the rules: n3-marks-lib.php). D108: CipSoft's marks where TibiaWiki records
// them; elsewhere every word the same NPC answers ("ours", listed per NPC for the owner to confirm).
//   tools\php\php.exe tools\npc-audit\n3-marks.php fetch <repo> [<spec.json> ...] [--refresh]
//     each NPC's "<Name>/Transcripts" page (or the pages of its spec field "wiki": a title or a list) into
//     deploy/n3/src/tibiawiki/, byte for byte, with its revision in deploy/n3/src/tibiawiki/SOURCES.tsv, and a title
//     TibiaWiki has no page for recorded there as missing (TibiaWiki's API over plain HTTP; no paid tool). Titles
//     looked up before are left as they are, unless --refresh;
//   tools\php\php.exe tools\npc-audit\n3-marks.php find <repo> [<spec.json> ...]
//     for an NPC none of whose lines is on its own pages: TibiaWiki's search for its name, then the transcript page of
//     the name as TibiaWiki spells it and the quest spoilers in the results, kept (fetched, and listed in
//     deploy/n3/src/tibiawiki/NPC-PAGES.tsv) when at least one of the NPC's lines is on them;
//   tools\php\php.exe tools\npc-audit\n3-marks.php apply <repo> [<spec.json> ...] [--dry-run]
//     the marks into a spec (n3m_mark_entry: CipSoft's where TibiaWiki records a line with marks, else the NPC's words
//     of ours), its NPCs' "ours" lists (one line after the NPC's "name") and its test lines' answers; only the changed
//     strings of the file change, found by where each value is (n3m_json_spans), the file's own escapes kept; a file
//     with a problem is not written. deploy/n3/src/tibiawiki/OURS.tsv lists every word of ours of every spec. Running
//     it again changes nothing. A spec a build script writes (its note names deploy/n3/<x>_build.php) is left to the
//     script, which marks it with n3m_mark_spec before it writes the JSON (its --check then stays true); apply only
//     says whether it is marked;
//   tools\php\php.exe tools\npc-audit\n3-marks.php check <repo> [<spec.json> ...]
//     n3m_check_spec: every part TibiaWiki records with marks carries those and no other, every other mark is in the
//     NPC's "ours", every page was looked up; exit 1 and the lines otherwise. tools/npc-audit/n3-apply.php runs it
//     and writes no NPC file on a failure.
declare(strict_types=1);

require __DIR__ . '/n3-marks-lib.php';

$cmd = $argv[1] ?? '';
$repo = rtrim($argv[2] ?? '', '\\/');
$rest = array_slice($argv, 3);
$dry = in_array('--dry-run', $rest, true);
$specs = array_values(array_filter($rest, fn($a) => !str_starts_with($a, '--')));
if (!in_array($cmd, ['fetch', 'find', 'apply', 'check', 'lua', 'lua-check'], true) || $repo === '' || !is_dir($repo)) {
	fwrite(STDERR, "usage: n3-marks.php fetch|find|apply|check <repo> [<spec.json> ...] [--dry-run]\n"
		. "       n3-marks.php lua|lua-check <repo> <server/...lua> ... [--dry-run] [--pages <title> ...]\n");
	exit(2);
}
if ($specs === [] && !in_array($cmd, ['lua', 'lua-check'], true)) {
	$specs = glob("$repo/deploy/n3/*.json");
}
$pages = n3m_load($repo);

if ($cmd === 'lua' || $cmd === 'lua-check') {
	// our quest libraries' own NPC lines (A2): CipSoft's marks where TibiaWiki records the line (n3m_mark_lua), in the
	// file's server/ copy and its deploy/server-overrides/ copy at once (they must be the same before). The words of
	// ours in them are a person's work (the NPC each line belongs to decides them). --pages first fetches these
	// TibiaWiki pages (a quest's spoiler, its NPCs' transcripts) as the fetch command does.
	$at = array_search('--pages', $rest, true);
	$files = $at === false ? $specs : array_values(array_filter(array_slice($rest, 0, $at), fn($a) => !str_starts_with($a, '--')));
	// (a pattern stands for its files: server/data-otservbr-global/npc/*.lua)
	$expanded = [];
	foreach ($files as $f) {
		foreach (str_contains($f, '*') ? (glob("$repo/$f") ?: []) : [$f] as $g) {
			$expanded[] = $g;
		}
	}
	$files = $expanded;
	if ($at !== false) {
		$index = n3m_read_index($repo);
		$want = array_values(array_filter(array_slice($rest, $at + 1), fn($t) => !isset($index[$t]) && !str_starts_with($t, '--')));
		[$got, $missing] = n3m_fetch_pages($repo, $want, $index);
		foreach ($missing as $title) {
			$index[$title] = [$title, '', 'missing', gmdate('Y-m-d\TH:i:s\Z'), ''];
		}
		n3m_write_index($repo, $index);
		echo 'fetched ' . count($got) . ' pages; no TibiaWiki page: ' . count($missing) . "\n";
		$pages = n3m_load($repo);
	}
	$markedIndex = n3m_marked_index($pages);
	$problems = 0;
	$total = 0;
	foreach ($files as $f) {
		$rel = str_replace('\\', '/', $f);
		$rel = preg_replace('#^' . preg_quote(str_replace('\\', '/', $repo), '#') . '/#i', '', $rel);
		$rel = preg_replace('#^(server|deploy/server-overrides)/#', '', $rel);
		$copies = ["$repo/server/$rel", "$repo/deploy/server-overrides/$rel"];
		if (!is_file($copies[0])) {
			echo "NO FILE  server/$rel\n";
			$problems++;
			continue;
		}
		$src = (string)file_get_contents($copies[0]);
		// (an upstream file we never changed has no override copy: --add-override makes it, as a file we change now)
		$addOverride = !is_file($copies[1]) && in_array('--add-override', $rest, true);
		if (!$addOverride && (!is_file($copies[1]) || (string)file_get_contents($copies[1]) !== $src)) {
			echo "REFUSED  $rel (" . (is_file($copies[1]) ? 'its two copies differ: merge by hand' : 'no deploy/server-overrides copy: a datapack change goes into both (L12); --add-override makes one') . ")\n";
			$problems++;
			continue;
		}
		[$new, $changes, $missing] = n3m_mark_lua($src, $markedIndex);
		foreach ($missing as $mline) {
			echo "MISSING  $rel: $mline\n";
			$problems++;
		}
		if ($cmd === 'lua-check') {
			foreach ($changes as [$old]) {
				echo "MISSING  $rel: TibiaWiki's marks in \"" . mb_substr($old, 0, 80) . "\"\n";
				$problems++;
			}
			continue;
		}
		$total += count($changes);
		if ($changes !== [] && !$dry) {
			foreach ($copies as $c) {
				@mkdir(dirname($c), 0777, true);
				file_put_contents($c, $new);
			}
		}
		echo ($changes === [] ? 'same     ' : ($dry ? 'would mark  ' : 'marked  ')) . "$rel (" . count($changes) . ' lines' . ($addOverride && $changes !== [] ? ', its override copy made' : '') . ")\n";
	}
	echo "$cmd: " . count($files) . " files; $total lines get TibiaWiki's marks; $problems problems\n";
	exit($problems > 0 ? 1 : 0);
}

if ($cmd === 'fetch') {
	// (only titles not looked up before, unless --refresh: a page kept stays as it was read; a missing one is recorded,
	// so n3m_check_spec can tell "no page" from "never looked up")
	@mkdir("$repo/" . N3M_SRC_DIR, 0777, true);
	$index = n3m_read_index($repo);
	$refresh = in_array('--refresh', $rest, true);
	$titles = [];
	foreach ($specs as $file) {
		$spec = json_decode((string)file_get_contents($file), true, 512, JSON_THROW_ON_ERROR);
		foreach ($spec['npcs'] ?? [] as $npc) {
			if (!empty($npc['silent'])) {
				continue;
			}
			foreach (n3m_pages_of($npc) as $t) {
				foreach ([$t, n3m_variant($t)] as $title) {
					if ($refresh || !isset($index[$title])) {
						$titles[$title] = true;
					}
				}
			}
		}
	}
	[$got, $missing] = n3m_fetch_pages($repo, array_keys($titles), $index);
	foreach ($missing as $title) {
		$index[$title] = [$title, '', 'missing', gmdate('Y-m-d\TH:i:s\Z'), ''];
	}
	n3m_write_index($repo, $index);
	echo 'fetched ' . count($got) . ' pages into ' . N3M_SRC_DIR . '; no TibiaWiki page: ' . count($missing) . " (recorded in SOURCES.tsv)\n";
	exit(0);
}

if ($cmd === 'find') {
	$index = n3m_read_index($repo);
	$found = $GLOBALS['foundPages'];
	$kept = 0;
	$none = [];
	foreach ($specs as $file) {
		$spec = json_decode((string)file_get_contents($file), true, 512, JSON_THROW_ON_ERROR);
		foreach ($spec['npcs'] ?? [] as $npc) {
			if (!empty($npc['silent']) || !empty($npc['handWritten'])) {
				continue;
			}
			$parts = [];
			foreach (n3m_texts_of(isset($npc['template']) ? array_merge($spec['templates'][$npc['template']] ?? [], $npc) : $npc) as [$text]) {
				foreach (explode("\n", $text) as $part) {
					$parts[] = $part;
				}
			}
			$matches = function (array $titles) use ($parts, &$pages): int {
				$sets = n3m_line_sets($titles, $pages);
				$n = 0;
				foreach ($parts as $part) {
					if ($sets !== [] && n3m_match_line($part, $sets) !== null) {
						$n++;
					}
				}
				return $n;
			};
			if ($matches(n3m_pages_of($npc)) > 0) {
				continue;
			}
			// TibiaWiki's search for the name: its own page as TibiaWiki spells it, the transcripts and spoilers listed
			$res = n3m_api(['action' => 'query', 'list' => 'search', 'srsearch' => $npc['name'], 'srlimit' => 12, 'srnamespace' => 0]);
			$candidates = [];
			foreach ($res['query']['search'] ?? [] as $hit) {
				$title = $hit['title'];
				if (mb_strtolower($title) === mb_strtolower($npc['name'])) {
					$candidates[] = $title . '/Transcripts';
				} elseif (preg_match('#/(Spoiler|Transcripts)$#', $title)) {
					$candidates[] = $title;
				}
			}
			$candidates = array_values(array_unique($candidates));
			$toFetch = array_values(array_filter($candidates, fn($c) => !isset($pages[n3m_file_of($c)])));
			if ($toFetch !== []) {
				n3m_fetch_pages($repo, $toFetch, $index);
				$pages = n3m_load($repo);
				$GLOBALS['foundPages'] = $found;
			}
			$keep = [];
			foreach ($candidates as $c) {
				if (isset($pages[n3m_file_of($c)]) && $matches([$c]) > 0) {
					$keep[] = $c;
				}
			}
			if ($keep !== []) {
				$found[$npc['name']] = array_values(array_unique(array_merge($found[$npc['name']] ?? [], $keep)));
				$kept++;
				echo "found    {$npc['name']}: " . implode(' | ', $keep) . "\n";
			} else {
				$none[] = $npc['name'];
			}
		}
	}
	n3m_write_index($repo, $index);
	ksort($found);
	$rows = ["npc\tpages"];
	foreach ($found as $name => $titles) {
		$rows[] = $name . "\t" . implode('|', $titles);
	}
	file_put_contents("$repo/" . N3M_SRC_DIR . '/NPC-PAGES.tsv', implode("\n", $rows) . "\n");
	sort($none);
	echo "find: pages kept for $kept NPCs; none of their lines on TibiaWiki for " . count($none) . ($none ? ' (' . implode(', ', $none) . ')' : '') . "\n";
	exit(0);
}

$problems = 0;
$stat = ['parts' => 0, 'decided' => 0, 'nopage' => 0, 'added' => 0, 'ours' => 0];
foreach ($specs as $file) {
	$raw = (string)file_get_contents($file);
	$spec = json_decode($raw, true, 512, JSON_THROW_ON_ERROR);
	$name = basename($file);
	foreach (n3m_entries($spec) as [$entry, $titles]) {
		$sets = n3m_line_sets($titles, $pages);
		foreach (n3m_texts_of($entry) as [$text]) {
			foreach (explode("\n", $text) as $part) {
				$stat['parts']++;
				$stat['nopage'] += $sets === [] ? 1 : 0;
				$stat['decided'] += $sets !== [] && n3m_source_of($part, $sets)[2] ? 1 : 0;
			}
		}
	}
	if ($cmd === 'check') {
		foreach (n3m_check_spec($spec, $repo, $name) as $line) {
			echo "$line\n";
			$problems++;
		}
		continue;
	}
	// a spec its build script writes ("Edit the build script, not this file"; the script's --check compares the file
	// byte for byte): the script marks it (n3m_mark_spec before it writes the JSON)
	if (preg_match('#deploy/n3/\w+_build\.php#', (string)($spec['note'] ?? ''), $script)) {
		[$marked] = n3m_mark_spec($spec, $repo);
		echo ($marked == $spec ? 'same     ' : 'BY ITS SCRIPT  ') . "$name" . ($marked == $spec ? '' : " (run {$script[0]}: it marks the spec it writes)") . "\n";
		$problems += $marked == $spec ? 0 : 1;
		continue;
	}
	// apply: the texts and the test lines' answers are edited where they are (their spans), the file's own escapes kept
	$spans = n3m_json_spans($raw);
	$edits = []; // [first byte, byte after it, new bytes]
	$fileProblems = [];
	[$marked, $markProblems] = n3m_mark_spec($spec, $repo);
	foreach ($markProblems as $mp) {
		$fileProblems[] = "PROBLEM  $name $mp";
	}
	foreach (n3m_entries($spec) as [$entry, , $who, $kind, $base]) {
		$after = $marked;
		foreach ($base as $k) {
			$after = $after[$k];
		}
		$pairs = [];
		$newTexts = n3m_text_paths($after);
		foreach (n3m_text_paths($entry) as $i => [$path, $text, $where]) {
			$pairs[] = [$path, $text, $newTexts[$i][1], $where, true];
		}
		$newTests = n3m_test_paths($after);
		foreach (n3m_test_paths($entry) as $i => [$path, $text]) {
			$pairs[] = [$path, $text, $newTests[$i][1], 'test line ' . ($path[1] + 1), false];
		}
		foreach ($pairs as [$path, $text, $newText, $where, $isText]) {
			if ($newText === $text) {
				continue;
			}
			$span = $spans[implode("\x1f", array_merge($base, $path))] ?? null;
			$rawOld = $span === null ? null : substr($raw, $span[0], $span[1] - $span[0]);
			$rawNew = $rawOld !== null && json_decode($rawOld) === $text ? n3m_raw_with_braces($rawOld, $text, $newText) : null;
			if ($rawNew === null) {
				$fileProblems[] = "NO PLACE  $name $who $where: the text is not where its path says (by hand)";
				continue;
			}
			$edits[] = [$span[0], $span[1], $rawNew];
			$stat['added'] += $isText ? substr_count($newText, '{') - substr_count($text, '{') : 0;
		}
		$was = $entry['ours'] ?? [];
		$now = $after['ours'] ?? [];
		if ($now !== $was) {
			$edit = n3m_ours_edit($raw, $spans, $base, $now);
			if ($edit === null) {
				$fileProblems[] = "NO PLACE  $name $kind $who: no place for its \"ours\" list (by hand)";
			} else {
				$edits[] = $edit;
				$stat['ours'] += count(array_diff($now, $was));
			}
		}
	}
	if ($fileProblems !== []) {
		echo implode("\n", $fileProblems) . "\nnot written  $name (" . count($fileProblems) . " problems)\n";
		$problems += count($fileProblems);
		continue;
	}
	usort($edits, fn($a, $b) => $b[0] <=> $a[0]);
	$new = $raw;
	$floor = PHP_INT_MAX;
	foreach ($edits as [$from, $to, $bytes]) {
		if ($to > $floor) {
			throw new RuntimeException("$name: two edits overlap at byte $from");
		}
		$new = substr_replace($new, $bytes, $from, $to - $from);
		$floor = $from;
	}
	// the file holds what was meant: the marked spec, and nothing else changed
	if (json_decode($new, true, 512, JSON_THROW_ON_ERROR) != $marked) {
		throw new RuntimeException("$name: the edited file does not hold the marked spec");
	}
	if ($new === $raw) {
		echo "same     $name\n";
		continue;
	}
	if (!$dry) {
		file_put_contents($file, $new);
	}
	echo ($dry ? 'would write  ' : 'written  ') . "$name (" . count($edits) . " edits)\n";
}
// every word of ours in every spec, as the specs hold them now (the owner's list to confirm, D108)
if ($cmd === 'apply' && !$dry) {
	$all = [];
	foreach (glob("$repo/deploy/n3/*.json") ?: [] as $f) {
		$s = json_decode((string)file_get_contents($f), true);
		foreach (is_array($s) ? n3m_entries($s) : [] as [$entry, , $who]) {
			foreach ($entry['ours'] ?? [] as $w) {
				$all[] = basename($f) . "\t$who\t$w";
			}
		}
	}
	sort($all);
	file_put_contents("$repo/" . N3M_SRC_DIR . '/OURS.tsv', "spec\tnpc\tword\n" . implode("\n", $all) . "\n");
}
printf("%s: %d parts; %d with TibiaWiki's marks, %d of NPCs with no page; %d braces added, %d words of ours added; %d problems\n",
	$cmd, $stat['parts'], $stat['decided'], $stat['nopage'], $stat['added'], $stat['ours'], $problems);
exit($problems > 0 ? 1 : 0);
