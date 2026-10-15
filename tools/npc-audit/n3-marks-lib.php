<?php
// The N3 keyword highlights' shared code (playtest chat A, part A2; owner D108, 2026-10-14): TibiaWiki's NPC lines and
// their marks, matching a spec's lines with them, placing the braces, and the words of our own (D108's "ours").
// Used by tools/npc-audit/n3-marks.php (the hand-written specs, edited in place; Lua files' lines), the build scripts
// in deploy/n3 (n3m_mark_spec on the spec they build, n3m_mark_by_index on generated lines), tools/npc-audit/n3-apply.php
// (n3m_check_spec: no NPC file from a spec whose marks are not right) and the quest audit's pitfall-npc-no-highlight.
// All its names start with n3m_ / N3M_, so any script can load it. TibiaWiki records CipSoft's highlights in its NPC
// transcripts in bold (Template:Infobox Transcript/Documentation: "Do you need '''help''' with [[quests]]?") or in
// braces ({mission}); {{KW|word}} counts too; a [[link]] alone is navigation. The pages are kept byte for byte in
// deploy/n3/src/tibiawiki (n3-marks.php fetch / find).
declare(strict_types=1);
const N3M_SRC_DIR = 'deploy/n3/src/tibiawiki';

/** NPC name => pages the find step kept (deploy/n3/src/tibiawiki/NPC-PAGES.tsv). */
$GLOBALS['foundPages'] = [];

/**
 * The pages that hold an NPC's transcripts: its spec field "wiki" (a title or a list), else "<Name>/Transcripts"; and
 * the pages the find step kept for it.
 */
function n3m_pages_of(array $npc): array
{
	$own = isset($npc['wiki']) ? (is_array($npc['wiki']) ? $npc['wiki'] : [$npc['wiki']]) : [$npc['name'] . '/Transcripts'];
	return array_values(array_unique(array_merge($own, $GLOBALS['foundPages'][$npc['name']] ?? [])));
}

/** TibiaWiki's API: a query's decoded answer, or null. */
function n3m_api(array $params): ?array
{
	$url = 'https://tibia.fandom.com/api.php?' . http_build_query($params + ['format' => 'json', 'formatversion' => 2]);
	$ctx = stream_context_create(['http' => ['timeout' => 60, 'header' => "User-Agent: LunarisOT-n3-marks/1.0 (local research)\r\n"]]);
	$json = @file_get_contents($url, false, $ctx);
	usleep(400000);
	return $json === false ? null : json_decode($json, true);
}

/** Fetches pages into N3M_SRC_DIR and the index: [fetched titles, missing titles]. */
function n3m_fetch_pages(string $repo, array $titles, array &$index): array
{
	$got = [];
	$missing = [];
	foreach (array_chunk(array_values(array_unique($titles)), 40) as $chunk) {
		$data = n3m_api(['action' => 'query', 'prop' => 'revisions', 'rvprop' => 'content|ids|timestamp', 'rvslots' => 'main', 'redirects' => 1, 'titles' => implode('|', $chunk)]);
		if ($data === null) {
			fwrite(STDERR, 'fetch failed for ' . count($chunk) . " titles\n");
			exit(1);
		}
		$back = [];
		foreach ($data['query']['normalized'] ?? [] as $n) {
			$back[$n['to']] = $n['from'];
		}
		foreach ($data['query']['redirects'] ?? [] as $r) {
			$back[$r['to']] = $back[$r['from']] ?? $r['from'];
		}
		foreach ($data['query']['pages'] ?? [] as $p) {
			$asked = $back[$p['title']] ?? $p['title'];
			if (!empty($p['missing']) || empty($p['revisions'][0]['slots']['main']['content'])) {
				$missing[] = $asked;
				continue;
			}
			$rev = $p['revisions'][0];
			$text = $rev['slots']['main']['content'];
			file_put_contents("$repo/" . N3M_SRC_DIR . '/' . n3m_file_of($asked), $text);
			$index[$asked] = [$asked, $p['title'], (string)$rev['revid'], $rev['timestamp'], hash('sha256', $text)];
			$got[] = $asked;
		}
	}
	return [$got, $missing];
}

function n3m_read_index(string $repo): array
{
	$index = [];
	$file = "$repo/" . N3M_SRC_DIR . '/SOURCES.tsv';
	foreach (is_file($file) ? file($file, FILE_IGNORE_NEW_LINES) : [] as $row) {
		$c = explode("\t", $row);
		if (count($c) >= 5 && $c[0] !== 'title') {
			$index[$c[0]] = $c;
		}
	}
	return $index;
}

function n3m_write_index(string $repo, array $index): void
{
	ksort($index);
	$rows = ["title\tpage\trevision\ttimestamp\tsha256"];
	foreach ($index as $c) {
		$rows[] = implode("\t", $c);
	}
	file_put_contents("$repo/" . N3M_SRC_DIR . '/SOURCES.tsv', implode("\n", $rows) . "\n");
}

// TibiaWiki writes the small words of a name in lower case ("Norman the Foreman"); our names often do not
function n3m_variant(string $title): string
{
	return preg_replace_callback('/(?<=\s)(The|Of|And|A|An|In|On|From)(?=\s)/', fn($m) => strtolower($m[1]), $title);
}

function n3m_file_of(string $title): string
{
	return str_replace(['/', ':', ' ', '?', '"', '*', '<', '>', '|', '\\'], ['__', '_', '_', '', '', '', '', '', '', ''], $title) . '.wiki';
}

/** A line's words for matching. */
function n3m_words(string $s): array
{
	$s = str_replace(['|PLAYERNAME|', "''Player''", '[[Player]]', "\u{2019}", "\u{2018}"], [' Player ', ' Player ', ' Player ', "'", "'"], $s);
	$s = preg_replace('/\{\{KW\|([^}|]*)(\|[^}]*)?\}\}/i', '$1', $s);
	$s = preg_replace('/\[\[(?:[^|\]]*\|)?([^\]]*)\]\]/', '$1', $s);
	$s = preg_replace("/'{2,}/", '', $s);
	$s = preg_replace('/<br\s*\/?>/i', ' ', $s);
	$s = str_replace(['{', '}', '&nbsp;'], ['', '', ' '], $s);
	$s = html_entity_decode($s, ENT_QUOTES | ENT_HTML5, 'UTF-8');
	$s = mb_strtolower($s, 'UTF-8');
	$s = preg_replace("/[^\p{L}\p{N}'\-]+/u", ' ', $s);
	$s = preg_replace("/(^|\s)['\-]+|['\-]+(\s|$)/u", ' ', $s);
	return array_values(array_filter(explode(' ', $s), fn($w) => $w !== ''));
}

