<?php
/**
 * The client downloads the website offers (/downloads): whatever client files sit in the website's files/ folder
 * (deploy/build-bundle.ps1 -Domain builds them; nginx serves /files/). Each file's size and SHA-256 checksum are worked
 * out once and kept in system/cache/lunaris-downloads.json until the file changes (a 235 MB file takes a few seconds).
 */

namespace LunarisClient;

final class Downloads
{
	/** The Android app is paused (owner, 2026-10-04, D66: "lets stop updating or doing anything with the android part.
	 *  lets gray it out as unavailable in website"): its card is greyed out and no APK is listed, even one left in files/. */
	public const ANDROID_PAUSED = true;

	/** The clients, in the order the page shows them; "pattern" finds the newest matching file in files/. */
	public const CLIENTS = [
		'official' => ['pattern' => 'LunarisOT-client.zip'],
		'ltc' => ['pattern' => 'LunarisClient-*-windows.zip'],
		// Android in two downloads (owner, 2026-10-01): without the sounds (recommended) and with them
		'android' => ['pattern' => 'LunarisClient-*-android.apk'],
		'android-sounds' => ['pattern' => 'LunarisClient-*-android-sounds.apk'],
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
		$changed = false;
		$result = [];
		foreach (self::CLIENTS as $key => $client) {
			if (self::ANDROID_PAUSED && str_starts_with($key, 'android')) {
				$result[$key] = null;
				continue;
			}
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
				$entry = ['size' => $size, 'modified' => $modified, 'sha256' => (string)hash_file('sha256', $path)];
				$cache[$name] = $entry;
				$changed = true;
			}
			$version = preg_match('/^LunarisClient-([0-9.]+)-/', $name, $m) ? $m[1] : '15.11';
			$result[$key] = ['file' => $name, 'url' => 'files/' . rawurlencode($name), 'size' => $size, 'sha256' => $entry['sha256'], 'modified' => $modified, 'version' => $version];
		}
		if ($changed) {
			@file_put_contents($cacheFile, json_encode($cache, JSON_PRETTY_PRINT));
		}
		return $result;
	}

	public static function size(int $bytes): string
	{
		return number_format($bytes / 1048576, 0) . ' MB';
	}
}
