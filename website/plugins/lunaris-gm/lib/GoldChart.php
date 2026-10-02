<?php
/**
 * Admin > Economy: "Gold in the world" as a chart of server days. One stacked column per day on a fixed axis of the
 * last 30 or 90 days (a day without a snapshot keeps its empty place, so a young world shows one column, not one
 * page-wide block), split into bank, depot, houses and everything else, with gold gridlines, the latest total on its
 * column, a hover/focus readout per day (every place with its exact amount), and the same numbers as a table.
 *
 * Colours: the first four slots of the validated categorical palette (adjacent colour-blind separation 9.1, normal
 * vision 22.9). Aqua and yellow sit below 3:1 on white, so the values are also in the legend, the table and the
 * readout, never in the colour alone.
 */

namespace LunarisGm;

defined('MYAAC') or die('Direct access not allowed!');

final class GoldChart
{
	/** Bottom to top. "Other" = carried, mail inbox, reward chest, market buy offers and guild banks. */
	public const SERIES = [
		'bank' => ['Bank', '#2a78d6'],
		'depot' => ['Depot', '#eb6834'],
		'houses' => ['Houses', '#1baf7a'],
		'other' => ['Other', '#eda100'],
	];
	public const OTHER_PLACES = ['carried', 'inbox', 'rewards', 'market', 'guilds'];

	private const W = 760;
	private const H = 270;
	private const LEFT = 58;
	private const RIGHT = 58;
	private const TOP = 22;
	private const BOTTOM = 30;
	private const GAP = 2;

	/** A snapshot row's value per series. */
	public static function parts(array $row): array
	{
		$other = 0;
		foreach (self::OTHER_PLACES as $place) {
			$other += (int)($row[$place] ?? 0);
		}
		return ['bank' => (int)$row['bank'], 'depot' => (int)$row['depot'], 'houses' => (int)$row['houses'], 'other' => $other];
	}

	/** "650kk", "1.2kkk", "80,000" (axis ticks and labels). */
	public static function short(int $amount): string
	{
		if (abs($amount) >= 1000000000) {
			return preg_replace('/\.0kkk$/', 'kkk', sprintf('%.1fkkk', $amount / 1000000000));
		}
		if (abs($amount) >= 1000000) {
			return preg_replace('/\.0kk$/', 'kk', sprintf('%.1fkk', $amount / 1000000));
		}
		if (abs($amount) >= 1000) {
			return preg_replace('/\.0k$/', 'k', sprintf('%.1fk', $amount / 1000));
		}
		return (string)$amount;
	}

	/** A clean top for the axis: 4 gridlines of 1, 1.5, 2, 2.5, 3, 4, 5, 6 or 8 times a power of ten. */
	public static function axisTop(int $max): int
	{
		if ($max <= 0) {
			return 4;
		}
		$raw = $max / 4;
		$power = 10 ** floor(log10($raw));
		foreach ([1, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10] as $m) {
			if ($m * $power >= $raw) {
				return (int)round($m * $power * 4);
			}
		}
		return (int)round(10 * $power * 4);
	}

