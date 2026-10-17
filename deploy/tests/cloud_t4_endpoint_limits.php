<?php
// Cloud T4-14 (2026-10-17): /outfit and /suggest-name answer only addresses nginx's limit counts. nginx limits them per
// address with keys read from $request_uri (deploy/linux/install.sh: "~^/outfit" 300 a minute, "~^/(index\.php/)?
// suggest-name" 30 a minute), but the plugin's hooks answered more: /index.php/outfit (reached through try_files with
// no key, so unlimited drawing, which also fills the picture folder, T4-03) and //suggest-name or
// /index.php//suggest-name (unlimited name ideas, up to 30 tries of 6 queries each). Runs both real hooks with stand-ins
// for the classes they call, and checks each address they answer against install.sh's own keys. PHP CLI only.
//   php deploy/tests/cloud_t4_endpoint_limits.php [hooks folder] [install.sh]
//   (or CLOUD_T4_SITE_HOOKS=<folder>); base: git show 1ce50bcf:website/plugins/lunaris-site/hooks/outfit.php (and
//   suggest-name.php) into one folder

require __DIR__ . '/cloud_t4_lib.php';

global $argv;
$hooks = rtrim($argv[1] ?? (getenv('CLOUD_T4_SITE_HOOKS') ?: cloud_t4_root() . '/website/plugins/lunaris-site/hooks'), '/\\') . '/';
$install = $argv[2] ?? cloud_t4_root() . '/deploy/linux/install.sh';
define('MYAAC', true);

// stand-in plugin folder: Outfit::serve() and NameIdeas::serve() only say they were called
$plugins = sys_get_temp_dir() . '/cloud-t4-hooks-' . getmypid() . '/';
mkdir($plugins . 'lunaris-site/lib', 0775, true);
file_put_contents($plugins . 'lunaris-site/lib/Outfit.php', '<?php namespace LunarisSite; final class Outfit { public static function serve(): void { throw new \RuntimeException("served"); } }');
file_put_contents($plugins . 'lunaris-site/lib/NameIdeas.php', '<?php namespace LunarisSite; final class NameIdeas { public static function serve(): void { throw new \RuntimeException("served"); } }');
register_shutdown_function(static function () use ($plugins) {
	array_map('unlink', glob($plugins . 'lunaris-site/lib/*'));
	@rmdir($plugins . 'lunaris-site/lib');
	@rmdir($plugins . 'lunaris-site');
	@rmdir($plugins);
});
define('PLUGINS', $plugins);

/** Does the hook answer this request address? */
$answers = static function (string $hook, string $uri): bool {
	$_SERVER['REQUEST_URI'] = $uri;
	try {
		(static function () use ($hook) {
			require $hook;
		})();
	} catch (RuntimeException $e) {
		return $e->getMessage() === 'served';
	}
	return false;
};

// nginx's keys, as install.sh writes them
$conf = (string)file_get_contents($install);
$key = static function (string $name) use ($conf): ?string {
	return preg_match('/map \\\\\$request_uri \\\\\$' . $name . ' \{\s*"~([^"]+)"/', $conf, $m) ? str_replace('\\\\', '\\', $m[1]) : null;
};
$outfitKey = $key('tibiaot_outfit_key');
$namesKey = $key('tibiaot_names_key');
cloud_t4_check($outfitKey !== null && $namesKey !== null, "install.sh's limit keys: outfit $outfitKey, names $namesKey");

$cases = [
	['outfit.php', $outfitKey, ['/outfit?id=128&head=78', '/outfit/?id=128', '/index.php/outfit?id=128', '/index.php//outfit?id=128', '//outfit?id=128', '/Outfit?id=128']],
	['suggest-name.php', $namesKey, ['/suggest-name', '/suggest-name?sex=1', '/index.php/suggest-name', '//suggest-name', '/index.php//suggest-name', '///index.php/suggest-name']],
];
foreach ($cases as [$hook, $nginxKey, $uris]) {
	foreach ($uris as $uri) {
		$served = $answers($hooks . $hook, $uri);
		$counted = $nginxKey !== null && preg_match('#' . str_replace('#', '\\#', $nginxKey) . '#', $uri) === 1;
		cloud_t4_check(!$served || $counted, "$uri: " . ($served ? 'answered' : 'not answered') . ', ' . ($counted ? 'counted' : 'not counted') . ' by nginx');
	}
}
cloud_t4_check($answers($hooks . 'outfit.php', '/outfit?id=128') && $answers($hooks . 'suggest-name.php', '/suggest-name') && $answers($hooks . 'suggest-name.php', '/index.php/suggest-name'),
	'the addresses the site builds are still answered');

cloud_t4_done('cloud_t4_endpoint_limits');
