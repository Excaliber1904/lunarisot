<?php
/**
 * Page pieces in the site template's own style (the "headline" box around a TableContent table), so the coin and
 * VIP pages follow the template when it is restyled.
 */

namespace LunarisPayments;

defined('MYAAC') or die('Direct access not allowed!');

final class Ui
{
	public static function e(string|int|null $text): string
	{
		return htmlspecialchars((string)$text, ENT_QUOTES, 'UTF-8');
	}

	/** A titled box; $content is HTML. */
	public static function box(string $title, string $content): string
	{
		global $twig;
		return $twig->render('tables.headline.html.twig', ['title' => self::e($title), 'content' => $content]) . '<br/>';
	}

	/**
	 * A table of rows (each a list of HTML cells), with an optional header row.
	 * @param array<int, array<int, string>> $rows
	 */
	public static function table(array $rows, ?array $header = null): string
	{
		global $config;
		$html = '<table class="TableContent" width="100%" cellspacing="1" cellpadding="4">';
		if ($header !== null) {
			$html .= '<tr class="LabelH">';
			foreach ($header as $cell) {
				$html .= '<td><b>' . $cell . '</b></td>';
			}
			$html .= '</tr>';
		}
		foreach ($rows as $i => $row) {
			$color = $i % 2 === 0 ? ($config['lightborder'] ?? '#F1E0C6') : ($config['darkborder'] ?? '#D4C0A1');
			$html .= '<tr style="background-color: ' . $color . ';">';
			foreach ($row as $cell) {
				$html .= '<td>' . $cell . '</td>';
			}
			$html .= '</tr>';
		}
		return $html . '</table>';
	}

	public static function date(int|string|null $time): string
	{
		return (int)$time > 0 ? date('M j Y, H:i', (int)$time) : '-';
	}

	public static function price(int $cents, string $currency): string
	{
		return ($currency === 'USD' ? '$' : '') . number_format($cents / 100, 2) . ($currency === 'USD' ? '' : ' ' . $currency);
	}

	public static function notice(string $html, string $kind = 'note'): string
	{
		return '<div class="' . ($kind === 'error' ? 'error' : 'note') . '" style="padding: 6px; margin-bottom: 8px;">' . $html . '</div>';
	}
}