	/**
	 * @param array<string, array> $byDay snapshot rows keyed by 'Y-m-d'
	 * @param string $endDay the last day on the axis
	 * @return array{svg: string, days: list<array>, shown: int}
	 */
	public static function build(array $byDay, string $endDay, int $range): array
	{
		$days = [];
		$end = strtotime($endDay . ' 12:00');
		for ($i = $range - 1; $i >= 0; $i--) {
			$day = date('Y-m-d', $end - $i * 86400);
			$days[] = ['day' => $day, 'row' => $byDay[$day] ?? null];
		}
		$first = $byDay ? min(array_keys($byDay)) : null;
		$max = 0;
		$shown = 0;
		foreach ($days as $d) {
			if ($d['row']) {
				$max = max($max, (int)$d['row']['total']);
				$shown++;
			}
		}
		$top = self::axisTop($max);
		$plotW = self::W - self::LEFT - self::RIGHT;
		$plotH = self::H - self::TOP - self::BOTTOM;
		$base = self::TOP + $plotH;
		$slot = $plotW / $range;
		$barW = min(24, max(3, $slot * 0.62));
		$y = static fn(int $v): float => $base - $v / $top * $plotH;
		$f = static fn(float $n): string => rtrim(rtrim(number_format($n, 1, '.', ''), '0'), '.');

		$svg = '<svg class="gc-svg" viewBox="0 0 ' . self::W . ' ' . self::H . '" width="100%" role="img" aria-label="Gold in the world per server day, by place">';
		// gridlines and gold ticks
		for ($t = 0; $t <= 4; $t++) {
			$v = (int)round($top * $t / 4);
			$ty = $f($y($v));
			$svg .= '<line x1="' . self::LEFT . '" y1="' . $ty . '" x2="' . (self::W - self::RIGHT) . '" y2="' . $ty . '" stroke="' . ($t === 0 ? '#c3c2b7' : '#e1e0d9') . '" stroke-width="1"/>'
				. '<text x="' . (self::LEFT - 8) . '" y="' . $f($y($v) + 4) . '" text-anchor="end" class="gc-tick">' . self::short($v) . '</text>';
		}
		// days before the first snapshot: say so instead of an empty stretch
		$before = 0;
		foreach ($days as $d) {
			if ($first === null || $d['day'] < $first) {
				$before++;
			}
		}
		if ($before >= 3) {
			$bx = self::LEFT;
			$bw = $before * $slot;
			$svg .= '<rect x="' . $f($bx) . '" y="' . self::TOP . '" width="' . $f($bw) . '" height="' . $plotH . '" fill="#f4f3ef"/>'
				. '<text x="' . $f($bx + $bw / 2) . '" y="' . $f(self::TOP + $plotH / 2) . '" text-anchor="middle" class="gc-note">' . ($first === null ? 'No snapshot yet' : 'Before the first snapshot') . '</text>';
		}
		// the columns
		$lastShownIndex = null;
		foreach ($days as $i => $d) {
			$x = self::LEFT + $i * $slot + ($slot - $barW) / 2;
			if (!$d['row']) {
				// a day the game ran no snapshot (after the first one): a faint mark, so the gap reads as "none", not "zero"
				if ($first !== null && $d['day'] > $first) {
					$svg .= '<rect x="' . $f($x) . '" y="' . ($base - 3) . '" width="' . $f($barW) . '" height="3" rx="1" fill="#d6d4cc" class="gc-none"/>';
				}
				continue;
			}
			$lastShownIndex = $i;
			$parts = self::parts($d['row']);
			$cursor = $base;
			$keys = array_keys(array_filter($parts, static fn($v) => $v > 0));
			$topKey = end($keys);
			foreach (self::SERIES as $key => [$label, $color]) {
				$h = $parts[$key] / $top * $plotH;
				if ($h <= 0) {
					continue;
				}
				$yt = $cursor - $h;
				// a 2px surface gap under every segment that has one above it
				$drawH = $key === $topKey || $h <= self::GAP + 0.5 ? $h : $h - self::GAP;
				if ($key === $topKey) {
					$r = min(4, $drawH, $barW / 2);
					$svg .= '<path d="M' . $f($x) . ' ' . $f($cursor) . 'V' . $f($yt + $r) . 'Q' . $f($x) . ' ' . $f($yt) . ' ' . $f($x + $r) . ' ' . $f($yt)
						. 'H' . $f($x + $barW - $r) . 'Q' . $f($x + $barW) . ' ' . $f($yt) . ' ' . $f($x + $barW) . ' ' . $f($yt + $r) . 'V' . $f($cursor) . 'Z" fill="' . $color . '" class="gc-seg" data-day="' . $i . '"/>';
				} else {
					$svg .= '<rect x="' . $f($x) . '" y="' . $f($yt + ($h - $drawH)) . '" width="' . $f($barW) . '" height="' . $f($drawH) . '" fill="' . $color . '" class="gc-seg" data-day="' . $i . '"/>';
				}
				$cursor = $yt;
			}
		}
		// the latest total on its column
		if ($lastShownIndex !== null) {
			$row = $days[$lastShownIndex]['row'];
			$cx = self::LEFT + $lastShownIndex * $slot + $slot / 2;
			$svg .= '<text x="' . $f(min($cx, self::W - 24)) . '" y="' . $f($y((int)$row['total']) - 7) . '" text-anchor="middle" class="gc-label">' . self::short((int)$row['total']) . '</text>';
		}
		// day labels: Mondays (30 days) or the 1st of a month (90 days), and the last day; never closer than 44px
		$lastLabelX = -INF;
		$labels = [];
		foreach ($days as $i => $d) {
			$ts = strtotime($d['day'] . ' 12:00');
			$wanted = $i === count($days) - 1 || ($range <= 31 ? date('N', $ts) === '1' : date('j', $ts) === '1');
			if ($wanted) {
				$labels[$i] = self::LEFT + $i * $slot + $slot / 2;
			}
		}
		$lastIndex = count($days) - 1;
		foreach ($labels as $i => $lx) {
			if ($i !== $lastIndex && isset($labels[$lastIndex]) && $labels[$lastIndex] - $lx < 44) {
				continue;
			}
			if ($lx - $lastLabelX < 44) {
				continue;
			}
			$svg .= '<text x="' . $f($lx) . '" y="' . (self::H - 10) . '" text-anchor="middle" class="gc-tick' . ($i === $lastIndex ? ' gc-strong' : '') . '">' . date('j M', strtotime($days[$i]['day'] . ' 12:00')) . '</text>';
			$lastLabelX = $lx;
		}
		// hit targets: the whole day slot, focusable
		foreach ($days as $i => $d) {
			$svg .= '<rect class="gc-hit" x="' . $f(self::LEFT + $i * $slot) . '" y="' . self::TOP . '" width="' . $f($slot) . '" height="' . $plotH . '" fill="transparent" tabindex="0" data-day="' . $i . '"/>';
		}
		return ['svg' => $svg . '</svg>', 'days' => $days, 'shown' => $shown];
	}