/** The NPC lines of a transcript page: [ ['speaker', 'words', 'marks' => [ [word, ...], ... ] ] ]. */
function n3m_npc_lines(string $page): array
{
	$out = [];
	foreach (preg_split('/\R/', $page) as $line) {
		$line = trim($line);
		if (!preg_match("/^(?:'{2,3})?\[{0,2}([^:\]\[{}|]{2,60}?)\]{0,2}(?:'{2,3})?\s*:\s*(.+)$/u", $line, $m)) {
			continue;
		}
		$speaker = trim(preg_replace("/'{2,3}/", '', $m[1]));
		if (preg_match('/^(player|you|note|notes)$/i', $speaker) || stripos($speaker, 'player') === 0) {
			continue;
		}
		$text = preg_replace('/<br\s*\/?>\s*$/i', '', $m[2]);
		$marks = [];
		if (preg_match_all("/'''(.+?)'''|\{\{KW\|([^}|]+)(?:\|[^}]*)?\}\}|(?<!\{)\{([^{}]+)\}(?!\})/iu", $text, $mm, PREG_SET_ORDER)) {
			foreach ($mm as $hit) {
				$word = ($hit[1] ?? '') !== '' ? $hit[1] : ((($hit[2] ?? '') !== '') ? $hit[2] : ($hit[3] ?? ''));
				$w = n3m_words($word);
				if ($w !== [] && !in_array($w, $marks, true)) {
					$marks[] = $w;
				}
			}
		}
		$out[] = ['speaker' => $speaker, 'words' => n3m_words($text), 'marks' => $marks];
	}
	return $out;
}

/** The marked word runs already in a spec part ({word} in our text). */
function n3m_our_marks(string $part): array
{
	$out = [];
	if (preg_match_all('/\{([^{}]+)\}/u', $part, $m)) {
		foreach ($m[1] as $w) {
			$out[] = n3m_words($w);
		}
	}
	return $out;
}

/** The NPC line with the same words as a spec part, from any of the pages (first match), or null. */
function n3m_match_line(string $part, array $lineSets): ?array
{
	$w = n3m_words($part);
	if (count($w) < 2) {
		return null;
	}
	foreach ($lineSets as $lines) {
		foreach ($lines as $l) {
			if ($l['words'] === $w) {
				return $l;
			}
		}
	}
	return null;
}

/**
 * Braces around each mark (a run of words) in a part, at its first whole-word occurrence outside the braces already
 * there; the longer marks first ("{demon hunter}", then "hunter" elsewhere). `$after`: the mark only right after one
 * of these words (N3M_PHRASED). Returns [the part, the marks it does not hold].
 */
function n3m_put_marks(string $part, array $marks, array $after = []): array
{
	$missing = [];
	usort($marks, fn($a, $b) => [count($b), strlen(implode(' ', $b))] <=> [count($a), strlen(implode(' ', $a))]);
	$behind = $after === [] ? '' : '(?<=' . implode('|', array_map(fn($a) => preg_quote($a, '/'), $after)) . ')';
	foreach ($marks as $mark) {
		if (in_array($mark, n3m_our_marks($part), true)) {
			continue;
		}
		// (a following 's is the word's own: "{Crunor}'s Finest Warehouse"; a word between pipes is a placeholder the
		// engine fills, never a mark: "|{VOCATION}|" reached the player as it was, the N3 regression of 2026-10-15)
		$pattern = '/(?<![\p{L}\p{N}{\'|])' . $behind . '(' . implode('[\s,]+', array_map(fn($w) => preg_quote($w, '/'), $mark)) . ')(?![\p{L}\p{N}}|]|\'(?!s\b))/iu';
		$placed = false;
		if (preg_match_all($pattern, $part, $m, PREG_OFFSET_CAPTURE)) {
			foreach ($m[1] as [$hit, $at]) {
				$before = substr($part, 0, $at);
				if (substr_count($before, '{') > substr_count($before, '}')) {
					continue; // inside a mark already
				}
				$part = $before . '{' . $hit . '}' . substr($part, $at + strlen($hit));
				$placed = true;
				break;
			}
		}
		if (!$placed) {
			$missing[] = implode(' ', $mark);
		}
	}
	return [$part, $missing];
}

/** Every text of an NPC entry (or template) with its path in the entry: [ [path, text, where], ... ] in a stable order. */
function n3m_text_paths(array $npc): array
{
	$out = [];
	foreach (['greet', 'farewell', 'walkaway', 'busy', 'any', 'default'] as $k) {
		if (isset($npc[$k]) && is_string($npc[$k])) {
			$out[] = [[$k], $npc[$k], $k];
		}
	}
	$walk = function (array $list, array $path, string $where) use (&$walk, &$out): void {
		foreach ($list as $j => $k) {
			$label = $where . ' ' . implode('/', $k['words'] ?? []);
			if (isset($k['text']) && is_string($k['text'])) {
				$out[] = [array_merge($path, [$j, 'text']), $k['text'], $label];
			}
			if (!empty($k['children'])) {
				$walk($k['children'], array_merge($path, [$j, 'children']), $label . ' >');
			}
		}
	};
	$walk($npc['keywords'] ?? [], ['keywords'], 'keywords');
	$walk($npc['extraKeywords'] ?? [], ['extraKeywords'], 'extraKeywords');
	foreach ($npc['farewellWords'] ?? [] as $i => $fw) {
		if (isset($fw['text']) && is_string($fw['text'])) {
			$out[] = [['farewellWords', $i, 'text'], $fw['text'], 'farewellWords ' . ($fw['word'] ?? '')];
		}
	}
	// the questions answered step by step (IsleOfDestiny.dialogue: data-otservbr-global/lib/others/isle_of_destiny.lua)
	$d = $npc['dialogue'] ?? null;
	if (is_array($d)) {
		foreach ($d['greet'] ?? [] as $case => $g) {
			foreach (is_array($g) ? $g : [$g] as $gi => $gt) {
				if (is_string($gt)) {
					$out[] = [is_array($g) ? ['dialogue', 'greet', $case, $gi] : ['dialogue', 'greet', $case], $gt, "dialogue greet $case"];
				}
			}
		}
		foreach ($d['entries'] ?? [] as $i => $e) {
			if (isset($e['text']) && is_string($e['text'])) {
				$out[] = [['dialogue', 'entries', $i, 'text'], $e['text'], 'dialogue ' . implode('/', $e['words'] ?? [])];
			}
		}
		foreach ($d['states'] ?? [] as $s => $st) {
			foreach ($st['answers'] ?? [] as $j => $a) {
				foreach (['text', 'without'] as $f) {
					if (isset($a[$f]) && is_string($a[$f])) {
						$out[] = [['dialogue', 'states', $s, 'answers', $j, $f], $a[$f], "dialogue $s " . implode('/', $a['words'] ?? []) . ($f === 'without' ? ' (without)' : '')];
					}
				}
			}
			if (isset($st['any']['text']) && is_string($st['any']['text'])) {
				$out[] = [['dialogue', 'states', $s, 'any', 'text'], $st['any']['text'], "dialogue $s any"];
			}
		}
	}
	return $out;
}

