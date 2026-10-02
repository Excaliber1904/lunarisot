<?php
// Router for PHP's built-in web server, mirroring MyAAC's nginx-sample.conf / .htaccess rules.
// Local testing only - use nginx or Apache with PHP-FPM when hosting publicly.

$path = rawurldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? '/');

// The PHP files a browser may call directly (keep in step with the nginx allow-list in deploy/linux/install.sh).
const TIBIAOT_PHP_ENTRY_POINTS = '#^/(index\.php|admin/index\.php|admin/tools/[a-z_]+\.php|tools/(validate|generate_account_number|status)\.php|tools/signature/index\.php|templates/[a-z0-9_-]+/headline\.php)$#';

// Deny internal folders and files that reveal versions or secrets. (Only the files: "/changelog" is MyAAC's
// Changelog page, which an earlier "^/CHANGELOG" prefix rule answered 403.)
if (preg_match('#^/(system|vendor|install)(/|$)|/\.(ht|git)|\.(md|json|dist|sql|lock|log)$|^/config\.local\.php$|^/(CREDITS|CONTRIBUTORS\.txt|LICENSE)$#i', $path)) {
	http_response_code(403);
	echo 'Forbidden';
	return true;
}

// nginx/Apache always set QUERY_STRING (empty when there is none); the built-in server leaves it out,
// which made MyAAC's admin template log "Undefined array key QUERY_STRING" warnings.
$_SERVER['QUERY_STRING'] = $_SERVER['QUERY_STRING'] ?? '';

$root = $_SERVER['DOCUMENT_ROOT'];
$file = $root . $path;
if (is_dir($file) && is_file(rtrim($file, '/') . '/index.php')) {
	$file = rtrim($file, '/') . '/index.php'; // e.g. /admin/
}

if ($path !== '/' && is_file($file)) {
	if (strtolower(pathinfo($file, PATHINFO_EXTENSION)) !== 'php') {
		return false; // static file: let the built-in server send it
	}
	// Only MyAAC's entry points run as PHP (the same list as nginx in deploy/linux/install.sh); any other .php file,
	// e.g. one uploaded into images/, is answered 404 and never run.
	if (!preg_match(TIBIAOT_PHP_ENTRY_POINTS, str_replace('\\', '/', substr($file, strlen($root))))) {
		http_response_code(404);
		echo 'Not Found';
		return true;
	}
	// Run PHP scripts here (instead of returning false) so the $_SERVER fix above applies to them too.
	$__tibiaot_script = $file;
} else {
	// Friendly URLs: everything else goes through index.php.
	$__tibiaot_script = $root . '/index.php';
}

$_SERVER['SCRIPT_FILENAME'] = $__tibiaot_script;
$_SERVER['SCRIPT_NAME'] = $_SERVER['PHP_SELF'] = str_replace('\\', '/', substr($__tibiaot_script, strlen($root)));
chdir(dirname($__tibiaot_script));
// The script runs in this (global) scope, so don't leak the router's variables into MyAAC.
unset($path, $file, $root);
require $__tibiaot_script;
return true;
