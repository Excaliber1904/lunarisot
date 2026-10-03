<?php
/**
 * The Support page (/support; website chat 2, Part 2; model: tibia.com's help centre and RubinOT's ticket pages, the
 * structure only): what the page is, our reply-time promise (D-W15), "Staff never ask for your password", six topic
 * tiles (who helps, where, what to include, the pages with the details), the ways to reach us, the FAQ with a search
 * box, and how to tell real staff. Every channel comes from lib/Contact.php: the e-mail with the D-W14 fallback while
 * it is empty, Discord and its channels (#help, #bug-reports, #open-a-ticket: deploy/DISCORD.md) only while the
 * invite is set. The game's own numbers (!report, the team check) come from data/libs/systems/anti_bot.lua; the
 * test deploy/tests/p5_support_page.php checks them.
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Support
{
	/** From the game's anti_bot.lua (checked by p5_support_page.php): !report from this level, this many a day. */
	public const REPORT_LEVEL = 20;
	public const REPORTS_PER_DAY = 5;

	public static function page(): string
	{
		$e = [Site::class, 'e'];
		$email = Contact::email();
		$mail = Contact::emailHtml();
		$discord = Contact::discord();
		$dc = static fn(string $channel): string => '<b>' . $channel . '</b>';
		$link = static fn(string $page, string $label): string => '<a href="' . Site::e(getLink($page)) . '">' . Site::e($label) . '</a>';
		$byMail = $email !== '' ? 'By e-mail: ' . $mail . '.' : 'By e-mail: ' . Contact::PENDING;

		// --- the top: what this page is, the promise, the one warning ----------------------------------------------------
		$reply = Contact::replyLine();
		$html = '<div class="lx-lead lx-help__lead">'
			. '<p><b>Help with your account, payments, reports, bugs and the game.</b> Pick your topic below, or search the questions.</p>'
			. ($reply !== '' ? '<p><b>' . $e($reply) . '</b> We answer ' . $e(Contact::days()) . '.</p>' : '<p>We answer ' . $e(Contact::days()) . '.</p>')
			. '</div>'
			. '<div class="lx-note lx-help__warn"><b>Staff never ask for your password.</b> Anyone who does is not staff: never give it to them.</div>';

		$html .= '<nav class="lx-jump lx-help__jump" aria-label="On this page">'
			. '<a href="' . $e(Site::here('support')) . '#topics">' . Site::picture('item', 2821, 24) . 'Topics</a>'
			. '<a href="' . $e(Site::here('support')) . '#reach">' . Site::picture('item', 3505, 24) . 'Reach Us</a>'
			. '<a href="' . $e(Site::here('support')) . '#faq">' . Site::picture('item', 2816, 24) . 'Questions</a>'
			. '<a href="' . $e(Site::here('support')) . '#staff">' . Site::picture('item', 2818, 24) . 'Real Staff</a>'
			. '</nav>';

		// --- the six topics ---------------------------------------------------------------------------------------------
		$tiles = [
			['Account and Log In', 2972, [
				'Who helps' => 'our Gamemasters.',
				'Lost your password?' => 'Start at ' . $link('account/lost', 'Lost Account') . '.',
				'Anything else' => $email !== '' ? 'write to ' . $mail . ($discord !== '' ? ', or open a private ticket in ' . $dc('#open-a-ticket') . ' on Discord' : '') . '.'
					: ($discord !== '' ? 'open a private ticket in ' . $dc('#open-a-ticket') . ' on Discord.' : 'write to ' . $mail . '.'),
				'Include' => 'your account\'s e-mail address and one character name. Never your password.',
			], [['account/lost', 'Lost Account'], ['account/manage', 'Account Management']]],
			['Payments and Refunds', 5674, [
				'Who helps' => 'the owner.',
				'Where' => 'by e-mail only: ' . $mail . '. Never post order numbers in public.',
				'Include' => 'your order number (it starts with <code>LN-</code>) and your account\'s e-mail address.',
				'Refunds' => 'Lunari you have not spent, within 14 days.',
			], [['refunds', 'Refunds'], ['coins', 'Buy Lunari']]],
			['Report a Player', 15832, [
				'Who helps' => 'our Gamemasters. Only the team sees reports, and the player is never told.',
				'Where' => 'in the game: <code>!report Name, reason</code>.',
				'Include' => 'the character\'s name and what happened.',
				'Limits' => 'from level ' . self::REPORT_LEVEL . ', up to ' . self::REPORTS_PER_DAY . ' players a day.',
			], [['rules', 'Server Rules']]],
			['Bugs', 7882, [
				'Who helps' => 'our team. We\'re glad when you find one.',
				'Where' => $discord !== '' ? 'post it in ' . $dc('#bug-reports') . ' on our Discord.' : 'write to ' . $mail . '.',
				'Copies items or gold?' => $discord !== '' ? 'open a private ticket in ' . $dc('#open-a-ticket') . ' instead. Never tell other players how it works.'
					: 'tell only us, by e-mail. Never tell other players how it works.',
				'Include' => 'what you did, where in the game, and a screenshot.',
			], [['rules', 'Server Rules']]],
			['Bans and Appeals', 3266, [
				'Who helps' => 'our Gamemasters. Staff answer every appeal.',
				'Where' => 'by e-mail: ' . $mail . '.',
				'Include' => 'your character\'s name and the ban\'s date from the Bans page.',
				'Good to know' => 'a ban covers the whole account.',
			], [['bans', 'Bans'], ['rules', 'Server Rules']]],
			['Game Help', 2816, [
				'Who helps' => 'our Tutors and other players.',
				'Where' => 'in the game\'s <b>Help</b> channel' . ($discord !== '' ? ', or in ' . $dc('#help') . ' on our Discord' : '') . '.',
				'Include' => 'your question, and where you are in the game.',
				'Read first' => 'the questions below.',
			], [['server-info', 'Server Info'], ['commands', 'Commands'], ['downloads', 'Downloads']]],
		];
		$grid = '';
		foreach ($tiles as [$title, $icon, $lines, $pages]) {
			$rows = '';
			foreach ($lines as $label => $line) {
				$rows .= '<li><b>' . $e($label) . (str_ends_with($label, '?') ? '' : ':') . '</b> ' . (str_ends_with($label, '?') ? ucfirst($line) : $line) . '</li>';
			}
			$chips = '';
			foreach ($pages as [$page, $label]) {
				$chips .= '<a href="' . $e(getLink($page)) . '">' . $e($label) . '</a>';
			}
			$grid .= '<section class="lx-card lx-help__topic">'
				. '<h3 class="lx-h lx-h--sm lx-help__title">' . Site::picture('item', $icon, 32) . '<span>' . $e($title) . '</span></h3>'
				. '<ul class="lx-help__lines">' . $rows . '</ul>'
				. '<p class="lx-chips lx-help__pages">' . $chips . '</p>'
				. '</section>';
		}
		$html .= Site::box(Site::picture('item', 2821, 24) . 'Pick Your Topic', '<div class="lx-help__topics">' . $grid . '</div>', 'topics');

		// --- the ways to reach us ---------------------------------------------------------------------------------------
		$ways = '<li class="lx-help__way">' . Site::picture('item', 6579, 32) . '<div><b>In the Game</b>'
			. '<span>Questions: the <b>Help</b> channel (our team writes in orange there).</span>'
			. '<span>A player breaking the rules: <code>!report Name, reason</code>.</span></div></li>';
		if ($discord !== '') {
			$ways .= '<li class="lx-help__way">' . Site::picture('item', 15827, 32) . '<div><b>Discord</b>'
				. '<span>Questions: ' . $dc('#help') . '. Bugs: ' . $dc('#bug-reports') . '.</span>'
				. '<span>Anything about your account: a private ticket in ' . $dc('#open-a-ticket') . ' (only you and staff see it).</span>'
				. '<span><a class="lx-btn lx-help__discord" href="' . $e($discord) . '" target="_blank" rel="noopener">Join Our Discord</a></span></div></li>';
		}
		$ways .= '<li class="lx-help__way">' . Site::picture('item', 3505, 32) . '<div><b>E-mail</b>'
			. '<span>Accounts, payments, refunds and appeals.</span>'
			. '<span>' . $byMail . '</span></div></li>';
		$html .= Site::box(Site::picture('item', 3505, 24) . 'How to Reach Us', '<ul class="lx-help__ways">' . $ways . '</ul>', 'reach');

		// --- the questions (templates/tibiacom/faq.html.twig, the same list as /faq) ---------------------------------------
		global $twig;
		$faqs = Faq::entries();
		$list = $faqs ? $twig->render('faq.html.twig', ['faqs' => $faqs, 'canEdit' => false, 'last' => count($faqs), 'embedded' => true])
			: '<div class="lx-empty"><p>No questions are listed yet.</p></div>';
		$html .= Site::box(Site::picture('item', 2816, 24) . 'Questions and Answers', $list, 'faq');

		// --- real staff ---------------------------------------------------------------------------------------------------
		$html .= Site::box(Site::picture('item', 2818, 24) . 'How to Tell Real Staff',
			'<ul class="lx-check lx-help__staff">'
			. '<li><b>Only the characters on Our Team are staff.</b> Check the name there.</li>'
			. '<li><b>Staff never ask for your password</b>, and never ask you to log in on another website.</li>'
			. '<li><b>No player may use a staff-like name</b> such as GM, CM, God, Admin or Support.</li>'
			. '</ul><p class="lx-buttonrow"><a class="lx-btn lx-btn--gold" href="' . $e(getLink('team')) . '">Our Team</a></p>', 'staff');

		return '<div class="lx-help">' . $html . '</div>';
	}
}