/**
 * What an entry's own test lines expect, as written (spec "test": [say, an answer, a list of answers or { "lua": a
 * check }]): [ [path, text], ... ], the Lua checks' code included.
 */
function n3m_test_paths(array $npc): array
{
	$out = [];
	foreach ($npc['test'] ?? [] as $i => $line) {
		$expect = $line[1] ?? null;
		if (is_string($expect)) {
			$out[] = [['test', $i, 1], $expect];
		} elseif (is_array($expect) && isset($expect['lua']) && is_string($expect['lua'])) {
			$out[] = [['test', $i, 1, 'lua'], $expect['lua']];
		} elseif (is_array($expect) && array_is_list($expect)) {
			foreach ($expect as $k => $e) {
				if (is_string($e)) {
					$out[] = [['test', $i, 1, $k], $e];
				}
			}
		}
	}
	return $out;
}

/** Every text of an NPC entry (or template): [ [text, where], ... ] in a stable order. */
function n3m_texts_of(array $npc): array
{
	return array_map(fn($t) => [$t[1], $t[2]], n3m_text_paths($npc));
}

/** The pages' NPC lines for a list of titles (those we have). */
function n3m_line_sets(array $titles, array $pages): array
{
	$sets = [];
	foreach ($titles as $t) {
		foreach (array_unique([n3m_file_of($t), n3m_file_of(n3m_variant($t))]) as $f) {
			if (isset($pages[$f])) {
				$sets[] = n3m_npc_lines($pages[$f]);
				break;
			}
		}
	}
	return $sets;
}

/**
 * What the sources say about a spec part: [the TibiaWiki line or null, its marks, decided]. "Decided": the part's line
 * is on a page with marks in it (the marks of every page that has it with marks). Any other part (no page, not on its
 * pages, or on them without a mark) takes our own marks (D108: "where no source marks it"). A line without a mark is
 * no proof that CipSoft marks nothing in it: the transcripts are years of edits, many lines are older than the
 * highlights, and in the lines that do record marks CipSoft marks most of the words its NPC answers (counted
 * 2026-10-14: of the lines with 2 to 4 such words, 7 in 10 of the words).
 */
function n3m_source_of(string $part, array $sets): array
{
	$w = n3m_words($part);
	if (count($w) < 2) {
		return [null, [], false];
	}
	$found = null;
	$marks = [];
	foreach ($sets as $lines) {
		foreach ($lines as $l) {
			if ($l['words'] !== $w) {
				continue;
			}
			$found ??= $l;
			foreach ($l['marks'] as $mk) {
				if (!in_array($mk, $marks, true)) {
					$marks[] = $mk;
				}
			}
		}
	}
	return [$found, $marks, $marks !== []];
}

/**
 * The words an NPC answers, for our own marks: its spec keywords (not the answers to its questions), the words its
 * Lua file answers in its own code (MsgContains, addKeyword) and "trade" when it has a shop (the library's trade
 * keyword opens it: NpcHandler:tradeRequest), less the words CipSoft's NPC lines hardly ever mark: yes/no, greetings
 * and farewells, and small talk (counted 2026-10-14 over the NPC lines of the kept pages that record marks: job 4 of
 * the 27 lines that hold it, name 1 of 83, talk 2 of 65, offer 1 of 13, yes 1 of 95, and none of the lines with time,
 * king, buy, sell, hello, greetings or good bye), and the words CipSoft leaves plain (N3M_RARELY_MARKED). "trade"
 * (20 of 59) is marked in "ask me for a trade" and nowhere else, so ours marks it only there (N3M_PHRASED).
 */
const N3M_NOT_OURS = ['yes', 'no', 'hi', 'hello', 'hail', 'greetings', 'bye', 'farewell', 'good bye', 'goodbye', 'time', 'job', 'name', 'king', 'talk', 'buy', 'sell', 'offer', 'offers'];

/**
 * Words some NPC answers that CipSoft leaves plain where it marks a line: each is in 8 or more of the NPC lines TibiaWiki
 * records with marks (the kept pages, counted 2026-10-14) and marked in at most 15 in 100 of them (most never). Ours
 * leaves them plain too, except as the answers a dialogue question asks for.
 */
const N3M_RARELY_MARKED = ['them', 'player', 'ancient', 'old', 'why', 'one', 'were', 'tell', 'again', 'way', 'human', 'hunting', 'all', 'hunt', 'others', 'free', 'undead', 'things', 'give', 'crystal', 'minor', 'secret', 'gnome', 'mushroom', 'two', 'get', 'money', 'adventurer', 'dark', 'new', 'choose', 'spiders', 'stone', 'welcome', 'what', 'might', 'people', 'lizards', 'fish', 'house', 'information', 'tomb', 'isle', 'killed', 'world', 'home', 'life', 'enter', 'strong', 'want', 'work'];

/** Words of ours marked only right after one of these ("ask me for a {trade}", "let's {trade}"; not "want to trade"). */
const N3M_PHRASED = ['trade' => ['for a ', 'for ', "let's ", "let\u{2019}s "]];

