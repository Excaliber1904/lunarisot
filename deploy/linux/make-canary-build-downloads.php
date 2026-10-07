<?php
// Writes deploy/linux/canary-build-downloads.txt: every file our Linux build of Canary may download (engine chat K,
// 2026-10-07; the owner approved the list's contents that day: vcpkg's program, CMake and Ninja for Linux, the 21 library
// sources, and later that day bext-di's licence text, which the first VPS build found missing). Each line: <file name>
// <sha512> <bytes> <url>. deploy/linux/build-canary.sh fetches exactly these, checks each SHA-512, and lets vcpkg fetch
// nothing else (x-block-origin). Made from our own vcpkg at Canary's baseline (tools\vcpkg: the ports' vcpkg_from_github
// and vcpkg_download_distfile calls, vcpkg-tools.json, vcpkg-tool-metadata.txt), Canary's overlay port
// (server\cmake\overlay-ports) and the files our Windows build already verified (tools\vcpkg-cache\downloads): a line is
// written only when that file's SHA-512 equals the port's. Any other kind of download in a port stops it. Re-run it when
// Canary's vcpkg baseline changes (D39), and show the owner the new list: it is the approved list of downloads.
//   tools\php\php.exe deploy\linux\make-canary-build-downloads.php
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$vcpkg = "$R/tools/vcpkg";
$cache = "$R/tools/vcpkg-cache/downloads";
$out = __DIR__ . '/canary-build-downloads.txt';

// the ports vcpkg builds for Canary on x64-linux (vcpkg depend-info of server/vcpkg.json's list, 2026-10-07): the 21
// libraries and protobuf's utf8-range (from protobuf's own archive), each with a source to download; and vcpkg's helper
// ports, read only to stop on a download one of them might get one day
$ports = ['abseil', 'argon2', 'asio', 'atomic-queue', 'bext-di', 'bshoshany-thread-pool', 'curl', 'eventpp', 'fmt',
	'libmariadb', 'luajit', 'magic-enum', 'mbedtls', 'mio', 'nlohmann-json', 'openssl', 'parallel-hashmap', 'protobuf',
	'pugixml', 'spdlog', 'utf8-range', 'zlib'];
$helpers = ['vcpkg-cmake', 'vcpkg-cmake-config', 'vcpkg-cmake-get-vars'];

$fail = static function (string $why): never {
	fwrite(STDERR, "make-canary-build-downloads: $why\n");
	exit(1);
};

// the files we have, by SHA-512
$bySha = [];
foreach (glob("$cache/*") ?: [] as $file) {
	if (is_file($file)) {
		$bySha[hash_file('sha512', $file)] = $file;
	}
}

$lines = [];
$seen = [];
foreach (array_merge($ports, $helpers) as $port) {
	$dir = is_dir("$R/server/cmake/overlay-ports/$port") ? "$R/server/cmake/overlay-ports/$port" : "$vcpkg/ports/$port";
	// (all its cmake files: openssl keeps its Linux steps in unix/portfile.cmake)
	$cmake = '';
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS)) as $file) {
		if (str_ends_with($file->getFilename(), '.cmake')) {
			$cmake .= (string)file_get_contents($file->getPathname()) . "\n";
		}
	}
	if ($cmake === '') {
		$fail("no cmake files for $port");
	}
	// a kind of download this script does not read would be missed: stop (vcpkg_acquire_msys runs on Windows hosts only)
	if (preg_match('/vcpkg_from_(gitlab|git|sourceforge|bitbucket)\s*\(|file\s*\(\s*DOWNLOAD/', $cmake, $other)) {
		$fail("$port: a download this script does not read ({$other[0]})");
	}
	// licences and other single files (bext-di: Boost's licence text)
	preg_match_all('/vcpkg_download_distfile\s*\((.*?)\)/s', $cmake, $distfiles);
	foreach ($distfiles[1] as $call) {
		if (!preg_match('/\bURLS\s+"?(https:\/\/[^\s"$]+)"?/', $call, $url) || !preg_match('/\bFILENAME\s+"?([\w.-]+)"?/', $call, $name)
			|| !preg_match('/\bSHA512\s+"?([0-9a-f]{128})"?/', $call, $sha)) {
			$fail("$port: a vcpkg_download_distfile call without a plain URLS, FILENAME or SHA512");
		}
		$file = $bySha[$sha[1]] ?? null;
		if ($file === null || basename($file) !== $name[1]) {
			$fail("$port: no {$name[1]} in $cache with the port's SHA-512 (our Windows build never fetched it)");
		}
		if (!isset($seen[$sha[1]])) {
			$lines[] = sprintf('%s %s %d %s', $name[1], $sha[1], filesize($file), $url[1]);
			$seen[$sha[1]] = true;
		}
	}
	if (!preg_match_all('/vcpkg_from_github\s*\((.*?)\)/s', $cmake, $calls)) {
		if (in_array($port, $helpers, true)) {
			continue;
		}
		$fail("$port: no vcpkg_from_github call");
	}
	foreach ($calls[1] as $call) {
		if (!preg_match('/\bREPO\s+"?([\w.-]+\/[\w.-]+)"?/', $call, $repo) || !preg_match('/\bSHA512\s+"?([0-9a-f]{128})"?/', $call, $sha)) {
			$fail("$port: a vcpkg_from_github call without REPO or SHA512");
		}
		if (isset($seen[$sha[1]])) {
			continue; // protobuf and utf8-range: one archive
		}
		$file = $bySha[$sha[1]] ?? null;
		if ($file === null) {
			$fail("$port: no archive in $cache with the port's SHA-512 (our Windows build never fetched it)");
		}
		$name = basename($file);
		$prefix = str_replace('/', '-', $repo[1]) . '-';
		if (!str_starts_with($name, $prefix) || !str_ends_with($name, '.tar.gz')) {
			$fail("$port: $name is not named $prefix<ref>.tar.gz");
		}
		$ref = substr($name, strlen($prefix), -strlen('.tar.gz'));
		$lines[] = sprintf('%s %s %d https://github.com/%s/archive/%s.tar.gz', $name, $sha[1], filesize($file), $repo[1], $ref);
		$seen[$sha[1]] = true;
	}
}

