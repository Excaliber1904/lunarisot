<?php
// LunarisOT's FAQ (website chat 2, Part 2): the questions players really ask, each answered in two or three short lines
// with a link to the page that has the details. setup/myaac-bootstrap.php adds each entry ONCE, by its key (the table
// myaac_lunaris_seed remembers it), so entries the owner edits, hides or deletes in the FAQ editor (/faq, logged in as
// an admin) are never touched again, and new keys added here reach existing sites.
//
// The answers are plain text with a few marks, read by website/plugins/lunaris-site/lib/Faq.php:
//   <b> <i> <code> <br> and links to our own pages (<a href="/refunds">Refunds</a>);
//   {contact}  the support e-mail as a link, or "our support e-mail (coming before the launch)" (D-W14);
//   {discord}  a link to our Discord; [discord]...[/discord] shows only while the invite is set, [nodiscord]...[/nodiscord]
//              only while it is not (deploy/OWNER-INPUTS.md);
//   {launch}   the launch moment (config.ini launch_utc) in US Eastern and UTC, and in the reader's own time.
// Every fact is the game's own: deploy/tests/p5_support_page.php checks them against the code and config.
// The question column holds 255 characters, the answer 1,020.

return [
	'account' => ['How do I make an account?',
		'Go to <a href="/account/create">Create Account</a>: an e-mail address, a password and the name of your first character.<br>In the game you log in with the same e-mail and password.'],
	'client' => ['Which client should I download?',
		// D104 (owner, 2026-10-14): the Lunaris Client is the only client we offer; CipSoft's still works, not offered (the
		// bootstrap swaps this in for the D59 answer while that one is unedited)
		'The <b>Lunaris Client</b>, our official client, with the Helper and the Wheel of Destiny built in: <a href="/downloads">Downloads</a>.<br>CipSoft\'s regular 15.11 game client also works with your account, but we don\'t offer it or support it.'],
	'phone' => ['Can I play on my phone?',
		// D66 (owner, 2026-10-04): no phone app on the website for the launch, it comes later (the bootstrap swaps this in
		// while an answer is still the first text, which offered the phone app)
		'<b>Not for now.</b> LunarisOT is played on a Windows PC: <a href="/downloads">Downloads</a>.<br>This website works on your phone.'],
	'launch' => ['When does LunarisOT open?',
		'<b>{launch}</b>.<br>The countdown on the <a href="/">home page</a> shows how long is left.'],
	'helper' => ['Is the Helper allowed?',
		'Yes, the Helper built into the Lunaris Client. It heals, uses supplies and trains, and attacks monsters <b>only while you are at the keyboard</b>.<br>Other bots, macros and changed clients are banned: <a href="/rules">Server Rules</a>.'],
	'multiclient' => ['How many characters can I play at once?',
		'Up to <b>2 characters online at the same time</b>, and you play each of them yourself.<br>Details: <a href="/rules">Server Rules</a>.'],
	// the VIP & Loyalty page's words (owner, 2026-10-07; myaac-bootstrap.php swaps this in while an answer is still the
	// first text, "VIP adds comfort and a small experience bonus", untrue since D78)
	'premium' => ['Is premium free?',
		'Yes. <b>Every account plays with premium for free.</b><br>VIP is optional and paid: more experience, a little extra power and comfort, and its own outfit and mounts: <a href="/vip">VIP & Loyalty</a>.'],
	'vip' => ['What does VIP cost?',
		'<b>30 days of VIP cost 300 Lunari</b> (about $12). 90, 180 and 360 days cost less per month.<br>Every perk is on the <a href="/vip">VIP</a> page.'],
	'lunari' => ['What are Lunari?',
		'Our store coins, for the game\'s Store and VIP. <b>250 Lunari cost $9.99</b>; bigger packs add bonus Lunari.<br>They can\'t be changed back into money: <a href="/coins">Buy Lunari</a>.'],
	'founder' => ['What are the Founder Packs?',
		'Three packs (Crescent, Half Moon and Full Moon), sold <b>only until the launch</b>. Their outfits and mounts are never sold again.<br>They arrive at your first login after the launch: <a href="/founder">Founder Packs</a>.'],
	'refunds' => ['Can I get a refund?',
		'<b>Lunari you have not spent: within 14 days</b> of buying them. Founder packs: until the launch.<br>Write to {contact} with your order number (it starts with <code>LN-</code>): <a href="/refunds">Refunds</a>.'],
	'houses' => ['How do houses work?',
		'Houses are auctioned in the game: open the <b>Cyclopedia</b> and its Houses tab.<br>The rent comes out of your bank every 7 days. A house is lost after <b>7 days without logging in</b> (10 with VIP): <a href="/houses">Houses</a>.'],
	'spells' => ['Do I have to buy my spells?',
		'No. You learn your vocation\'s spells automatically when you reach their level.<br>Every spell and its level: <a href="/spells">Spells</a>.'],
	// the numbers (wording review W-38: FACTS.md's own line; myaac-bootstrap.php swaps the first answer in while unedited)
	'rates' => ['What are the rates?',
		'Experience: <b>x50 at levels 1-8, x80 from 9 to 50</b>, then lower by level, down to x1 from level 1,401; +50% up to level 50. Skills and magic level: x10 at the start, down to x2.<br>The whole table: <a href="/server-info">Server Info</a>, or <code>!serverinfo</code> in the game.'],
	'moonhunts' => ['What are Moon Hunts?',
		'Hunting tasks from <b>Orion the Moonhunter</b> in the Adventurers\' Guild.<br>Each hunt gives experience and Moon Marks for his shop (outfits, mounts and more): <a href="/moonhunts">Moon Hunts</a>.'],
	// "from January": the weekend of 19-20 December has none (D20; wording review W-05)
	'events' => ['When are the events?',
		'From January there is <b>an event every weekend</b>, and the Full Moon runs from the 12th to the 15th of every month.<br>Dates and times: <a href="/events">Event Schedule</a>, or <code>!events</code> in the game.'],
	'pvp' => ['What is Optional PvP?',
		'Players <b>can\'t attack each other</b> outside arenas: no player killing and no skulls.'],
	'teamcheck' => ['What is a team check?',
		'A team member checks that you are really playing. A message asks you to <b>say <code>!here</code> in the chat within 5 minutes</b>.<br>Type it and play on: <a href="/rules">Server Rules</a>.'],
	'report' => ['How do I report a player?',
		'In the game, type <code>!report Name, reason</code>. Only the team sees it, and the player is never told.<br>You can report from level 20, up to 5 players a day.'],
	'bans' => ['What happens if I break a rule?',
		'A warning, a ban for some days, or a permanent ban. <b>A ban covers the whole account.</b><br>To appeal, write to {contact} with your character name: <a href="/bans">Bans</a>.'],
	'wipe' => ['Will my character ever be wiped?',
		'<b>No, never after the launch.</b> The beta before the launch may be reset.<br>Details: <a href="/terms">Terms of Service</a>.'],
	'password' => ['I lost my password. What now?',
		'Start at <a href="/account/lost">Lost Account</a>: it tells you what to do.<br><b>Staff never ask for your password.</b>'],
	'community' => ['Where do players talk?',
		'In the game: World Chat, English Chat, Help and Advertising.[discord]<br>And on our {discord}: #general, #trade and #looking-for-team.[/discord]'],
	// the Lunaris Client's problem reports (client launch chat, owner 2026-10-04; deploy/PLAYER-REPORTS.md, Privacy v5)
	'problem' => ['The client closed or something went wrong. What do I do?',
		'In the Lunaris Client, use <b>Options > Help > Report a Problem</b>. After a crash, the client also offers to send a report the next time it starts.<br>You get a report number like <code>LR-7K2Q9X</code>: mention it [discord]on our {discord} or [/discord]when you write to {contact}.'],
];