function n3m_answered_words(array $npc, string $repo): array
{
	$out = [];
	$add = function (string $w) use (&$out): void {
		$ws = n3m_words($w);
		if ($ws !== [] && !in_array(implode(' ', $ws), N3M_NOT_OURS, true) && !in_array(implode(' ', $ws), N3M_RARELY_MARKED, true) && mb_strlen(implode(' ', $ws)) >= 3) {
			$out[implode(' ', $ws)] = $ws;
		}
	};
	// (a dialogue's entries start its questions at any time)
	foreach (array_merge($npc['keywords'] ?? [], $npc['extraKeywords'] ?? [], $npc['dialogue']['entries'] ?? []) as $k) {
		foreach ($k['words'] ?? [] as $w) {
			$add($w);
		}
	}
	$file = isset($npc['file']) || isset($npc['name']) ? "$repo/server/data-otservbr-global/npc/" . ($npc['file'] ?? (strtolower(str_replace(' ', '_', $npc['name'])) . '.lua')) : '';
	if ($file !== '' && is_file($file)) {
		$lua = preg_replace('/\n-- N3 BEGIN.*?-- N3 END\n/s', "\n", (string)file_get_contents($file));
		// (a keyword of one word: a list of several wants them all in the message, KeywordNode:checkMessage)
		if (preg_match_all('/MsgContains\(\s*\w+\s*,\s*"([^"]+)"\s*\)|addKeyword\(\s*\{\s*"([^"]+)"\s*(?:,\s*callback\s*=[^}]*)?\}/i', $lua, $m, PREG_SET_ORDER)) {
			foreach ($m as $hit) {
				$add(($hit[1] ?? '') !== '' ? $hit[1] : ($hit[2] ?? ''));
			}
		}
		// a shop: a list with something in it, or a table built elsewhere (npcConfig.shop = shopItems)
		if (preg_match('/npcConfig\.shop\s*=\s*(?:\{(?:\s|--[^\n]*\n)*(?!\})|[A-Za-z_])/', $lua)) {
			$add('trade');
		}
	}
	return array_values($out);
}


/** The kept pages (file name => text) and the pages the find step listed per NPC (into $GLOBALS['foundPages']). */
function n3m_load(string $repo): array
{
	$GLOBALS['foundPages'] = [];
	$found = "$repo/" . N3M_SRC_DIR . '/NPC-PAGES.tsv';
	foreach (is_file($found) ? file($found, FILE_IGNORE_NEW_LINES) : [] as $row) {
		$c = explode("\t", $row);
		if (count($c) === 2 && $c[0] !== 'npc') {
			$GLOBALS['foundPages'][$c[0]] = array_values(array_filter(explode('|', $c[1])));
		}
	}
	$pages = [];
	foreach (glob("$repo/" . N3M_SRC_DIR . '/*.wiki') ?: [] as $f) {
		$pages[basename($f)] = (string)file_get_contents($f);
	}
	return $pages;
}

/** Is the word run `$w` the run `$in` or a whole-word piece of it ("outfit" in "free outfit")? */
function n3m_within(array $w, array $in): bool
{
	return str_contains(' ' . implode(' ', $in) . ' ', ' ' . implode(' ', $w) . ' ');
}

/**
 * One text with its marks: each part (a line break starts a new message) gets CipSoft's marks when a source decides
 * it (n3m_source_of), else the words in `$answered` it holds (ours: their joined forms are added to `$ours`). An undecided
 * part with braces already keeps them as they are (the spec's own: our NPCs' lines), listed in `$ours`. As CipSoft
 * marks the words that lead somewhere new, ours leaves out the words of the keyword the player just said (`$current`:
 * "outfit" in the answer to "free outfit"; CipSoft marks them in 2 of the 304 lines that hold them, counted
 * 2026-10-14), marks a word once an answer, in the first part that holds it, and never right beside another mark. A
 * word marked anywhere in the answer already (CipSoft's in a part a source decides, or a part's own braces) gets no
 * mark of ours in its other parts (Daniel Steelsoul's "another problem: Cormaya. ..." before CipSoft's "The curse
 * reached {Cormaya}, too.": playtest chat A, A4).
 */
function n3m_mark_text(string $text, array $sets, array $answered, array &$ours, array $current = []): string
{
	$parts = explode("\n", $text);
	$used = [];
	usort($answered, fn($a, $b) => [count($b), strlen(implode(' ', $b))] <=> [count($a), strlen(implode(' ', $a))]);
	$source = [];
	foreach ($parts as $i => $part) {
		$source[$i] = $sets !== [] ? n3m_source_of($part, $sets) : [null, [], false];
		foreach ($source[$i][2] ? $source[$i][1] : n3m_our_marks($part) as $w) {
			$used[implode(' ', $w)] = true;
		}
	}
	foreach ($parts as $i => $part) {
		[, $want, $decided] = $source[$i];
		if ($decided) {
			[$parts[$i]] = n3m_put_marks($part, $want);
			foreach ($want as $w) {
				$used[implode(' ', $w)] = true;
			}
			continue;
		}
		$have = n3m_our_marks($part);
		if ($have !== []) {
			foreach ($have as $w) {
				$ours[] = implode(' ', $w);
				$used[implode(' ', $w)] = true;
			}
			continue;
		}
		foreach ($answered as $aw) {
			$key = implode(' ', $aw);
			if (isset($used[$key])) {
				continue;
			}
			$isCurrent = false;
			foreach ($current as $c) {
				$isCurrent = $isCurrent || n3m_within($aw, $c);
			}
			if ($isCurrent) {
				continue;
			}
			[$tried, $missing] = n3m_put_marks($parts[$i], [$aw], N3M_PHRASED[$key] ?? []);
			// (never two marks side by side, as in no line TibiaWiki records: "the {nightmare} knight outfit")
			if ($missing === [] && $tried !== $parts[$i] && preg_match_all('/\}\s+\{/u', $tried) === preg_match_all('/\}\s+\{/u', $parts[$i])) {
				$parts[$i] = $tried;
				$used[$key] = true;
				$ours[] = $key;
			}
		}
	}
	return implode("\n", $parts);
}

/**
 * n3m_mark_text over every text of an NPC entry or template, in place; its "ours" list grows with the words used.
 * Which words of ours a text can take: the NPC's (n3m_answered_words) after a line that keeps the talk going; none after a
 * line that ends it (the farewells, "busy", "any", a dialogue answer that closes), as a click on a word then reaches
 * an NPC that no longer listens; after a dialogue question, only the words that answer it (its state's). The entry's
 * own test lines that expect a text word for word get the text's new marks. Returns the problems (a test line whose
 * text has two markings, a test's Lua that holds a text that changed): for a person to settle.
 */
