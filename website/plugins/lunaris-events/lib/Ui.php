<?php
/**
 * Page pieces in the site template's own style (the "headline" box around a TableContent table), so the Events page
 * follows the template when it is restyled (Phase 5). Times are shown in server time and, for visitors elsewhere,
 * also in their own time (see localTimeScript).
 */

namespace LunarisEvents;

final class Ui
{
	public static function e(string|int|null $text): string
	{
		return htmlspecialchars((string)$text, ENT_QUOTES, 'UTF-8');
	}

	/** A titled box; $content is HTML. */
	public static function box(string $title, string $content, string $id = ''): string
	{
		global $twig;
		$html = $twig->render('tables.headline.html.twig', ['title' => self::e($title), 'content' => $content]);
		return ($id !== '' ? '<div id="' . self::e($id) . '">' . $html . '</div>' : $html) . '<br/>';
	}

	/**
	 * A table of rows (each a list of HTML cells), with an optional header row.
	 * @param array<int, array<int, string>> $rows
	 */
	public static function table(array $rows, ?array $header = null, array $widths = []): string
	{
		global $config;
		$html = '<table class="TableContent" width="100%" cellspacing="1" cellpadding="4">';
		if ($header !== null) {
			$html .= '<tr class="LabelH">';
			foreach ($header as $i => $cell) {
				$html .= '<td' . (isset($widths[$i]) ? ' width="' . self::e($widths[$i]) . '"' : '') . '><b>' . $cell . '</b></td>';
			}
			$html .= '</tr>';
		}
		foreach ($rows as $i => $row) {
			$color = $i % 2 === 0 ? ($config['lightborder'] ?? '#F1E0C6') : ($config['darkborder'] ?? '#D4C0A1');
			$html .= '<tr style="background-color: ' . $color . ';">';
			foreach ($row as $cell) {
				$html .= '<td valign="top">' . $cell . '</td>';
			}
			$html .= '</tr>';
		}
		return $html . '</table>';
	}

	/**
	 * A server time ("Fri 5 Feb, 06:00") that the page script can also show in the visitor's own time; with $withZone
	 * "US Eastern" follows ("Sat 12 Dec, 06:00 US Eastern"; the site's one word for its times, wording review S-3).
	 */
	public static function time(int $time, bool $withHour = true, bool $withZone = false): string
	{
		$text = $withHour ? EventCalendar::formatTime($time) : EventCalendar::formatDay($time);
		if ($withZone) {
			$text .= ' ' . EventCalendar::zone($time);
		}
		return '<time class="lunaris-time" datetime="' . date('c', $time) . '" data-hour="' . ($withHour ? 1 : 0) . '">' . self::e($text) . '</time>';
	}

	/** Adds "(your time: ...)" after each server time when the visitor's clock is in another time zone. */
	public static function localTimeScript(): string
	{
		$zone = self::e(date_default_timezone_get());
		return <<<HTML
<script>
(function () {
	var serverZone = '$zone';
	var visitorZone = (Intl.DateTimeFormat().resolvedOptions().timeZone || '');
	if (!window.Intl || visitorZone === serverZone) { return; }
	var parts = function (date, zone, withHour) {
		var o = { weekday: 'short', day: 'numeric', month: 'short', timeZone: zone };
		if (withHour) { o.hour = '2-digit'; o.minute = '2-digit'; o.hourCycle = 'h23'; }
		var p = {};
		new Intl.DateTimeFormat('en-GB', o).formatToParts(date).forEach(function (x) { p[x.type] = x.value; });
		return p.weekday + ' ' + p.day + ' ' + p.month + (withHour ? ', ' + p.hour + ':' + p.minute : '');
	};
	document.querySelectorAll('time.lunaris-time').forEach(function (el) {
		var date = new Date(el.getAttribute('datetime'));
		var withHour = el.getAttribute('data-hour') === '1';
		var local = parts(date, visitorZone, withHour);
		if (local !== parts(date, serverZone, withHour)) {
			var note = document.createElement('span');
			note.className = 'lunaris-local';
			note.textContent = ' (your time: ' + local + ')';
			el.parentNode.insertBefore(note, el.nextSibling);
		}
	});
})();
</script>
HTML;
	}
}