// vcpkg's program for Linux (glibc), CMake and Ninja for Linux: as vcpkg pins them at this baseline
$meta = (string)file_get_contents("$vcpkg/scripts/vcpkg-tool-metadata.txt");
preg_match('/^VCPKG_TOOL_RELEASE_TAG=(\S+)/m', $meta, $tag) || $fail('no VCPKG_TOOL_RELEASE_TAG');
preg_match('/^VCPKG_GLIBC_SHA=([0-9a-f]{128})/m', $meta, $glibc) || $fail('no VCPKG_GLIBC_SHA');
// sizes as GitHub lists the release assets (read 2026-10-07; build-canary.sh checks the SHA-512, not the size)
$sizes = ['vcpkg-glibc' => 8524880, 'cmake-4.3.3-linux-x86_64.tar.gz' => 64027235, 'ninja-linux-1.13.2.zip' => 134040];
array_unshift($lines, sprintf('vcpkg-glibc %s %d https://github.com/microsoft/vcpkg-tool/releases/download/%s/vcpkg-glibc', $glibc[1], $sizes['vcpkg-glibc'], $tag[1]));
$tools = json_decode((string)file_get_contents("$vcpkg/scripts/vcpkg-tools.json"), true);
foreach (['cmake', 'ninja'] as $tool) {
	$entry = null;
	foreach ($tools['tools'] ?? [] as $t) {
		if (($t['name'] ?? '') === $tool && ($t['os'] ?? '') === 'linux' && in_array($t['arch'] ?? '', ['amd64', 'x64'], true)) {
			$entry = $t;
		}
	}
	if (!$entry || !isset($sizes[$entry['archive']])) {
		$fail("no Linux $tool in vcpkg-tools.json (or its size is unknown: update \$sizes)");
	}
	array_splice($lines, 1, 0, [sprintf('%s %s %d %s', $entry['archive'], $entry['sha512'], $sizes[$entry['archive']], $entry['url'])]);
}

$baseline = json_decode((string)file_get_contents("$R/server/vcpkg.json"), true)['builtin-baseline'] ?? '';
$head = trim((string)shell_exec('"' . "$R/tools/git/cmd/git.exe" . '" -C "' . $vcpkg . '" rev-parse HEAD'));
if ($baseline === '' || $head !== $baseline) {
	$fail("tools\\vcpkg is at $head, Canary's baseline is $baseline");
}
$total = 0;
foreach ($lines as $line) {
	$total += (int)explode(' ', $line)[2];
}
$text = "# The files deploy/linux/build-canary.sh may download, each checked by its SHA-512 (engine chat K, 2026-10-07; the owner\n"
	. "# approved them). Written by deploy/linux/make-canary-build-downloads.php: do not edit by hand.\n"
	. "# vcpkg's registry: https://github.com/microsoft/vcpkg at commit $baseline (Canary's builtin-baseline), fetched alone.\n"
	. sprintf("# %d files, %.1f MB in all. Format: <file name> <sha512> <bytes> <url>\n", count($lines), $total / 1048576)
	. "vcpkg-commit $baseline\n"
	. implode("\n", $lines) . "\n";
file_put_contents($out, $text);
printf("wrote %s: %d files, %.1f MB, vcpkg at %s\n", $out, count($lines), $total / 1048576, $baseline);
