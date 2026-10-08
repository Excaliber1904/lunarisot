<?php
	if(isset($_SERVER['HTTP_IF_MODIFIED_SINCE']))
	{
		header('HTTP/1.0 304 Not Modified');
		/* PHP/webserver by default can return 'no-cache', so we must modify it */
		header('Cache-Control: public');
		header('Pragma: cache');
		exit;
	}

	require_once '../../common.php';
	require_once SYSTEM . 'functions.php';
	require_once SYSTEM . 'init.php';

	// Definitions
	define('SIGNATURES', TOOLS . 'signature/');
	define('SIGNATURES_BACKGROUNDS', 'images/backgrounds/');
	define('SIGNATURES_CACHE', CACHE . 'signatures/');
	define('SIGNATURES_DATA', SYSTEM . 'data/');
	define('SIGNATURES_FONTS', SIGNATURES . 'fonts/');
	define('SIGNATURES_IMAGES', SIGNATURES . 'images/');
	define('SIGNATURES_ITEMS', BASE . 'images/items/');

	if(!setting('core.signature_enabled')) {
		die('Signatures are disabled on this server.');
	}

	$file = trim(strtolower(setting('core.signature_type'))) . '.php';
	if(!file_exists($file)) {
		die('ERROR: Wrong signature_type in Settings.');
	}

	putenv('GDFONTPATH=' . SIGNATURES_FONTS);

	if(!isset($_REQUEST['name']))
		die('Please enter name as get or post parameter.');

	$player = new OTS_Player();
	$player->find($_REQUEST['name']);

	if(!$player->isLoaded())
	{
		//header('Content-type: image/png');
		//readfile(SIGNATURES_IMAGES.'nocharacter.png');
		http_response_code(404);
		exit;
	}

	// LunarisOT (D96, 2026-10-07): a signature draws the skills and magic level, so a character whose account hides its
	// skills (Account Management, Character Page) gets none, as an unknown name; before the cache, which may hold one
	// drawn earlier. Signatures are off on our site (setup/myaac-bootstrap.php); this keeps them safe if turned on.
	if(is_file(PLUGINS . 'lunaris-site/lib/Privacy.php')) {
		require_once PLUGINS . 'lunaris-site/lib/Privacy.php';
		if(\LunarisSite\Privacy::hidden((int)$player->getAccountId())['skills']) {
			http_response_code(404);
			exit;
		}
	}

	if(!function_exists( 'imagecreatefrompng'))
	{
		header('Content-type: image/png');
		readfile(SIGNATURES_IMAGES.'nogd.png');
		exit;
	}

	ensureFolderExists(SIGNATURES_CACHE);
	ensureIndexExists(SIGNATURES_CACHE);

	$cached = SIGNATURES_CACHE.$player->getId() . '.png';
	if(file_exists($cached) && (time() < (filemtime($cached) + (60 * setting('core.signature_cache_time')))))
	{
		header( 'Content-type: image/png' );
		readfile( SIGNATURES_CACHE.$player->getId().'.png' );
		exit;
	}

	require $file;
	header('Content-type: image/png');
	$seconds_to_cache = setting('core.signature_browser_cache') * 60;
	$ts = gmdate("D, d M Y H:i:s", time() + $seconds_to_cache) . " GMT";
	header('Expires: ' . $ts);
	header('Pragma: cache');
	header('Cache-Control: public, max-age=' . $seconds_to_cache);
	readfile(SIGNATURES_CACHE . $player->getId() . '.png');
?>
