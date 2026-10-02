<?php
/**
 * A small, safe Markdown reader for deploy/SERVER-INFO.md: exactly what that file uses, nothing more.
 *   Blocks: "#" title, "##" sections, "###" sub-headings, paragraphs (lines joined), "- " lists (an indented line
 *   continues the item), tables ("| a | b |" rows, the "|---|" line under the header). <!-- notes --> are left out.
 *   Inline: **bold**, `code` and [text](link) with an http(s), site or in-page link only.
 * Everything is text first: every piece is escaped (htmlspecialchars) before a tag is added, so a "<script>" in the
 * file comes out as text. No MyAAC functions here (deploy/tests/p5_server_info_page.php calls it directly).
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Markdown
{
	public static function e(string $text): string
	{
		return htmlspecialchars($text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	}

	/**
	 * @return array{title: string, intro: list<array>, sections: list<array{title: string, id: string, blocks: list<array>}>}
	 *   blocks: ['type' => 'p', 'text' => md] | ['type' => 'h3', 'text' => md] | ['type' => 'list', 'items' => list<md>]
	 *   | ['type' => 'table', 'header' => list<md>, 'rows' => list<list<md>>]   (md = Markdown text for inline())
	 */
	public static function parse(string $markdown): array
	{
		$markdown = (string)preg_replace('/^\xEF\xBB\xBF/', '', $markdown);
		// <!-- notes for the owner --> never reach the page
		$markdown = (string)preg_replace('/<!--.*?-->/s', '', $markdown);
		$doc = ['title' => '', 'intro' => [], 'sections' => []];
		$ids = [];
		$blocks = [];      // the blocks of the part being read (intro or the current section)
		$section = null;   // index in $doc['sections'], null = intro
		$para = [];
		$list = null;
		$table = null;

		$flush = static function () use (&$para, &$list, &$table, &$blocks): void {
			if ($para) {
				$blocks[] = ['type' => 'p', 'text' => implode(' ', $para)];
				$para = [];
			}
			if ($list !== null) {
				$blocks[] = ['type' => 'list', 'items' => $list];
				$list = null;
			}
			if ($table !== null) {
				$blocks[] = ['type' => 'table', 'header' => $table['header'], 'rows' => $table['rows']];
				$table = null;
			}
		};
		$close = static function () use (&$doc, &$blocks, &$section): void {
			if ($section === null) {
				$doc['intro'] = $blocks;
			} else {
				$doc['sections'][$section]['blocks'] = $blocks;
			}
			$blocks = [];
		};

		foreach (preg_split('/\r\n|\r|\n/', $markdown) as $line) {
			$trim = trim($line);
			if ($trim === '') {
				$flush();
				continue;
			}
			if (preg_match('/^(#{1,6})\s+(.+?)\s*#*$/', $trim, $m)) {
				$flush();
				$level = strlen($m[1]);
				if ($level === 1 && $doc['title'] === '' && $section === null) {
					$doc['title'] = $m[2];
				} elseif ($level <= 2) {
					$close();
					$id = self::slug($m[2]);
					for ($n = 2; isset($ids[$id]); $n++) {
						$id = self::slug($m[2]) . '-' . $n;
					}
					$ids[$id] = true;
					$doc['sections'][] = ['title' => $m[2], 'id' => $id, 'blocks' => []];
					$section = count($doc['sections']) - 1;
				} else {
					$blocks[] = ['type' => 'h3', 'text' => $m[2]];
				}
				continue;
			}
			if ($trim[0] === '|') {
				if ($para || $list !== null) {
					$flush();
				}
				$cells = self::cells($trim);
				if ($table === null) {
					$table = ['header' => $cells, 'rows' => [], 'separator' => false];
				} elseif (!$table['separator'] && preg_match('/^\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?$/', $trim)) {
					$table['separator'] = true;
				} else {
					$table['rows'][] = $cells;
				}
				continue;
			}
			if (preg_match('/^[-*+]\s+(.+)$/', $trim, $m) && !preg_match('/^\s{2,}/', $line)) {
				if ($para || $table !== null) {
					$flush();
				}
				$list ??= [];
				$list[] = $m[1];
				continue;
			}
			if ($list !== null && preg_match('/^\s{2,}\S/', $line)) {
				$list[count($list) - 1] .= ' ' . $trim; // the item goes on
				continue;
			}
			if ($list !== null || $table !== null) {
				$flush();
			}
			$para[] = $trim;
		}
		$flush();
		$close();
		return $doc;
	}

	/** The cells of a table row; "|" inside `code` or written as "\|" is text. @return list<string> */
	public static function cells(string $row): array
	{
		$row = trim($row);
		$cells = [];
		$cell = '';
		$code = false;
		$length = strlen($row);
		for ($i = 0; $i < $length; $i++) {
			$c = $row[$i];
			if ($c === '\\' && ($row[$i + 1] ?? '') === '|') {
				$cell .= '|';
				$i++;
				continue;
			}
			if ($c === '`') {
				$code = !$code;
			}
			if ($c === '|' && !$code) {
				$cells[] = trim($cell);
				$cell = '';
				continue;
			}
			$cell .= $c;
		}
		$cells[] = trim($cell);
		// the outer pipes leave an empty first and last cell
		if ($row[0] === '|') {
			array_shift($cells);
		}
		if (substr($row, -1) === '|' && substr($row, -2) !== '\\|') {
			array_pop($cells);
		}
		return $cells;
	}

	/** Inline Markdown to safe HTML. */
	public static function inline(string $text): string
	{
		$html = '';
		foreach (preg_split('/(`[^`]+`)/', $text, -1, PREG_SPLIT_DELIM_CAPTURE | PREG_SPLIT_NO_EMPTY) as $part) {
			if (strlen($part) > 2 && $part[0] === '`' && substr($part, -1) === '`') {
				$html .= '<code>' . self::e(substr($part, 1, -1)) . '</code>';
				continue;
			}
			$safe = self::e($part);
			$safe = (string)preg_replace_callback('/\[([^\]]+)\]\(([^)\s]+)\)/', static function (array $m): string {
				$url = html_entity_decode($m[2], ENT_QUOTES | ENT_HTML5, 'UTF-8');
				if (!preg_match('~^(https?://[^\s"<>]+|/(?![/\\\\])[^\s"<>]*|#[A-Za-z0-9_-]+)$~i', $url)) {
					return $m[0]; // javascript:, data:, //other.site ... stay text
				}
				$outside = (bool)preg_match('~^https?://~i', $url);
				return '<a href="' . self::e($url) . '"' . ($outside ? ' rel="noopener nofollow" target="_blank"' : '') . '>' . $m[1] . '</a>';
			}, $safe);
			$safe = (string)preg_replace('/\*\*(.+?)\*\*/s', '<b>$1</b>', $safe);
			$html .= $safe;
		}
		return $html;
	}

	/** Inline Markdown as plain text (no marks): for labels, tests and search. */
	public static function plain(string $text): string
	{
		$text = (string)preg_replace('/\[([^\]]+)\]\([^)\s]+\)/', '$1', $text);
		return trim(str_replace(['**', '`'], '', $text));
	}

	/** An anchor id from a heading: "What differs from real Tibia (and why)" -> what-differs-from-real-tibia-and-why. */
	public static function slug(string $text): string
	{
		$slug = trim((string)preg_replace('/[^a-z0-9]+/', '-', strtolower(self::plain($text))), '-');
		return $slug !== '' ? $slug : 'section';
	}
}
