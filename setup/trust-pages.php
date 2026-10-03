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

// The support e-mail as a link, or the site's one fallback while config.lua's ownerEmail is empty: "our support e-mail
// (coming before the launch)" (owner, 2026-10-03, D-W14). The words live in one place:
// website/plugins/lunaris-site/lib/Contact.php (Twig lunaris_contact(); the Discord invite: lunaris_discord()).
$contact = '{{ lunaris_contact() }}';

return [
	'rules' => ['Server Rules', <<<HTML
<!-- lunarisot-trust v2 -->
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
<li>No names that look like staff, such as GM, CM, God, Admin or Support.</li>
<li><b>Staff can lock a name like that.</b> The character then stays in its temple until you pick a new name, and the name change is free. Staff may also delete such a character.</li>
</ul>
<h3>3. Behaviour</h3>
<ul>
<li>No harassment, hate speech or threats.</li>
<li>No spam, and no advertising for other servers.</li>
<li><b>Never pretend to be staff.</b> The <a href="{{ getLink('team') }}">Support List</a> shows who our staff are.</li>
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

	'terms' => ['Terms of Service', <<<HTML
<!-- lunarisot-trust v1 -->
<p>By creating an account or buying anything on {{ config.lua.serverName }} you agree to these terms, the <a href="/rules">Server Rules</a> and the <a href="/refunds">refund policy</a>. They are written in plain words; if something is unclear, ask us.</p>
<h3>Who We Are</h3>
<p>{{ config.lua.serverName }} is an independent fan-made game server. It is not made, endorsed or supported by CipSoft GmbH. Tibia is a trademark of CipSoft GmbH.</p>
<h3>Your Account</h3>
<ul>
<li>You must be at least 13 years old. If you are under 18, ask a parent before you buy anything.</li>
<li>You are responsible for your account and password. One person may own several accounts; the multi-client limit in the rules still applies.</li>
</ul>
<h3>Lunari, VIP and Founder Packs</h3>
<ul>
<li>Lunari are store coins for use on {{ config.lua.serverName }} only. They have no cash value, cannot be exchanged back for money, and cannot be moved to another account.</li>
<li>VIP gives the perks listed on the <a href="/vip">VIP page</a> while it lasts. Everyone plays with premium for free.</li>
<li>Founder packs are sold only until the launch; their exclusive items are never sold or given again.</li>
<li>Money can't buy power you can't earn by playing. We may change the game, including the store, but we don't take away what you bought except under the refund policy or for breaking the rules.</li>
</ul>
<h3>The Server</h3>
<ul>
<li><b>We never wipe characters after the launch.</b> The beta before the launch may be reset.</li>
<li>The server restarts daily and may be down for maintenance or problems. We don't pay compensation for downtime, but we tell you in the news when something big happens.</li>
<li>Accounts that break the rules can be banned or closed without a refund.</li>
</ul>
<h3>Changes</h3>
<p>If these terms change, we post it in the news before the change applies.</p>
<h3>Contact</h3>
<p>{$contact}</p>
HTML],

	'refunds' => ['Refunds and Chargebacks', <<<HTML
<!-- lunarisot-trust v1 -->
<h3>Refunds</h3>
<ul>
<li><b>Lunari you have not spent</b> can be refunded within <b>14 days</b> of buying them. Write to {$contact} with your order number (it starts with LN-, see <a href="/coins">Buy Lunari</a>).</li>
<li>Lunari already spent, VIP time that has started, and store items can't be refunded.</li>
<li><b>Founder packs</b> can be refunded until the launch. After they are delivered in the game, they can't.</li>
<li>Card and PayPal refunds go back to the same card or account. Crypto refunds go to a wallet address you give us, in the same coin, minus the network fee.</li>
<li>Bought the wrong pack by mistake? Write to us within 14 days and we sort it out.</li>
</ul>
<h3>Chargebacks and Disputes</h3>
<p>Please write to us before asking your bank or PayPal to reverse a payment: we answer faster, and it costs nobody a fee.</p>
<ul>
<li>When a payment is reversed, the Lunari from it are taken back.</li>
<li>If they were already spent, the account is locked until the case is closed. If the case is closed in our favour, the account is unlocked and the Lunari come back.</li>
<li>We keep a record of every purchase and what was delivered, so we can answer disputes.</li>
</ul>
<p><i>Nothing here limits rights the law gives you.</i></p>
HTML],

	'privacy' => ['Privacy', <<<HTML
<!-- lunarisot-trust v2 -->
<h3>What We Store</h3>
<ul>
<li>Your account: e-mail address, password (stored scrambled, never readable), country if you give one, and when you created the account and last logged in.</li>
<li>Your characters and everything in the game.</li>
<li>IP addresses of logins and purchases, to stop cheating, fraud and attacks.</li>
<li>Purchases: order number, what you bought, the amount, the payment provider's reference and what was delivered.</li>
</ul>
<p><b>We never see or store card numbers or bank details.</b> Payments are handled by Stripe, PayPal and NOWPayments under their own privacy policies.</p>
<h3>Why</h3>
<p>To run the game, keep it fair, answer support, and answer payment disputes.</p>
<h3>Who Else Sees It</h3>
<p>Only the payment providers (for your payment), our hosting company (the server it runs on) and Discord: our Discord server shows what the website already shows (news, deaths from level 150, Hall of Fame firsts, players online) and, in a staff-only channel, anti-bot flags to review (character name and reason). Never IP addresses, e-mail addresses or payment details.</p>
<p>Every picture on our pages, outfits included, comes from our own server: no picture service sees your visit. We never sell or share your data for advertising.</p>
<h3>Cookies</h3>
<p>The website uses one cookie to keep you logged in. No advertising or tracking cookies.</p>
<h3>How Long We Keep It</h3>
<p>Account and game data: as long as the account exists. Purchase records: as long as needed for disputes and taxes.</p>
<h3>Your Choices</h3>
<p>Write to {$contact} to get a copy of your data or to delete your account. Deleting an account removes its characters; purchase records are kept as long as the law requires.</p>
HTML],

	'where-your-money-goes' => ['Where Your Money Goes', <<<HTML
<!-- lunarisot-trust v1 -->
<p>{{ config.lua.serverName }} has no investors and no ads. It runs on the players who buy Lunari, VIP and Founder packs. This is what that money pays for:</p>
<ul>
<li><b>The Server</b>: a fast machine with protection against DDoS attacks, so the game stays online. This is the biggest cost, every month.</li>
<li><b>Staying Safe</b>: backups, monitoring and the domain.</li>
<li><b>Finding New Players</b>: advertising on server lists around the launch.</li>
<li><b>Making the Game Better</b>: development and testing time, events, and later a second world.</li>
</ul>
<h3>What Money Can't Buy</h3>
<ul>
<li>No gear, damage or power you can't earn by playing.</li>
<li>Loyalty comes from time played, never from buying.</li>
<li>Everyone plays with premium for free. VIP adds comfort and a small experience bonus (all listed on the <a href="/vip">VIP page</a>), never gear or damage.</li>
</ul>
<p>Thank you for keeping {{ config.lua.serverName }} online.</p>
HTML],
];
