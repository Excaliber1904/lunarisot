<?php
/**
 * HOOK_AFTER_PAGE: the home page. From the mark hooks/landing.php left (HOOK_BEFORE_PAGE) to the end, MyAAC's news
 * list is replaced by our home page (lib/Landing.php: before the launch the landing sections and then the news, from
 * the launch the News Ticker and the news first). The router has collected the page into the global $content by now;
 * what came before the mark (a maintenance note) stays. If anything fails, MyAAC's own news list stays and the reason
 * is logged.
 */
defined('MYAAC') or die('Direct access not allowed!');

if (defined('PAGE') && PAGE === 'news' && isset($GLOBALS['content']) && is_string($GLOBALS['content'])) {
	$lunarisAt = strpos($GLOBALS['content'], '<!--lunaris-home-->');
	if ($lunarisAt !== false) {
		try {
			require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
			$GLOBALS['content'] = substr($GLOBALS['content'], 0, $lunarisAt)
				. \LunarisSite\Landing::home(tibiaot_now(), !empty($GLOBALS['logged']));
		} catch (\Throwable $lunarisError) {
			$GLOBALS['content'] = str_replace('<!--lunaris-home-->', '', $GLOBALS['content']);
			log_append('lunaris-site.log', 'home: ' . $lunarisError->getMessage() . ' (' . basename($lunarisError->getFile()) . ':' . $lunarisError->getLine() . ')');
		}
	}
	unset($lunarisAt);
}

return true;
