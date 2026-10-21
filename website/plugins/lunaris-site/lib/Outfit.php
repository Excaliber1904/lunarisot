<?php
/**
 * Outfit and mount pictures drawn by us, animated (owner, 2026-10-02: "animate the outfits and mounts too"). The pages
 * asked an outside service (outfit-images.ots.me) for a still picture; the setting core.outfit_images_url is now our
 * own /outfit, which answers the same questions (?id=&addons=&head=&body=&legs=&feet=, a mount is its look id) and,
 * like that service had, &mount= (a mount's look id, with &mhead=&mbody=&mlegs=&mfeet= for its colours): the outfit
 * riding that mount, drawn as the client draws a mounted character (polish chat, the character pages). The first
 * request for a look draws it from the game client with tools/creatureimages (about 0.1 s; the whole 64x64 picture,
 * placed like the service's) into images/outfits/, a plain file the web server sends from then on;
 * tibiaot_outfit_url() (system/functions_custom.php) gives pages that file's address once it exists.
 * Limits, so nobody can make the server draw without end: checked numbers only, one drawing at a time, at most
 * MAX_FILES pictures kept (nginx also limits /outfit per address, deploy/linux/install.sh).
 */

namespace LunarisSite;

final class Outfit
{
	public const DIR = 'images/outfits/';
	private const MAX_FILES = 50000;
	private const MAX = ['id' => 9999, 'addons' => 3, 'head' => 132, 'body' => 132, 'legs' => 132, 'feet' => 132,
		'mount' => 9999, 'mhead' => 132, 'mbody' => 132, 'mlegs' => 132, 'mfeet' => 132];

	/**
	 * The look asked for, checked: [id, addons, head, body, legs, feet, mount, mhead, mbody, mlegs, mfeet], or null.
	 * @param array<string, mixed> $query
	 * @return list<int>|null
	 */
	public static function look(array $query): ?array
	{
		$look = [];
		foreach (self::MAX as $key => $max) {
			$value = $query[$key] ?? '0';
			if (!is_string($value) && !is_int($value)) {
				return null;
			}
			$value = $value === '' ? '0' : (string)$value;
			if (!ctype_digit($value) || strlen($value) > 4 || (int)$value > $max) {
				return null;
			}
			$look[] = (int)$value;
		}
		return $look[0] > 0 ? $look : null;
	}

	/**
	 * The drawn file. $trim: only the figure, without the empty part of the 64x64 picture (icons: the Moon Hunts ranks
	 * and shop, owner 2026-10-02: "way too tiny" at 32 px). A look without a mount keeps its old name.
	 * @param list<int> $look
	 */
	public static function file(array $look, bool $trim = false): string
	{
		$look = array_pad(array_values($look), 11, 0);
		$name = implode('-', array_slice($look, 0, 6));
		if ($look[6] > 0) {
			$name .= '-m' . implode('-', array_slice($look, 6, 5));
		}
		return self::DIR . $name . ($trim ? '-t' : '') . '.gif';
	}

	/**
	 * The picture's address: the drawn file when it exists, else /outfit, which draws it.
	 * @param list<int> $look
	 */
	public static function url(array $look, bool $trim = false): string
	{
		$look = array_pad(array_values($look), 11, 0);
		$file = self::file($look, $trim);
		if (is_file(BASE . $file)) {
			return BASE_DIR . '/' . $file;
		}
		$query = array_combine(array_keys(self::MAX), $look);
		if ($look[6] === 0) {
			$query = array_slice($query, 0, 6, true);
		}
		return BASE_DIR . '/outfit?' . http_build_query($query + ($trim ? ['trim' => 1] : []));
	}

	/** Answers /outfit: the picture, drawn first when needed. Never returns. */
	public static function serve(): void
	{
		$look = self::look($_GET);
		$trim = ($_GET['trim'] ?? '') === '1';
		$file = $look ? BASE . self::file($look, $trim) : '';
		if ($look && !is_file($file)) {
			self::draw($look, $trim);
		}
		if ($look && is_file($file)) {
			header('Content-Type: image/gif');
			header('Cache-Control: public, max-age=604800');
			header('Content-Length: ' . filesize($file));
			readfile($file);
			exit;
		}
		// unknown look (or the drawing failed): an empty picture, so the page shows nothing rather than a broken image
		http_response_code($look ? 404 : 400);
		header('Content-Type: image/gif');
		header('Cache-Control: public, max-age=3600');
		echo base64_decode('R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7');
		exit;
	}

