<?php
// keep-check.php <orig> <new>: every non-empty line of <orig> is found again in <new>, in the same order
// (lines found elsewhere, or only as words inside a longer line, are listed separately). Exit 1 if a line is lost.
[$_, $o, $n] = $argv;
$ol = preg_split('/\r?\n/', file_get_contents($o));
$nl = preg_split('/\r?\n/', file_get_contents($n));
$ntext = preg_replace('/\s+/', ' ', implode("\n", $nl));
$pos = 0; $inOrder = 0; $moved = []; $lost = [];
foreach ($ol as $i => $line) {
	if (trim($line) === '') continue;
	$found = false;
	for ($j = $pos; $j < count($nl); $j++) if ($nl[$j] === $line) { $found = true; $pos = $j + 1; break; }
	if ($found) { $inOrder++; continue; }
	if (in_array($line, $nl, true)) { $moved[] = ($i + 1) . ': ' . $line; continue; }
	// a line kept as words inside a longer one (a quoted old line); markdown markers and leading list marks ignored
	$words = preg_replace('/\s+/', ' ', trim(preg_replace('/^\s*(\d+\.|-|#+)\s*/', '', $line)));
	if ($words !== '' && strpos($ntext, $words) !== false) { $moved[] = ($i + 1) . ' (inside a line): ' . $line; continue; }
	$lost[] = ($i + 1) . ': ' . $line;
}
echo "kept in order: $inOrder; moved or quoted: " . count($moved) . "; lost: " . count($lost) . "\n";
foreach ($moved as $m) echo "  moved  $m\n";
foreach ($lost as $l) echo "  LOST   $l\n";
exit($lost ? 1 : 0);