	/** The readout data for the page script: one entry per day on the axis. */
	public static function readout(array $days, string $firstDay): array
	{
		$list = [];
		$previous = null;
		foreach ($days as $d) {
			$entry = ['day' => date('D j M Y', strtotime($d['day'] . ' 12:00'))];
			if ($d['row']) {
				$entry['total'] = (int)$d['row']['total'];
				$entry['parts'] = self::parts($d['row']);
				if ($previous !== null) {
					$entry['change'] = (int)$d['row']['total'] - (int)$previous['row']['total'];
					$entry['since'] = date('D j M', strtotime($previous['day'] . ' 12:00'));
				}
				$previous = $d;
			} else {
				$entry['none'] = $firstDay === '' || $d['day'] < $firstDay ? 'Before the first snapshot.' : 'No snapshot this day (the game was off after the 06:00 save).';
			}
			$list[] = $entry;
		}
		return $list;
	}

	/** Hover/focus readout. Text goes in with textContent. */
	public static function script(string $json): string
	{
		$labels = [];
		foreach (self::SERIES as $key => [$label, $color]) {
			$labels[] = [$key, $label, $color];
		}
		$series = json_encode($labels, JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT);
		return <<<HTML
<script>
(function () {
	var root = document.getElementById('gold-chart');
	if (!root) { return; }
	var days = $json, series = $series;
	var tip = root.querySelector('.gc-tip');
	var fmt = function (n) { return n.toLocaleString('en-US'); };
	var line = function (parent, key, label, value, strong) {
		var row = document.createElement('div');
		row.className = 'gc-row';
		if (key) { var k = document.createElement('span'); k.className = 'gc-key'; k.style.background = key; row.appendChild(k); }
		var v = document.createElement(strong ? 'b' : 'span'); v.textContent = value; row.appendChild(v);
		var l = document.createElement('span'); l.className = 'gc-muted'; l.textContent = ' ' + label; row.appendChild(l);
		parent.appendChild(row);
	};
	var show = function (el) {
		var d = days[+el.getAttribute('data-day')];
		tip.textContent = '';
		var h = document.createElement('div'); h.className = 'gc-date'; h.textContent = d.day; tip.appendChild(h);
		if (d.none) { var n = document.createElement('div'); n.className = 'gc-muted'; n.textContent = d.none; tip.appendChild(n); }
		else {
			line(tip, '', 'gold in the world', fmt(d.total), true);
			if (d.change !== undefined) { line(tip, '', 'since ' + d.since, (d.change > 0 ? '+' : '') + fmt(d.change), false); }
			for (var i = series.length - 1; i >= 0; i--) { line(tip, series[i][2], series[i][1], fmt(d.parts[series[i][0]]), false); }
		}
		root.querySelectorAll('.gc-seg').forEach(function (s) { s.style.opacity = s.getAttribute('data-day') === el.getAttribute('data-day') ? 1 : 0.55; });
		var box = root.getBoundingClientRect(), r = el.getBoundingClientRect();
		tip.style.display = 'block';
		var left = r.left - box.left + r.width / 2 + 12;
		if (left + tip.offsetWidth > box.width) { left = r.left - box.left + r.width / 2 - tip.offsetWidth - 12; }
		tip.style.left = Math.max(0, left) + 'px';
		tip.style.top = '8px';
	};
	var hide = function () { tip.style.display = 'none'; root.querySelectorAll('.gc-seg').forEach(function (s) { s.style.opacity = 1; }); };
	root.querySelectorAll('.gc-hit').forEach(function (el) {
		el.addEventListener('pointerenter', function () { show(el); });
		el.addEventListener('focus', function () { show(el); });
		el.addEventListener('blur', hide);
	});
	root.querySelector('.gc-svg').addEventListener('pointerleave', hide);
})();
</script>
HTML;
	}