	/** The drawing tool and the client's pictures: this PC's (tools/, client/) or the VPS's (install.sh). */
	private static function tool(): ?array
	{
		global $config;
		$root = dirname(rtrim(BASE, '/\\'));
		$candidates = [
			[(string)($config['lunaris_outfit_tool'] ?? ''), (string)($config['lunaris_outfit_assets'] ?? '')],
			[$root . '/tools/creatureimages/creatureimages' . (PHP_OS_FAMILY === 'Windows' ? '.exe' : ''), $root . '/client/assets'],
			['/opt/tibiaot/creatureimages/creatureimages', '/opt/tibiaot/creatureimages/assets'],
		];
		foreach ($candidates as [$tool, $assets]) {
			if ($tool !== '' && is_file($tool) && is_file($assets . '/catalog-content.json')) {
				return [$tool, $assets];
			}
		}
		return null;
	}

	/** Removes the oldest tenth of the drawn pictures (by the time each was drawn); called under the drawing lock. */
	private static function makeRoom(string $dir): void
	{
		$drawn = [];
		foreach (new \FilesystemIterator($dir, \FilesystemIterator::SKIP_DOTS) as $file) {
			if ($file->isFile() && str_ends_with($file->getFilename(), '.gif')) {
				$drawn[$file->getPathname()] = $file->getMTime();
			}
		}
		asort($drawn);
		foreach (array_slice(array_keys($drawn), 0, intdiv(self::MAX_FILES, 10)) as $path) {
			@unlink($path);
		}
	}

	/** @param list<int> $look */
	private static function draw(array $look, bool $trim): void
	{
		$tool = self::tool();
		$dir = BASE . self::DIR;
		if ($tool === null || (!is_dir($dir) && !@mkdir($dir, 0775, true))) {
			return;
		}
		// one drawing at a time: wait up to 5 s for another one to finish
		$lock = @fopen(BASE . 'system/cache/outfit-draw.lock', 'c');
		if ($lock === false) {
			return;
		}
		$waited = 0;
		while (!flock($lock, LOCK_EX | LOCK_NB)) {
			if ($waited >= 5000) {
				fclose($lock);
				return;
			}
			usleep(50000);
			$waited += 50;
		}
		$name = basename(self::file($look, $trim));
		$tmp = BASE . 'system/cache/outfit-draw/';
		try {
			if (is_file($dir . $name) || (!is_dir($tmp) && !@mkdir($tmp, 0775, true))) {
				return; // drawn meanwhile by the request we waited for
			}
			// LunarisOT (cloud T4-03): a full folder makes room; it refused every new look for good. Nothing removed a
			// picture, so the looks players wear (every outfit, addon, colour and mount) and anyone asking /outfit for
			// made-up colours filled it, and from then on no new look was drawn anywhere on the site. The oldest tenth
			// goes; a page that shows one of them again links /outfit, which draws it again.
			if (iterator_count(new \FilesystemIterator($dir, \FilesystemIterator::SKIP_DOTS)) >= self::MAX_FILES) {
				self::makeRoom($dir);
			}
			[$id, $addons, $head, $body, $legs, $feet, $mount, $mhead, $mbody, $mlegs, $mfeet] = array_pad($look, 11, 0);
			$job = ['file' => $name, 'type' => $id, 'addons' => $addons, 'head' => $head, 'body' => $body, 'legs' => $legs, 'feet' => $feet, 'full' => !$trim];
			if ($mount > 0) {
				$job += ['mount' => $mount, 'mounthead' => $mhead, 'mountbody' => $mbody, 'mountlegs' => $mlegs, 'mountfeet' => $mfeet];
			}
			// the program and its arguments as a list: no shell in between
			$process = proc_open([$tool[0], $tool[1], '-', $tmp], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
			if (!is_resource($process)) {
				return;
			}
			fwrite($pipes[0], (string)json_encode([$job]));
			fclose($pipes[0]);
			stream_set_blocking($pipes[1], false);
			stream_set_blocking($pipes[2], false);
			$start = microtime(true);
			do {
				stream_get_contents($pipes[1]);
				stream_get_contents($pipes[2]);
				$status = proc_get_status($process);
				if (!$status['running']) {
					break;
				}
				usleep(20000);
			} while (microtime(true) - $start < 10);
			if ($status['running']) {
				proc_terminate($process);
			}
			fclose($pipes[1]);
			fclose($pipes[2]);
			proc_close($process);
			// moved in only when whole, so the web server never sends half a picture
			if (is_file($tmp . $name)) {
				@rename($tmp . $name, $dir . $name) || @unlink($tmp . $name);
			}
		} finally {
			flock($lock, LOCK_UN);
			fclose($lock);
		}
	}
}