function n3m_mark_entry(array &$entry, array $titles, string $repo, array $pages): array
{
	$before = $entry;
	$sets = n3m_line_sets($titles, $pages);
	$answered = n3m_answered_words($entry, $repo);
	$ours = $entry['ours'] ?? [];
	foreach (['greet', 'farewell', 'walkaway', 'busy', 'any', 'default'] as $k) {
		if (isset($entry[$k]) && is_string($entry[$k])) {
			$entry[$k] = n3m_mark_text($entry[$k], $sets, in_array($k, ['greet', 'default'], true) ? $answered : [], $ours);
		}
	}
	// (the words of the keyword the player said: an answer to a question keeps its question's words too)
	$walk = function (array &$list, array $above) use (&$walk, $sets, $answered, &$ours): void {
		foreach ($list as &$k) {
			$current = $above;
			foreach ($k['words'] ?? [] as $w) {
				$current[] = n3m_words($w);
			}
			if (isset($k['text']) && is_string($k['text'])) {
				$k['text'] = n3m_mark_text($k['text'], $sets, $answered, $ours, $current);
			}
			if (!empty($k['children'])) {
				$walk($k['children'], $current);
			}
		}
		unset($k);
	};
	foreach (['keywords', 'extraKeywords'] as $list) {
		if (!empty($entry[$list])) {
			$walk($entry[$list], []);
		}
	}
	foreach ($entry['farewellWords'] ?? [] as $i => $fw) {
		if (isset($fw['text']) && is_string($fw['text'])) {
			$entry['farewellWords'][$i]['text'] = n3m_mark_text($fw['text'], $sets, [], $ours);
		}
	}
	if (isset($entry['dialogue']) && is_array($entry['dialogue'])) {
		$d = &$entry['dialogue'];
		$wordsOf = function (array $items): array {
			$out = [];
			foreach ($items as $item) {
				foreach ($item['words'] ?? [] as $w) {
					$ws = n3m_words($w);
					if ($ws !== [] && !in_array(implode(' ', $ws), N3M_NOT_OURS, true)) {
						$out[implode(' ', $ws)] = $ws;
					}
				}
			}
			return array_values($out);
		};
		// the words a line of the dialogue leads to: its next question's answers, none when it closes the talk, else the
		// NPC's (the questions are over)
		$after = function (?string $next, bool $close) use ($d, $answered, $wordsOf): array {
			if ($close) {
				return [];
			}
			return $next !== null && isset($d['states'][$next]) ? $wordsOf($d['states'][$next]['answers'] ?? []) : $answered;
		};
		$cur = fn(array $item): array => array_map('n3m_words', $item['words'] ?? []);
		foreach ($d['greet'] ?? [] as $case => $g) {
			$words = $after($d['start'][$case === 'none' ? 'none' : 'all'] ?? null, false);
			if (is_string($g)) {
				$d['greet'][$case] = n3m_mark_text($g, $sets, $words, $ours);
			} elseif (is_array($g)) {
				foreach ($g as $gi => $gt) {
					if (is_string($gt)) {
						$d['greet'][$case][$gi] = n3m_mark_text($gt, $sets, $words, $ours);
					}
				}
			}
		}
		foreach ($d['entries'] ?? [] as $i => $e) {
			if (isset($e['text']) && is_string($e['text'])) {
				$d['entries'][$i]['text'] = n3m_mark_text($e['text'], $sets, $after($e['next'] ?? null, !empty($e['close'])), $ours, $cur($e));
			}
		}
		foreach ($d['states'] ?? [] as $s => $st) {
			foreach ($st['answers'] ?? [] as $j => $a) {
				if (isset($a['text']) && is_string($a['text'])) {
					$d['states'][$s]['answers'][$j]['text'] = n3m_mark_text($a['text'], $sets, $after($a['next'] ?? null, !empty($a['close'])), $ours, $cur($a));
				}
				if (isset($a['without']) && is_string($a['without'])) {
					$d['states'][$s]['answers'][$j]['without'] = n3m_mark_text($a['without'], $sets, $after($a['withoutNext'] ?? null, !empty($a['close'])), $ours, $cur($a));
				}
			}
			if (isset($st['any']['text']) && is_string($st['any']['text'])) {
				$d['states'][$s]['any']['text'] = n3m_mark_text($st['any']['text'], $sets, $after($st['any']['next'] ?? null, !empty($st['any']['close'])), $ours);
			}
		}
		unset($d);
	}
	if ($ours !== []) {
		$ours = array_values(array_unique($ours));
		sort($ours);
		// (right after the name, where a reader of the spec looks: a build script's JSON reads like a hand-written one)
		unset($entry['ours']);
		$ordered = isset($entry['name']) ? [] : ['ours' => $ours];
		foreach ($entry as $k => $v) {
			$ordered[$k] = $v;
			if ($k === 'name') {
				$ordered['ours'] = $ours;
			}
		}
		$entry = $ordered;
	}
	return n3m_mark_tests($entry, $before);
}

/**
 * The entry's own test lines after its texts got marks: an answer the test expects word for word that is one of the
 * texts as it was takes that text's new form, and so does a Lua check's string that is such a text as the test hears
 * it (n3-apply.php heard(): the parts joined with spaces, the player "Bot Tester 1"). A text the entry has twice with
 * two markings (two keywords' answers) is told apart by the test line's word. What is left (still two ways, or a Lua
 * check holding a changed text any other way) is returned as a problem.
 */
function n3m_mark_tests(array &$entry, array $before): array
{
	$problems = [];
	$old = n3m_text_paths($before);
	$new = n3m_text_paths($entry);
	$forms = []; // text as it was => [new form => the words that ask for it]
	foreach ($old as $i => [$path, $text]) {
		$asked = [];
		$at = $before;
		foreach (array_slice($path, 0, -1) as $p) {
			$at = $at[$p] ?? [];
		}
		foreach (is_array($at) ? ($at['words'] ?? []) : [] as $w) {
			$asked[] = implode(' ', n3m_words($w));
		}
		$forms[$text][$new[$i][1]] = array_merge($forms[$text][$new[$i][1]] ?? [], $asked);
	}
	$choose = function (string $text, int $line) use ($forms, $before): ?string {
		$choices = $forms[$text];
		if (count($choices) > 1) {
			$say = implode(' ', n3m_words((string)($before['test'][$line][0] ?? '')));
			$choices = array_filter($choices, fn($asked) => in_array($say, $asked, true));
		}
		return count($choices) === 1 ? (string)array_key_first($choices) : null;
	};
	$heard = fn(string $s): string => str_replace('|PLAYERNAME|', 'Bot Tester 1', implode(' ', explode("\n", $s)));
	$luaString = fn(string $s): string => '"' . str_replace(["\\", '"', "\n"], ["\\\\", '\\"', '\\n'], $s) . '"';
	foreach (n3m_test_paths($before) as [$path, $was]) {
		$ref = &$entry;
		foreach ($path as $p) {
			$ref = &$ref[$p];
		}
		if (end($path) !== 'lua') {
			if (isset($forms[$was])) {
				$form = $choose($was, $path[1]);
				if ($form === null) {
					$problems[] = 'test line ' . ($path[1] + 1) . ': "' . mb_substr($was, 0, 60) . '..." is marked two ways in the NPC\'s texts: write its marks by hand';
				} else {
					$ref = $form;
				}
			}
			unset($ref);
			continue;
		}
		$code = $was;
		foreach ($forms as $text => $choices) {
			$text = (string)$text;
			$literal = $luaString($heard($text));
			if (array_keys($choices) === [$text] || (!str_contains($code, $heard($text)) && !str_contains($code, $text))) {
				continue; // unchanged, or not in this check
			}
			$form = $choose($text, $path[1]);
			if ($form === null || substr_count($code, $literal) !== 1) {
				$problems[] = 'test line ' . ($path[1] + 1) . ': its Lua holds "' . mb_substr($text, 0, 60) . '...", which now has marks: change it by hand';
				continue;
			}
			$code = str_replace($literal, $luaString($heard($form)), $code);
		}
		$ref = $code;
		unset($ref);
	}
	return $problems;
}

