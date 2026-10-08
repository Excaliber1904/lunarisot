<?php
// The trust pages (LunarisOT launch plan, Phase 2): rules, terms, refunds, privacy and where the money goes.
// Owner decisions they follow: D6 (clients and helpers), D7 (pillars), D12 (VIP), D14 (providers), D15 (prices),
// D17 (Founder packs), D18 (multi-client, real-money trading, refunds). Plain language; NOT legal advice: the owner
// reviews them (and may have them checked) before going live.
//
// setup/myaac-bootstrap.php adds each page when it is missing and replaces MyAAC's default rules. After that the
// pages are edited in Admin > Pages, and the bootstrap leaves them alone (it only swaps in a newer version of ours, or
// exact lines, while a page still holds our previous text).
//
// Server Rules v2 (owner, 2026-10-03: "better wording so people understand things better"): one idea per line, each
// line led by its point in bold; the Lunaris Client is "our official client", the 15.11 client the Standard Client
// (D32); the owner's four additions: team checks, how to report, what a broken rule brings, a changed client is a bot.
// Every fact is the game's own and deploy/tests/p5_rules_page.php checks it against the code: the Helper
// (deploy/ltc/client/modules/game_lunaris_helpers/engine.lua, D43, D46-D48), !report and !here
// (data/libs/systems/anti_bot.lua), the forced rename (/namelock), bans per account (/ban).
// Server Rules v3 (owner, 2026-10-04, wording review chat: "true to tibia"): "2. Names" also lists Tibia's other name
// rules (tibia.com's Tibia Rules 1a-1d: drugs and alcohol abuse, body fluids, diseases or handicaps, organized crime,
// serial killers or dictators; advertising; religions, political views, politicians; names that support breaking the
// rules) and that they count for guild names, ranks and nicknames (tibia.com news 716). The website refuses the clear
// cases by itself (website/plugins/lunaris-site/lib/NameFilter.php); staff lock the rest.

// The support e-mail as a link, or the site's one fallback while config.lua's ownerEmail is empty: "our support e-mail
// (coming before the launch)" (owner, 2026-10-03, D-W14). The words live in one place:
// website/plugins/lunaris-site/lib/Contact.php (Twig lunaris_contact(); the Discord invite: lunaris_discord()).
$contact = '{{ lunaris_contact() }}';

