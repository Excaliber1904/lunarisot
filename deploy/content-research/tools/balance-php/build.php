<?php
// Assemble F-balance.md from the hand-written parts and the generated tables.
$w = __DIR__;
$strip = function (string $md): string {
	// drop the generated fragment's own first "## " heading (the part supplies the section heading)
	return preg_replace('/^## [^\n]*\n+/', '', ltrim($md), 1);
};
$demote = fn(string $md) => preg_replace('/^## /m', '### ', $md);
$parts = [
	file_get_contents("$w/part0-head.md"),
	file_get_contents("$w/part1-method.md"),
	str_replace('{{BANDS}}', $demote($strip(file_get_contents("$w/out-bands.md"))), file_get_contents("$w/part2-monsters.md")),
	str_replace('{{BOSSES}}', $demote($strip(file_get_contents("$w/out-bosses.md"))), file_get_contents("$w/part3-bosses.md")),
	str_replace('{{EQUIPMENT}}', preg_replace('/^(#+) /m', '$1# ', file_get_contents("$w/out-equipment.md")), file_get_contents("$w/part4-equipment.md")),
	file_get_contents("$w/part5-quests.md"),
	str_replace('{{EXP}}', $strip(file_get_contents("$w/out-exp.md")), file_get_contents("$w/part6-exp.md")),
	file_get_contents("$w/part7-recs.md"),
	str_replace('{{UNOBTAINABLE}}', $demote($strip(file_get_contents("$w/out-unobtainable.md"))), file_get_contents("$w/part8-cosmetics.md")),
	file_get_contents("$w/part9-gaps.md"),
];
$out = implode("\n", $parts);
$dest = dirname($w) . '/F-balance.md';
file_put_contents($dest, $out);
echo "wrote $dest (" . strlen($out) . " bytes)\n";