/**
 * Where each value of a JSON text is: path (keys and indexes joined by "\x1f") => [first byte, byte after it]; a
 * string's span holds its quotes. The specs keep their own layout (hand-written, PHP's or PowerShell's), so
 * n3-marks.php edits them by these spans, never by search and replace. Throws on a text that is not JSON.
 */
function n3m_json_spans(string $s): array
{
	$spans = [];
	$n = strlen($s);
	$i = str_starts_with($s, "\xEF\xBB\xBF") ? 3 : 0;
	$ws = function () use ($s, $n, &$i): void {
		while ($i < $n && strpos(" \t\r\n", $s[$i]) !== false) {
			$i++;
		}
	};
	$fail = function (string $what) use (&$i): never {
		throw new RuntimeException("not JSON at byte $i: $what");
	};
	$str = function () use ($s, $n, &$i, $fail): void {
		$i++;
		while ($i < $n) {
			if ($s[$i] === '\\') {
				$i += 2;
			} elseif ($s[$i] === '"') {
				$i++;
				return;
			} else {
				$i++;
			}
		}
		$fail('a string runs to the end');
	};
	$value = function (array $path) use (&$value, $s, $n, &$i, $ws, $str, $fail, &$spans): void {
		$ws();
		$start = $i;
		$c = $s[$i] ?? '';
		if ($c === '{' || $c === '[') {
			$close = $c === '{' ? '}' : ']';
			$i++;
			$ws();
			$index = 0;
			if (($s[$i] ?? '') === $close) {
				$i++;
			} else {
				while (true) {
					$ws();
					if ($c === '{') {
						if (($s[$i] ?? '') !== '"') {
							$fail('a key expected');
						}
						$ks = $i;
						$str();
						$key = json_decode(substr($s, $ks, $i - $ks));
						$ws();
						if (($s[$i] ?? '') !== ':') {
							$fail('":" expected');
						}
						$i++;
						$value(array_merge($path, [(string)$key]));
					} else {
						$value(array_merge($path, [(string)$index++]));
					}
					$ws();
					$next = $s[$i] ?? '';
					$i++;
					if ($next === ',') {
						continue;
					}
					if ($next === $close) {
						break;
					}
					$fail("\",\" or \"$close\" expected");
				}
			}
		} elseif ($c === '"') {
			$str();
		} else {
			while ($i < $n && strpos(",]} \t\r\n", $s[$i]) === false) {
				$i++;
			}
			if ($i === $start) {
				$fail('a value expected');
			}
		}
		$spans[implode("\x1f", $path)] = [$start, $i];
	};
	$value([]);
	return $spans;
}

/**
 * A JSON string as a file writes it (`$raw`, quotes included, decoding to `$old`) with the braces `$new` adds to `$old`
 * placed in it: the file's own escapes stay (PowerShell writes ' as '). Null when `$new` is not `$old` plus
 * braces, or the result does not decode to `$new`.
 */
function n3m_raw_with_braces(string $raw, string $old, string $new): ?string
{
	$body = substr($raw, 1, -1);
	$tokens = [];
	$len = strlen($body);
	for ($j = 0; $j < $len;) {
		if ($body[$j] === '\\') {
			$size = ($body[$j + 1] ?? '') !== 'u' ? 2 : (preg_match('/^\\\\u[dD][89abAB][0-9a-fA-F]{2}\\\\u/', substr($body, $j, 8)) ? 12 : 6);
		} else {
			$b = ord($body[$j]);
			$size = $b < 0x80 ? 1 : ($b < 0xE0 ? 2 : ($b < 0xF0 ? 3 : 4));
		}
		$tokens[] = substr($body, $j, $size);
		$j += $size;
	}
	$oldChars = mb_str_split($old);
	if (count($oldChars) !== count($tokens)) {
		return null;
	}
	$out = '';
	$k = 0;
	foreach (mb_str_split($new) as $ch) {
		if ($k < count($oldChars) && $ch === $oldChars[$k]) {
			$out .= $tokens[$k++];
		} elseif ($ch === '{' || $ch === '}') {
			$out .= $ch;
		} else {
			return null;
		}
	}
	if ($k !== count($oldChars)) {
		return null;
	}
	return json_decode('"' . $out . '"') === $new ? '"' . $out . '"' : null;
}

/**
 * The string literals of a Lua source, outside its comments and long strings ([[...]]): [ [first byte, byte after it
 * (quotes included), the text], ... ]. A literal with an escape other than \n \t \r \\ \" \' and \ddd is left out (none
 * of our NPC lines has one).
 */
function n3m_lua_strings(string $src): array
{
	$out = [];
	$n = strlen($src);
	$map = ['n' => "\n", 't' => "\t", 'r' => "\r", '\\' => '\\', '"' => '"', "'" => "'"];
	for ($i = 0; $i < $n;) {
		$c = $src[$i];
		if ($c === '-' && ($src[$i + 1] ?? '') === '-') {
			if (preg_match('/\G--\[(=*)\[/', $src, $m, 0, $i)) {
				$end = strpos($src, ']' . $m[1] . ']', $i + strlen($m[0]));
				$i = $end === false ? $n : $end + strlen($m[1]) + 2;
			} else {
				$end = strpos($src, "\n", $i);
				$i = $end === false ? $n : $end + 1;
			}
			continue;
		}
		if ($c === '[' && preg_match('/\G\[(=*)\[/', $src, $m, 0, $i)) {
			$end = strpos($src, ']' . $m[1] . ']', $i + strlen($m[0]));
			$i = $end === false ? $n : $end + strlen($m[1]) + 2;
			continue;
		}
		if ($c !== '"' && $c !== "'") {
			$i++;
			continue;
		}
		$start = $i++;
		$text = '';
		$ok = true;
		while ($i < $n && $src[$i] !== $c && $src[$i] !== "\n") {
			if ($src[$i] !== '\\') {
				$text .= $src[$i++];
				continue;
			}
			$e = $src[$i + 1] ?? '';
			if (isset($map[$e])) {
				$text .= $map[$e];
				$i += 2;
			} elseif (preg_match('/\G\\\\(\d{1,3})/', $src, $d, 0, $i)) {
				$text .= chr((int)$d[1] & 0xFF);
				$i += strlen($d[0]);
			} else {
				$ok = false;
				$i += 2;
			}
		}
		if (($src[$i] ?? '') === $c) {
			$i++;
			if ($ok) {
				$out[] = [$start, $i, $text];
			}
		}
	}
	return $out;
}

