<?php
/**
 * HOOK_BEFORE_PAGE: on MyAAC's news page (the home page; PAGE "news", not the archive) this marks where the page's
 * own output starts; hooks/home.php (HOOK_AFTER_PAGE) puts our home page there in place of MyAAC's news list
 * (lib/Landing.php). The router collects the page's output after this hook, so the mark comes first; the news page
 * itself and its routes stay MyAAC's own. Runs inside MyAAC's Hook::execute (not the global scope).
 */
defined('MYAAC') or die('Direct access not allowed!');

if (defined('PAGE') && PAGE === 'news' && !isset($_GET['archive']) && !isset($_REQUEST['_page_only'])) {
	echo '<!--lunaris-home-->';
}

return true;
