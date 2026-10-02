<?php
/**
 * Twig Loader
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2021 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

use MyAAC\Twig\EnvironmentBridge as MyAAC_Twig_EnvironmentBridge;
use Twig\Extension\DebugExtension as Twig_DebugExtension;
use Twig\Loader\FilesystemLoader as Twig_FilesystemLoader;
use Twig\TwigFilter;
use Twig\TwigFunction;

global $twig, $twig_loader;

$dev_mode = (config('env') === 'dev');
$twig_loader = new Twig_FilesystemLoader(SYSTEM . 'templates');
$twig = new MyAAC_Twig_EnvironmentBridge($twig_loader, array(
	'cache' => CACHE . 'twig/',
	'auto_reload' => $dev_mode,
	'debug' => $dev_mode
));

$twig_loader->addPath(PLUGINS);

if($dev_mode) {
	$twig->addExtension(new Twig_DebugExtension());
}
unset($dev_mode);

$twig->addExtension(new MyAAC\Twig\Extension\TypeCastingExtension());

$filter = new TwigFilter('timeago', function ($datetime) {

	if (!is_int($datetime)) {
		$datetime = strtotime($datetime);
	}

	$time = time() - $datetime;

	$units = array (
		31536000 => 'year',
		2592000 => 'month',
		604800 => 'week',
		86400 => 'day',
		3600 => 'hour',
		60 => 'minute',
		1 => 'second'
	);

	foreach ($units as $unit => $val) {
		if ($time < $unit) continue;
		$numberOfUnits = floor($time / $unit);
		return ($val == 'second')? 'a few seconds ago' :
			(($numberOfUnits>1) ? $numberOfUnits : 'a')
			.' '.$val.(($numberOfUnits>1) ? 's' : '').' ago';
	}

});
$twig->addFilter($filter);

// TibiaOT: messages in the error box keep MyAAC's bold text and same-site links, nothing else. The box used
// striptags('<b><a><strong>')|raw, which keeps every attribute of those tags, so a name typed into a search
// (/characters?name=<a onmouseover=...>) ran script. Everything is escaped first; only a bare <b>, <strong>, <i>,
// <u>, <br> and <a href="..."> to this site (BASE_URL or a single "/") come back as HTML.
$filter = new TwigFilter('safe_message', function ($text) {
	$text = htmlspecialchars((string)$text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	$text = preg_replace('#&lt;(/?)(b|strong|i|u|br)\s*/?&gt;#i', '<$1$2>', $text);
	return preg_replace_callback('#&lt;a href=(?:&quot;|&\#039;)?((?:(?!&quot;|&\#039;|&gt;)\S)+)(?:&quot;|&\#039;)?&gt;(.*?)&lt;/a&gt;#i', function ($m) {
		$url = html_entity_decode($m[1], ENT_QUOTES, 'UTF-8');
		if (!str_starts_with($url, BASE_URL) && !preg_match('#^/(?![/\\\\])#', $url)) {
			return $m[0];
		}
		return '<a href="' . htmlspecialchars($url, ENT_QUOTES, 'UTF-8') . '">' . $m[2] . '</a>';
	}, $text);
}, ['is_safe' => ['html']]);
$twig->addFilter($filter);

$function = new TwigFunction('getStyle', function ($i) {
	return getStyle($i);
});
$twig->addFunction($function);

$function = new TwigFunction('getLink', function ($s) {
	return getLink($s);
});
$twig->addFunction($function);

$function = new TwigFunction('generateLink', function ($s, $n, $b = false) {
	return generateLink($s, $n, $b);
});
$twig->addFunction($function);

$function = new TwigFunction('getPlayerLink', function ($s, $p = true, $colored = false) {
	return getPlayerLink($s, $p, $colored);
});
$twig->addFunction($function);

$function = new TwigFunction('getMonsterLink', function ($s, $p = true) {
	return getMonsterLink($s, $p);
});
$twig->addFunction($function);

$function = new TwigFunction('getGuildLink', function ($s, $p = true) {
    return getGuildLink($s, $p);
});
$twig->addFunction($function);

$function = new TwigFunction('truncate', function ($s, $n) {
	return truncate($s, $n);
});
$twig->addFunction($function);

$function = new TwigFunction('hook', function ($context, $hook, array $params = []) {
	global $hooks;

	if (config('hooks_debug')) {
		note($hook);
	}

	if(is_string($hook)) {
		if (defined($hook)) {
			$hook = constant($hook);
		}
		else {
			// plugin/template has a hook that this version of myaac does not support
			// just silently return
			return;
		}
	}

	$params['context'] = $context;
	$hooks->trigger($hook, $params);
}, ['needs_context' => true]);
$twig->addFunction($function);

$function = new TwigFunction('config', function ($key) {
	return config($key);
});
$twig->addFunction($function);

$function = new TwigFunction('setting', function ($key) {
	return setting($key);
});
$twig->addFunction($function);

$function = new TwigFunction('getCustomPage', function ($name) {
	$success = false;
	return getCustomPage($name, $success);
});
$twig->addFunction($function);

$function = new TwigFunction('csrf', function ($return = false) {
	return csrf($return);
});
$twig->addFunction($function);

$function = new TwigFunction('csrfToken', function () {
	return csrfToken();
});
$twig->addFunction($function);

$function = new TwigFunction('session', function ($key) {
	return session($key);
});
$twig->addFunction($function);

$filter = new TwigFilter('urlencode', function ($s) {
	return urlencode($s);
});

$twig->addFilter($filter);
unset($function, $filter);

$hooks->trigger(HOOK_TWIG, ['twig' => $twig, 'twig_loader' => $twig_loader]);

$twig->addGlobal('cache', $cache);
