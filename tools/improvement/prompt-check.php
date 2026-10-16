<?php
// The prompt lint (the improvement loop chat, 2026-10-16; deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md part D): a chat's prompt
// file has what a new chat needs to start right (memory `chat-prompt-kickoff`, CLAUDE.md section 2 "The next chats").
//   tools\php\php.exe tools\improvement\prompt-check.php                  every prompt file: a report, exit 0
//   tools\php\php.exe tools\improvement\prompt-check.php --files=a.md;b.md  these files: exit 1 if one misses a required part
//   ... --baseline=<file>   with --files: a part a file misses that the baseline lists for it is known (exit 0)
//   ... --write-baseline=<file>   write today's misses of every prompt file (a baseline only shrinks)
//   ... --keys          also one line "KEY <file> :: <part>" per required part missed (the quality gate's check "prompts")
// A baseline line is "<file> :: <part>", the gate's baseline form (a tab also separates them). A prompt file: deploy/*PROMPT*.md, deploy/playtest-fixes/*.md and deploy/quest-chats/*.md, but their README, LANES and
// BATCH-RULES (rules, not prompts). The parts (required unless marked "warn"):
//   title     the first line is "# Prompt..."
//   model     a "**Model and effort:**" line naming the model (Opus 5.5 or Fable 5.1) and the effort (low, medium, high,
//             extra, max), with a reason after it (memory `chat-prompt-kickoff`: "say why in one line")
//   order     an "**Order:**", "**Side by side**" or "**When:**" line: what runs beside it and what it waits for
//   owner     an "**Owner:**" line: when the owner is needed
//   kickoff   a ```text block after "paste this", naming the repo (C:\Users\svega\TibiaOT), this file's own path and the
//             "---" line (a kickoff copied from another prompt names that prompt's path)
//   line      a line "---" after the kickoff: everything below it is the prompt
//   start     an "At the start" heading below the line
//   handover  below the line, the hand-over: a heading or line on the records, the hand-over or the next chats
//   estimate  warn: an "**Estimated work:**" line
//   failfirst warn: a prompt that asks for fixes or tests says a test fails on the old code first (CLAUDE.md section 4)
declare(strict_types=1);

$root = getenv('PROMPT_CHECK_ROOT') ?: dirname(__DIR__, 2);
$files = null;
$baselineFile = null;
$writeBaseline = null;
$keys = false;
foreach (array_slice($argv, 1) as $a) {
	if (preg_match('/^--files=(.*)$/', $a, $m)) $files = array_values(array_filter(array_map('trim', preg_split('/[;,]/', $m[1]))));
	elseif (preg_match('/^--baseline=(.+)$/', $a, $m)) $baselineFile = $m[1];
	elseif (preg_match('/^--write-baseline=(.+)$/', $a, $m)) $writeBaseline = $m[1];
	elseif ($a === '--keys') $keys = true;
	else { fwrite(STDERR, "usage: prompt-check.php [--files=a;b] [--baseline=f] [--write-baseline=f] [--keys]\n"); exit(2); }
}

function pcIsPrompt(string $rel): bool
{
	$rel = str_replace('\\', '/', $rel);
	if (!preg_match('/\.md$/i', $rel)) return false;
	$base = basename($rel);
	if (preg_match('#^deploy/[^/]*PROMPT[^/]*\.md$#i', $rel)) return true;
	if (preg_match('#^deploy/(playtest-fixes|quest-chats)/[^/]+\.md$#i', $rel)) return !preg_match('/^(README|LANES|BATCH-RULES)\.md$/i', $base);
	return false;
}

function pcAllPrompts(string $root): array
{
	$out = [];
	foreach (array_merge(glob("$root/deploy/*.md") ?: [], glob("$root/deploy/playtest-fixes/*.md") ?: [], glob("$root/deploy/quest-chats/*.md") ?: []) as $f) {
		$rel = substr(str_replace('\\', '/', $f), strlen(str_replace('\\', '/', $root)) + 1);
		if (pcIsPrompt($rel)) $out[] = $rel;
	}
	sort($out);
	return $out;
}

