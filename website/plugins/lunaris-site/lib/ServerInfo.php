<?php
/**
 * The Server Info page, built from deploy/SERVER-INFO.md (D-W9: one source, the owner edits one file). Each "##"
 * section is a box with an icon; "At a glance" becomes picture tiles, the experience stages get colour bands, lists
 * become checkmark lists, Loyalty gets the page's one "Important" note, every other table stays a table (on phones
 * each row becomes a small card). Item sprites are chosen by words in the headings and labels, so a new row or
 * section still shows (with the scroll as its picture).
 * The file: the copy the VPS bundle puts in this plugin (data/SERVER-INFO.md) first, else the repository's
 * deploy/SERVER-INFO.md (one folder above the website).
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class ServerInfo
{
	/** Pictures by words in a section heading: [word, kind, id/name]; kind item = images/items, store = images/store/64. */
	private const SECTION_ICONS = [
		['glance', 'item', 2979], ['experience', 'store', 'XP_Boost'], ['skill', 'item', 3264], ['party', 'item', 6578],
		['bless', 'item', 3077], ['death', 'item', 3077], ['stamina', 'item', 2906], ['loyalty', 'item', 5785],
		['house', 'item', 2972], ['vip', 'item', 3011], ['quality', 'item', 2478], ['starting', 'item', 2854],
		['command', 'item', 2815], ['differ', 'item', 2821],
	];
	/** Pictures for the "At a glance" rows, by words in the label. */
	private const GLANCE_ICONS = [
		['world', 'item', 4989], ['pvp', 'item', 4989], ['experience', 'store', 'XP_Boost'], ['skill', 'item', 3264],
		['magic', 'item', 3264], ['loot', 'item', 2478], ['premium', 'store', 'Premium_Time_30'], ['bless', 'item', 3077],
		['party', 'item', 6578], ['house', 'item', 2972], ['save', 'item', 2906], ['map', 'item', 2822], ['client', 'item', 2822],
	];
	/** "At a glance" rows that have a section of their own: the tile links to it. */
	private const GLANCE_LINKS = [
		'experience' => 'experience', 'skill' => 'skill', 'party' => 'party', 'bless' => 'bless', 'house' => 'house',
		'premium' => 'vip',
	];

	/** The file to read, or null. */
	public static function path(): ?string
	{
		foreach ([PLUGINS . 'lunaris-site/data/SERVER-INFO.md', dirname(rtrim(BASE, '/\\')) . '/deploy/SERVER-INFO.md'] as $file) {
			if (is_file($file) && is_readable($file)) {
				return $file;
			}
		}
		return null;
	}

	/** The parsed file and its date (once per request). @return array{doc: array, updated: int}|null */
	public static function load(): ?array
	{
		static $loaded = false;
		static $result = null;
		if (!$loaded) {
			$loaded = true;
			$file = self::path();
			$text = $file !== null ? file_get_contents($file) : false;
			if ($text !== false) {
				$result = ['doc' => Markdown::parse($text), 'updated' => (int)filemtime($file)];
			}
		}
		return $result;
	}

	/** The rows of the "At a glance" table: list of [label md, value md]. */
	public static function glance(array $doc): array
	{
		foreach ($doc['sections'] as $section) {
			if (str_contains(strtolower($section['title']), 'glance')) {
				foreach ($section['blocks'] as $block) {
					if ($block['type'] === 'table') {
						return array_values(array_filter(array_map(static fn(array $row): array => [$row[0] ?? '', $row[1] ?? ''], $block['rows']),
							static fn(array $row): bool => Markdown::plain($row[0]) !== ''));
					}
				}
			}
		}
		return [];
	}

	/** [kind, id] of the first rule whose word is in $text, else the scroll. */
	public static function icon(string $text, array $rules): array
	{
		$text = strtolower(Markdown::plain($text));
		foreach ($rules as [$word, $kind, $id]) {
			if (str_contains($text, $word)) {
				return [$kind, $id];
			}
		}
		return ['item', 2815];
	}

	/**
	 * The whole page.
	 * @param array{here: string, server: string, updated: int, picture: callable, box: callable, local_time_script?: bool} $env
	 *   picture(kind, id, size): <img> HTML; box(title HTML, content HTML, id): a titled box.
	 */
	public static function render(array $doc, array $env): string
	{
		$here = $env['here'];
		$picture = $env['picture'];
		$box = $env['box'];
		$sectionIds = [];
		foreach ($doc['sections'] as $section) {
			$sectionIds[$section['id']] = strtolower(Markdown::plain($section['title']));
		}
		$sectionFor = static function (string $word) use ($sectionIds): ?string {
			foreach ($sectionIds as $id => $title) {
				if (str_contains($title, $word) && !str_contains($title, 'glance')) {
					return $id;
				}
			}
			return null;
		};

		// ---------------------------------------------------------------------------------------- the top
		$jump = '<nav class="lx-jump srv-jump" aria-label="Sections">';
		$options = '';
		foreach ($doc['sections'] as $section) {
			[$kind, $id] = self::icon($section['title'], self::SECTION_ICONS);
			// short labels: "What Differs from the Real Game (and Why)" -> "What Differs from the Real Game"
			$label = trim((string)preg_replace('/\s*\([^()]*\)/', '', $section['title'])) ?: $section['title'];
			$jump .= '<a href="' . Markdown::e($here . '#' . $section['id']) . '">' . $picture($kind, $id, 24) . '<span>' . Markdown::inline($label) . '</span></a>';
			$options .= '<option value="' . Markdown::e($section['id']) . '">' . Markdown::e(Markdown::plain($label)) . '</option>';
		}
		$jump .= '</nav>';
		// phones (website chat 2, Part 5): a drop-down list instead of the pills (shown by the page script; without
		// JavaScript the pills stay)
		$pick = '<p class="srv-pick" hidden><label class="srv-pick__label" for="srv-pick">Jump to a Section</label>'
			. '<select class="srv-pick__select" id="srv-pick"><option value="">Choose a section</option>' . $options . '</select></p>';
		$intro = '<p class="srv-lead">Every rate and rule on ' . Markdown::e($env['server']) . ', in one place. In the game, <code>!serverinfo</code> shows the same values.</p>'
			. '<p class="srv-updated">Updated ' . Markdown::e(date('j F Y', $env['updated'])) . '</p>' . $jump . $pick; // day first (wording review S-3)
		$html = $box(Markdown::inline($doc['title'] !== '' ? $doc['title'] : 'Rates and rules'), $intro, 'top');

		// ---------------------------------------------------------------------------------------- the sections
		foreach ($doc['sections'] as $section) {
			$title = strtolower(Markdown::plain($section['title']));
			[$kind, $id] = self::icon($section['title'], self::SECTION_ICONS);
			$body = '';
			foreach ($section['blocks'] as $block) {
				if ($block['type'] === 'p') {
					$body .= '<p>' . Markdown::inline($block['text']) . '</p>';
				} elseif ($block['type'] === 'h3') {
					$body .= '<h3 class="srv-h3">' . Markdown::inline($block['text']) . '</h3>';
				} elseif ($block['type'] === 'list') {
					$body .= '<ul class="lx-check srv-check"><li>' . implode('</li><li>', array_map([Markdown::class, 'inline'], $block['items'])) . '</li></ul>';
				} elseif ($block['type'] === 'table' && str_contains($title, 'glance')) {
					$body .= self::tiles($block, $here, $picture, $sectionFor);
				} elseif ($block['type'] === 'table' && str_contains($title, 'experience')) {
					$body .= self::table($block, true);
				} else {
					$body .= self::table($block, false);
				}
			}
			// the page's one "Important" note: every loyalty title can be earned with time alone, VIP bought only gets there
			// faster (D78, 2026-10-04; before it: loyalty was never bought, pillar 3)
			$text = strtolower(self::text($section['blocks']));
			if (str_contains($title, 'loyalty') && str_contains($text, 'time alone')) {
				$body .= '<div class="lx-note srv-important"><b>Important:</b> every loyalty title can be reached with time alone.'
					. (str_contains($text, 'vip bought') ? ' VIP bought only gets you there faster.' : '') . '</div>';
			}
			// phones: a way back up at the end of every section (website chat 2, Part 5)
			$body .= '<p class="srv-totop"><a href="' . Markdown::e($here . '#top') . '">Back to Top</a></p>';
			$html .= $box($picture($kind, $id, 24) . '<span>' . Markdown::inline($section['title']) . '</span>', $body, $section['id']);
		}
		return $html;
	}

	/**
	 * Adds "(your time: 12:00)" after each "06:00 US Eastern" when the visitor's clock is in another zone; on phones the
	 * sections fold and a drop-down list jumps to them (D-W17).
	 */
	public static function script(): string
	{
		return <<<'HTML'
<script>
(function () {
	if (!window.Intl || !Intl.DateTimeFormat) { return; }
	var zone = Intl.DateTimeFormat().resolvedOptions().timeZone || '';
	if (zone === 'America/New_York') { return; }
	var ny = function (date) {
		var p = {};
		new Intl.DateTimeFormat('en-US', { timeZone: 'America/New_York', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' })
			.formatToParts(date).forEach(function (x) { p[x.type] = x.value; });
		return p;
	};
	var today = ny(new Date());
	document.querySelectorAll('.srv-et[data-et]').forEach(function (el) {
		var hm = el.getAttribute('data-et').split(':');
		var hour = (hm[0].length < 2 ? '0' : '') + hm[0];
		var at = null;
		[4, 5].forEach(function (offset) { // New York is UTC-4 in summer, UTC-5 in winter
			if (at) { return; }
			var t = new Date(Date.UTC(+today.year, +today.month - 1, +today.day, +hm[0] + offset, +hm[1]));
			var q = ny(t);
			if (q.hour === hour && q.minute === hm[1]) { at = t; }
		});
		if (!at) { return; }
		var note = document.createElement('span');
		note.className = 'srv-et-yours';
		note.textContent = ' (your time: ' + new Intl.DateTimeFormat(undefined, { hour: '2-digit', minute: '2-digit' }).format(at) + ')';
		el.appendChild(note);
	});
})();
(function () {
	// Phones (website chat 2, Part 5; owner D-W17): every section folds to its title (a tap opens it; At a Glance, or the
	// section the address names, starts open), a drop-down list jumps to a section, and any link to a section opens it
	// first. Without JavaScript everything stays open, with the pills.
	var srv = document.getElementById('srv');
	if (!srv || !window.matchMedia) { return; }
	var phone = window.matchMedia('(max-width: 800px)');
	var sections = Array.prototype.filter.call(srv.querySelectorAll('.site-anchor'), function (s) { return s.id && s.id !== 'top'; });
	var open = function (section, on) {
		section.classList.toggle('is-folded', !on);
		var head = section.querySelector('.CaptionContainer');
		if (head) { head.setAttribute('aria-expanded', on ? 'true' : 'false'); }
	};
	var find = function (id) { for (var i = 0; i < sections.length; i++) { if (sections[i].id === id) { return sections[i]; } } return null; };
	var go = function (id) {
		var section = find(id);
		if (!section) { return; }
		open(section, true);
		section.scrollIntoView({ block: 'start' });
		if (history.replaceState) { history.replaceState(null, '', '#' + id); }
	};
	var setUp = function () {
		srv.classList.toggle('srv--phone', phone.matches);
		var wanted = location.hash.length > 1 && find(location.hash.slice(1)) ? location.hash.slice(1) : (sections[0] ? sections[0].id : '');
		sections.forEach(function (section) {
			var head = section.querySelector('.CaptionContainer');
			if (!head) { return; }
			if (phone.matches) {
				head.setAttribute('role', 'button');
				head.setAttribute('tabindex', '0');
				open(section, section.id === wanted);
			} else {
				head.removeAttribute('role');
				head.removeAttribute('tabindex');
				head.removeAttribute('aria-expanded');
				section.classList.remove('is-folded');
			}
		});
		var pick = srv.querySelector('.srv-pick');
		if (pick) { pick.hidden = !phone.matches; }
	};
	sections.forEach(function (section) {
		var head = section.querySelector('.CaptionContainer');
		if (!head) { return; }
		var toggle = function () { if (phone.matches) { open(section, section.classList.contains('is-folded')); } };
		head.addEventListener('click', toggle);
		head.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); toggle(); } });
	});
	var select = srv.querySelector('.srv-pick__select');
	if (select) { select.addEventListener('change', function () { if (select.value) { go(select.value); select.value = ''; } }); }
	srv.addEventListener('click', function (e) {
		var a = e.target.closest ? e.target.closest('a[href*="#"]') : null;
		if (!a || !phone.matches) { return; }
		var id = a.getAttribute('href').split('#')[1];
		if (id === 'top') { return; }
		if (find(id)) { e.preventDefault(); go(id); }
	});
	setUp();
	if (phone.addEventListener) { phone.addEventListener('change', setUp); }
})();
</script>
HTML;
	}

	/** "At a glance" as picture tiles; a tile links to its section when there is one. */
	private static function tiles(array $table, string $here, callable $picture, callable $sectionFor): string
	{
		$html = '<div class="srv-tiles">';
		foreach ($table['rows'] as $row) {
			$label = $row[0] ?? '';
			if (Markdown::plain($label) === '') {
				continue;
			}
			[$kind, $id] = self::icon($label, self::GLANCE_ICONS);
			$target = null;
			foreach (self::GLANCE_LINKS as $word => $sectionWord) {
				if (str_contains(strtolower(Markdown::plain($label)), $word)) {
					$target = $sectionFor($sectionWord);
					break;
				}
			}
			$value = Markdown::inline((string)($row[1] ?? ''));
			// "06:00 US Eastern": the page script adds the visitor's own time
			$value = (string)preg_replace('~\b([01]?\d|2[0-3]):([0-5]\d)( US Eastern)~', '<span class="srv-et" data-et="$1:$2">$1:$2$3</span>', $value);
			$inner = '<span class="srv-tile__pic">' . $picture($kind, $id, 32) . '</span><span class="srv-tile__text"><span class="srv-tile__label">' . Markdown::inline($label) . '</span><span class="srv-tile__value">' . $value . '</span></span>';
			$html .= $target !== null
				? '<a class="srv-tile srv-tile--link" href="' . Markdown::e($here . '#' . $target) . '">' . $inner . '</a>'
				: '<div class="srv-tile">' . $inner . '</div>';
		}
		return $html . '</div>';
	}

	/** All the text of some blocks, as plain text. */
	private static function text(array $blocks): string
	{
		$parts = [];
		foreach ($blocks as $block) {
			$parts[] = $block['text'] ?? '';
			foreach ($block['items'] ?? [] as $item) {
				$parts[] = $item;
			}
			foreach (array_merge([$block['header'] ?? []], $block['rows'] ?? []) as $row) {
				$parts[] = implode(' ', $row);
			}
		}
		return Markdown::plain(implode(' ', $parts));
	}

	/**
	 * A table; $bands: colour the rates ("x80") fast / medium / slow. A table of three or more columns without a gap
	 * column stacks on phones: each row a small card, the labels from the header.
	 */
	private static function table(array $table, bool $bands): string
	{
		$header = $table['header'];
		$labels = array_map([Markdown::class, 'plain'], $header);
		$hasHeader = implode('', $labels) !== '';
		$gap = [];
		foreach ($header as $i => $cell) {
			// an empty column between two halves of a table (the experience stages) is a gap
			$gap[$i] = Markdown::plain($cell) === '' && $i > 0 && $i < count($header) - 1;
		}
		$stack = !$bands && !in_array(true, $gap, true) && count($header) >= 3;
		$html = '<div class="lx-scroll srv-scroll"><table class="lx-table srv-table' . ($bands ? ' srv-table--bands' : '') . ($stack ? ' srv-table--stack' : '') . '">';
		if ($hasHeader) {
			$html .= '<thead><tr>';
			foreach ($header as $i => $cell) {
				$html .= $gap[$i] ? '<th class="srv-gap" aria-hidden="true"></th>' : '<th scope="col">' . Markdown::inline($cell) . '</th>';
			}
			$html .= '</tr></thead>';
		}
		$html .= '<tbody>';
		foreach ($table['rows'] as $row) {
			$html .= '<tr>';
			foreach ($header as $i => $unused) {
				$cell = (string)($row[$i] ?? '');
				if ($gap[$i]) {
					$html .= '<td class="srv-gap" aria-hidden="true"></td>';
					continue;
				}
				$class = '';
				if ($bands && preg_match('/^x(\d+(?:\.\d+)?)$/', Markdown::plain($cell), $m)) {
					$rate = (float)$m[1];
					$class = ' class="srv-band srv-band--' . ($rate >= 30 ? 'fast' : ($rate >= 4 ? 'medium' : 'slow')) . '"';
				}
				$label = $labels[$i] !== '' ? ' data-label="' . Markdown::e($labels[$i]) . '"' : '';
				$html .= ($i === 0 && !$bands && $labels[0] === '' ? '<th scope="row"' . $class . '>' : '<td' . $class . $label . '>') . Markdown::inline($cell) . ($i === 0 && !$bands && $labels[0] === '' ? '</th>' : '</td>');
			}
			$html .= '</tr>';
		}
		$html .= '</tbody></table></div>';
		if ($bands) {
			$html .= '<p class="srv-legend"><span class="srv-band srv-band--fast">x30 and more</span><span class="srv-band srv-band--medium">x4 to under x30</span><span class="srv-band srv-band--slow">under x4</span></p>';
		}
		return $html;
	}
}
