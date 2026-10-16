<?php
// memsplit.php: split a memory file by topic, every sentence moved word for word (the records housekeeping chat,
// 2026-10-16, D117). The same paragraph and sentence cutting as memsplit-check.php.
//   php memsplit.php dump <file>                    every paragraph: "<line> i<indent> g<group> | <n>. <sentence 70 chars>"
//   php memsplit.php build <file> <spec> <outdir>   write the parts the spec names; every sentence must be assigned
// The spec (one rule a line, # comments):
//   part <code> <file-name> | <title> | <description>   a part, in this order
//   sub <code>/<sub> | <heading>                          a part's sections, in this order
//   <line>[.<k>[-<m>]] <code>/<sub> [| <label>]          the paragraph that starts at <line> (or its sentences k to m)
//   label <line> <label>                                  the label of every paragraph from <line> on (until the next)
// A bullet is the run of one paragraph's sentences that go to one section, its label in front unless its first
// sentence starts with "(" (its own). A paragraph indented under another stays under it when both go to one section.
declare(strict_types=1);

function bodyLines(string $text): array
{
	$text = str_replace("\r\n", "\n", $text);
	$off = 0;
	if (preg_match('/\A---\n.*?\n---\n/s', $text, $m)) $off = substr_count($m[0], "\n");
	$lines = explode("\n", $text);
	return [$lines, $off];
}

function norm(string $s): string { return trim(preg_replace('/\s+/u', ' ', $s)); }

// [[line, indent, group, [sentences]], ...]: line numbers are the file's own (frontmatter counted)
function paragraphs(string $text): array
{
	[$lines, $off] = bodyLines($text);
	$paras = []; $cur = ''; $start = 0; $indent = 0; $group = 0;
	for ($i = $off; $i < count($lines); $i++) {
		$line = $lines[$i];
		$isNew = trim($line) === '' || preg_match('/^\s*(-|\d+\.|#+)\s/', $line) || preg_match('/^\[|^Related:/', $line);
		if ($isNew && trim($cur) !== '') { $paras[] = [$start, $indent, $group, $cur]; $cur = ''; }
		if (trim($line) === '') { $group++; continue; }
		if ($cur === '') { $start = $i + 1; $indent = strlen($line) - strlen(ltrim($line, ' ')); }
		$cur .= ' ' . preg_replace('/^\s*(-|\d+\.|#+)\s+/', '', $line);
	}
	if (trim($cur) !== '') $paras[] = [$start, $indent, $group, $cur];
	$out = [];
	foreach ($paras as [$ln, $ind, $g, $p]) {
		$s = array_values(array_filter(preg_split('/(?<=[.!?])\s+|(?<=[.!?]\))\s+|(?<=[.!?]\)\*)\s+|(?<=[.!?]\*\*)\s+|(?<=[.!?]\*)\s+/u', norm($p)), fn($x) => trim($x) !== ''));
		$out[] = [$ln, $ind, $g, $s];
	}
	return $out;
}

function wrap(string $text, string $first, string $rest, int $width = 118): string
{
	$words = explode(' ', $text);
	$out = []; $line = $first;
	foreach ($words as $w) {
		$cand = ($line === $first || $line === $rest) ? $line . $w : "$line $w";
		if (mb_strlen($cand) > $width && $line !== $first && $line !== $rest) { $out[] = $line; $line = $rest . $w; }
		else $line = $cand;
	}
	$out[] = $line;
	return implode("\n", $out);
}

$mode = $argv[1] ?? '';
$paras = paragraphs(file_get_contents($argv[2]));
if ($mode === 'dump') {
	foreach ($paras as [$ln, $ind, $g, $ss]) {
		foreach ($ss as $k => $s) printf("%d i%d g%d | %d. %s\n", $ln, $ind, $g, $k + 1, mb_substr($s, 0, 70));
	}
	exit(0);
}
if ($mode !== 'build') { fwrite(STDERR, "usage\n"); exit(2); }

