<?php
/**
 * HOOK_BEFORE_PAGE: on MyAAC's news page (the home page; PAGE "news", not the archive) the landing sections go above
 * the news. The router collects the page's output after this hook, so what is echoed here comes first; the news
 * page itself and its routes stay MyAAC's own. Runs inside MyAAC's Hook::execute (not the global scope): $content
 * is the template's and must not be assigned here.
 */
defined('MYAAC') or die('Direct access not allowed!');

if (defined('PAGE') && PAGE === 'news' && !isset($_GET['archive']) && !isset($_REQUEST['_page_only'])) {
	try {
		require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
		echo \LunarisSite\Landing::render(time(), !empty($GLOBALS['logged']));
	} catch (\Throwable $lunarisError) {
		// the news must still show: the landing is left out and the reason logged
		log_append('lunaris-site.log', 'landing: ' . $lunarisError->getMessage() . ' (' . basename($lunarisError->getFile()) . ':' . $lunarisError->getLine() . ')');
	}
}

return true;