/** n3m_raw_with_braces for a Lua literal ("..." or '...', its own escapes kept). */
function n3m_lua_raw_with_braces(string $raw, string $old, string $new): ?string
{
	$q = $raw[0];
	$body = substr($raw, 1, -1);
	$tokens = [];
	$len = strlen($body);
	for ($j = 0; $j < $len;) {
		if ($body[$j] === '\\') {
			$size = preg_match('/\G\\\\\d{1,3}/', $body, $d, 0, $j) ? strlen($d[0]) : 2;
		} else {
			$b = ord($body[$j]);
			$size = $b < 0x80 ? 1 : ($b < 0xE0 ? 2 : ($b < 0xF0 ? 3 : 4));
		}
		$tokens[] = substr($body, $j, $size);
		$j += $size;
	}
	$oldChars = mb_str_split($old);
	if (count($oldChars) !== count($tokens)) {
		return null;
	}
	$out = '';
	$k = 0;
	foreach (mb_str_split($new) as $ch) {
		if ($k < count($oldChars) && $ch === $oldChars[$k]) {
			$out .= $tokens[$k++];
		} elseif ($ch === '{' || $ch === '}') {
			$out .= $ch;
		} else {
			return null;
		}
	}
	if ($k !== count($oldChars)) {
		return null;
	}
	$result = $q . $out . $q;
	$back = n3m_lua_strings($result);
	return count($back) === 1 && $back[0][2] === $new ? $result : null;
}

/**
 * The NPC lines of every kept page that TibiaWiki records with marks, of at least 4 words, by their words: words =>
 * the marks of every page that has the line (n3m_mark_lua looks a Lua line up here: no NPC to tell the page by, and a
 * whole line that long is the line).
 */
function n3m_marked_index(array $pages): array
{
	$index = [];
	foreach ($pages as $page) {
		foreach (n3m_npc_lines($page) as $l) {
			if ($l['marks'] === [] || count($l['words']) < 4) {
				continue;
			}
			$k = implode(' ', $l['words']);
			foreach ($l['marks'] as $mk) {
				if (!in_array($mk, $index[$k] ?? [], true)) {
					$index[$k][] = $mk;
				}
			}
		}
	}
	return $index;
}

/** A text with CipSoft's marks in each part TibiaWiki records with marks (`$index`: n3m_marked_index). */
function n3m_mark_by_index(string $text, array $index): string
{
	$parts = explode("\n", $text);
	foreach ($parts as $i => $part) {
		$want = $index[implode(' ', n3m_words($part))] ?? null;
		if ($want !== null) {
			[$parts[$i]] = n3m_put_marks($part, $want);
		}
	}
	return implode("\n", $parts);
}

/**
 * CipSoft's marks in a Lua file's NPC lines: each string literal (each line of it) whose words are a line TibiaWiki
 * records with marks (`$index`: n3m_marked_index). Returns [the new source, [ [the text, its new form], ... ] for each
 * literal that changes, and the parts still missing a mark (they hold the line's words, not its marks' spelling: by
 * hand)].
 */
function n3m_mark_lua(string $src, array $index): array
{
	$changes = [];
	$missing = [];
	$edits = [];
	// an NPC file's N3 block is n3-apply.php's, made from its spec (which carries the same marks): left as it is
	$skip = preg_match('/-- N3 BEGIN.*?-- N3 END/s', $src, $n3, PREG_OFFSET_CAPTURE) ? [$n3[0][1], $n3[0][1] + strlen($n3[0][0])] : [-1, -1];
	foreach (n3m_lua_strings($src) as [$from, $to, $text]) {
		if ($from >= $skip[0] && $from < $skip[1]) {
			continue;
		}
		$parts = explode("\n", $text);
		foreach ($parts as $i => $part) {
			$want = $index[implode(' ', n3m_words($part))] ?? null;
			if ($want === null) {
				continue;
			}
			[$parts[$i], $miss] = n3m_put_marks($part, $want);
			foreach ($miss as $mk) {
				// (the line marks a piece of that run already, as OTServBR wrote it: "the barbarian {test}")
				$covered = false;
				foreach (n3m_our_marks($part) as $have) {
					$covered = $covered || n3m_within($have, n3m_words($mk)) || n3m_within(n3m_words($mk), $have);
				}
				if (!$covered) {
					$missing[] = "{" . $mk . "} in \"" . mb_substr($part, 0, 70) . '"';
				}
			}
		}
		$newText = implode("\n", $parts);
		if ($newText === $text) {
			continue;
		}
		$raw = n3m_lua_raw_with_braces(substr($src, $from, $to - $from), $text, $newText);
		if ($raw === null) {
			$missing[] = 'a literal the tool cannot rewrite: "' . mb_substr($text, 0, 70) . '"';
			continue;
		}
		$edits[] = [$from, $to, $raw];
		$changes[] = [$text, $newText];
	}
	foreach (array_reverse($edits) as [$from, $to, $raw]) {
		$src = substr_replace($src, $raw, $from, $to - $from);
	}
	return [$src, $changes, $missing];
}

/**
 * The edit that sets an entry's "ours" list in its file: [first byte, byte after it, new bytes], or null when there is
 * no place for it. An entry with a list gets the list replaced; else the list goes on its own line after the entry's
 * "name" (a template: before its first key), indented as that line.
 */