return [
	'rules' => ['Server Rules', <<<HTML
<!-- lunarisot-trust v3 -->
<p>These rules keep {{ config.lua.serverName }} fair and friendly for everyone. They count in the game, on this website and on our Discord.</p>
<h3>1. Play the Game Yourself</h3>
<ul>
<li><b>No bots.</b> Bots, cavebots, macros and any other program that plays for you are banned.</li>
<li><b>Allowed clients:</b> the <b>Lunaris Client</b>, our official client, and the <b>Standard Client</b>, the regular 15.11 game client set up for {{ config.lua.serverName }}. Both are on the <a href="{{ getLink('downloads') }}">Downloads</a> page.</li>
<li><b>The Helper in the Lunaris Client is allowed.</b> It can heal and cure you, use potions, runes and food, keep haste and magic shield up, keep your ring and amulet on, change gold, skin corpses, and train your skills and magic level.</li>
<li><b>The Helper may attack monsters only while you are at the keyboard.</b> After 5 minutes without a key press, click or tap, its attacks (auto-target, attack spells and runes) stop by themselves. After 15 minutes the whole Helper stops, except exercise training.</li>
<li><b>The Helper never walks for you and never attacks players.</b> In arenas it pauses completely, healing too, so fights between players stay fair.</li>
<li><b>Only the Helper as we ship it is allowed.</b> A changed Lunaris Client that does more (for example walks, hunts while you are away or heals in arenas) counts as a bot.</li>
<li><b>Multi-client:</b> up to <b>2 characters online at the same time</b> per person. Play each of them yourself.</li>
<li><b>Bugs:</b> using a bug on purpose (for example to copy items or to reach places you shouldn't) gets you banned, and everything you gained with it is taken away. <b>Report bugs instead:</b> we're glad when you find one.</li>
</ul>
<h3>2. Names</h3>
<ul>
<li>No names that insult anyone, or that are racist, sexual or hateful.</li>
<li>No names about drugs or alcohol abuse, body fluids, diseases or handicaps, organized crime, serial killers or dictators.</li>
<li>No advertising in a name: brands, companies, other games or servers, websites, or selling for real money.</li>
<li>No names of religions or religious figures, political views or well-known politicians.</li>
<li>No names that look like staff, such as GM, CM, God, Admin or Support, and none that support breaking the rules (bots, hacks, selling accounts or gold).</li>
<li>These rules count for guild names, ranks and nicknames too.</li>
<li><b>Staff can lock a name like that.</b> The character then stays in its temple until you pick a new name, and the name change is free. Staff may also delete such a character.</li>
</ul>
<h3>3. Behavior</h3>
<ul>
<li>No harassment, hate speech or threats.</li>
<li>No spam, and no advertising for other servers.</li>
<li><b>Never pretend to be staff.</b> <a href="{{ getLink('team') }}">Our Team</a> shows who our staff are.</li>
<li><b>Staff never ask for your password.</b> Anyone who does is not staff.</li>
</ul>
<h3>4. Accounts and Trading</h3>
<ul>
<li><b>Keep your password to yourself.</b> If you share your account, you are responsible for what happens to it.</li>
<li><b>No trading for real money.</b> Buying or selling characters, items or gold for real money gets every account involved banned.</li>
<li><b>Trades in the game are your own choice.</b> Staff don't give back items or gold lost to scams.</li>
</ul>
<h3>5. PvP</h3>
<p>{{ config.lua.serverName }} is an <b>Optional PvP</b> world: players can't attack each other outside arenas.</p>
<h3>6. Team Checks</h3>
<ul>
<li>Now and then a team member checks that you are really playing. A message on your screen asks you to <b>say <code>!here</code> in the chat within 5 minutes</b>.</li>
<li><b>Type <code>!here</code> and play on.</b> A character that keeps hunting without answering gets a closer look.</li>
<li>A team check also pauses the Helper's attacks until you press a key, click or tap.</li>
</ul>
<h3>7. If You Break a Rule</h3>
<ul>
<li>Staff decide by how serious it is: a warning, a ban for some days, or a permanent ban.</li>
<li><b>A ban covers the whole account:</b> every character on it.</li>
<li>Bans are listed on the <a href="{{ getLink('bans') }}">Bans</a> page.</li>
</ul>
<h3>8. Reports and Appeals</h3>
<ul>
<li><b>Report a player</b> (a bot, a scam, a bad name): in the game, type <code>!report</code> with the name and the reason, for example <code>!report Some Name, never answers</code>. Only the team sees reports, and the player is never told. You can report from level 20, up to 5 players a day.</li>
<li><b>Found a bug?</b> {% if lunaris_discord() %}Post it in #bug-reports on our <a href="{{ lunaris_discord() }}" target="_blank" rel="noopener">Discord</a>, or open a private ticket there for a bug that copies items or gold.{% else %}Write to {$contact}.{% endif %} Never tell other players how a bug works.</li>
<li><b>Appeals:</b> write to {$contact} with your character name. Staff answer every appeal.</li>
</ul>
HTML],

	// Terms v2, Refunds v2, Privacy v3, Where Your Money Goes v2 (website chat 2, Part 4; the method of the Server Rules
	// v2): the layout kept, each line led by its point in bold, one idea per line, order numbers as code chips, and
	// every fact checked against the code by deploy/tests/p5_trust_pages.php. Fixed on the way: Privacy named
	// NOWPayments (off at launch, D-W11) and "one cookie to keep you logged in" (the session cookie, set for every
	// visitor); Refunds promised crypto refunds (no crypto at launch) and an unlock when the case closes (only a case
	// closed in our favour unlocks); Terms said "no compensation for downtime" (D20 makes up for long outages in the
	// game). Not legal advice: the owner reviews them (and may have them checked).
	// Terms v3, Refunds v3, Privacy v4 (2026-10-04, D64 Stripe Managed Payments): card payments are sold through Link,
	// Stripe's checkout, with Stripe as the seller of record (sales tax, the statement LINK.COM* LUNARISOT), and Stripe may
	// refund a card purchase within 60 days whatever our policy says (Stripe Services Agreement, Managed Payments 3;
	// docs.stripe.com/payments/managed-payments/how-it-works). If Stripe refuses Managed Payments, these lines go
	// (p5_trust_pages ties them to 'managed_payments' in deploy/payments.example.php). Refunds v4 (owner, the same day): a
	// refund that takes back Lunari already spent locks the account as a chargeback does (Payments 'refund').
	'terms' => ['Terms of Service', <<<HTML
<!-- lunarisot-trust v3 -->
<p>By creating an account or buying anything on {{ config.lua.serverName }}, you agree to these terms, the <a href="/rules">Server Rules</a> and the <a href="/refunds">refund policy</a>. If something is unclear, ask us: {$contact}.</p>
<h3>Who We Are</h3>
<ul>
<li><b>An independent fan-made game server.</b> {{ config.lua.serverName }} is not made, endorsed or supported by CipSoft GmbH.</li>
<li><b>Tibia is a trademark of CipSoft GmbH.</b></li>
</ul>
<h3>Your Account</h3>
<ul>
<li><b>You must be at least 13 years old.</b> Under 18? Ask a parent before you buy anything.</li>
<li><b>You are responsible for your account</b> and its password.</li>
<li><b>You may own several accounts.</b> The rules still allow at most 2 characters online at the same time.</li>
</ul>
<h3>Lunari, VIP and Founder Packs</h3>
<ul>
<li><b>Lunari are store coins for {{ config.lua.serverName }} only.</b> They have no cash value: they can't be changed back into money or moved to another account.</li>
<li><b>Card payments are sold through Link</b>, Stripe's checkout: Stripe is the seller for them and takes care of the sales tax, and your card statement shows <code>LINK.COM* LUNARISOT</code>. PayPal payments go to us directly.</li>
<li><b>VIP gives the perks on the <a href="/vip">VIP page</a></b> while it lasts. Everyone plays with premium for free.</li>
<li><b>Founder packs are sold only until the launch.</b> Their exclusive outfits and mounts are never sold or given again.</li>
<li><b>No weapons or armor for money:</b> they come from playing.</li>
<li><b>We may change the game, the store included.</b> We don't take away what you bought, except under the refund policy or for breaking the rules.</li>
</ul>
<h3>The Server</h3>
<ul>
<li><b>We never wipe characters after the launch.</b> The beta before the launch may be reset.</li>
<li><b>The server restarts every day</b> at the 06:00 US Eastern server save. It may also be down for maintenance or problems.</li>
<li><b>No money back for downtime.</b> After a long outage we didn't plan, we may make up for it in the game, and we tell you in the news when something big happens.</li>
<li><b>Accounts that break the rules can be banned or closed</b>, without a refund.</li>
</ul>
<h3>Changes</h3>
<ul>
<li><b>If these terms change, we post it in the news</b> before the change applies.</li>
</ul>
<h3>Contact</h3>
<p>{$contact}</p>
HTML],

	'refunds' => ['Refunds and Chargebacks', <<<HTML
<!-- lunarisot-trust v4 -->
<h3>Refunds</h3>
<ul>
<li><b>Lunari you have not spent: refunded within 14 days</b> of buying them. Write to {$contact} with your order number. It starts with <code>LN-</code>; your orders are on <a href="/coins">Buy Lunari</a> under Your Payments.</li>
<li><b>Paid by card? You can also ask Link.</b> Card payments are sold through Link, Stripe's checkout, and Stripe may refund one within 60 days, even when this page would not. Link's help: <a href="https://support.link.com/topics/sold-through-link" rel="noopener">support.link.com</a>.</li>
<li><b>A refund takes back the Lunari it paid for.</b> Some already spent? Then the account is locked until it is sorted out, as with a chargeback.</li>
<li><b>Spent Lunari can't be refunded</b>, nor VIP time that has started, nor store items.</li>
<li><b>Founder packs: refunded until the launch.</b> Once a pack is delivered in the game, it can't be.</li>
<li><b>The money goes back the way you paid:</b> to the same card or PayPal account.</li>
<li><b>Bought the wrong pack by mistake?</b> Write to us within 14 days and we sort it out.</li>
</ul>
<h3>Chargebacks and Disputes</h3>
<ul>
<li><b>Please write to us first</b>, before asking your bank, Link or PayPal to reverse a payment: we answer faster, and nobody pays a fee.</li>
<li><b>A reversed payment takes its Lunari back.</b> A reversed Founder pack is canceled.</li>
<li><b>Lunari already spent? The account is locked</b> until it is sorted out.</li>
<li><b>Closed in our favor?</b> The account opens again and the Lunari come back.</li>
<li><b>We keep a record of every purchase</b> and what was delivered, to answer disputes.</li>
</ul>
<p><i>Nothing here limits rights the law gives you.</i></p>
HTML],

	'privacy' => ['Privacy', <<<HTML
<!-- lunarisot-trust v6 -->
<h3>What We Store</h3>
<ul>
<li><b>Your account:</b> your e-mail address, your password (stored scrambled, never readable), your country if you give one, and when you made the account and last logged in.</li>
<li><b>Your characters</b> and everything they have in the game.</li>
<li><b>IP addresses</b> of logins, purchases, player reports and big gold transfers, to stop cheating, fraud and attacks.</li>
<li><b>Remembered devices:</b> when you tick "Remember Me on This Device" in the Lunaris Client, that device's last use and its IP address.</li>
<li><b>How long each character hunts</b> every day, to spot bots.</li>
<li><b>Purchases:</b> the order number, what you bought, the amount, the payment provider's reference and what was delivered.</li>
<li><b>We never see or store card numbers or bank details.</b> Payments are handled by Stripe and PayPal, under their own privacy policies. Card payments are sold through Link, Stripe's checkout, so Link keeps a record of them too.</li>
</ul>
<h3>Why</h3>
<ul>
<li><b>To run the game</b> and keep it fair.</li>
<li><b>To answer you</b> when you write to us.</li>
<li><b>To answer payment disputes.</b></li>
</ul>
<h3>Who Else Sees It</h3>
<ul>
<li><b>The payment providers</b> (Stripe with its Link checkout, and PayPal), for your payment.</li>
<li><b>Our hosting company</b>, whose servers the game and this website run on.</li>
<li><b>Discord:</b> our Discord server shows what this website already shows: news, deaths from level 150, Hall of Fame firsts and the players online. A staff-only channel gets anti-bot flags to review (the character's name and the reason) and the world's weekly gold totals.</li>
<li><b>Never IP addresses, e-mail addresses or payment details</b> on Discord.</li>
<li><b>Every picture on our pages comes from our own server</b>, outfits included: no picture service sees your visit.</li>
<li><b>We never sell or share your data</b> for advertising.</li>
</ul>
<h3>Cookies</h3>
<ul>
<li><b>One cookie:</b> the session cookie. It keeps you logged in and protects our forms, and it ends when you close your browser.</li>
<li><b>No advertising or tracking cookies.</b></li>
<li><b>Your browser also remembers</b> which menu sections you opened and how many creatures a list shows. That stays in your browser: we never see it.</li>
</ul>
<h3>Problem Reports from the Lunaris Client</h3>
<ul>
<li><b>Only when you choose to send one:</b> after the client closed unexpectedly it asks you once (Send Report or Don't Send), or you send one yourself with Options &gt; Help &gt; Report a Problem.</li>
<li><b>What a report holds:</b> what went wrong (where in the program it happened and a small crash file with no game data, or your own words), the client's recent log (e-mail addresses and long codes are taken out on your computer first), and your client and Windows versions, processor, memory, graphics card and driver, and screen size.</li>
<li><b>Never a password, a Remember Me code or a payment detail.</b> We don't store your IP address with it: only a code made from it that changes every day, to stop floods of reports.</li>
<li><b>Sent over HTTPS to our own server,</b> used only to find and fix problems, and deleted after 90 days.</li>
</ul>
<h3>How Long We Keep It</h3>
<ul>
<li><b>Account and game data:</b> as long as the account exists.</li>
<li><b>Remembered devices:</b> until a day after they end (30 days after their last use, 180 days at most, or when you forget them), so a copied login can still be caught.</li>
<li><b>Hunting time:</b> 90 days.</li>
<li><b>Problem reports:</b> 90 days.</li>
<li><b>Gold transfers of 1,000,000 gold (1kk) or more:</b> 180 days.</li>
<li><b>Purchase records:</b> as long as needed for disputes and taxes.</li>
</ul>
<h3>Your Choices</h3>
<ul>
<li><b>A copy of your data, or your account deleted:</b> write to {$contact}.</li>
<li><b>Deleting an account removes its characters.</b> Purchase records are kept as long as the law requires.</li>
<li><b>Hide your equipment, outfits, mounts or skills</b> from others on your character pages (the highscores still list skills): <a href="/account/manage">Account Management</a>, Character Page.</li>
<li><b>Log out every remembered device and game login</b> at once: <a href="/account/manage">Account Management</a>, Game Logins. Changing your password does it too.</li>
</ul>
HTML],

	// "What Money Can't Buy" says what the code does since D78 (owner, 2026-10-07: VIP bought adds loyalty points, VIP adds
	// a little power; the VIP & Loyalty page's own words), swapped in by exact lines (setup/myaac-bootstrap.php); the
	// Terms' "No weapons or armor for money" too. No item the Store sells is a weapon or armor
	// (deploy/tests/p5_vip_loyalty_claims.php checks the catalog against items.xml).
	'where-your-money-goes' => ['Where Your Money Goes', <<<HTML
<!-- lunarisot-trust v2 -->
<p>{{ config.lua.serverName }} has no investors and no ads. <b>It runs on the players</b> who buy Lunari, VIP and Founder packs. Your money pays for:</p>
<ul>
<li><b>The Server:</b> a fast machine with protection against DDoS attacks, so the game stays online. The biggest cost, every month.</li>
<li><b>Staying Safe:</b> backups, monitoring and the domain.</li>
<li><b>Finding New Players:</b> advertising on server lists around the launch.</li>
<li><b>Making the Game Better:</b> development and testing time, and events.</li>
</ul>
<h3>What Money Can't Buy</h3>
<ul>
<li><b>No weapons or armor for money.</b> Every piece you fight with comes from playing.</li>
<li><b>Every loyalty title comes with time.</b> VIP bought only gets you there faster: every 30 days of VIP add 1 loyalty point.</li>
<li><b>Everyone plays with premium for free.</b> VIP is optional and paid: more experience, a little extra power and comfort, and its own outfit and mounts (every perk is on the <a href="/vip">VIP &amp; Loyalty page</a>).</li>
</ul>
<p>Thank you for keeping {{ config.lua.serverName }} online.</p>
HTML],
];