// [part => message] for each part the text misses; $rel is the file's path in the repository
function pcCheck(string $text, string $rel): array
{
	$miss = [];
	$text = str_replace("\r\n", "\n", $text);
	$lines = explode("\n", $text);
	if (!preg_match('/^# Prompt\b/', $lines[0] ?? '')) $miss['title'] = 'the first line is not "# Prompt..."';
	// the header: everything above the kickoff's block
	$kick = null;
	$kickEnd = null;
	foreach ($lines as $i => $l) {
		if ($kick === null && preg_match('/paste this/i', $l)) {
			for ($j = $i + 1; $j < min(count($lines), $i + 6); $j++) if (preg_match('/^```text\s*$/', $lines[$j])) { $kick = $j; break; }
		}
		if ($kick !== null && $i > $kick && preg_match('/^```\s*$/', $l)) { $kickEnd = $i; break; }
	}
	$line = null;
	foreach ($lines as $i => $l) if ($l === '---' && ($kickEnd === null || $i > $kickEnd)) { $line = $i; break; }
	$head = implode("\n", array_slice($lines, 0, $kick ?? ($line ?? count($lines))));
	$body = $line === null ? '' : implode("\n", array_slice($lines, $line + 1));
	if (!preg_match('/^\s*-?\s*\*\*Model and effort:?\*\*:?(.*)$/mi', $head, $m)) {
		$miss['model'] = 'no "**Model and effort:**" line above the kickoff';
	} else {
		// the rest of that list item (its continuation lines)
		$pos = strpos($head, $m[0]);
		$item = $m[1];
		foreach (array_slice(explode("\n", substr($head, $pos + strlen($m[0]) + 1)), 0, 6) as $c) {
			if (!preg_match('/^\s{2,}\S/', $c)) break;
			$item .= ' ' . trim($c);
		}
		if (!preg_match('/\b(Opus|Fable)\s*\d/i', $item)) $miss['model'] = 'the model line names no model (Opus 5.5 or Fable 5.1)';
		elseif (!preg_match('/\b(low|medium|high|extra|max)\b/i', $item)) $miss['model'] = 'the model line names no effort';
		elseif (!preg_match('/\b(low|medium|high|extra|max)\b\**\s*(effort)?\**[.,:;]?\s*(.{20,})/i', $item)) $miss['model'] = 'the model line gives no reason after the effort';
	}
	if (!preg_match('/\*\*(Order|Side by side|When)\b[^*]*\*\*/i', $head)) $miss['order'] = 'no "**Order:**" or "**Side by side:**" line above the kickoff';
	if (!preg_match('/\*\*Owner\b[^*]*\*\*/i', $head)) $miss['owner'] = 'no "**Owner:**" line above the kickoff';
	if ($kick === null || $kickEnd === null) {
		$miss['kickoff'] = 'no ```text kickoff block after "paste this"';
	} else {
		$k = implode("\n", array_slice($lines, $kick + 1, $kickEnd - $kick - 1));
		$relF = str_replace('\\', '/', $rel);
		$kN = str_replace('\\', '/', $k);
		if (stripos($k, 'C:\\Users\\svega\\TibiaOT') === false) $miss['kickoff'] = 'the kickoff does not name the repository (C:\\Users\\svega\\TibiaOT)';
		elseif (stripos($kN, $relF) === false) $miss['kickoff'] = "the kickoff does not name this file ($relF)";
		elseif (strpos($k, '---') === false) $miss['kickoff'] = 'the kickoff does not point to the "---" line';
	}
	if ($line === null) $miss['line'] = 'no "---" line after the kickoff';
	if ($line !== null && !preg_match('/^#{2,3} (\d+\.\s*)?At the start\b/mi', $body)) $miss['start'] = 'no "At the start" heading below the line';
	if ($line !== null && !preg_match('/^#{2,4} .*(records|hand-?over|hand on|next chats?|definition of done|done when|at the end)/mi', $body)
		&& !preg_match('/\b(the next chats|hand-?over|hand on)\b/i', $body)) $miss['handover'] = 'nothing below the line on the records, the hand-over or the next chats';
	if (!preg_match('/\*\*Estimated work\b/i', $head)) $miss['estimate'] = 'warn: no "**Estimated work:**" line';
	if (preg_match('/\b(fix|test)/i', $body) && !preg_match('/(fails? on the old|\bold (code|engine|build|client|harness|test|file|version|exe)\b|fail[s-]? first|failing-first|before the fix)/i', $text))
		$miss['failfirst'] = 'warn: tests or fixes asked, but no "fails on the old code" line';
	return $miss;
}

$warnOnly = ['estimate', 'failfirst'];
$base = [];
if ($baselineFile && is_file($baselineFile)) {
	foreach (file($baselineFile, FILE_IGNORE_NEW_LINES) as $l) {
		$l = trim($l);
		if ($l === '' || $l[0] === '#') continue;
		[$f, $p] = array_pad(preg_split('/\s+::\s+|\t/', $l, 2), 2, '');
		$base[str_replace('\\', '/', $f)][$p] = true;
	}
}
$list = $files === null ? pcAllPrompts($root) : array_values(array_filter(array_map(fn($f) => str_replace('\\', '/', $f), $files), 'pcIsPrompt'));
$bad = 0;
$counts = [];
$out = [];
$passed = 0;
foreach ($list as $rel) {
	$path = "$root/$rel";
	if (!is_file($path)) continue; // (a deleted file: nothing to check)
	$miss = pcCheck((string)file_get_contents($path), $rel);
	foreach (array_keys($miss) as $p) $counts[$p] = ($counts[$p] ?? 0) + 1;
	$req = array_diff_key($miss, array_flip($warnOnly));
	$new = array_diff_key($req, $base[$rel] ?? []);
	if (!$req) $passed++;
	if ($files !== null && $new) $bad++;
	if ($keys) foreach (array_keys($req) as $p) $out[] = "KEY $rel :: $p";
	if ($miss) {
		$out[] = ($new && $files !== null ? 'FAIL ' : ($req ? 'miss ' : 'warn ')) . $rel;
		foreach ($miss as $p => $msg) $out[] = "    $p: $msg" . (isset($base[$rel][$p]) ? ' (known)' : '');
	}
}
if ($writeBaseline) {
	$w = ["# The prompt lint's baseline: the parts each prompt file missed when it was written (tools/improvement/prompt-check.php).", '# It only shrinks: a prompt that gains a part loses its line. New prompt files are not listed. "<file> :: <part>".'];
	foreach ($list as $rel) foreach (array_keys(array_diff_key(pcCheck((string)file_get_contents("$root/$rel"), $rel), array_flip($warnOnly))) as $p) $w[] = "$rel :: $p";
	file_put_contents($writeBaseline, implode("\n", $w) . "\n");
}
echo implode("\n", $out) . ($out ? "\n" : '');
ksort($counts);
$summary = [];
foreach ($counts as $p => $n) $summary[] = "$p $n";
printf("prompt-check: %d prompt files, %d with every required part%s\n", count($list), $passed, $summary ? '; missing: ' . implode(', ', $summary) : '');
if ($files !== null && $bad) { echo "PROBLEMS: $bad prompt file(s) miss a required part (memory chat-prompt-kickoff)\n"; exit(1); }
exit(0);
