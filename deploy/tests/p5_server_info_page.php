<?php
// Phase 5 Server Info page (deploy/WEBSITE-PLAN.md D-W9, website/plugins/lunaris-site): /server-info is built from
// deploy/SERVER-INFO.md. This test reads the file on its own and checks that every heading and every table row shows
// on the page, the jump bar has a link per section that carries the page's path, the experience rates are colour
// banded, the lists are checkmark lists, there is one "Important" note, MyAAC's old pages redirect here, and the
// Markdown reader escapes everything (a copy of the file with script in it, rendered by the reader itself).
// GET requests only; the copy is a temporary file that is removed again. Needs the website (http://127.0.0.1:8080).
//   tools\php\php.exe deploy\tests\p5_server_info_page.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
/** GET; never follows redirects. @return array{0: int, 1: string, 2: string} status, body, Location */
function get(string $path): array
{
	$location = '';
	$c = curl_init(SITE . $path);
	curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_FOLLOWLOCATION => false,
		CURLOPT_HEADERFUNCTION => static function ($c, string $line) use (&$location): int {
			if (stripos($line, 'Location:') === 0) {
				$location = trim(substr($line, 9));
			}
			return strlen($line);
		}]);
	$body = (string)curl_exec($c);
	$status = (int)curl_getinfo($c, CURLINFO_RESPONSE_CODE);
	curl_close($c);
	return [$status, $body, $location];
}
function text(string $html): string
{
	$html = (string)preg_replace('~<(script|style)\b.*?</\1>~is', ' ', $html);
	return trim((string)preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8')));
}
function plain(string $md): string
{
	return trim(str_replace(['**', '`'], '', (string)preg_replace('/\[([^\]]+)\]\([^)\s]+\)/', '$1', $md)));
}
function element(string $body, string $startTag): string
{
	$start = strpos($body, $startTag);
	if ($start === false) {
		return '';
	}
	preg_match_all('~<div\b|</div>~i', $body, $tags, PREG_OFFSET_CAPTURE, $start);
	$depth = 0;
	foreach ($tags[0] as [$tag, $at]) {
		$depth += $tag === '</div>' ? -1 : 1;
		if ($depth === 0) {
			return substr($body, $start, $at + 6 - $start);
		}
	}
	return substr($body, $start);
}

// --- the file, read here on its own ---------------------------------------------------------------------------------
$file = $root . '/deploy/SERVER-INFO.md';
$copy = $root . '/website/plugins/lunaris-site/data/SERVER-INFO.md';
check(!is_file($copy) || file_get_contents($copy) === file_get_contents($file), 'no stale copy in the plugin: the page reads deploy/SERVER-INFO.md (the VPS bundle ships the copy)');
$md = (string)preg_replace('/<!--.*?-->/s', '', (string)file_get_contents($file));
$headings = [];
$rows = [];
$listItems = 0;
$sections = 0;
$experienceRates = 0;
$inExperience = false;
foreach (preg_split('/\r\n|\r|\n/', $md) as $line) {
	if (preg_match('/^(#{1,6})\s+(.+?)\s*$/', $line, $m)) {
		$headings[] = plain($m[2]);
		$sections += strlen($m[1]) === 2 ? 1 : 0;
		$inExperience = strlen($m[1]) === 2 && str_contains(strtolower($m[2]), 'experience');
		continue;
	}
	if (str_starts_with(trim($line), '|')) {
		if (preg_match('/^\|?\s*:?-{3,}/', trim($line))) {
			continue;
		}
		$cells = array_map('trim', explode('|', trim(trim($line), '|')));
		$rows[] = array_values(array_filter(array_map('plain', $cells), static fn($c) => $c !== ''));
		if ($inExperience) {
			$experienceRates += count(array_filter($cells, static fn($c) => (bool)preg_match('/^x\d+(\.\d+)?$/', plain($c))));
		}
		continue;
	}
	if (preg_match('/^[-*+]\s+/', $line)) {
		$listItems++;
	}
}
check(count($headings) > 10 && count($rows) > 30, 'the file has ' . count($headings) . ' headings and ' . count($rows) . ' table rows');

// --- the page ------------------------------------------------------------------------------------------------------------
[$status, $body] = get('/server-info');
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $body), "/server-info answers 200 without PHP errors ($status)");
$page = element($body, '<div class="srv" id="srv">');
$pageText = text($page);
check($page !== '', 'the page is built (our part is there)');
$missing = array_filter($headings, static fn($h) => !str_contains($pageText, $h));
check(!$missing, 'every heading of the file is on the page (' . count($headings) . ')' . ($missing ? ': ' . implode(' | ', $missing) : ''));
$missingRows = [];
foreach ($rows as $cells) {
	if (!$cells) {
		continue;
	}
	$pattern = '~' . implode('.{0,240}?', array_map(static fn($c) => str_replace('\ ', '\s+', preg_quote($c, '~')), $cells)) . '~su';
	if (!preg_match($pattern, $pageText)) {
		$missingRows[] = implode(' | ', $cells);
	}
}
check(!$missingRows, 'every table row of the file is on the page, its cells in order (' . count($rows) . ' rows)' . ($missingRows ? ': ' . implode(' || ', array_slice($missingRows, 0, 3)) : ''));