	public static function style(): string
	{
		return '<style>
#gold-chart { position: relative; font-family: system-ui, -apple-system, "Segoe UI", sans-serif; }
#gold-chart .gc-svg { display: block; max-width: ' . self::W . 'px; }
#gold-chart .gc-tick { font-size: 11px; fill: #898781; font-variant-numeric: tabular-nums; }
#gold-chart .gc-strong { fill: #52514e; font-weight: 600; }
#gold-chart .gc-label { font-size: 12px; fill: #0b0b0b; font-weight: 600; }
#gold-chart .gc-note { font-size: 12px; fill: #898781; }
#gold-chart .gc-hit { cursor: default; outline: none; }
#gold-chart .gc-hit:focus { stroke: #52514e; stroke-width: 1; }
#gold-chart .gc-tip { display: none; position: absolute; min-width: 190px; background: #fff; border: 1px solid rgba(11,11,11,.12); border-radius: 6px; box-shadow: 0 4px 14px rgba(0,0,0,.12); padding: 8px 10px; font-size: 12px; pointer-events: none; z-index: 5; }
#gold-chart .gc-date { font-weight: 600; margin-bottom: 4px; }
#gold-chart .gc-row { white-space: nowrap; line-height: 1.6; font-variant-numeric: tabular-nums; }
#gold-chart .gc-key { display: inline-block; width: 10px; height: 3px; border-radius: 2px; margin-right: 6px; vertical-align: middle; }
#gold-chart .gc-muted { color: #6c6b66; }
.gc-legend { display: flex; flex-wrap: wrap; gap: 6px 18px; margin-bottom: 6px; font-size: 13px; }
.gc-legend .gc-swatch { display: inline-block; width: 10px; height: 10px; border-radius: 2px; margin-right: 6px; vertical-align: -1px; }
.gc-legend b { font-variant-numeric: tabular-nums; }
</style>';
	}
}
