<?php
// Router for PHP's built-in web server, mirroring MyAAC's nginx-sample.conf / .htaccess rules.
// Local testing only - use nginx or Apache with PHP-FPM when hosting publicly.

$path = rawurldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? '/');

// Deny internal folders and files that reveal versions or secrets.
if (preg_match('#^/(system|vendor|install)(/|$)|/\.(ht|git)|\.(md|json|dist|sql|lock|log)$|^/config\.local\.php$|^/(CHANGELOG|README|CREDITS|CONTRIBUTORS)#i', $path)) {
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
