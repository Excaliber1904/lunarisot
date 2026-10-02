<?php
/**
 * A local stand-in for Discord's webhook API, to test the Discord bridge (website/plugins/lunaris-discord) without a
 * Discord server. TEST TOOL ONLY: the bridge accepts http://127.0.0.1 webhook addresses only with 'mock' => true.
 *   tools\php\php.exe -S 127.0.0.1:8098 deploy\tests\discord-mock\router.php
 * A webhook address here: http://127.0.0.1:8098/api/v10/webhooks/<digits>/<token> (/api/webhooks/... = API v6).
 *
 * Everything received is kept in <DISCORD_MOCK_DIR, default: the temp folder\lunaris-discord-mock>\store.json:
 *   GET  /_mock/store                 the store (requests in order, messages by id)
 *   POST /_mock/reset                 empties it
 *   POST /_mock/delete/<message id>   deletes a message, as a moderator would (no token)
 *
 * The token chooses the answer (the rest of it is free):
 *   (anything else)  like Discord: POST 200 + the saved message with ?wait=true (204 without), PATCH/GET/DELETE of
 *                    the webhook's own messages, 404 code 10008 for a message that is not there (or not its own)
 *   rl1-...          the first call answers 429 (retry_after 1.2 s in the body, Retry-After: 2), then normal
 *   rlslow-...       every call answers 429 with retry_after 30 s
 *   rlglobal-...     the first call answers 429 with "global": true (retry_after 1.5 s), then normal
 *   gone-...         404 code 10015 Unknown Webhook
 *   badtoken-...     401 code 50027 Invalid Webhook Token
 *   noaccess-...     403 code 50001 Missing Access
 *   cloudflare-...   403 with Cloudflare's HTML page (error 1020), no JSON
 *   flaky-...        the first call answers 502 with a web page, then normal
 *   refuse-...       posts answer 400 code 50035 Invalid Form Body
 *   editlimit-...    edits answer 400 code 30046 (too many edits of a message older than an hour)
 *   unknownmsg-...   edits and gets answer 404 code 10008 Unknown Message (as for a deleted message)
 * It checks what Discord checks (docs.discord.com/developers/resources/webhook and /message): a JSON body, content up
 * to 2,000, at most 10 embeds, title 256, description 4,096, 25 fields (256/1,024), footer 2,048, author 256, 6,000
 * for all embeds, a username of 1-80 without "discord" or "clyde", flags (posts: 4, 4096; edits: 4 only), an empty
 * message refused (50006); and it records the API version, the User-Agent and allowed_mentions of every request.
 */

$dir = rtrim(getenv('DISCORD_MOCK_DIR') ?: sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'lunaris-discord-mock', '\\/');
if (!is_dir($dir)) {
	mkdir($dir, 0777, true);
}
$storeFile = $dir . DIRECTORY_SEPARATOR . 'store.json';
$fh = fopen($storeFile, 'c+');
flock($fh, LOCK_EX);
$store = json_decode(stream_get_contents($fh) ?: '', true);
if (!is_array($store)) {
	$store = ['seq' => 0, 'requests' => [], 'messages' => [], 'calls' => []];
}

