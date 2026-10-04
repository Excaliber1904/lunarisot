<?php
// Shared helpers: cached TibiaWiki API access.
define('WORK', __DIR__);
define('CACHE', WORK . '/cache');
if (!is_dir(CACHE)) mkdir(CACHE, 0777, true);

function api_get(array $params) {
    $params['format'] = 'json';
    ksort($params);
    $qs = http_build_query($params);
    $key = CACHE . '/' . sha1($qs) . '.json';
    if (is_file($key)) return json_decode(file_get_contents($key), true);
    $url = 'https://tibia.fandom.com/api.php?' . $qs;
    for ($try = 0; $try < 4; $try++) {
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_USERAGENT => 'LunarisOT-quest-research/1.0 (svega)',
            CURLOPT_TIMEOUT => 60,
            CURLOPT_SSL_VERIFYPEER => false,
            CURLOPT_ENCODING => '',
        ]);
        $body = curl_exec($ch);
        $code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);
        usleep(1000000);
        if ($body !== false && $code == 200) {
            $j = json_decode($body, true);
            if ($j !== null) {
                file_put_contents($key, $body);
                file_put_contents(CACHE . '/index.log', sha1($qs) . "\t" . $qs . "\n", FILE_APPEND);
                return $j;
            }
        }
        fwrite(STDERR, "retry $try code=$code\n");
        sleep(3);
    }
    throw new Exception("failed: $url");
}

function category_members($cat, $type = 'page|subcat') {
    $out = [];
    $cont = null;
    do {
        $p = ['action' => 'query', 'list' => 'categorymembers', 'cmtitle' => $cat, 'cmlimit' => 500, 'cmtype' => $type, 'cmprop' => 'title|type|ns'];
        if ($cont) $p['cmcontinue'] = $cont;
        $j = api_get($p);
        foreach ($j['query']['categorymembers'] as $m) $out[] = $m;
        $cont = $j['continue']['cmcontinue'] ?? null;
    } while ($cont);
    return $out;
}

// Fetch wikitext for many titles; returns [title => content], plus redirects map.
function page_texts(array $titles, &$redirects = null, &$missing = null) {
    $out = [];
    $redirects = $redirects ?? [];
    $missing = $missing ?? [];
    foreach (array_chunk(array_values(array_unique($titles)), 50) as $chunk) {
        $j = api_get(['action' => 'query', 'prop' => 'revisions', 'rvprop' => 'content', 'rvslots' => 'main', 'formatversion' => 2, 'redirects' => 1, 'titles' => implode('|', $chunk)]);
        foreach ($j['query']['redirects'] ?? [] as $r) $redirects[$r['from']] = $r['to'];
        foreach ($j['query']['normalized'] ?? [] as $r) $redirects[$r['from']] = $r['to'];
        foreach ($j['query']['pages'] ?? [] as $pg) {
            if (!empty($pg['missing'])) { $missing[] = $pg['title']; continue; }
            $out[$pg['title']] = $pg['revisions'][0]['slots']['main']['content'] ?? '';
        }
    }
    return $out;
}

// Extract a template's top-level parameters from wikitext.
function parse_template($text, $tplRegex) {
    if (!preg_match('/\{\{\s*' . $tplRegex . '\s*\|?/i', $text, $m, PREG_OFFSET_CAPTURE)) return null;
    $start = $m[0][1];
    $i = $start + 2; $depth = 1; $len = strlen($text);
    $body = '';
    // find matching closing braces, track {{ }} and [[ ]]
    $sq = 0;
    $j = $start + 2;
    while ($j < $len && $depth > 0) {
        $two = substr($text, $j, 2);
        if ($two === '{{') { $depth++; $j += 2; continue; }
        if ($two === '}}') { $depth--; $j += 2; continue; }
        $j++;
    }
    $inner = substr($text, $start + 2, $j - $start - 4);
    // split on top-level |
    $parts = []; $cur = ''; $d1 = 0; $d2 = 0; $L = strlen($inner);
    for ($k = 0; $k < $L; $k++) {
        $two = substr($inner, $k, 2);
        if ($two === '{{') { $d1++; $cur .= $two; $k++; continue; }
        if ($two === '}}') { $d1--; $cur .= $two; $k++; continue; }
        if ($two === '[[') { $d2++; $cur .= $two; $k++; continue; }
        if ($two === ']]') { $d2--; $cur .= $two; $k++; continue; }
        $c = $inner[$k];
        if ($c === '|' && $d1 == 0 && $d2 == 0) { $parts[] = $cur; $cur = ''; continue; }
        $cur .= $c;
    }
    $parts[] = $cur;
    array_shift($parts); // template name
    $params = [];
    $n = 1;
    foreach ($parts as $p) {
        if (preg_match('/^\s*([^=\{\}\[\]]+?)\s*=(.*)$/s', $p, $mm)) $params[strtolower(trim($mm[1]))] = trim($mm[2]);
        else $params[(string)$n++] = trim($p);
    }
    return $params;
}

// Rough wikitext -> plain text.
function plain($s) {
    if ($s === null) return '';
    $s = preg_replace('/<!--.*?-->/s', '', $s);
    $s = preg_replace('/<ref[^>]*>.*?<\/ref>/s', '', $s);
    $s = preg_replace('/<br\s*\/?>/i', '; ', $s);
    $s = preg_replace('/<[^>]+>/', '', $s);
    // templates like {{Mini|..}} or {{Achievement|X}} -> keep last arg roughly
    for ($i = 0; $i < 5; $i++) {
        $s = preg_replace_callback('/\{\{([^{}]*)\}\}/', function ($m) {
            $parts = explode('|', $m[1]);
            $name = strtolower(trim($parts[0]));
            if (count($parts) == 1) return '';
            $args = array_slice($parts, 1);
            $args = array_values(array_filter($args, fn($a) => strpos($a, '=') === false));
            if (!$args) return '';
            if (in_array($name, ['achievement', 'outfit', 'mount', 'link'])) return $args[0];
            return implode(' ', $args);
        }, $s);
    }
    $s = preg_replace('/\[\[(?:[^|\]]*\|)?([^\]]*)\]\]/', '$1', $s);
    $s = preg_replace('/\[https?:\S+\s([^\]]*)\]/', '$1', $s);
    $s = str_replace(["'''", "''"], '', $s);
    $s = html_entity_decode($s, ENT_QUOTES | ENT_HTML5, 'UTF-8');
    $s = preg_replace('/\s+/', ' ', $s);
    return trim($s);
}

function links_in($s) {
    preg_match_all('/\[\[([^|\]#]+)(?:#[^|\]]*)?(?:\|[^\]]*)?\]\]/', $s ?? '', $m);
    return array_values(array_unique(array_map('trim', $m[1])));
}
