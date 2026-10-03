<?php
/**
 * Admin > Settings > LunarisOT Support: the owner's support inputs that are not files (deploy/OWNER-INPUTS.md, D-W14,
 * D-W15). The support e-mail is config.lua ownerEmail and the Discord invite the template's config.ini social_discord;
 * these three are set here, in the browser, on each site (this PC and the VPS have their own database). Read by
 * lib/Contact.php for the Support page and Our Team.
 */
defined('MYAAC') or die('Direct access not allowed!');

return [
	'key' => 'lunaris_support',
	'name' => 'LunarisOT Support',
	'settings' => [
		[
			'type' => 'category',
			'title' => 'Support',
		],
		[
			'type' => 'section',
			'title' => 'What the Support Page Promises',
		],
		'reply_hours' => [
			'name' => 'Reply Time (Hours)',
			'type' => 'number',
			'min' => 0,
			'max' => 168,
			'step' => 1,
			'default' => 24,
			'desc' => 'The Support page says "We answer every e-mail and ticket within N hours." 0 = no promise. Owner, 2026-10-03 (D-W15): 24.',
		],
		'support_days' => [
			'name' => 'When We Answer',
			'type' => 'text',
			'default' => 'every day',
			'desc' => 'Shown as "We answer every day." Owner, 2026-10-03 (D-W15): every day, no set hours. Example with hours: every day, 10:00-22:00 US Eastern',
		],
		[
			'type' => 'section',
			'title' => 'Our Team',
		],
		'team_languages' => [
			'name' => 'Team Languages',
			'type' => 'textarea',
			'default' => '',
			'desc' => 'One line per staff character, as on the Our Team page: <code>Name = English, Spanish</code>. Characters not listed show no languages; names of characters that are not staff are ignored.',
		],
	],
];