function save(): void
{
	global $fh, $store;
	ftruncate($fh, 0);
	rewind($fh);
	fwrite($fh, json_encode($store, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
	fflush($fh);
}

/** Answers like Discord (JSON, rate-limit headers), records the request, saves the store and ends. */
function answer(int $status, ?array $json, array $headers = [], ?string $html = null): never
{
	global $store, $request;
	http_response_code($status);
	$headers += ['X-RateLimit-Limit' => '5', 'X-RateLimit-Remaining' => '4', 'X-RateLimit-Reset' => sprintf('%.3f', microtime(true) + 2), 'X-RateLimit-Reset-After' => '2.000', 'X-RateLimit-Bucket' => 'mockbucket' . ($request['webhook'] ?? '0')];
	foreach ($headers as $name => $value) {
		header($name . ': ' . $value);
	}
	if (isset($request)) {
		$request['status'] = $status;
		$request['answer_id'] = $json['id'] ?? null;
		$store['requests'][] = $request;
	}
	save();
	if ($html !== null) {
		header('Content-Type: text/html; charset=UTF-8');
		echo $html;
	} elseif ($json !== null) {
		header('Content-Type: application/json');
		echo json_encode($json, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
	}
	exit;
}

function invalid(array $errors): never
{
	answer(400, ['message' => 'Invalid Form Body', 'code' => 50035, 'errors' => $errors]);
}

/** Discord's own checks of a message body; returns the problems (empty when fine). */
function problems(array $body, bool $edit): array
{
	$errors = [];
	$len = static fn($s): int => mb_strlen((string)$s);
	if (array_key_exists('content', $body) && $body['content'] !== null && $len($body['content']) > 2000) {
		$errors['content'] = 'Must be 2000 or fewer in length.';
	}
	if (!$edit && isset($body['username'])) {
		$name = (string)$body['username'];
		if ($len($name) < 1 || $len($name) > 80 || preg_match('/discord|clyde/i', $name)) {
			$errors['username'] = 'Username cannot contain "discord" or "clyde" and must be 1-80 long.';
		}
	}
	$flags = (int)($body['flags'] ?? 0);
	$allowed = $edit ? 4 : (4 | 4096 | 32768);
	if (($flags & ~$allowed) !== 0) {
		$errors['flags'] = 'Invalid flags for ' . ($edit ? 'an edit' : 'a webhook message') . ': ' . $flags;
	}
	if (isset($body['allowed_mentions'])) {
		$parse = $body['allowed_mentions']['parse'] ?? [];
		if (!is_array($parse) || array_diff($parse, ['users', 'roles', 'everyone'])) {
			$errors['allowed_mentions'] = 'Invalid parse values.';
		}
	}
	$embeds = $body['embeds'] ?? [];
	if ($embeds !== null && !is_array($embeds)) {
		$errors['embeds'] = 'Must be a list.';
		$embeds = [];
	}
	if (count($embeds ?? []) > 10) {
		$errors['embeds'] = 'Must be 10 or fewer in length.';
	}
	$total = 0;
	foreach ($embeds ?? [] as $i => $e) {
		foreach (['title' => 256, 'description' => 4096] as $key => $max) {
			if (isset($e[$key]) && $len($e[$key]) > $max) {
				$errors["embeds.$i.$key"] = "Must be $max or fewer in length.";
			}
			$total += $len($e[$key] ?? '');
		}
		if (isset($e['url']) && !preg_match('#^https?://\S+$#', (string)$e['url'])) {
			$errors["embeds.$i.url"] = 'Not a well formed URL.';
		}
		if (isset($e['color']) && (!is_int($e['color']) || $e['color'] < 0 || $e['color'] > 0xFFFFFF)) {
			$errors["embeds.$i.color"] = 'Invalid color.';
		}
		if (isset($e['timestamp']) && strtotime((string)$e['timestamp']) === false) {
			$errors["embeds.$i.timestamp"] = 'Invalid ISO8601 timestamp.';
		}
		if (isset($e['footer']['text'])) {
			if ($len($e['footer']['text']) > 2048) {
				$errors["embeds.$i.footer.text"] = 'Must be 2048 or fewer in length.';
			}
			$total += $len($e['footer']['text']);
		}
		if (isset($e['author']['name'])) {
			if ($len($e['author']['name']) > 256) {
				$errors["embeds.$i.author.name"] = 'Must be 256 or fewer in length.';
			}
			$total += $len($e['author']['name']);
		}
		$fields = $e['fields'] ?? [];
		if (count($fields) > 25) {
			$errors["embeds.$i.fields"] = 'Must be 25 or fewer in length.';
		}
		foreach ($fields as $j => $f) {
			if (($f['name'] ?? '') === '' || $len($f['name']) > 256) {
				$errors["embeds.$i.fields.$j.name"] = 'Must be between 1 and 256 in length.';
			}
			if (($f['value'] ?? '') === '' || $len($f['value']) > 1024) {
				$errors["embeds.$i.fields.$j.value"] = 'Must be between 1 and 1024 in length.';
			}
			$total += $len($f['name'] ?? '') + $len($f['value'] ?? '');
		}
	}
	if ($total > 6000) {
		$errors['embeds'] = 'Embed size exceeds maximum size of 6000';
	}
	return $errors;
}

function message(array $m): array
{
	return [
		'id' => $m['id'], 'type' => 0, 'content' => $m['content'], 'channel_id' => $m['channel_id'],
		'author' => ['id' => $m['webhook'], 'username' => $m['username'], 'avatar' => null, 'discriminator' => '0000', 'bot' => true],
		'attachments' => [], 'embeds' => $m['embeds'], 'mentions' => [], 'mention_roles' => [], 'pinned' => false,
		'mention_everyone' => false, 'tts' => false, 'timestamp' => $m['timestamp'], 'edited_timestamp' => $m['edited_timestamp'],
		'flags' => $m['flags'], 'components' => [], 'webhook_id' => $m['webhook'],
	];
}

$method = $_SERVER['REQUEST_METHOD'];
$path = (string)parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
parse_str((string)parse_url($_SERVER['REQUEST_URI'], PHP_URL_QUERY), $query);
$raw = (string)file_get_contents('php://input');

// ------------------------------------------------------------------------------------------------------ control
if ($path === '/_mock/store' && $method === 'GET') {
	header('Content-Type: application/json');
	echo json_encode($store, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
	exit;
}
if ($path === '/_mock/reset' && $method === 'POST') {
	$store = ['seq' => 0, 'requests' => [], 'messages' => [], 'calls' => []];
	save();
	header('Content-Type: application/json');
	echo '{"reset":true}';
	exit;
}
if (preg_match('#^/_mock/delete/(\d+)$#', $path, $m) && $method === 'POST') {
	$found = isset($store['messages'][$m[1]]) && !$store['messages'][$m[1]]['deleted'];
	if ($found) {
		$store['messages'][$m[1]]['deleted'] = true;
		save();
	}
	header('Content-Type: application/json');
	echo json_encode(['deleted' => $found]);
	exit;
}

// ------------------------------------------------------------------------------------------------------ webhooks
if (!preg_match('#^/api(?:/(v\d+))?/webhooks/(\d+)/([A-Za-z0-9_-]+)(?:/messages/(\d+))?/?$#', $path, $m)) {
	http_response_code(404);
	header('Content-Type: application/json');
	echo json_encode(['message' => '404: Not Found', 'code' => 0]);
	exit;
}
[, $version, $webhook, $token] = $m;
$messageId = $m[4] ?? '';
$key = $webhook . '/' . $token;
$store['calls'][$key] = ($store['calls'][$key] ?? 0) + 1;
$n = $store['calls'][$key];
$body = $raw !== '' ? json_decode($raw, true) : null;
$request = [
	'n' => count($store['requests']) + 1,
	'time' => microtime(true),
	'method' => $method,
	'version' => $version !== '' ? $version : 'none (v6)',
	'webhook' => $webhook,
	'token' => $token,
	'message' => $messageId !== '' ? $messageId : null,
	'query' => $query,
	'user_agent' => $_SERVER['HTTP_USER_AGENT'] ?? '',
	'content_type' => $_SERVER['CONTENT_TYPE'] ?? ($_SERVER['HTTP_CONTENT_TYPE'] ?? ''),
	'body' => is_array($body) ? $body : null,
	'raw' => is_array($body) ? null : substr($raw, 0, 2000),
];
$prefix = strtolower((string)strstr($token, '-', true));

// the special tokens
if ($prefix === 'rl1' && $n === 1) {
	answer(429, ['message' => 'You are being rate limited.', 'retry_after' => 1.2, 'global' => false], ['Retry-After' => '2', 'X-RateLimit-Remaining' => '0', 'X-RateLimit-Reset-After' => '1.200', 'X-RateLimit-Scope' => 'user']);
}
if ($prefix === 'rlslow') {
	answer(429, ['message' => 'You are being rate limited.', 'retry_after' => 30.0, 'global' => false], ['Retry-After' => '30', 'X-RateLimit-Remaining' => '0', 'X-RateLimit-Reset-After' => '30.000', 'X-RateLimit-Scope' => 'user']);
}
if ($prefix === 'rlglobal' && $n === 1) {
	answer(429, ['message' => 'You are being rate limited.', 'retry_after' => 1.5, 'global' => true], ['Retry-After' => '2', 'X-RateLimit-Global' => 'true', 'X-RateLimit-Scope' => 'global']);
}
if ($prefix === 'gone') {
	answer(404, ['message' => 'Unknown Webhook', 'code' => 10015]);
}
if ($prefix === 'badtoken') {
	answer(401, ['message' => 'Invalid Webhook Token', 'code' => 50027]);
}
if ($prefix === 'noaccess') {
	answer(403, ['message' => 'Missing Access', 'code' => 50001]);
}
if ($prefix === 'cloudflare') {
	answer(403, null, [], '<!DOCTYPE html><html><head><title>Access denied | discord.com used Cloudflare to restrict access</title></head><body><h1>Error 1020</h1><p>Access denied. The owner of this website (discord.com) has banned your IP address.</p><p>Cloudflare Ray ID: 0123456789abcdef</p></body></html>');
}
if ($prefix === 'flaky' && $n === 1) {
	answer(502, null, [], '<html><head><title>502 Bad Gateway</title></head><body><center><h1>502 Bad Gateway</h1></center><hr><center>cloudflare</center></body></html>');
}

if (in_array($method, ['POST', 'PATCH'], true)) {
	if (stripos($request['content_type'], 'application/json') !== 0) {
		answer(400, ['message' => 'Invalid Form Body', 'code' => 50035, 'errors' => ['_' => 'Content-Type must be application/json']]);
	}
	if (!is_array($body)) {
		answer(400, ['message' => 'The request body contains invalid JSON.', 'code' => 50109]);
	}
}

if ($method === 'POST' && $messageId === '') {
	if ($prefix === 'refuse') {
		invalid(['embeds' => 'Refused by the mock (refuse- token).']);
	}
	$problems = problems($body, false);
	if ($problems) {
		invalid($problems);
	}
	if (trim((string)($body['content'] ?? '')) === '' && empty($body['embeds'])) {
		answer(400, ['message' => 'Cannot send an empty message', 'code' => 50006]);
	}
	$store['seq']++;
	$id = (string)((((int)(microtime(true) * 1000) - 1420070400000) << 22) | ($store['seq'] & 0x3FFFFF));
	$embeds = array_map(static fn(array $e): array => ['type' => 'rich'] + $e, $body['embeds'] ?? []);
	$store['messages'][$id] = [
		'id' => $id, 'webhook' => $webhook, 'token' => $token, 'channel_id' => '9' . $webhook, 'username' => (string)($body['username'] ?? 'Mock Webhook'),
		'content' => (string)($body['content'] ?? ''), 'embeds' => $embeds, 'flags' => (int)($body['flags'] ?? 0),
		'timestamp' => gmdate('Y-m-d\TH:i:s.000000+00:00'), 'edited_timestamp' => null, 'deleted' => false, 'edits' => 0,
	];
	if (($query['wait'] ?? '') === 'true') {
		answer(200, message($store['messages'][$id]));
	}
	answer(204, null);
}

if ($messageId !== '' && in_array($method, ['GET', 'PATCH', 'DELETE'], true)) {
	$msg = $store['messages'][$messageId] ?? null;
	if ($msg === null || $msg['deleted'] || $msg['webhook'] !== $webhook || $msg['token'] !== $token || ($prefix === 'unknownmsg' && $method !== 'DELETE')) {
		answer(404, ['message' => 'Unknown Message', 'code' => 10008]);
	}
	if ($method === 'GET') {
		answer(200, message($msg));
	}
	if ($method === 'DELETE') {
		$store['messages'][$messageId]['deleted'] = true;
		answer(204, null);
	}
	if ($prefix === 'editlimit') {
		answer(400, ['message' => 'Maximum number of edits to messages older than 1 hour reached. Try again later.', 'code' => 30046]);
	}
	$problems = problems($body, true);
	if ($problems) {
		invalid($problems);
	}
	foreach (['content', 'embeds', 'flags'] as $field) {
		if (array_key_exists($field, $body)) {
			$value = $body[$field];
			$store['messages'][$messageId][$field] = $field === 'embeds' ? array_map(static fn(array $e): array => ['type' => 'rich'] + $e, (array)$value) : ($field === 'flags' ? (int)$value : (string)$value);
		}
	}
	$store['messages'][$messageId]['edits']++;
	$store['messages'][$messageId]['edited_timestamp'] = gmdate('Y-m-d\TH:i:s.000000+00:00');
	answer(200, message($store['messages'][$messageId]));
}

answer(405, ['message' => '405: Method Not Allowed', 'code' => 0]);
