<?php
/**
 * wheelart/icons.php - the Wheel of Destiny's glyphs (wheel chat, D52): the perks that have no spell icon
 * (dedication, leech, skills, vessels, the 200-point slices' perks, revelation perks without a spell), the four
 * domain signs, the elements and stats of gem mods, gold, gems, fragments and the "works now" marks. The outlines come
 * from game-icons.net (CC BY 3.0, owner's choice 2026-10-03; game-icons/SOURCES.txt); the finish is ours: engraved gold
 * with a thin dark edge and a soft shadow, or a cream sign on a coloured disc for the elements. The gems are our own drawing.
 * Drawn here as SVG (nothing copied or downloaded); render.ps1 shoots one sheet per size with headless Edge.
 *
 *   tools\php\php.exe deploy\ltc\wheelart\icons.php <work dir> [--cells 32,26,22]
 *
 * Writes icons-<cell>.svg (8 columns, 2 px gaps), gems-<cell>.svg (64, 44 and 30 px) and wheel_icons.lua (each
 * glyph's and gem's place in its sheet, by name).
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$work = $argv[1] ?? '';
$cells = [32, 26, 22, 18, 16, 15, 12];
foreach ($argv as $i => $a) {
	if ($a === '--cells' && isset($argv[$i + 1])) {
		$cells = array_map('intval', explode(',', $argv[$i + 1]));
	}
}
if ($work === '' || (!is_dir($work) && !mkdir($work, 0775, true))) {
	fwrite(STDERR, "usage: icons.php <work dir> [--cells 32,26,22,18,16,15,12]\n");
	exit(2);
}

// our name => [game-icons.net file, finish]: 'gold' (engraved gold), 'green' / 'grey' (the marks), or the colour of an
// element's badge (a cream sign on a coloured disc)
const GLYPHS = [
	// dedication
	'health' => ['skoll/hearts', 'gold'], 'mana' => ['sbed/water-drop', 'gold'], 'capacity' => ['delapouite/backpack', 'gold'],
	'mitigation' => ['lorc/bordered-shield', 'gold'],
	// conviction
	'lifeLeech' => ['lorc/heart-drop', 'gold'], 'manaLeech' => ['delapouite/bolt-drop', 'gold'], 'melee' => ['lorc/broadsword', 'gold'],
	'distance' => ['delapouite/bow-arrow', 'gold'], 'magic' => ['lorc/crystal-wand', 'gold'], 'fist' => ['lorc/fist', 'gold'],
	'vessel' => ['lorc/cut-diamond', 'gold'],
	// the 200-point slices' perks
	'battleInstinct' => ['lorc/swords-emblem', 'gold'], 'battleHealing' => ['delapouite/healing-shield', 'gold'],
	'positionalTactics' => ['delapouite/convergence-target', 'gold'], 'ballisticMastery' => ['lorc/arrowhead', 'gold'],
	'runicMastery' => ['lorc/rune-stone', 'gold'], 'focusMastery' => ['delapouite/eye-target', 'gold'],
	'healingLink' => ['lorc/linked-rings', 'gold'], 'guidingPresence' => ['lorc/aura', 'gold'], 'sanctuary' => ['lorc/lotus', 'gold'],
	// revelation perks without a spell of their own
	'giftOfLife' => ['lorc/ankh', 'gold'], 'combatMastery' => ['lorc/crossed-axes', 'gold'], 'blessingOfTheGrove' => ['lorc/sprout', 'gold'],
	'drainBody' => ['delapouite/vampire-cape', 'gold'], 'ascetic' => ['lorc/meditation', 'gold'],
	// the domains' signs
	'leaf' => ['lorc/linden-leaf', 'gold'], 'flame' => ['carl-olsen/flame', 'gold'], 'wave' => ['lorc/waves', 'gold'],
	'star' => ['delapouite/polar-star', 'gold'],
	// the elements (resistances on gems)
	'physical' => ['lorc/sword-wound', '#6f665c'], 'holy' => ['caro-asercion/heraldic-sun', '#a8841c'], 'death' => ['lorc/dread-skull', '#4b2f66'],
	'fire' => ['lorc/fireball', '#b0441a'], 'earth' => ['lorc/mountains', '#3d7023'], 'ice' => ['lorc/snowflake-2', '#2c7fab'],
	'energy' => ['lorc/focused-lightning', '#7033b0'], 'manaDrain' => ['lorc/magic-swirl', '#2a46a6'], 'lifeDrain' => ['lorc/broken-heart', '#952335'],
	// other gem and workshop stats
	'dodge' => ['lorc/dodging', 'gold'], 'critical' => ['lorc/explosion-rays', 'gold'], 'momentum' => ['lorc/hourglass', 'gold'],
	'gem' => ['lorc/gems', 'gold'], 'fragment' => ['lorc/crystal-bars', 'gold'], 'gold' => ['delapouite/two-coins', 'gold'],
	// marks
	'check' => ['delapouite/check-mark', 'green'], 'cross' => ['lorc/cross-mark', 'grey'], 'lock' => ['delapouite/plain-padlock', 'gold'],
	'search' => ['lorc/magnifying-glass', 'gold'], 'help' => ['sbed/help', 'gold'],
];

// an icon's outline from its game-icons.net file (the set draws a black square first: left out)
function iconPath(string $file): string
{
	static $cache = [];
	if (!isset($cache[$file])) {
		$svg = file_get_contents(__DIR__ . "/game-icons/$file.svg");
		if ($svg === false) {
			fwrite(STDERR, "missing game-icons/$file.svg\n");
			exit(1);
		}
		preg_match_all('/<path[^>]*\sd="([^"]+)"/', $svg, $m);
		$cache[$file] = implode(' ', array_filter($m[1], fn($d) => trim($d) !== 'M0 0h512v512H0z'));
	}
	return $cache[$file];
}

// the finishes, once per sheet
function glyphDefs(): string
{
	return '<defs>' .
		'<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff4cf"/><stop offset="0.45" stop-color="#ecc876"/><stop offset="1" stop-color="#a8792b"/></linearGradient>' .
		'<linearGradient id="cream" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fffbf0"/><stop offset="1" stop-color="#e6d8b8"/></linearGradient>' .
		'<linearGradient id="green" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c8f5d2"/><stop offset="1" stop-color="#5fbf76"/></linearGradient>' .
		'<linearGradient id="grey" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c8cde0"/><stop offset="1" stop-color="#7d86a6"/></linearGradient>' .
		'<radialGradient id="disc" cx="38%" cy="32%" r="75%"><stop offset="0" stop-color="#ffffff" stop-opacity="0.32"/><stop offset="0.6" stop-color="#ffffff" stop-opacity="0"/><stop offset="1" stop-color="#000000" stop-opacity="0.35"/></radialGradient>' .
		'</defs>';
}

// one glyph in a cell x cell box: the outline filled with the finish, a thin dark edge under it and a soft shadow
function glyphSvg(string $name, float $cell): string
{
	[$file, $finish] = GLYPHS[$name];
	$d = iconPath($file);
	if ($finish[0] === '#') {
		// an element: a coloured disc with a gold rim, the sign in cream
		$r = $cell * 0.47;
		$c = $cell / 2;
		$out = sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s"/><circle cx="%s" cy="%s" r="%s" fill="url(#disc)"/>', f($c), f($c), f($r), $finish, f($c), f($c), f($r));
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#1b1305" stroke-width="%s"/>', f($c), f($c), f($r), f(max(0.8, $cell / 22)));
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#d9b45a" stroke-width="%s" opacity="0.9"/>', f($c), f($c), f($r - max(0.7, $cell / 28)), f(max(0.6, $cell / 36)));
		$inner = $cell * 0.6;
		$k = $inner / 512;
		$edge = 1.2 / $k;
		$out .= sprintf('<g transform="translate(%s %s) scale(%s)"><path d="%s" fill="url(#cream)" stroke="#1b1305" stroke-opacity="0.55" stroke-width="%s" stroke-linejoin="round" paint-order="stroke"/></g>', f($c - $inner / 2), f($c - $inner / 2), rtrim(rtrim(sprintf('%.6f', $k), '0'), '.'), $d, f($edge));
		return $out;
	}
	$margin = $cell * 0.05;
	$k = ($cell - 2 * $margin) / 512;
	$edge = 1.5 / $k; // a dark edge of about 0.75 px outside the shape
	$shadow = sprintf('<g transform="translate(%s %s) scale(%s)" opacity="0.55"><path d="%s" fill="#000000"/></g>', f($margin), f($margin + max(0.6, $cell / 32)), rtrim(rtrim(sprintf('%.6f', $k), '0'), '.'), $d);
	return $shadow . sprintf('<g transform="translate(%s %s) scale(%s)"><path d="%s" fill="url(#%s)" stroke="#1b1305" stroke-width="%s" stroke-linejoin="round" paint-order="stroke"/></g>', f($margin), f($margin), rtrim(rtrim(sprintf('%.6f', $k), '0'), '.'), $d, $finish, f($edge));
}

function f(float $v): string
{
	return rtrim(rtrim(sprintf('%.3f', $v), '0'), '.');
}

$names = array_keys(GLYPHS);
$cols = 8;
$lua = "-- written by deploy/ltc/wheelart/icons.php (do not edit): the wheel's glyphs, by name, in each sheet (perk icons from\n-- game-icons.net, CC BY 3.0: deploy/ltc/wheelart/game-icons/SOURCES.txt), and the gems\nreturn {\n";
foreach ($cells as $cell) {
	$gap = 2;
	$rows = (int)ceil(count($names) / $cols);
	$W = $cols * ($cell + $gap) + $gap;
	$H = $rows * ($cell + $gap) + $gap;
	$svg = sprintf('<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><style>html,body{margin:0;background:transparent}</style>', $W, $H, $W, $H);
	$svg .= glyphDefs();
	$lua .= sprintf("  [%d] = { sheet = { w = %d, h = %d }, cells = {\n", $cell, $W, $H);
	$k = 0;
	foreach ($names as $name) {
		$x = $gap + ($k % $cols) * ($cell + $gap);
		$y = $gap + intdiv($k, $cols) * ($cell + $gap);
		$svg .= sprintf('<svg x="%d" y="%d" width="%d" height="%d" viewBox="0 0 %d %d" overflow="hidden">%s</svg>', $x, $y, $cell, $cell, $cell, $cell, glyphSvg($name, $cell));
		$lua .= sprintf("    %s = { %d, %d, %d, %d },\n", $name, $x, $y, $cell, $cell);
		$k++;
	}
	$svg .= '</svg>';
	file_put_contents("$work/icons-$cell.svg", $svg);
	file_put_contents("$work/icons-$cell.size", "$W $H");
	$lua .= "  } },\n";
	printf("icons %d px: %d glyphs, sheet %d x %d\n", $cell, count($names), $W, $H);
}
// ---- orbs and badges: the wheel's own slice icons, as players know them from the real wheel (look only): a small
// painted orb (a dark disc lit from inside in the perk's colour, the sign bright on it) under the round inlay, and tiny
// badges for what each point of a slice gives. The signs are the same game-icons.net outlines; the painting is ours.
// orb colour per perk (a familiar mapping: red life, blue mana, orange melee, green distance, violet magic; each big
// perk its own colour)
const ORB = [
	'health' => '#e0393e', 'mana' => '#2f7de0', 'capacity' => '#c98a2e', 'mitigation' => '#8fa3c0',
	'lifeLeech' => '#d02a52', 'manaLeech' => '#3a5fe8', 'melee' => '#e0702a', 'distance' => '#52b03a',
	'magic' => '#9a4ae0', 'fist' => '#d8902c', 'vessel' => '#3ec0c8',
	'battleInstinct' => '#e0502e', 'battleHealing' => '#3ec46a', 'positionalTactics' => '#e0b83a',
	'ballisticMastery' => '#86c83a', 'runicMastery' => '#9a5ae0', 'focusMastery' => '#e0842a',
	'healingLink' => '#3ec4a0', 'guidingPresence' => '#e8c84a', 'sanctuary' => '#e070b0',
	'giftOfLife' => '#f0d070', 'combatMastery' => '#d04030', 'blessingOfTheGrove' => '#5cc040',
	'drainBody' => '#8a40d0', 'ascetic' => '#e8b050',
	'leaf' => '#7cbf3a', 'flame' => '#c8365f', 'wave' => '#2a9fb8', 'star' => '#9c45cf',
];

// one orb, cell x cell, filling the square (the inlay's frame hides its corners), painted as the real wheel's icons
// look (look only): a dark sign standing in a glowing aura of the perk's colour - a near-black ground, the colour
// glowing from the middle with wisps of energy, a bright halo round the sign, the sign dark with a faint lit edge
function orbSvg(string $name, float $cell): string
{
	static $n = 0;
	$n++;
	$col = ORB[$name];
	$d = iconPath(GLYPHS[$name][0]);
	$id = "o$n";
	$c = $cell / 2;
	$inner = $cell * 0.70;
	$k = $inner / 512;
	$o = ($cell - $inner) / 2;
	$sx = rtrim(rtrim(sprintf('%.6f', $k), '0'), '.');
	[$r, $g, $b] = array_map(fn($v) => round($v / 255, 3), sscanf(mixHex($col, '#ffffff', 0.25), '#%02x%02x%02x'));
	$out = '<defs>' .
		sprintf('<radialGradient id="%sb" cx="50%%" cy="50%%" r="60%%"><stop offset="0" stop-color="%s"/><stop offset="0.42" stop-color="%s"/><stop offset="0.85" stop-color="%s"/><stop offset="1" stop-color="#030305"/></radialGradient>', $id, mixHex($col, '#ffffff', 0.35), $col, mixHex($col, '#000000', 0.78)) .
		sprintf('<radialGradient id="%sm" cx="50%%" cy="50%%" r="50%%"><stop offset="0.2" stop-color="#ffffff"/><stop offset="1" stop-color="#000000"/></radialGradient>', $id) .
		sprintf('<mask id="%sk"><rect width="%s" height="%s" fill="url(#%sm)"/></mask>', $id, f($cell), f($cell), $id) .
		sprintf('<filter id="%sw" x="0" y="0" width="100%%" height="100%%"><feTurbulence type="fractalNoise" baseFrequency="%s" numOctaves="2" seed="%d"/><feColorMatrix type="matrix" values="0 0 0 0 %s  0 0 0 0 %s  0 0 0 0 %s  1.9 0 0 0 -0.75"/></filter>', $id, f(3.4 / $cell), 40 + $n, $r, $g, $b) .
		sprintf('<filter id="%sh" x="-25%%" y="-25%%" width="150%%" height="150%%"><feGaussianBlur stdDeviation="%s"/></filter>', $id, f(max(0.7, $cell / 24) / $k)) .
		'</defs>';
	$out .= sprintf('<rect width="%s" height="%s" fill="url(#%sb)"/>', f($cell), f($cell), $id);
	$out .= sprintf('<rect width="%s" height="%s" filter="url(#%sw)" mask="url(#%sk)" opacity="0.85"/>', f($cell), f($cell), $id, $id);
	// the halo: the sign blurred, bright, twice; then the dark sign with a faint lit edge on top
	$halo = mixHex($col, '#ffffff', 0.6);
	$out .= sprintf('<g transform="translate(%s %s) scale(%s)"><path d="%s" fill="%s" stroke="%s" stroke-width="%s" filter="url(#%sh)"/><path d="%s" fill="%s" stroke="%s" stroke-width="%s" filter="url(#%sh)" opacity="0.7"/></g>', f($o), f($o), $sx, $d, $halo, $halo, f(30), $id, $d, '#ffffff', '#ffffff', f(16), $id);
	$out .= sprintf('<g transform="translate(%s %s) scale(%s)"><path d="%s" fill="#0a0a0f" stroke="%s" stroke-opacity="0.55" stroke-width="%s" stroke-linejoin="round" paint-order="stroke"/></g>', f($o), f($o), $sx, $d, mixHex($col, '#ffffff', 0.5), f(1.0 / $k));
	return $out;
}

// a dedication badge: a tiny disc in the stat's colour with its sign
const BADGE = ['health' => ['skoll/hearts', '#d8343c'], 'mana' => ['sbed/water-drop', '#2f74d8'], 'capacity' => ['delapouite/backpack', '#b07a28'], 'mitigation' => ['lorc/bordered-shield', '#7d8ca8']];

function badgeSvg(string $name, float $cell): string
{
	[$file, $col] = BADGE[$name];
	$c = $cell / 2;
	$out = sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="#05060c" stroke-width="%s"/>', f($c), f($c), f($c - 0.5), $col, f(max(0.8, $cell / 10)));
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="#ffffff" opacity="0.2"/>', f($c * 0.8), f($c * 0.7), f($c * 0.42));
	$inner = $cell * 0.62;
	$k = $inner / 512;
	$o = ($cell - $inner) / 2;
	return $out . sprintf('<g transform="translate(%s %s) scale(%s)"><path d="%s" fill="#ffffff"/></g>', f($o), f($o), rtrim(rtrim(sprintf('%.6f', $k), '0'), '.'), iconPath($file));
}

function mixHex(string $a, string $b, float $t): string
{
	$x = sscanf($a, '#%02x%02x%02x');
	$y = sscanf($b, '#%02x%02x%02x');
	return sprintf('#%02x%02x%02x', (int)round($x[0] + ($y[0] - $x[0]) * $t), (int)round($x[1] + ($y[1] - $x[1]) * $t), (int)round($x[2] + ($y[2] - $x[2]) * $t));
}

// the orb sheets (the slices' inlays: 20, 18 and 15 px, the spell icons' sizes; the medallions: 32, 26 and 22 px) and the
// badge sheets (10, 9 and 8 px)
$lua .= "  orbs = {\n";
foreach ([32, 26, 22, 20, 18, 15] as $cell) {
	$gap = 2;
	$list = array_keys(ORB);
	$W = 8 * ($cell + $gap) + $gap;
	$H = (int)ceil(count($list) / 8) * ($cell + $gap) + $gap;
	$svg = sprintf('<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><style>html,body{margin:0;background:transparent}</style>', $W, $H, $W, $H);
	$lua .= sprintf("    [%d] = { sheet = { w = %d, h = %d }, cells = {", $cell, $W, $H);
	foreach ($list as $i => $name) {
		$x = $gap + ($i % 8) * ($cell + $gap);
		$y = $gap + intdiv($i, 8) * ($cell + $gap);
		$svg .= sprintf('<svg x="%d" y="%d" width="%d" height="%d" viewBox="0 0 %d %d" overflow="hidden">%s</svg>', $x, $y, $cell, $cell, $cell, $cell, orbSvg($name, $cell));
		$lua .= sprintf(" %s = { %d, %d, %d, %d },", $name, $x, $y, $cell, $cell);
	}
	$svg .= '</svg>';
	file_put_contents("$work/orbs-$cell.svg", $svg);
	file_put_contents("$work/orbs-$cell.size", "$W $H");
	$lua .= " } },\n";
	printf("orbs %d px: %d, sheet %d x %d\n", $cell, count($list), $W, $H);
}
$lua .= "  },\n  badges = {\n";
foreach ([10, 9, 8] as $cell) {
	$gap = 2;
	$list = array_keys(BADGE);
	$W = count($list) * ($cell + $gap) + $gap;
	$H = $cell + 2 * $gap;
	$svg = sprintf('<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><style>html,body{margin:0;background:transparent}</style>', $W, $H, $W, $H);
	$lua .= sprintf("    [%d] = { sheet = { w = %d, h = %d }, cells = {", $cell, $W, $H);
	foreach ($list as $i => $name) {
		$x = $gap + $i * ($cell + $gap);
		$svg .= sprintf('<svg x="%d" y="%d" width="%d" height="%d" viewBox="0 0 %d %d" overflow="hidden">%s</svg>', $x, $gap, $cell, $cell, $cell, $cell, badgeSvg($name, $cell));
		$lua .= sprintf(" %s = { %d, %d, %d, %d },", $name, $x, $gap, $cell, $cell);
	}
	$svg .= '</svg>';
	file_put_contents("$work/badges-$cell.svg", $svg);
	file_put_contents("$work/badges-$cell.size", "$W $H");
	$lua .= " } },\n";
	printf("badges %d px: sheet %d x %d\n", $cell, $W, $H);
}
$lua .= "  },\n";

// the revealed gems: three cuts drawn in greys (lesser round, regular oval, greater step cut), tinted in the client
// with their domain's colour (image-color multiplies: the dark edge stays dark, the light facets take the colour)
function gems(): array
{
	$edge = 'stroke="#141826" stroke-width="2.4" stroke-linejoin="round"';
	$line = 'fill="none" stroke="#3c4152" stroke-width="1.1" stroke-linejoin="round"';
	$spark = '<path d="M47 13 L48.4 17.6 L53 19 L48.4 20.4 L47 25 L45.6 20.4 L41 19 L45.6 17.6 Z" fill="#ffffff"/>';
	return [
		'lesser' => '<circle cx="32" cy="32" r="19" fill="#c9cdd6" ' . $edge . '/>'
			. '<path d="M32 19 L41.2 22.8 L45 32 L41.2 41.2 L32 45 L22.8 41.2 L19 32 L22.8 22.8 Z" fill="#eef0f4"/>'
			. '<path d="M32 13 L32 19 M45.4 18.6 L41.2 22.8 M51 32 L45 32 M45.4 45.4 L41.2 41.2 M32 51 L32 45 M18.6 45.4 L22.8 41.2 M13 32 L19 32 M18.6 18.6 L22.8 22.8" ' . $line . '/>'
			. '<path d="M32 19 L41.2 22.8 L45 32 L41.2 41.2 L32 45 L22.8 41.2 L19 32 L22.8 22.8 Z" ' . $line . '/>'
			. '<path d="M32 19 L45 32 L32 45 L19 32 Z" fill="#ffffff" fill-opacity="0.55"/>'
			. '<path d="M22.8 41.2 L32 45 L41.2 41.2 L45 32 L51 32 C51 42.5 42.5 51 32 51 C21.5 51 13 42.5 13 32 L19 32 Z" fill="#000000" fill-opacity="0.16"/>',
		'regular' => '<ellipse cx="32" cy="32" rx="17" ry="23" fill="#c9cdd6" ' . $edge . '/>'
			. '<ellipse cx="32" cy="32" rx="9.5" ry="14" fill="#eef0f4"/>'
			. '<ellipse cx="32" cy="32" rx="9.5" ry="14" ' . $line . '/>'
			. '<path d="M32 9 L32 18 M44 16 L38.8 21.6 M49 32 L41.5 32 M44 48 L38.8 42.4 M32 55 L32 46 M20 48 L25.2 42.4 M15 32 L22.5 32 M20 16 L25.2 21.6" ' . $line . '/>'
			. '<path d="M32 18 L41.5 32 L32 46 L22.5 32 Z" fill="#ffffff" fill-opacity="0.55"/>'
			. '<path d="M15 32 C15 44.7 22.6 55 32 55 C41.4 55 49 44.7 49 32 L41.5 32 C41.5 39.7 37.2 46 32 46 C26.8 46 22.5 39.7 22.5 32 Z" fill="#000000" fill-opacity="0.16"/>',
		'greater' => '<path d="M21 8 H43 L56 21 V43 L43 56 H21 L8 43 V21 Z" fill="#c9cdd6" ' . $edge . '/>'
			. '<path d="M24.5 15 H39.5 L49 24.5 V39.5 L39.5 49 H24.5 L15 39.5 V24.5 Z" fill="#dde0e7"/>'
			. '<path d="M27.5 22 H36.5 L42 27.5 V36.5 L36.5 42 H27.5 L22 36.5 V27.5 Z" fill="#f4f5f8"/>'
			. '<path d="M24.5 15 H39.5 L49 24.5 V39.5 L39.5 49 H24.5 L15 39.5 V24.5 Z M27.5 22 H36.5 L42 27.5 V36.5 L36.5 42 H27.5 L22 36.5 V27.5 Z" ' . $line . '/>'
			. '<path d="M21 8 L24.5 15 M43 8 L39.5 15 M56 21 L49 24.5 M56 43 L49 39.5 M43 56 L39.5 49 M21 56 L24.5 49 M8 43 L15 39.5 M8 21 L15 24.5" ' . $line . '/>'
			. '<path d="M27.5 22 H36.5 L42 27.5 L22 36.5 V27.5 Z" fill="#ffffff" fill-opacity="0.6"/>'
			. '<path d="M8 43 L15 39.5 L24.5 49 L21 56 Z M56 43 L49 39.5 L39.5 49 L43 56 Z M21 56 L24.5 49 H39.5 L43 56 Z" fill="#000000" fill-opacity="0.18"/>'
			. $spark,
	];
}

$lua .= "  gems = {\n";
foreach ([64, 44, 30] as $cell) {
	$gap = 2;
	$list = gems();
	$W = count($list) * ($cell + $gap) + $gap;
	$H = $cell + 2 * $gap;
	$svg = sprintf('<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><style>html,body{margin:0;background:transparent}</style>', $W, $H, $W, $H);
	$lua .= sprintf("    [%d] = { sheet = { w = %d, h = %d }, cells = {", $cell, $W, $H);
	$k = 0;
	foreach ($list as $name => $body) {
		$x = $gap + $k * ($cell + $gap);
		$svg .= sprintf('<g transform="translate(%d %d) scale(%s)">%s</g>', $x, $gap, rtrim(rtrim(sprintf('%.4f', $cell / 64), '0'), '.'), $body);
		$lua .= sprintf(" %s = { %d, %d, %d, %d },", $name, $x, $gap, $cell, $cell);
		$k++;
	}
	$svg .= '</svg>';
	file_put_contents("$work/gems-$cell.svg", $svg);
	file_put_contents("$work/gems-$cell.size", "$W $H");
	$lua .= " } },\n";
	printf("gems %d px: sheet %d x %d\n", $cell, $W, $H);
}
$lua .= "  },\n";
$lua .= "}\n";
file_put_contents("$work/wheel_icons.lua", $lua);

// the top bar's button (20 x 20): a small wheel in the four domain colours round the moon; the badge version has a
// gold dot while points wait to be spent
function buttonSvg(bool $badge): string
{
	$c = 10;
	$out = '<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 20 20"><style>html,body{margin:0;background:transparent}</style>';
	$colours = ['#45b873', '#b52a40', '#2a5cb4', '#b07ee6'];
	$quarters = [[270, 360], [0, 90], [180, 270], [90, 180]];
	foreach ($quarters as $i => [$a0, $a1]) {
		$p = function (float $r, float $a) use ($c) {
			return sprintf('%.2f %.2f', $c + $r * sin(deg2rad($a)), $c - $r * cos(deg2rad($a)));
		};
		$out .= sprintf('<path d="M%s L%s A8.6 8.6 0 0 1 %s Z" fill="%s"/>', $p(0, 0), $p(8.6, $a0 + 4), $p(8.6, $a1 - 4), $colours[$i]);
	}
	$out .= '<circle cx="10" cy="10" r="9.2" fill="none" stroke="#d9b45a" stroke-width="1.4"/>';
	$out .= '<circle cx="10" cy="10" r="3.6" fill="#0a0f29" stroke="#d9b45a" stroke-width="1"/><circle cx="10.6" cy="9.4" r="1.6" fill="#e9e4d4"/>';
	if ($badge) {
		$out .= '<circle cx="16" cy="4" r="3.6" fill="#f0d68a" stroke="#0a0f29" stroke-width="1.4"/>';
	}
	return $out . '</svg>';
}
file_put_contents("$work/button.svg", buttonSvg(false));
file_put_contents("$work/button-badge.svg", buttonSvg(true));
