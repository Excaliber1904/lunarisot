<?php
/**
 * The client downloads the website offers (/downloads): whatever client files sit in the website's files/ folder
 * (deploy/build-bundle.ps1 -Domain builds them; nginx serves /files/). Each file's size and SHA-256 checksum are worked
 * out once and kept in system/cache/lunaris-downloads.json until the file changes (a 235 MB file takes a few seconds).
 */

namespace LunarisClient;

final class Downloads
{
	/**
	 * The clients the page offers; "pattern" finds the newest matching file in files/. PC clients only (owner, 2026-10-04,
	 * D66: the phone app is not on the website for the launch; it comes later): any other file left in files/ is never
	 * listed. The Lunaris Client only (owner, 2026-10-14, D104): an earlier upload's Standard Client zip
	 * (LunarisOT-client.zip) is never listed either.
	 */
	public const CLIENTS = [
		'ltc' => ['pattern' => 'LunarisClient-*-windows.zip'],
	];

	public static function dir(): string
	{
		return BASE . 'files/';
	}

	/** @return array<string, array{file: string, url: string, size: int, sha256: string, modified: int, version: string}|null> */
	public static function all(): array
	{
		// in MyAAC's cache folder: the web server can always write there (files/ may belong to the uploader)
		$cacheFile = BASE . 'system/cache/lunaris-downloads.json';
		$cache = is_file($cacheFile) ? (json_decode((string)file_get_contents($cacheFile), true) ?: []) : [];
		$result = [];
		foreach (self::CLIENTS as $key => $client) {
			$files = glob(self::dir() . $client['pattern']) ?: [];
			usort($files, fn($a, $b) => filemtime($b) <=> filemtime($a));
			$path = $files[0] ?? null;
			if ($path === null) {
				$result[$key] = null;
				continue;
			}
			$name = basename($path);
			$size = (int)filesize($path);
			$modified = (int)filemtime($path);
			$entry = $cache[$name] ?? null;
			if (!$entry || $entry['size'] !== $size || $entry['modified'] !== $modified) {
				// LunarisOT (cloud T4-13): one request works out a new file's checksum, the others wait for it and read
				// it from the cache; every view did it at once (a 235 MB file each, on the day a new client is out).
				// The cache is written whole (a file of its own, then renamed): a half-written one read as empty.
				$lock = @fopen(BASE . 'system/cache/lunaris-downloads.lock', 'c');
				if ($lock !== false) {
					flock($lock, LOCK_EX);
				}
				$cache = is_file($cacheFile) ? (json_decode((string)file_get_contents($cacheFile), true) ?: []) : [];
				$entry = $cache[$name] ?? null;
				if (!$entry || $entry['size'] !== $size || $entry['modified'] !== $modified) {
					$entry = ['size' => $size, 'modified' => $modified, 'sha256' => (string)hash_file('sha256', $path)];
					$cache[$name] = $entry;
					$tmp = $cacheFile . '.' . bin2hex(random_bytes(6)) . '.tmp';
					if (@file_put_contents($tmp, json_encode($cache, JSON_PRETTY_PRINT)) !== false) {
						@rename($tmp, $cacheFile) || @unlink($tmp);
					}
				}
				if ($lock !== false) {
					flock($lock, LOCK_UN);
					fclose($lock);
				}
			}
			$version = preg_match('/^LunarisClient-([0-9.]+)-/', $name, $m) ? $m[1] : '15.11';
			$result[$key] = ['file' => $name, 'url' => 'files/' . rawurlencode($name), 'size' => $size, 'sha256' => $entry['sha256'], 'modified' => $modified, 'version' => $version];
		}
		return $result;
	}

	public static function size(int $bytes): string
	{
		return number_format($bytes / 1048576, 0) . ' MB';
	}
}