// the top: one line, the file's date, a jump bar with a link per section that carries the page's path
// day first, like every date on the site (owner, wording review 2026-10-04, S-3)
check(str_contains($pageText, 'Updated ' . date('j F Y', (int)filemtime($file))), 'the intro says "Updated ' . date('j F Y', (int)filemtime($file)) . '" (the file\'s date)');
$jump = preg_match('~<nav class="lx-jump srv-jump"[^>]*>(.*?)</nav>~s', $page, $j) ? $j[1] : '';
preg_match_all('~href="([^"]+)"~', $jump, $links);
check(count($links[1]) === $sections, "the jump bar has a link to each of the $sections sections");
$bad = array_filter($links[1], static fn($href) => !preg_match('~^/(index\.php/)?server-info#[a-z0-9-]+$~', $href) || !str_contains($page, 'id="' . substr($href, strpos($href, '#') + 1) . '"'));
check($links[1] && !$bad, 'every jump link carries the page path (/server-info#...) and has its section' . ($bad ? ': ' . implode(', ', $bad) : ''));
// phones (website chat 2, Part 5; D-W17): a drop-down list with every section (shown by the script, hidden without it),
// the sections fold (the script, every section's content still in the page), and Back to Top at the end of each
preg_match_all('~<option value="([a-z0-9-]+)">~', $page, $opts);
check(str_contains($page, '<p class="srv-pick" hidden>') && $opts[1] === array_map(static fn($h) => substr($h, strpos($h, '#') + 1), $links[1]), 'phones: a "Jump to a Section" list with the same ' . count($opts[1]) . ' sections, shown only by the script');
check(str_contains($body, "srv.classList.toggle('srv--phone', phone.matches);") && str_contains($body, "section.classList.toggle('is-folded', !on);") && str_contains($body, "window.matchMedia('(max-width: 800px)')"), 'phones: the sections fold to their titles (the page script)');
check(substr_count($page, '<p class="srv-totop"><a href="') === $sections, "phones: Back to Top at the end of each of the $sections sections");
// every page (the theme, D-W22): a table wider than the screen says "Scroll sideways for more" and fades at its edge; a
// folded section's tables are measured again when they open (a ResizeObserver)
$theme = (string)file_get_contents($root . '/website/templates/tibiacom/index.php');
check(str_contains($body, "note.textContent = 'Scroll sideways for more ") && str_contains($body, 'new ResizeObserver(') && str_contains($theme, "var layout = /\\bTable[1-5]\\b/;"),
	'wide tables: the scroll hint, measured again when a folded section opens (the theme script)');
check(!preg_match('/href="#/', $page), 'no bare #anchor links');
$c = curl_init(SITE . '//evil.example/?subtopic=server-info');
curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_PATH_AS_IS => true]);
$evil = (string)curl_exec($c);
curl_close($c);
check(!str_contains($evil, 'evil.example') && str_contains($evil, 'href="/server-info#at-a-glance"'), 'asked for under another host\'s path, the jump links still go to /server-info# only (S6)');

