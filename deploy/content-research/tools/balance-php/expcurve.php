<?php
// Experience curve with our stages -> out-exp.md
require_once __DIR__ . '/lib.php';
function expFor(int $l): float { return (50 * $l ** 3 - 150 * $l ** 2 + 400 * $l) / 3; } // Canary Player::getExpForLevel
$stages = [[1, 8, 50], [9, 50, 80], [51, 100, 60], [101, 150, 40], [151, 200, 30], [201, 300, 15], [301, 400, 12], [401, 500, 8], [501, 600, 5.6], [601, 700, 4.8], [701, 800, 4]];
function stage(int $l, array $st): float { foreach ($st as [$a, $b, $m]) if ($l >= $a && $l <= $b) return $m; return 1; }
// Assumed solo raw (base, before stage) exp per hour at a decent spot for the level: low / mid / high.
// Community ballparks of real Tibia hunt-analyser "raw XP/h" (assumption, see text), applied per level range.
$raw = [[1, 30, 15e3, 30e3, 50e3], [31, 50, 30e3, 60e3, 100e3], [51, 100, 80e3, 150e3, 300e3], [101, 150, 200e3, 350e3, 600e3], [151, 200, 400e3, 650e3, 1.0e6], [201, 300, 700e3, 1.2e6, 2.0e6], [301, 400, 1.2e6, 2.0e6, 3.0e6], [401, 500, 2.0e6, 3.0e6, 4.5e6], [501, 600, 2.5e6, 4.0e6, 6.0e6]];
function rawAt(int $l, array $raw, int $k): float { foreach ($raw as $r) if ($l >= $r[0] && $l <= $r[1]) return $r[$k]; return end($raw)[$k]; }

$targets = [50, 100, 150, 200, 250, 300, 350, 400, 450, 500, 600];
$out = "## Experience curve with our stages\n\nExp to reach level L = (50L^3 - 150L^2 + 400L)/3 (Canary). Effective multiplier = stage x (1 + 0.5 low-level bonus up to level 50) x stamina (1.0 normal, 1.5 in the first 3 hours of 42 h stamina). Hours = sum over levels of (exp for the level / multiplier) / assumed raw exp per hour.\n\n";
$out .= "| Level | Total exp | Base (raw) exp needed from L1 | Stage at L | Hours at low / mid / high raw exp/h (no stamina bonus) | Mid, with green stamina every session (x1.5)* |\n|---|---|---|---|---|---|\n";
$cum = [1 => 0, 2 => 0, 3 => 0]; $cumRaw = 0; $cumG = 0; $prev = 1; $res = [];
for ($l = 1; $l < max($targets); $l++) {
	$need = expFor($l + 1) - expFor($l);
	$mult = stage($l, $stages) * ($l <= 50 ? 1.5 : 1.0);
	$base = $need / $mult;
	$cumRaw += $base;
	foreach ([2, 3, 4] as $k) $cum[$k - 1] += $base / rawAt($l, $raw, $k);
	$cumG += $base / 1.5 / rawAt($l, $raw, 3);
	if (in_array($l + 1, $targets, true)) {
		$res[$l + 1] = [$cum[1], $cum[2], $cum[3]];
		$out .= "| " . ($l + 1) . " | " . kfmt(expFor($l + 1)) . " | " . kfmt($cumRaw) . " | x" . stage($l + 1, $stages) . " | " . number_format($cum[1], 0) . ' / ' . number_format($cum[2], 0) . ' / ' . number_format($cum[3], 0) . " h | " . number_format($cumG, 0) . " h |\n";
	}
}
$out .= "\n*Green stamina: the first 3 hours of a full 42 h stamina give +50%; a 3-hours-a-day player refills it offline (39:00 to 42:00 takes 18 h 10 min logged out), so casual players get x1.5 on nearly all their hunting; long sessions do not.\n";
// raw assumptions table
$out .= "\nAssumed raw exp/h (solo, decent spot; parties and boosted creature/prey/XP boost go higher):\n\n| Levels | Low | Mid | High |\n|---|---|---|---|\n";
foreach ($raw as $r) $out .= "| {$r[0]}-{$r[1]} | " . kfmt($r[2]) . " | " . kfmt($r[3]) . " | " . kfmt($r[4]) . " |\n";
// effective exp/h shown to players (mid raw x stage)
$out .= "\nWhat players see (mid raw x stage, no stamina bonus): ";
$parts = [];
foreach ([40, 80, 120, 180, 250, 350, 450, 550] as $l) $parts[] = "L$l ≈ " . kfmt(rawAt($l, $raw, 3) * stage($l, $stages) * ($l <= 50 ? 1.5 : 1)) . "/h";
$out .= implode(', ', $parts) . ".\n";
file_put_contents(WORK . '/out-exp.md', $out);
echo $out;