function n3m_ours_edit(string $raw, array $spans, array $base, array $list): ?array
{
	$json = json_encode($list, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
	$key = implode("\x1f", $base);
	if (isset($spans["$key\x1fours"])) {
		return [$spans["$key\x1fours"][0], $spans["$key\x1fours"][1], $json];
	}
	if (!isset($spans[$key]) || ($raw[$spans[$key][0]] ?? '') !== '{') {
		return null;
	}
	$nl = str_contains($raw, "\r\n") ? "\r\n" : "\n";
	$indentAt = function (int $at) use ($raw): string {
		$lineStart = strrpos(substr($raw, 0, $at), "\n");
		$lineStart = $lineStart === false ? 0 : $lineStart + 1;
		return substr($raw, $lineStart, strspn($raw, " \t", $lineStart));
	};
	if (isset($spans["$key\x1fname"])) {
		$end = $spans["$key\x1fname"][1];
		$keyAt = strrpos(substr($raw, 0, $spans["$key\x1fname"][0]), '"name"');
		$indent = $indentAt((int)$keyAt);
		$p = $end + strspn($raw, " \t", $end);
		if (($raw[$p] ?? '') === ',') {
			$q = $p + 1 + strspn($raw, " \t", $p + 1);
			if (substr($raw, $q, strlen($nl)) === $nl) {
				return [$q + strlen($nl), $q + strlen($nl), $indent . '"ours": ' . $json . ',' . $nl];
			}
			return [$p + 1, $p + 1, ' "ours": ' . $json . ','];
		}
		return [$end, $end, ',' . $nl . $indent . '"ours": ' . $json];
	}
	$first = $spans[$key][0] + 1;
	$first += strspn($raw, " \t\r\n", $first);
	if (($raw[$first] ?? '') !== '"') {
		return null;
	}
	$lineStart = strrpos(substr($raw, 0, $first), "\n");
	if ($lineStart === false || $lineStart < $spans[$key][0]) {
		return [$first, $first, '"ours": ' . $json . ', '];
	}
	return [$lineStart + 1, $lineStart + 1, $indentAt($first) . '"ours": ' . $json . ',' . $nl];
}

/**
 * Every NPC and template of a spec marked: [the spec, its problems]. A build script can call it on the spec it builds,
 * before it writes it; else n3-marks.php apply marks the written spec in place.
 */
function n3m_mark_spec(array $spec, string $repo): array
{
	static $pages = [];
	$pages[$repo] ??= n3m_load($repo);
	$problems = [];
	foreach (n3m_entries($spec) as [, $titles, $who, , $base]) {
		$ref = &$spec;
		foreach ($base as $k) {
			$ref = &$ref[$k];
		}
		foreach (n3m_mark_entry($ref, $titles, $repo, $pages[$repo]) as $p) {
			$problems[] = "$who: $p";
		}
		unset($ref);
	}
	return [$spec, $problems];
}

/** The NPC entries and templates of a spec that speak: [entry, its pages, its name, kind, its path in the spec]. */
function n3m_entries(array $spec): array
{
	$entries = [];
	foreach ($spec['npcs'] ?? [] as $i => $npc) {
		if (!empty($npc['silent']) || !empty($npc['handWritten'])) {
			continue;
		}
		$entries[] = [$npc, n3m_pages_of($npc), $npc['name'], 'npc', ['npcs', (string)$i]];
	}
	foreach ($spec['templates'] ?? [] as $tname => $tpl) {
		$titles = [];
		foreach ($spec['npcs'] ?? [] as $npc) {
			if (($npc['template'] ?? null) === $tname) {
				$titles = array_merge($titles, n3m_pages_of($npc));
			}
		}
		$entries[] = [$tpl, $titles, (string)$tname, 'template', ['templates', (string)$tname]];
	}
	return $entries;
}

/**
 * What is wrong with a spec's highlights (D108), as lines; empty when it is right. A part TibiaWiki records with marks
 * carries those marks and no other; any other part's marks are in its NPC's "ours"; nothing is left that the rules
 * mark (n3m_mark_spec changes nothing); every page an NPC's lines come from has been looked up (n3-marks.php fetch:
 * kept, or recorded as missing in SOURCES.tsv). tools/npc-audit/n3-apply.php writes no NPC file for a spec with a
 * problem.
 */
function n3m_check_spec(array $spec, string $repo, string $name = 'spec'): array
{
	static $pages = [];
	$pages[$repo] ??= n3m_load($repo);
	$index = n3m_read_index($repo);
	$out = [];
	foreach (n3m_entries($spec) as [$entry, $titles, $who, $kind]) {
		if ($kind === 'npc') {
			foreach ($titles as $t) {
				if (!isset($index[$t]) && !isset($index[n3m_variant($t)])) {
					$out[] = "NOT LOOKED UP  $name $who: TibiaWiki's \"$t\" (tools\\php\\php.exe tools\\npc-audit\\n3-marks.php fetch <repo> <spec>)";
				}
			}
		}
		$sets = n3m_line_sets($titles, $pages[$repo]);
		$ours = array_map('n3m_words', $entry['ours'] ?? []);
		foreach (n3m_text_paths($entry) as [, $text, $where]) {
			foreach (explode("\n", $text) as $part) {
				[, $want, $decided] = $sets !== [] ? n3m_source_of($part, $sets) : [null, [], false];
				$have = n3m_our_marks($part);
				foreach ($decided ? $want : [] as $mk) {
					if (!in_array($mk, $have, true)) {
						$out[] = "MISSING  $name $who $where: {" . implode(' ', $mk) . "} (TibiaWiki marks it in this line)";
					}
				}
				foreach ($have as $mk) {
					if ($decided ? !in_array($mk, $want, true) : !in_array($mk, $ours, true)) {
						$out[] = "UNLISTED  $name $who $where: {" . implode(' ', $mk) . '} is ' . ($decided ? "not TibiaWiki's for this line" : "not in the NPC's \"ours\"");
					}
				}
			}
		}
	}
	// and nothing left to mark: n3-marks.php apply would change nothing (a build script's new spec has no marks yet)
	[$marked] = n3m_mark_spec($spec, $repo);
	foreach (n3m_entries($spec) as [$entry, , $who, , $base]) {
		$after = $marked;
		foreach ($base as $k) {
			$after = $after[$k];
		}
		$newTexts = n3m_text_paths($after);
		foreach (n3m_text_paths($entry) as $i => [, $text, $where]) {
			if ($newTexts[$i][1] !== $text) {
				$out[] = "UNMARKED  $name $who $where: n3-marks.php apply marks it (\"" . mb_substr(str_replace("\n", ' / ', $newTexts[$i][1]), 0, 90) . '")';
			}
		}
		$newTests = n3m_test_paths($after);
		foreach (n3m_test_paths($entry) as $i => [$path, $text]) {
			if ($newTests[$i][1] !== $text) {
				$out[] = "UNMARKED  $name $who test line " . ($path[1] + 1) . ': its answer does not have its text\'s marks (n3-marks.php apply)';
			}
		}
	}
	return $out;
}