// the pieces
check(substr_count($page, 'class="srv-tile') >= 10, 'At a glance is shown as picture tiles');
check($experienceRates > 0 && substr_count($page, '<td class="srv-band srv-band--') === $experienceRates, "the $experienceRates experience rates are colour banded");
check(substr_count($page, '<ul class="lx-check srv-check">') > 0 && substr_count(implode('', preg_match_all('~<ul class="lx-check srv-check">(.*?)</ul>~s', $page, $ul) ? $ul[1] : []), '<li>') === $listItems, "every list item of the file ($listItems) is in a checkmark list");
check(substr_count($page, 'class="lx-note') === 1 && str_contains($page, 'class="lx-note srv-important"><b>Important:</b> every loyalty title can be reached with time alone. VIP bought only gets you there faster.</div>'), 'one "Important" note: every loyalty title can be reached with time alone, VIP bought only gets there faster (D78)');
// the loyalty ladder (D78) as the game has it (data/libs/systems/loyalty.lua): every title, its points and bonus
$luaLadder = preg_match_all('~\{ name = "([^"]+)", points = (\d+), bonus = (\d+) \}~', (string)file_get_contents(__DIR__ . '/../../server/data/libs/systems/loyalty.lua'), $lm, PREG_SET_ORDER) ? $lm : [];
$ladderShown = count($luaLadder) === 11;
foreach ($luaLadder as [, $titleName, $titlePoints, $titleBonus]) {
	$ladderShown = $ladderShown && (bool)preg_match('~<td[^>]*>' . preg_quote($titleName, '~') . '</td>\s*<td[^>]*>' . $titlePoints . '</td>\s*<td[^>]*>\+' . $titleBonus . '%</td>~', $page);
}
check($ladderShown, 'the Loyalty table shows the game\'s 11 titles with their points and bonus (loyalty.lua)');
// "the real game" in our own sentences (owner, wording review 2026-10-04): the section and its column say so
check(str_contains($page, 'id="what-differs-from-the-real-game-and-why"') && str_contains($page, '<th scope="col">The Real Game</th>'), 'the "What differs from the real game" table is kept');

// MyAAC's old pages lead here
[$s, , $loc] = get('/ots-info');
check($s === 302 && (bool)preg_match('~/server-info$~', $loc), "/ots-info (the menu's Server Info) redirects to /server-info ($s $loc)");
[$s, , $loc] = get('/exp-stages');
check($s === 302 && (bool)preg_match('~/server-info#experience-by-level$~', $loc), "/exp-stages redirects to the experience stages ($s $loc)");

// --- escaping: a copy of the file with script in it, rendered by the plugin's own reader --------------------------------
define('MYAAC', true);
require $root . '/website/plugins/lunaris-site/lib/Markdown.php';
require $root . '/website/plugins/lunaris-site/lib/ServerInfo.php';
$tmp = tempnam(sys_get_temp_dir(), 'p5srv');
try {
	$evil = str_replace('| Loot |', '| Loot <script>alert(901)</script> |', $md)
		. "\n## Evil <img src=x onerror=alert(902)>\n\n- [click](javascript:alert(903)) and <b onmouseover=alert(904)>x</b>\n- [ok](/rules) and [far](https://example.org/a?b=1&c=2)\n\n"
		. "| A | B |\n|---|---|\n| <svg onload=alert(905)> | `<i>code</i>` and **<u>bold</u>** |\n\n<!-- a note for the owner: secret-906 -->\n";
	file_put_contents($tmp, $evil);
	$doc = \LunarisSite\Markdown::parse((string)file_get_contents($tmp));
	$html = \LunarisSite\ServerInfo::render($doc, [
		'here' => '/server-info', 'server' => 'LunarisOT', 'updated' => time(),
		'picture' => static fn($kind, $id, $size) => '<img src="x.png" alt=""/>',
		'box' => static fn($title, $content, $id) => '<section id="' . $id . '"><h2>' . $title . '</h2>' . $content . '</section>',
	]);
	check(!preg_match('~<script>alert\(901\)|<img src=x onerror|<b onmouseover|<svg onload|<i>code</i>|<u>bold</u>~i', $html), 'script, tags and event handlers in the file come out as text');
	check(str_contains($html, '&lt;script&gt;alert(901)&lt;/script&gt;') && str_contains($html, '&lt;svg onload=alert(905)&gt;'), 'and are shown escaped');
	check(!preg_match('~href="javascript:~i', $html) && str_contains($html, '[click](javascript:alert(903))'), 'a javascript: link stays text');
	check(str_contains($html, '<a href="/rules">ok</a>') && str_contains($html, '<a href="https://example.org/a?b=1&amp;c=2" rel="noopener nofollow" target="_blank">far</a>'), 'site and https links work (escaped)');
	check(!str_contains($html, 'secret-906'), '<!-- notes --> are left out');
	check(str_contains($html, '<code>&lt;i&gt;code&lt;/i&gt;</code>') && str_contains($html, '<b>&lt;u&gt;bold&lt;/u&gt;</b>'), 'code and bold keep their text escaped');
} finally {
	@unlink($tmp);
}
check(!is_file($tmp), 'the temporary copy is removed');

echo $failed ? "$failed check(s) failed\n" : "all checks passed\n";
exit($failed ? 1 : 0);