$parts = []; $subs = []; $rules = []; $labels = [];
foreach (file($argv[3], FILE_IGNORE_NEW_LINES) as $n => $r) {
	$r = trim(preg_replace('/(^|\s)#\s.*$/', '', $r));
	if ($r === '') continue;
	if (preg_match('/^part (\S+) (\S+) \| (.+?) \| (.+)$/', $r, $m)) { $parts[$m[1]] = ['file' => $m[2], 'title' => $m[3], 'desc' => $m[4]]; continue; }
	if (preg_match('#^sub (\S+)/(\S+) \| (.+)$#', $r, $m)) { $subs[$m[1]][$m[2]] = $m[3]; continue; }
	if (preg_match('/^label (\d+) (.+)$/', $r, $m)) { $labels[(int)$m[1]] = $m[2]; continue; }
	if (preg_match('#^(\d+)(?:\.(\d+)(?:-(\d+))?)? (\S+)/(\S+)(?: \| (.+))?$#', $r, $m)) {
		$rules[] = ['line' => (int)$m[1], 'from' => $m[2] !== '' ? (int)$m[2] : 1, 'to' => $m[2] !== '' ? (int)(($m[3] ?? '') !== '' ? $m[3] : $m[2]) : PHP_INT_MAX,
			'part' => $m[4], 'sub' => $m[5], 'label' => $m[6] ?? null, 'spec' => $n + 1];
		continue;
	}
	fwrite(STDERR, "spec line " . ($n + 1) . " not understood: $r\n"); exit(2);
}
ksort($labels);
// every sentence: its rule
$assigned = []; $errors = [];
$byLine = [];
foreach ($paras as $pi => [$ln]) $byLine[$ln] = $pi;
foreach ($rules as $ri => $ru) {
	if (!isset($byLine[$ru['line']])) { $errors[] = "spec line {$ru['spec']}: no paragraph starts at line {$ru['line']}"; continue; }
	if (!isset($parts[$ru['part']])) { $errors[] = "spec line {$ru['spec']}: unknown part {$ru['part']}"; continue; }
	if (!isset($subs[$ru['part']][$ru['sub']])) { $errors[] = "spec line {$ru['spec']}: unknown section {$ru['part']}/{$ru['sub']}"; continue; }
	$pi = $byLine[$ru['line']];
	$n = count($paras[$pi][3]);
	for ($k = $ru['from']; $k <= min($ru['to'], $n); $k++) {
		if (isset($assigned[$pi][$k])) $errors[] = "spec line {$ru['spec']}: sentence {$ru['line']}.$k given twice";
		$assigned[$pi][$k] = $ri;
	}
	if ($ru['to'] !== PHP_INT_MAX && $ru['to'] > $n) $errors[] = "spec line {$ru['spec']}: paragraph {$ru['line']} has only $n sentences";
}
foreach ($paras as $pi => [$ln, , , $ss]) foreach ($ss as $k0 => $s) if (!isset($assigned[$pi][$k0 + 1])) $errors[] = "not assigned: $ln." . ($k0 + 1) . " " . mb_substr($s, 0, 60);
if ($errors) { foreach ($errors as $e) fwrite(STDERR, "$e\n"); exit(1); }

function labelOf(int $ln, array $labels): string
{
	$l = '';
	foreach ($labels as $from => $lab) if ($from <= $ln) $l = $lab;
	return $l;
}

// bullets per part/section, in the file's order
$out = [];
foreach ($paras as $pi => [$ln, $ind, $g, $ss]) {
	$runs = [];
	foreach ($ss as $k0 => $s) {
		$ri = $assigned[$pi][$k0 + 1];
		$key = $rules[$ri]['part'] . '/' . $rules[$ri]['sub'];
		if ($runs && end($runs)['key'] === $key) { $runs[count($runs) - 1]['s'][] = $s; continue; }
		$runs[] = ['key' => $key, 'rule' => $ri, 's' => [$s], 'first' => $k0 === 0];
	}
	foreach ($runs as $run) {
		$ru = $rules[$run['rule']];
		$text = implode(' ', $run['s']);
		$label = $ru['label'] ?? labelOf($ln, $labels);
		$own = preg_match('/^\*?\(\d{4}-\d\d/', $text);
		if (!$own && $label !== '' && $label !== '-') $text = "$label $text";
		$out[$run['key']][] = ['text' => $text, 'indent' => $ind, 'para' => $pi, 'first' => $run['first']];
	}
}
// where each source label's sentences went: "<label>\t<part file>, <part file>"
$map = [];
foreach ($paras as $pi => [$ln, , , $ss]) {
	$lab = labelOf($ln, $labels);
	foreach ($ss as $k0 => $s) {
		$code = $rules[$assigned[$pi][$k0 + 1]]['part'];
		if ($code === 'idx') continue;
		$map[$lab][$parts[$code]['file']] = true;
	}
}
$mapText = '';
foreach ($map as $lab => $files) $mapText .= $lab . "\t" . implode(', ', array_map(fn($f) => preg_replace('/\.md$/', '', $f), array_keys($files))) . "\n";
file_put_contents($argv[4] . '/_map.txt', $mapText);
$outdir = $argv[4];
@mkdir($outdir, 0777, true);
foreach ($parts as $code => $p) {
	$doc = "---\nname: " . preg_replace('/\.md$/', '', $p['file']) . "\ndescription: \"" . str_replace('"', '\"', $p['desc']) . "\"\nmetadata:\n  node_type: memory\n  type: reference\n---\n\n# {$p['title']}\n\nINTRO_$code\n";
	foreach ($subs[$code] ?? [] as $sub => $head) {
		$items = $out["$code/$sub"] ?? [];
		if (!$items) continue;
		$doc .= "\n## $head\n\n";
		// one flat list: a paragraph that was indented under a header keeps its header's label instead
		foreach ($items as $it) $doc .= wrap($it['text'], '- ', '  ') . "\n";
	}
	file_put_contents("$outdir/{$p['file']}", $doc);
	printf("%-44s %6d bytes\n", $p['file'], strlen($doc));
}
