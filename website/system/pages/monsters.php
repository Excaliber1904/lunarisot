<?php
/**
 * Monsters
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @author    Lee
 * @copyright 2020 MyAAC
 * @link      https://my-aac.org
 */

/*
 * TibiaOT (owner, 2026-10-01: "make sure ... all monsters display properly and accurate info as well as their image.
 * ideally lets have the animated images display for each boss"): rewritten in the site's own style, to be read in
 * seconds (see the Moon Hunts page). The list is a grid of picture cards with search, a boss / creature filter and the
 * bestiary class; a creature's page shows its picture (animated, drawn from the game client by
 * tools/creatureimages), the boss class, the facts with item icons, the damage it takes from every element, what it
 * can't be affected by, where to find it, its loot with amounts, its summons and what it says. All of it is what the
 * game server wrote at its last start (tibiaot_export_monsters.lua), so it is exactly the game's data.
 * Fixed on the way: names with an apostrophe (Goshnar's Malice) showed no picture (the old page put the file name
 * unquoted in a CSS url()), big creatures were cut at 64 pixels, "Speed: 1" was a meaningless "speed level", the
 * list swapped the summon and convince columns, and element numbers showed the resistance, not the damage taken.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */

use MyAAC\Models\Monster;

defined('MYAAC') or die('Direct access not allowed!');
$title = 'Creatures';

if (!function_exists('lunarisCreatureImage')) {
	/** Our hosted picture: the animated one drawn from the client when there is one, else the still one. */
	function lunarisCreatureImage(array $monster, bool $animated = true): string
	{
		$file = str_replace(' ', '', strtolower(trim((string)$monster['name']))) . '.gif';
		$dir = 'images/monsters/';
		if ($animated && is_file(BASE . $dir . 'animated/' . $file)) {
			return BASE_URL . $dir . 'animated/' . rawurlencode($file);
		}
		foreach ([strtolower(trim((string)$monster['name'])) . '.gif', $file] as $still) {
			if (is_file(BASE . $dir . $still)) {
				return BASE_URL . $dir . rawurlencode($still);
			}
		}
		$look = json_decode((string)$monster['look'], true) ?: [];
		if (!empty($look['typeEx'])) {
			return setting('core.item_images_url') . (int)$look['typeEx'] . setting('core.item_images_extension');
		}
		if (!empty($look['type'])) {
			$q = ['id' => (int)$look['type']];
			foreach (['addons', 'head', 'body', 'legs', 'feet'] as $k) {
				if (!empty($look[$k])) {
					$q[$k] = (int)$look[$k];
				}
			}
			return setting('core.outfit_images_url') . '?' . http_build_query($q);
		}
		return BASE_URL . $dir . 'nophoto.png';
	}
}

