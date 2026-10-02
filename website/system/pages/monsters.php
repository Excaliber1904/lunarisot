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
	/** The creature's picture: tibiaot_creature_image (system/functions_custom.php), shared with the Today box. */
	function lunarisCreatureImage(array $monster, bool $animated = true): string
	{
		$src = tibiaot_creature_image((string)$monster['name'], json_decode((string)$monster['look'], true) ?: [], $animated);
		return str_starts_with($src, 'http') ? $src : BASE_URL . $src;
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
.cr-js .cr-hidden, .cr-js .cr-off { display: none !important; }
.cr:not(.cr-js) .cr-jsonly { display: none !important; }
.cr-per { display: inline-flex; align-items: center; gap: 4px; font-size: 12px; }
.cr-pager { display: flex; flex-wrap: wrap; gap: 4px; align-items: center; justify-content: center; margin-top: 10px; }
.cr-pager button { min-width: 30px; padding: 3px 8px; background: #E2D2B4; border: 1px solid #C9AE82; border-radius: 4px; color: #5A2800; font-size: 12px; cursor: pointer; }
.cr-pager button:hover:not(:disabled) { background: #d6c29e; }
.cr-pager button.on { background: #505050; border-color: #333; color: #fff; cursor: default; }
.cr-pager button:disabled:not(.on) { opacity: .45; cursor: default; }
.cr-pager .gap { padding: 0 2px; color: #6b5a3e; }
.cr-pager-info { width: 100%; text-align: center; font-size: 11px; color: #6b5a3e; margin-top: 4px; }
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
			// every picture moves (owner, 2026-10-02); the list shows a page at a time (50 by default), so it stays light
			$cards .= '<a class="cr-card" href="' . $e(getMonsterLink($m['name'], false)) . '" data-name="' . $e(strtolower($m['name'])) . '" data-boss="' . ($boss !== '' ? 1 : 0) . '" data-class="' . $e($class) . '" data-hp="' . (int)$m['health'] . '" data-exp="' . (int)$m['exp'] . '">'
				. '<div class="pic"><img loading="lazy" src="' . $e(lunarisCreatureImage($m)) . '" alt=""/></div>'
				. '<b>' . $e($m['name']) . '</b>'
				. '<span>' . $num($m['health']) . ' HP &middot; ' . $num($m['exp']) . ' XP</span>'
				. ($boss !== '' ? '<span><span class="cr-tag ' . $e($boss) . '">' . $e($boss) . '</span></span>' : '')
				. '</a>';
		}
		ksort($classes);
		$total = count($monsters);
		$startBoss = !empty($_REQUEST['boss']);
		$classOptions = '<option value="">Every Kind</option>';
		foreach ($classes as $class => $n) {
			$classOptions .= '<option value="' . $e($class) . '">' . $e($class) . ' (' . $n . ')</option>';
		}
		$tools = '<p>Every creature you can fight here, with the game\'s own numbers. Click one for its loot, weaknesses and where to find it. <span class="muted">(Data from the game server\'s last start.)</span></p>'
			. '<div class="cr-tools">'
			. '<input type="search" id="cr-search" placeholder="Search a creature..." aria-label="Search a creature"/>'
			. '<select id="cr-class" aria-label="Kind">' . $classOptions . '</select>'
			. '<select id="cr-sort" aria-label="Sort"><option value="name">A to Z</option><option value="hp">Most Health</option><option value="exp">Most Experience</option></select>'
			. '<label class="cr-jsonly cr-per">Show <select id="cr-per" aria-label="Creatures per page"><option value="50">50</option><option value="100">100</option><option value="200">200</option><option value="300">300</option><option value="all">All</option></select></label>'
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
	// a page at a time: Show 50 (default) / 100 / 200 / 300 / All, page buttons under the grid (owner, 2026-10-02).
	// The page and the choice stay in the address (?page=, ?show=), so Back and shared links keep them.
	var per = document.getElementById("cr-per"), page = 1, pager = document.createElement("div");
	pager.className = "cr-pager";
	grid.parentNode.insertBefore(pager, grid.nextSibling);
	var params = new URLSearchParams(location.search);
	if (/^(50|100|200|300|all)$/.test(params.get("show") || "")) { per.value = params.get("show"); }
	page = Math.max(1, parseInt(params.get("page"), 10) || 1);
	function fmt(n) { return n.toLocaleString("en-US"); }
	function remember() {
		var p = new URLSearchParams(location.search);
		if (per.value === "50") { p.delete("show"); } else { p.set("show", per.value); }
		if (page === 1) { p.delete("page"); } else { p.set("page", page); }
		var q = p.toString();
		try { history.replaceState(null, "", location.pathname + (q ? "?" + q : "") + location.hash); } catch (e) {}
	}
	function button(label, target, on, off, aria) {
		var b = document.createElement("button");
		b.type = "button";
		b.textContent = label;
		if (aria) { b.setAttribute("aria-label", aria); }
		if (on) { b.className = "on"; b.setAttribute("aria-current", "page"); }
		b.disabled = !!(on || off);
		b.addEventListener("click", function () {
			page = target;
			apply(true);
			var top = root.getBoundingClientRect().top + window.pageYOffset - 10;
			if (window.pageYOffset > top) { window.scrollTo(0, top); }
		});
		return b;
	}
	function apply(keepPage) {
		var q = search.value.trim().toLowerCase(), c = klass.value, matching = [];
		cards.forEach(function (card) {
			var ok = (!q || card.getAttribute("data-name").indexOf(q) !== -1)
				&& (!c || card.getAttribute("data-class") === c)
				&& (kind === "all" || (kind === "bosses") === (card.getAttribute("data-boss") === "1"));
			card.classList.toggle("cr-hidden", !ok);
			if (ok) { matching.push(card); }
		});
		var size = per.value === "all" ? Math.max(matching.length, 1) : +per.value;
		var pages = Math.max(1, Math.ceil(matching.length / size));
		if (keepPage !== true) { page = 1; }
		page = Math.min(Math.max(page, 1), pages);
		var from = (page - 1) * size, to = Math.min(from + size, matching.length);
		matching.forEach(function (card, i) { card.classList.toggle("cr-off", i < from || i >= to); });
		count.textContent = fmt(matching.length) + (matching.length === 1 ? " Match" : " Matches");
		pager.innerHTML = "";
		if (pages > 1) {
			pager.appendChild(button("« Previous", page - 1, false, page === 1, "Previous page"));
			var last = 0;
			for (var n = 1; n <= pages; n++) {
				if (n === 1 || n === pages || Math.abs(n - page) <= 2) {
					if (last && n > last + 1) { var gap = document.createElement("span"); gap.className = "gap"; gap.textContent = "…"; pager.appendChild(gap); }
					pager.appendChild(button(String(n), n, n === page, false, "Page " + n));
					last = n;
				}
			}
			pager.appendChild(button("Next »", page + 1, false, page === pages, "Next page"));
		}
		var info = document.createElement("div");
		info.className = "cr-pager-info";
		info.textContent = matching.length ? "Showing " + fmt(from + 1) + "–" + fmt(to) + " of " + fmt(matching.length) : "No creature matches.";
		pager.appendChild(info);
		remember();
	}
	per.addEventListener("change", function () { try { localStorage.setItem("cr-per", per.value); } catch (e) {} apply(); });
	if (!params.get("show")) { try { var saved = localStorage.getItem("cr-per"); if (/^(50|100|200|300|all)$/.test(saved || "")) { per.value = saved; } } catch (e) {} }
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
	apply(true);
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
		$tags .= '<span class="cr-tag ' . $e($boss) . '">' . ($boss === 'Boss' ? 'Boss' : $e($boss) . ' Boss') . '</span>';
	}
	if (!empty($d['class'])) {
		$tags .= '<span class="cr-tag light">' . $e($d['class']) . '</span>';
	}
	if (!empty($d['stars'])) {
		$tags .= '<span class="cr-tag light" title="Bestiary difficulty">' . str_repeat('&#9733;', (int)$d['stars']) . str_repeat('&#9734;', max(0, 5 - (int)$d['stars'])) . '</span>';
	}
	$occurrence = [0 => 'Common', 1 => 'Uncommon', 2 => 'Rare', 3 => 'Very Rare'];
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
	$conditionText = ['paralyze' => "Can't Be Paralysed", 'invisible' => 'Sees Invisible Players', 'drunk' => "Can't Be Made Drunk", 'outfit' => "Can't Be Turned into Another Creature", 'root' => "Can't Be Rooted", 'fear' => "Can't Be Feared"];
	$chips = '';
	foreach ($conditionText as $key => $text) {
		if (in_array($key, $immune, true)) {
			$chips .= '<span class="cr-tag light">' . $e($text) . '</span>';
		}
	}
	if (!empty($d['pushable'])) {
		$chips .= '<span class="cr-tag light">Can Be Pushed</span>';
	}
	if (!empty($d['illusionable'])) {
		$chips .= '<span class="cr-tag light">Creature Illusion Possible</span>';
	}
	$elementsBox = '<p class="muted">How much of a hit it takes. Green: weak to it, use it. Red: it resists.</p><div class="cr-elements">' . $elHtml . '</div>'
		. ($chips !== '' ? '<div class="cr-chiplist">' . $chips . '</div>' : '');

	// loot: most frequent first, the amount, and how often in TibiaWiki's words
	$rarity = static function (float $percent): array {
		if ($percent >= 100) { return ['always', 'Always']; }
		if ($percent >= 25) { return ['common', 'Common']; }
		if ($percent >= 5) { return ['uncommon', 'Uncommon']; }
		if ($percent >= 1) { return ['semi-rare', 'Semi-Rare']; }
		if ($percent >= 0.2) { return ['rare', 'Rare']; }
		return ['very-rare', 'Very Rare'];
	};
	$loot = json_decode((string)$m['loot'], true) ?: [];
	usort($loot, static fn($a, $b) => ($b['chance'] <=> $a['chance']) ?: ($a['id'] <=> $b['id']));
	$lootHtml = '';
	$lootRate = (float)(configLua('rateLoot') ?: 1);
	foreach ($loot as $item) {
		$id = (int)$item['id'];
		$itemName = tibiaot_title(getItemNameById($id) ?: 'item ' . $id); // Title Case like TibiaWiki ("Giant Topaz")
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
		$extra .= $box('It Calls for Help', '<ul style="margin:0;padding-left:18px">' . $list . '</ul>');
	}
	$voices = json_decode((string)$m['voices'], true) ?: [];
	if ($voices) {
		$list = '';
		foreach ($voices as $v) {
			$list .= '<li>&quot;' . $e($v) . '&quot;</li>';
		}
		$extra .= $box('What It Says', '<ul class="cr-voices">' . $list . '</ul>');
	}

	return $css . '<div class="cr">'
		. $box($m['name'], $hero . '<div class="cr-facts">' . $factHtml . '</div>')
		. $box('Damage It Takes', $elementsBox)
		. $box('Loot', $lootBox)
		. $extra
		. '<p><a href="' . $e(getLink('monsters')) . '">&laquo; Every creature</a></p>'
		. '</div>';
})();
