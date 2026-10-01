<?php
// N3: turns NPC transcripts into a draft for deploy/n3/<city>.json (to review by hand before tools/npc-audit/n3-apply.php:
// quest steps go to N4, answers that depend on a quest's state come out, odd player names in the logs are fixed).
//   tools\php\php.exe tools\npc-audit\n3-draft.php <audit dir> "<Name>" ["<Name>" ...] > draft.json
// Reads the caches of npc-dialogue-classify.php: CipSoft's transcript when there is one, else TibiaWiki's. A
// "Player: a / b" line gives the keywords a and b; the NPC's lines up to the next "Player:" line are its messages (one
// message per line); "Player" in an answer becomes |PLAYERNAME|, a clock time |TIME|; "hi"/"hello" gives the greeting,
// "bye"/"farewell" the farewell. Keywords asked twice keep the first answer and the later ones are listed in "review".
declare(strict_types=1);

$dir = rtrim($argv[1] ?? '', '\\/');
$names = array_slice($argv, 2);
$wiki = json_decode((string)file_get_contents("$dir/n3-cache/wiki.json"), true);
$cip = json_decode((string)file_get_contents("$dir/n3-cache/s2ward-texts.json"), true);
$rows = json_decode((string)file_get_contents("$dir/n3-classify-start.json"), true);

function clean(string $s): string
{
	$s = preg_replace('/\[\[(?:[^|\]]*\|)?([^\]]*)\]\]/', '$1', $s); // wiki links
	$s = preg_replace("/'{2,3}/", '', $s);
	$s = preg_replace('/<br\s*\/?>/i', '', $s);
	return trim(preg_replace('/\s+/', ' ', $s));
}

$out = [];
foreach ($names as $name) {
	$row = null;
	foreach ($rows as $r) {
		if ($r['name'] === $name) {
			$row = $r;
		}
	}
	$text = null;
	$source = '';
	foreach ($row['cipsoft'] ?? [] as $p) {
		if (trim((string)$cip[$p]) === '') {
			continue; // an empty CipSoft file: TibiaWiki's transcript instead
		}
		$text = (string)$cip[$p];
		$source = 'CipSoft transcript (github.com/s2ward/tibia, ' . $p . ')';
	}
	if ($text === null) {
		$page = $row['page'] ?? $name;
		$text = $wiki["$page/Transcripts"] ?? '';
		$source = 'TibiaWiki (' . $page . '/Transcripts)';
	}
	$entries = []; // [words[], messages[]]
	$current = null;
	foreach (preg_split('/\R/', $text) as $line) {
		$line = trim($line);
		if (preg_match("/^(?:'{2,3})?(?:Player|You)(?:'{2,3})?\s*:\s*(.+)$/i", $line, $m)) {
			if ($current) {
				$entries[] = $current;
			}
			$words = array_values(array_filter(array_map(fn($w) => strtolower(trim(clean($w), " .!?\"'()")), preg_split('/\s*(?:\/|,| or )\s*/i', clean($m[1])))));
			$current = [$words, []];
		} elseif ($current && preg_match('/^([^:]{2,60}):\s*(.*)$/', $line, $m) && stripos(clean($m[1]), explode(' ', $name)[0]) !== false) {
			$msg = clean($m[2]);
			if ($msg !== '') {
				$current[1][] = $msg;
			}
		}
		elseif ($current && $line !== '' && !preg_match('/^(\{\{|\}\}|\[\[Category|NPC:|sounds)/i', $line)) {
			// a line that belongs to no one (e.g. a garbled wiki line): say so, never drop it silently
			fwrite(STDERR, "UNPLACED $name: $line\n");
		}
	}
	if ($current) {
		$entries[] = $current;
	}
	$npc = ['name' => $name, 'source' => $source];
	$keywords = [];
	$seen = [];
	$review = [];
	foreach ($entries as [$words, $msgs]) {
		if (!$msgs) {
			continue;
		}
		$answer = implode("\n", $msgs);
		$answer = preg_replace('/\bPlayer\b/', '|PLAYERNAME|', $answer);
		$answer = preg_replace('/\b\d{1,2}:\d{2}( ?(am|pm))?\b/i', '|TIME|', $answer);
		if (array_intersect($words, ['hi', 'hello', 'hail', 'greetings'])) {
			$npc['greet'] ??= $answer;
			continue;
		}
		// "vanish" = the line when the player walks away; "idle" = what it says on its own (sound list); "any"/"(any)" =
		// an answer to anything, decided by hand
		if ($words === ['vanish']) {
			$npc['walkaway'] ??= $answer;
			continue;
		}
		if ($words === ['idle'] || array_intersect($words, ['any', '(any', 'anything'])) {
			$review[] = implode(' / ', $words) . ' => ' . $answer;
			continue;
		}
		if (array_intersect($words, ['bye', 'farewell', 'good bye', 'goodbye'])) {
			$npc['farewell'] ??= $answer;
			continue;
		}
		$fresh = array_values(array_filter($words, fn($w) => !isset($seen[$w])));
		if (!$fresh) {
			$review[] = implode(' / ', $words) . ' => ' . $answer;
			continue;
		}
		foreach ($fresh as $w) {
			$seen[$w] = true;
		}
		$keywords[] = ['words' => $fresh, 'text' => $answer];
	}
	$npc['keywords'] = $keywords;
	if ($review) {
		$npc['review'] = $review;
	}
	$page = $row['page'] ?? $name;
	if (preg_match('/\|\s*sounds\s*=\s*\{\{Sound List\|(.*?)\}\}/', $wiki[$page] ?? '', $m) && trim($m[1]) !== '') {
		$npc['voices'] = array_values(array_filter(array_map('clean', explode('|', $m[1]))));
	}
	$out[] = $npc;
}
echo json_encode($out, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . "\n";