echo (static function (): string {
	$e = static fn($text): string => htmlspecialchars((string)$text, ENT_QUOTES, 'UTF-8');
	$sprite = static fn(int $id, string $class = 'cr-sprite'): string => '<img class="' . $class . '" src="' . $e(setting('core.item_images_url') . $id . setting('core.item_images_extension')) . '" alt=""/>';
	$num = static fn($n): string => number_format((float)$n, 0, '.', ',');
	$detailsOf = static fn(array $m): array => json_decode((string)($m['details'] ?? ''), true) ?: [];
	$bossOf = static function (array $m) use ($detailsOf): string {
		$boss = (string)($detailsOf($m)['boss'] ?? '');
		return $boss !== '' ? $boss : (!empty($m['rewardboss']) ? 'Boss' : '');
	};
	$box = static function (string $title, string $content, string $id = '') use ($e): string {
		global $twig;
		$html = $twig->render('tables.headline.html.twig', ['title' => $e($title), 'content' => $content]);
		return ($id !== '' ? '<div id="' . $e($id) . '">' . $html . '</div>' : $html) . '<br/>';
	};

	$css = '<style>
.cr { color: #5A2800; }
.cr .InnerTableContainer { padding: 8px 10px; box-sizing: border-box; }
.cr p { margin: 4px 0 8px; line-height: 1.45; }
.cr .muted { color: #6b5a3e; font-size: 11px; }
.cr .cr-sprite { width: 32px; height: 32px; image-rendering: pixelated; vertical-align: middle; flex: none; }
.cr-tag { display: inline-block; padding: 1px 6px; border-radius: 3px; background: #505050; color: #fff; font-size: 10px; white-space: nowrap; vertical-align: middle; }
.cr-tag.Bane { background: #7a5a1e; } .cr-tag.Archfoe { background: #8f2f1b; } .cr-tag.Nemesis { background: #4a1f66; } .cr-tag.Boss { background: #505050; }
.cr-card .cr-tag { color: #fff; }
.cr-tag.light { background: #E2D2B4; color: #5A2800; border: 1px solid #C9AE82; }
.cr-tools { display: flex; flex-wrap: wrap; gap: 6px; align-items: center; margin-bottom: 8px; }
.cr-tools input, .cr-tools select { padding: 3px 6px; border: 1px solid #C9AE82; border-radius: 4px; background: #fff8ec; color: #5A2800; font-size: 12px; }
.cr-tools input { flex: 1 1 180px; min-width: 0; }
.cr-chips { display: flex; flex-wrap: wrap; gap: 6px; }
.cr-chips a { padding: 3px 10px; background: #E2D2B4; border: 1px solid #C9AE82; border-radius: 12px; font-size: 12px; text-decoration: none; cursor: pointer; }
.cr-chips a.on { background: #505050; border-color: #333; color: #fff; }
.cr-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(118px, 1fr)); gap: 6px; }
.cr-card { display: flex; flex-direction: column; align-items: center; gap: 2px; padding: 6px 4px; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; text-decoration: none; text-align: center; min-width: 0; }
.cr-card:hover { background: #E2D2B4; }
.cr-card .pic { width: 64px; height: 64px; display: flex; align-items: center; justify-content: center; }
.cr-card .pic img { max-width: 64px; max-height: 64px; image-rendering: pixelated; }
.cr-card b { font-size: 12px; line-height: 1.25; word-break: break-word; }
.cr-card span { font-size: 10px; color: #6b5a3e; line-height: 1.3; }
.cr-hero { display: flex; gap: 14px; align-items: center; margin-bottom: 8px; }
.cr-hero .pic { width: 136px; height: 136px; flex: none; display: flex; align-items: center; justify-content: center; background: #E2D2B4; border: 1px solid #C9AE82; border-radius: 6px; }
.cr-hero .pic img { image-rendering: pixelated; }
.cr-hero h2 { margin: 0 0 4px; font-size: 20px; }
.cr-hero .tags { display: flex; flex-wrap: wrap; gap: 4px; margin-bottom: 4px; }
.cr-facts { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 6px; }
.cr-fact { display: flex; align-items: center; gap: 8px; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; padding: 6px 8px; min-width: 0; }
.cr-fact b { display: block; font-size: 14px; }
.cr-fact span { display: block; font-size: 11px; color: #6b5a3e; }
.cr-elements { display: grid; grid-template-columns: repeat(auto-fill, minmax(96px, 1fr)); gap: 6px; }
.cr-el { text-align: center; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; padding: 5px 4px; }
.cr-el b { display: block; font-size: 15px; }
.cr-el span { display: block; font-size: 11px; }
.cr-el.weak { background: #dcebd3; border-color: #8fb67c; } .cr-el.weak b { color: #2e7d32; }
.cr-el.strong { background: #f2d9c9; border-color: #c99a7c; } .cr-el.strong b { color: #a33a12; }
.cr-el.immune { background: #ddd5c7; border-color: #a99d88; } .cr-el.immune b { color: #555; }
.cr-chiplist { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 8px; }
.cr-loot { display: grid; grid-template-columns: repeat(auto-fill, minmax(190px, 1fr)); gap: 6px; }
.cr-item { display: flex; align-items: center; gap: 8px; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; padding: 4px 6px; min-width: 0; }
.cr-item > div { min-width: 0; }
.cr-item b { display: block; font-size: 12px; line-height: 1.25; }
.cr-item span { font-size: 11px; color: #6b5a3e; }
.cr-r, .cr-item .cr-r { display: inline-block; padding: 0 5px; border-radius: 3px; font-size: 10px; color: #fff; }
.cr-r.always { background: #2e7d32; } .cr-r.common { background: #3f6b8f; } .cr-r.uncommon { background: #6b5a3e; }
.cr-r.semi-rare { background: #8f6a1b; } .cr-r.rare { background: #8f2f1b; } .cr-r.very-rare { background: #4a1f66; }
.cr-voices { margin: 0; padding: 0; list-style: none; }
.cr-voices li { display: inline-block; margin: 0 8px 4px 0; font-weight: bold; font-size: 11px; color: #FE6500; text-shadow: 1px 1px 0 #000, -1px 1px 0 #000, 1px -1px 0 #000, -1px -1px 0 #000; }
.cr-js .cr-hidden { display: none !important; }
</style>';

	// ------------------------------------------------------------------------------------------ the list
	if (empty($_REQUEST['name'])) {
		$monsters = MyAAC\Cache::remember('lunaris-creatures', 5 * 60, static function () {
			return Monster::where('hide', '!=', 1)->orderBy('name')->get()->toArray();
		});
		$bosses = 0;
		$classes = [];
		$cards = '';
		foreach ($monsters as $m) {
			$d = $detailsOf($m);
			$boss = $bossOf($m);
			$bosses += $boss !== '' ? 1 : 0;
			$class = (string)($d['class'] ?? '');
			if ($class !== '') {
				$classes[$class] = ($classes[$class] ?? 0) + 1;
			}
			// bosses move on the list too (their pictures are small); the others stay still to keep the page light
			$cards .= '<a class="cr-card" href="' . $e(getMonsterLink($m['name'], false)) . '" data-name="' . $e(strtolower($m['name'])) . '" data-boss="' . ($boss !== '' ? 1 : 0) . '" data-class="' . $e($class) . '" data-hp="' . (int)$m['health'] . '" data-exp="' . (int)$m['exp'] . '">'
				. '<div class="pic"><img loading="lazy" src="' . $e(lunarisCreatureImage($m, $boss !== '')) . '" alt=""/></div>'
				. '<b>' . $e($m['name']) . '</b>'
				. '<span>' . $num($m['health']) . ' HP &middot; ' . $num($m['exp']) . ' XP</span>'
				. ($boss !== '' ? '<span><span class="cr-tag ' . $e($boss) . '">' . $e($boss) . '</span></span>' : '')
				. '</a>';
		}
		ksort($classes);
		$total = count($monsters);
		$startBoss = !empty($_REQUEST['boss']);
		$classOptions = '<option value="">Every kind</option>';
		foreach ($classes as $class => $n) {
			$classOptions .= '<option value="' . $e($class) . '">' . $e($class) . ' (' . $n . ')</option>';
		}
		$tools = '<p>Every creature you can fight here, with the game\'s own numbers. Click one for its loot, weaknesses and where to find it. <span class="muted">(Data from the game server\'s last start.)</span></p>'
			. '<div class="cr-tools">'
			. '<input type="search" id="cr-search" placeholder="Search a creature..." aria-label="Search a creature"/>'
			. '<select id="cr-class" aria-label="Kind">' . $classOptions . '</select>'
			. '<select id="cr-sort" aria-label="Sort"><option value="name">A to Z</option><option value="hp">Most health</option><option value="exp">Most experience</option></select>'
			. '</div>'
			. '<div class="cr-chips" id="cr-kind">'
			. '<a data-kind="all"' . ($startBoss ? '' : ' class="on"') . '>All (' . $num($total) . ')</a>'
			. '<a data-kind="creatures">Creatures (' . $num($total - $bosses) . ')</a>'
			. '<a data-kind="bosses"' . ($startBoss ? ' class="on"' : '') . '>Bosses (' . $num($bosses) . ')</a>'
			. '<span class="muted" id="cr-count" style="align-self:center"></span>'
			. '</div>';
		$script = '<script>
(function () {
	var root = document.getElementById("cr"); if (!root) { return; }
	root.className += " cr-js";
	var grid = document.getElementById("cr-grid"), cards = Array.prototype.slice.call(grid.children);
	var search = document.getElementById("cr-search"), klass = document.getElementById("cr-class"), sort = document.getElementById("cr-sort");
	var kind = ' . ($startBoss ? '"bosses"' : '"all"') . ', count = document.getElementById("cr-count");
	function apply() {
		var q = search.value.trim().toLowerCase(), c = klass.value, shown = 0;
		cards.forEach(function (card) {
			var ok = (!q || card.getAttribute("data-name").indexOf(q) !== -1)
				&& (!c || card.getAttribute("data-class") === c)
				&& (kind === "all" || (kind === "bosses") === (card.getAttribute("data-boss") === "1"));
			card.classList.toggle("cr-hidden", !ok);
			shown += ok ? 1 : 0;
		});
		count.textContent = shown + " shown";
	}
	function order() {
		var k = sort.value;
		cards.sort(function (a, b) {
			if (k === "name") { return a.getAttribute("data-name") < b.getAttribute("data-name") ? -1 : 1; }
			return (+b.getAttribute("data-" + k)) - (+a.getAttribute("data-" + k));
		}).forEach(function (card) { grid.appendChild(card); });
	}
	search.addEventListener("input", apply);
	klass.addEventListener("change", apply);
	sort.addEventListener("change", function () { order(); apply(); });
	Array.prototype.forEach.call(document.querySelectorAll("#cr-kind a"), function (a) {
		a.addEventListener("click", function (ev) {
			ev.preventDefault();
			kind = a.getAttribute("data-kind");
			Array.prototype.forEach.call(document.querySelectorAll("#cr-kind a"), function (x) { x.classList.toggle("on", x === a); });
			apply();
		});
	});
	apply();
})();
</script>';
		return $css . '<div class="cr" id="cr">' . $box('Creatures', $tools . '<br/><div class="cr-grid" id="cr-grid">' . $cards . '</div>') . '</div>' . $script;
	}

	// ------------------------------------------------------------------------------------------ one creature
	$name = trim(urldecode(stripslashes((string)$_REQUEST['name'])));
	$model = Monster::where('hide', '!=', 1)->where('name', $name)->first();
	if (!$model) {
		return $css . '<div class="cr">' . $box('Creatures', '<p>There is no creature called <b>' . $e($name) . '</b>. <a href="' . $e(getLink('monsters')) . '">See every creature</a>.</p>') . '</div>';
	}
	$m = $model->toArray();
	$d = $detailsOf($m);
	$boss = $bossOf($m);
	$GLOBALS['title'] = $m['name'];

	// the picture at twice its size (pixel art), at most 128 pixels
	$picture = lunarisCreatureImage($m, true);
	$size = @getimagesize(BASE . 'images/monsters/animated/' . str_replace(' ', '', strtolower(trim($m['name']))) . '.gif');
	$scale = $size ? min(2, 128 / max(1, $size[0], $size[1])) : 2;
	$imgAttr = $size ? ' width="' . (int)round($size[0] * $scale) . '" height="' . (int)round($size[1] * $scale) . '"' : ' style="max-width:128px;max-height:128px"';

	$tags = '';
	if ($boss !== '') {
		$tags .= '<span class="cr-tag ' . $e($boss) . '">' . ($boss === 'Boss' ? 'Boss' : $e($boss) . ' boss') . '</span>';
	}
	if (!empty($d['class'])) {
		$tags .= '<span class="cr-tag light">' . $e($d['class']) . '</span>';
	}
	if (!empty($d['stars'])) {
		$tags .= '<span class="cr-tag light" title="Bestiary difficulty">' . str_repeat('&#9733;', (int)$d['stars']) . str_repeat('&#9734;', max(0, 5 - (int)$d['stars'])) . '</span>';
	}
	$occurrence = [0 => 'Common', 1 => 'Uncommon', 2 => 'Rare', 3 => 'Very rare'];
	if (!empty($d['raceId']) && $boss === '' && isset($occurrence[(int)($d['occurrence'] ?? 0)])) {
		$tags .= '<span class="cr-tag light" title="How often it is found">' . $occurrence[(int)$d['occurrence']] . '</span>';
	}
	$hero = '<div class="cr-hero"><div class="pic"><img src="' . $e($picture) . '"' . $imgAttr . ' alt="' . $e($m['name']) . '"/></div><div>'
		. '<h2>' . $e($m['name']) . '</h2><div class="tags">' . $tags . '</div>'
		. (!empty($d['locations']) ? '<p><b>Where:</b> ' . $e($d['locations']) . '</p>' : '')
		. '</div></div>';

	// facts with icons
	$facts = [
		[266, $num($m['health']), 'Health'],
		[3249, $num($m['exp']), 'Experience'],
		[3079, isset($d['speed']) ? $num($d['speed']) : '?', 'Speed'],
		[3357, $num($m['armor']), 'Armor'],
	];
	if (!empty($d['mitigation'])) {
		$facts[] = [3415, rtrim(rtrim(number_format((float)$d['mitigation'], 2, '.', ''), '0'), '.') . '%', 'Mitigation'];
	}
	if (!empty($d['charms'])) {
		$facts[] = [3114, $num($d['charms']), 'Charm points'];
	}
	if (!empty($m['summonable']) || !empty($m['convinceable'])) {
		$facts[] = [3147, $num($m['mana']) . ' mana', trim((!empty($m['summonable']) ? 'Summon' : '') . (!empty($m['summonable']) && !empty($m['convinceable']) ? ' / ' : '') . (!empty($m['convinceable']) ? 'Convince' : ''))];
	}
	$factHtml = '';
	foreach ($facts as [$icon, $value, $label]) {
		$factHtml .= '<div class="cr-fact">' . $sprite($icon) . '<div><b>' . $value . '</b><span>' . $e($label) . '</span></div></div>';
	}

	// the damage it takes (100% = normal; the game stores how much it resists)
	$resist = [];
	foreach (json_decode((string)$m['elements'], true) ?: [] as $el) {
		$resist[strtolower((string)$el['name'])] = (int)$el['percent'];
	}
	$immune = array_map('strtolower', json_decode((string)$m['immunities'], true) ?: []);
	$elements = [
		'physical' => ['Physical', 3264], 'fire' => ['Fire', 3191], 'earth' => ['Earth', 3179], 'energy' => ['Energy', 3202],
		'ice' => ['Ice', 3158], 'holy' => ['Holy', 3182], 'death' => ['Death', 3155], 'lifedrain' => ['Life drain', 3061], 'drown' => ['Drowning', 619],
	];
	$elHtml = '';
	foreach ($elements as $key => [$label, $icon]) {
		$taken = in_array($key, $immune, true) ? 0 : 100 - ($resist[$key] ?? 0);
		$class = $taken === 0 ? 'immune' : ($taken > 100 ? 'weak' : ($taken < 100 ? 'strong' : ''));
		$elHtml .= '<div class="cr-el ' . $class . '">' . ($icon ? $sprite($icon) : '') . '<b>' . ($taken === 0 ? 'Immune' : $taken . '%') . '</b><span>' . $e($label) . '</span></div>';
	}
	$conditionText = ['paralyze' => "Can't be paralysed", 'invisible' => 'Sees invisible players', 'drunk' => "Can't be made drunk", 'outfit' => "Can't be turned into another creature", 'root' => "Can't be rooted", 'fear' => "Can't be feared"];
	$chips = '';
	foreach ($conditionText as $key => $text) {
		if (in_array($key, $immune, true)) {
			$chips .= '<span class="cr-tag light">' . $e($text) . '</span>';
		}
	}
	if (!empty($d['pushable'])) {
		$chips .= '<span class="cr-tag light">Can be pushed</span>';
	}
	if (!empty($d['illusionable'])) {
		$chips .= '<span class="cr-tag light">Creature illusion possible</span>';
	}
	$elementsBox = '<p class="muted">How much of a hit it takes. Green: weak to it, use it. Red: it resists.</p><div class="cr-elements">' . $elHtml . '</div>'
		. ($chips !== '' ? '<div class="cr-chiplist">' . $chips . '</div>' : '');

	// loot: most frequent first, the amount, and how often in TibiaWiki's words
	$rarity = static function (float $percent): array {
		if ($percent >= 100) { return ['always', 'Always']; }
		if ($percent >= 25) { return ['common', 'Common']; }
		if ($percent >= 5) { return ['uncommon', 'Uncommon']; }
		if ($percent >= 1) { return ['semi-rare', 'Semi-rare']; }
		if ($percent >= 0.2) { return ['rare', 'Rare']; }
		return ['very-rare', 'Very rare'];
	};
	$loot = json_decode((string)$m['loot'], true) ?: [];
	usort($loot, static fn($a, $b) => ($b['chance'] <=> $a['chance']) ?: ($a['id'] <=> $b['id']));
	$lootHtml = '';
	$lootRate = (float)(configLua('rateLoot') ?: 1);
	foreach ($loot as $item) {
		$id = (int)$item['id'];
		$itemName = getItemNameById($id) ?: 'item ' . $id;
		$max = max(1, (int)($item['count'] ?? 1));
		$min = min($max, max(1, (int)($item['min'] ?? 1)));
		$percent = min(100, (float)$item['chance'] / 1000 * $lootRate);
		[$rClass, $rText] = $rarity($percent);
		$lootHtml .= '<div class="cr-item" title="' . $e(ucfirst($itemName)) . ': about ' . $e(rtrim(rtrim(number_format($percent, 2, '.', ''), '0'), '.')) . '% of kills">' . $sprite($id)
			. '<div><b>' . ($max > 1 ? ($min === $max ? $max : $min . '-' . $max) . ' ' : '') . $e(ucfirst($itemName)) . '</b>'
			. '<span class="cr-r ' . $rClass . '">' . $rText . '</span></div></div>';
	}
	$lootBox = $lootHtml !== ''
		? '<p class="muted">' . count($loot) . ' items, the most frequent first. Amounts and items as on TibiaWiki; hover an item for its chance here.</p><div class="cr-loot">' . $lootHtml . '</div>'
		: '<p>It drops nothing.</p>';

	$extra = '';
	$summons = json_decode((string)$m['summons'], true) ?: [];
	if ($summons) {
		$list = '';
		foreach ($summons as $s) {
			$list .= '<li>' . getMonsterLink((string)$s['name'], true) . '</li>';
		}
		$extra .= $box('It calls for help', '<ul style="margin:0;padding-left:18px">' . $list . '</ul>');
	}
	$voices = json_decode((string)$m['voices'], true) ?: [];
	if ($voices) {
		$list = '';
		foreach ($voices as $v) {
			$list .= '<li>&quot;' . $e($v) . '&quot;</li>';
		}
		$extra .= $box('What it says', '<ul class="cr-voices">' . $list . '</ul>');
	}

	return $css . '<div class="cr">'
		. $box($m['name'], $hero . '<div class="cr-facts">' . $factHtml . '</div>')
		. $box('Damage it takes', $elementsBox)
		. $box('Loot', $lootBox)
		. $extra
		. '<p><a href="' . $e(getLink('monsters')) . '">&laquo; Every creature</a></p>'
		. '</div>';
})();
